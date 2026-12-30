# Big scenes: from CROWD_FROM things on, things of the same model and material are drawn together with one command.
# Where everything is, how large and in what colour, the graphics card gets straight from Arc's memory (peek.arc), so a change
# by a script, a clip or the editor shows at once and nobody has to report it. Three words:
#   place   the number of a thing here. Its variables lie at this place in every Watch and in the texture uThings
#   kind    a model with its pictures and material: what one command can draw
#   region  a square of the ground. What stands still is kept by regions, so one look decides about hundreds of things
# What moved once is no longer looked for by region, the card leaves out what is not in view.
# Glass, animated figures, terrains, tilemaps and own shapes go the old way, one by one (crowd_rest).
import "./peek.arc"

var CROWD_FROM = 2000            # smaller scenes are drawn as always. With many different models that is faster
var crowd_now = false            # the picture that is drawn right now uses all this
var crowd_watch = null           # everyone's variables, in two parts:
var crowd_who = null             # who they are
var crowd_how = null             # and how they are drawn
var crowd_dirty = []             # per row: the card does not have it yet
var crowd_things = []            # everyone here, in the order of the scene
var crowd_entries = null         # the same as Arc keeps it, to notice every change of the list
var crowd_entries_room = 0
var crowd_places = []            # place -> thing or null
var crowd_free = [[], []]        # empty places in rows of what is still, and in rows of what moves
var crowd_rows = []              # per row: 0 it holds what is still, 1 what moves
var crowd_redo = []              # things that were dressed anew, see dress()
var crowd_stale = false          # somebody changed shape_was or look_was by hand
var crowd_kinds = []
var crowd_rest = []              # what is drawn one by one
var crowd_lamps = []
var crowd_left = false           # somebody left one of these two lists
var crowd_turn = 0
var crowd_told = null            # for the game: who changed since it last looked, see survey_crowd()
var crowd_fresh = []             # got their place since the last picture

class CrowdKind
  var model = null
  var mode = 0                   # see use_pictures()
  var pic = 0
  var mat = null
  var loose = false              # decals leave it alone
  var casts = true               # a shadow
  var start = 0                  # its moving ones in the order list
  var room = 0
  var list = []
  var runs = []                  # what the picture right now needs: first, how many, first, how many ...
  var run_pass = -1
  var low = null                 # the same with a coarse model, for regions far away
  var low_tried = false
end
class CrowdCell                  # things of one kind that stand still in one region
  var kind = null
  var region = null
  var start = 0
  var room = 0
  var list = []
end
class CrowdRegion
  var ix = 0
  var iz = 0
  var x0 = 1000000000.0
  var y0 = 1000000000.0
  var z0 = 1000000000.0
  var x1 = -1000000000.0
  var y1 = -1000000000.0
  var z1 = -1000000000.0
  var cells = []
  var inner = []                 # only for blocks: their regions
  var box = null                 # a thing as large as all of it, to ask whether it is hidden
  var big = 0.0                  # half the size of its largest thing
  var far = false                # everything in it is only a few points high in this picture
  var fresh = null               # while things are sorted in
end

# ---- the list of places that the commands go through ----
var crowd_order = null           # whole numbers, 1024 per row of a texture
var crowd_order_room = 0
var crowd_order_end = 0
var crowd_order_free = []        # [first, how many]
var crowd_order_dirty = []       # per row
var crowd_order_any = false
fn order_put(i, place) then
  c_run(wmemset_f, SIG_PUT, [offset(crowd_order, i * 4), place, 1])
  crowd_order_dirty[to_int(i / 1024)] = 1
  crowd_order_any = true
end
fn order_room(many) then         # the first of so many free entries
  for f in crowd_order_free then
    if f[1] >= many and f[1] <= many * 2 + 8 then
      var at = f[0]
      f[0] = at + many
      f[1] = f[1] - many
      return at
    end
  end
  var at = crowd_order_end
  crowd_order_end = at + many
  while crowd_order_end > crowd_order_room then
    crowd_order_room = clamp(crowd_order_room * 2, 16384, 100000000)
    crowd_order = call(libc, "realloc", [P, P, I], [crowd_order, crowd_order_room * 4])
    crowd_order_tex_rows = 0
  end
  while len_of(crowd_order_dirty) < crowd_order_room / 1024 then
    append_list(crowd_order_dirty, 1)
  end
  return at
end
fn order_back(at, many) then
  if many > 0 then
    if len_of(crowd_order_free) > 400 then       # shortcut: the smallest pieces are forgotten until the scene changes, a list kept in order would find neighbours
      var left = []
      for f in crowd_order_free then
        if f[1] > 15 then
          append_list(left, f)
        end
      end
      crowd_order_free = left
    end
    append_list(crowd_order_free, [at, many])
  end
end

# ---- on the graphics card ----
var CROWD_UNIT = 32              # uThings, and uOrder behind it. Those below are taken
var CROWD_NAMES = ["uCrowd", "uCrowdFrom", "uCrowdGlow", "uCrowdEye", "uCrowdBack"]
var crowd_uniforms = []          # [program, places]
var crowd_raw_tex = 0
var crowd_tex = 0
var crowd_tex_rows = 0
var crowd_fb = 0
var crowd_prog = 0
var crowd_order_tex = 0
var crowd_order_tex_rows = 0
var crowd_copy_prog = 0
var sub_image_f = glf("glTexSubImage2D")
var SIG_SUB = [V, I, I, I, I, I, I, I, I, P]
var uniform1i_f = glf("glUniform1i")
var bind_array_f = glf("glBindVertexArray")
fn crowd_u() then
  for u in crowd_uniforms then
    if u[0] == prog_now then
      return u[1]
    end
  end
  var list = []
  for name in CROWD_NAMES then
    append_list(list, uniform(prog_now, name))
  end
  append_list(crowd_uniforms, [prog_now, list])
  gl_ii("glUniform1i", uniform(prog_now, "uThings"), CROWD_UNIT)
  gl_ii("glUniform1i", uniform(prog_now, "uOrder"), CROWD_UNIT + 1)
  return list
end
fn crowd_picture(tex, inner, w, h, format, kind) then
  tex_image(tex, inner, w, h, format, kind, null)
  tex_filter(9728, 9728)
end
# The rows of the Watch that changed go to the card, which works out matrices from them.
fn crowd_send() then
  gl_i("glActiveTexture", 33984 + CROWD_UNIT)
  gl_ii("glPixelStorei", 3317, 4)
  var w = crowd_how
  var texels = w.bytes * WATCH_ROW / 16
  if crowd_prog == 0 then
    crowd_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/crowd_fit.frag")
    crowd_raw_tex = gen("glGenTextures")
    crowd_tex = gen("glGenTextures")
    crowd_order_tex = gen("glGenTextures")
    crowd_fb = gen("glGenFramebuffers")
    use_program(crowd_prog)
    gl_ii("glUniform1i", uniform(crowd_prog, "uRaw"), CROWD_UNIT)
  end
  if crowd_tex_rows < crowd_watch.rows then
    crowd_tex_rows = to_int(crowd_watch.room / WATCH_ROW)
    crowd_picture(crowd_raw_tex, 36208, to_int(texels), crowd_tex_rows, 36249, 5125)
    crowd_picture(crowd_tex, 34836, WATCH_ROW * 5, crowd_tex_rows, 6408, 5126)
    gl_ii("glBindFramebuffer", 36160, crowd_fb)
    attach_texture(36064, crowd_tex)
    for i in range(0, len_of(crowd_dirty)) then
      crowd_dirty[i] = 1
    end
  end
  var rows = []
  for i in range(0, len_of(crowd_dirty)) then
    if crowd_dirty[i] then
      crowd_dirty[i] = 0
      append_list(rows, i)
    end
  end
  if len_of(rows) > 0 then
    use_program(crowd_prog)
    gl_ii("glBindFramebuffer", 36160, crowd_fb)
    gl_ii("glBindTexture", 3553, crowd_raw_tex)
    gl_i("glDisable", 2929)
    gl_i("glDisable", 3042)
    gl_i("glDisable", 3089)
    var i = 0
    while i < len_of(rows) then
      var many = 1                 # rows that lie next to each other go together
      while i + many < len_of(rows) then
        if rows[i + many] != rows[i] + many then
          break
        end
        many = many + 1
      end
      c_run(sub_image_f, SIG_SUB, [3553, 0, 0, rows[i], to_int(texels), many, 36249, 5125, offset(w.now, rows[i] * WATCH_ROW * w.bytes)])
      call(gl, "glViewport", [V, I, I, I, I], [0, rows[i], WATCH_ROW * 5, many])
      screen_quad()
      i = i + many
    end
    gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
    gl_i("glEnable", 2929)
  end
  gl_ii("glBindTexture", 3553, crowd_tex)
  gl_i("glActiveTexture", 33985 + CROWD_UNIT)
  gl_ii("glBindTexture", 3553, crowd_order_tex)
  if crowd_order_any then
    crowd_order_any = false
    var high = to_int(crowd_order_room / 1024)
    if crowd_order_tex_rows < high then
      crowd_order_tex_rows = high
      crowd_picture(crowd_order_tex, 33333, 1024, high, 36244, 5124)
      for k in range(0, len_of(crowd_order_dirty)) then
        crowd_order_dirty[k] = 1
      end
    end
    for k in range(0, to_int((crowd_order_end + 1023) / 1024)) then
      if crowd_order_dirty[k] then
        crowd_order_dirty[k] = 0
        c_run(sub_image_f, SIG_SUB, [3553, 0, 0, k, 1024, 1, 36244, 5124, offset(crowd_order, k * 4096)])
      end
    end
  end
  gl_i("glActiveTexture", 33984)
end
# The triangles of a display list in a buffer: the card writes down what the list draws. [vertex array, corners]
fn crowd_shape(m) then
  if m.buffered != null then
    return m.buffered
  end
  if crowd_copy_prog == 0 then
    var p = call(gl, "glCreateProgram", [I], [])
    var sh = compile_text(35633, "#version 130\nout vec3 at, way; out vec2 on;\nvoid main() { at = (gl_ModelViewMatrix * gl_Vertex).xyz; way = gl_Normal; on = gl_MultiTexCoord1.xy; gl_Position = vec4(0.0); }\n", "crowd.arc")
    gl_ii("glAttachShader", p, sh)
    var names = alloc(24)
    for n in [[0, "at"], [8, "way"], [16, "on"]] then
      c_run(store_f, SIG_PPP, [offset(names, n[0]), call(libc, "strdup", [P, S], [n[1]])])
    end
    call(gl, "glTransformFeedbackVaryings", [V, I, I, P, I], [p, 3, names, 35980])
    gl_i("glLinkProgram", p)
    crowd_copy_prog = p
  end
  var prog = prog_now
  use_program(crowd_copy_prog)
  gl_i("glMatrixMode", 5888)
  push()
  call(gl, "glLoadIdentity", SIG_V, NONE)
  gl_i("glEnable", 35977)
  var q = gen("glGenQueries")
  gl_ii("glBeginQuery", 35975, q)
  draw_list(m.list)
  gl_i("glEndQuery", 35975)
  call(gl, "glGetQueryObjectuiv", [V, I, I, P], [q, 34918, size_buf])
  var room = int_at(size_buf) * 2 + 2        # a square may be counted as one or as two triangles
  call(gl, "glDeleteQueries", [V, I, P], [1, one_id(q)])
  q = gen("glGenQueries")
  var buf = gen("glGenBuffers")
  var tris = 0
  while true then
    gl_ii("glBindBuffer", 34962, buf)
    call(gl, "glBufferData", [V, I, I, P, I], [34962, room * 96, null, 35044])
    call(gl, "glBindBufferBase", [V, I, I, I], [35982, 0, buf])
    gl_ii("glBeginQuery", 35976, q)
    gl_i("glBeginTransformFeedback", 4)
    draw_list(m.list)
    call(gl, "glEndTransformFeedback", SIG_V, NONE)
    gl_i("glEndQuery", 35976)
    call(gl, "glGetQueryObjectuiv", [V, I, I, P], [q, 34918, size_buf])
    tris = int_at(size_buf)
    if tris < room then
      break
    end
    room = room * 2
  end
  gl_i("glDisable", 35977)
  call(gl, "glDeleteQueries", [V, I, P], [1, one_id(q)])
  pop()
  var array = gen("glGenVertexArrays")
  gl_i("glBindVertexArray", array)
  gl_ii("glBindBuffer", 34962, buf)
  call(gl, "glVertexPointer", [V, I, I, I, I], [3, 5126, 32, 0])
  call(gl, "glNormalPointer", [V, I, I, I], [5126, 32, 12])
  gl_i("glEnableClientState", 32884)
  gl_i("glEnableClientState", 32885)
  gl_i("glClientActiveTexture", 33985)
  call(gl, "glTexCoordPointer", [V, I, I, I, I], [2, 5126, 32, 24])
  gl_i("glEnableClientState", 32888)
  gl_i("glClientActiveTexture", 33984)
  gl_i("glBindVertexArray", 0)
  gl_ii("glBindBuffer", 34962, 0)
  use_program(prog)
  m.buffered = [array, tris * 3]
  return m.buffered
end

# ---- who is here ----
fn crowd_fits(t) then            # can it be drawn together with others?
  var m = t.model
  if m == null then
    return false
  end
  if m.land != null or m.own != null or m.skins != null or m.kit != null or m.poses > 1 or m.list == 0 then
    return false
  end
  if t.look_n == 12 or t.look_n == 10 or t.sheer then
    return false
  end
  if t.mat != null then
    if t.mat_set != null or t.mat_over == null then
      return false
    end
    return len_of(t.mat_over[1]) == 0 and len_of(t.mat_over[2]) == 0
  end
  return true
end
fn crowd_kind_of(t) then
  var m = t.model
  var mode = 0
  var pic = t.pic
  if pic != 0 then
    mode = 2
  elif m.pic != 0 then
    mode = m.mode
    pic = m.pic
  end
  var loose = is_loose(t) == true
  var casts = t.casts != 0
  if m.crowds == null then
    m.crowds = []
  end
  for k in m.crowds then
    if k.pic == pic and k.mode == mode and k.loose == loose and k.casts == casts then
      if k.mat == null and t.mat == null then
        return k
      elif k.mat != null and t.mat != null then
        if k.mat.look == t.mat.look then
          return k
        end
      end
    end
  end
  var k = CrowdKind()
  k.model = m
  k.mode = mode
  k.pic = pic
  k.mat = t.mat
  k.loose = loose
  k.casts = casts
  append_list(m.crowds, k)
  append_list(crowd_kinds, k)
  crowd_shape(m)
  return k
end
fn crowd_moves(t) then           # will it move? Only a guess, who does move is noticed
  for p in t.parts then
    if contains(LOOSE_KINDS, p.kind) then
      return true
    elif many_on then
      var hooks = script_hooks(p.kind)
      if hooks != null then
        if hooks[1] or hooks[4] then
          return true
        end
      end
    end
  end
  return false
end
fn crowd_place(t, moving) then   # gives it a place in a row of the right sort
  var free = crowd_free[moving]
  if len_of(free) == 0 then
    var row = len_of(crowd_rows)
    append_list(crowd_rows, moving)
    append_list(crowd_dirty, 1)
    watch_room(crowd_watch, (row + 1) * WATCH_ROW)
    crowd_watch.rows = row + 1
    for i in range(0, WATCH_ROW) then
      append_list(crowd_places, null)
      append_list(free, (row + 1) * WATCH_ROW - 1 - i)
    end
  end
  t.slot = free[len_of(free) - 1]
  pop_list(free)
  crowd_places[t.slot] = t
  t.crowd_fresh = true
  append_list(crowd_fresh, t)
  crowd_point(t)
end
# Tells the watches where the variables of a thing lie. When a script gives a thing a new variable they move to another place.
# Mostly that shows as a change, but not always, so crowd_look() also asks for a few things again in every picture.
fn crowd_point(t) then
  var fields = peek_fields(t)
  watch_put(crowd_watch, t.slot, fields)
  if t.hulls != null then
    for h in t.hulls then
      if h.place >= 0 then
        watch_put(hull_watch, h.place, fields)
      end
    end
  end
end
fn crowd_unplace(t) then
  crowd_places[t.slot] = null
  watch_put(crowd_watch, t.slot, peek_fields(peek_none))
  append_list(crowd_free[crowd_rows[to_int(t.slot / WATCH_ROW)]], t.slot)
  t.slot = -1
end
fn crowd_part(t) then            # out of what it is drawn with
  var k = t.crowd_kind
  if k != null then
    var home = k
    if t.crowd_cell != null then
      home = t.crowd_cell
    end
    var last = home.list[len_of(home.list) - 1]        # the last one takes over its entry
    home.list[t.crowd_at] = last
    last.crowd_at = t.crowd_at
    order_put(home.start + t.crowd_at, last.slot)
    pop_list(home.list)
    if t.crowd_cell != null and len_of(home.list) == 0 then
      crowd_drop_cell(home)
    end
    t.crowd_kind = null
    t.crowd_cell = null
  end
  if t.crowd_role > 0 then
    t.crowd_role = 0
    crowd_left = true
  end
end
fn crowd_drop_cell(c) then
  order_back(c.start, c.room)
  c.room = 0
  var left = []
  for o in c.region.cells then
    if o.room > 0 then
      append_list(left, o)
    end
  end
  c.region.cells = left
end
fn crowd_join(t, k) then         # to the moving ones of a kind
  var n = len_of(k.list)
  if n >= k.room then
    var room = n * 2 + 16
    var at = order_room(room)
    order_back(k.start, k.room)
    k.start = at
    k.room = room
    for i in range(0, n) then
      order_put(at + i, k.list[i].slot)
    end
  end
  append_list(k.list, t)
  t.crowd_kind = k
  t.crowd_cell = null
  t.crowd_at = n
  order_put(k.start + n, t.slot)
end
fn crowd_roam(t) then            # it stood still so far
  var k = t.crowd_kind
  crowd_part(t)
  crowd_unplace(t)
  crowd_place(t, 1)
  crowd_join(t, k)
  if many_lazy and t.hulls != null then
    for h in t.hulls then
      if h.place < 0 and h.rig == null and h.moving == 0 then
        hull_put(h)
      end
    end
  end
end
fn crowd_role(t) then            # what is not drawn together: lamps, and what goes one by one
  if t.shape == "light" or t.shape == "spot" then
    t.crowd_role = 2
    append_list(crowd_lamps, t)
  elif t.model != null then
    t.crowd_role = 1
    append_list(crowd_rest, t)
  end
end
# Finds the right company for a thing again, after its shape, look or step of detail has changed.
fn crowd_again(t) then
  if t.slot < 0 then
    return 0
  end
  if crowd_fits(t) then
    var k = crowd_kind_of(t)
    if t.crowd_kind != null then
      if crowd_same_kind(t.crowd_kind, k) then
        return 0
      end
    end
    var cell = t.crowd_cell
    crowd_part(t)
    if cell != null then         # still in the same region
      for c in cell.region.cells then
        if crowd_same_kind(c.kind, k) and len_of(c.list) < c.room then
          crowd_settle(t, c)
          return 0
        end
      end
      var c = CrowdCell()
      c.kind = k
      c.region = cell.region
      c.room = 16
      c.start = order_room(16)
      append_list(cell.region.cells, c)
      crowd_settle(t, c)
    else
      crowd_join(t, k)
    end
  else
    if t.crowd_kind != null or t.crowd_role != 1 or t.model == null then
      crowd_part(t)
      crowd_role(t)
    end
  end
end
fn crowd_same_kind(a, b) then
  if a.model.list != b.model.list or a.mode != b.mode or a.pic != b.pic or a.loose != b.loose or a.casts != b.casts then
    return false
  end
  if a.mat == null or b.mat == null then
    return a.mat == null and b.mat == null
  end
  return a.mat.look == b.mat.look
end
fn crowd_settle(t, c) then
  t.crowd_kind = c.kind
  t.crowd_cell = c
  t.crowd_at = len_of(c.list)
  append_list(c.list, t)
  order_put(c.start + t.crowd_at, t.slot)
end

# ---- regions ----
var CROWD_SIDE = 0.0             # metres along a side, chosen from how dense the scene is
var CROWD_TABLE = 1021
var crowd_table = []             # regions by their numbers
var crowd_blocks = []            # squares of 8 x 8 regions
var crowd_wide = null            # for what is larger than a region: always in view
fn crowd_region(ix, iz) then
  var n = ix * 73 + iz * 179
  n = n - floor(n / 1021.0) * 1021
  for r in crowd_table[n] then
    if r.ix == ix and r.iz == iz then
      return r
    end
  end
  var r = CrowdRegion()
  r.ix = ix
  r.iz = iz
  append_list(crowd_table[n], r)
  var bx = floor(ix / 8.0)
  var bz = floor(iz / 8.0)
  for b in crowd_blocks then
    if b.ix == bx and b.iz == bz then
      append_list(b.inner, r)
      return r
    end
  end
  var b = CrowdRegion()
  b.ix = bx
  b.iz = bz
  b.inner = [r]
  append_list(crowd_blocks, b)
  return r
end
fn crowd_reach(r, x, y, z, far) then
  if x - far < r.x0 then
    r.x0 = x - far
  end
  if x + far > r.x1 then
    r.x1 = x + far
  end
  if y - far < r.y0 then
    r.y0 = y - far
  end
  if y + far > r.y1 then
    r.y1 = y + far
  end
  if z - far < r.z0 then
    r.z0 = z - far
  end
  if z + far > r.z1 then
    r.z1 = z + far
  end
end
fn crowd_forget() then           # everything, for another scene
  for t in crowd_things then
    t.slot = -1
    t.crowd_kind = null
    t.crowd_cell = null
    t.crowd_role = 0
  end
  for k in crowd_kinds then
    k.model.crowds = null
  end
  crowd_things = []
  crowd_places = []
  crowd_free = [[], []]
  crowd_rows = []
  crowd_redo = []
  crowd_kinds = []
  crowd_rest = []
  crowd_lamps = []
  crowd_order_end = 0
  crowd_order_free = []
  var none = peek_fields(peek_none)
  for i in range(0, crowd_watch.rows * WATCH_ROW) then
    watch_put(crowd_watch, i, none)
  end
  crowd_watch.rows = 0
  crowd_dirty = []
  crowd_table = []
  for i in range(0, CROWD_TABLE) then
    append_list(crowd_table, [])
  end
  crowd_blocks = []
  crowd_wide = CrowdRegion()
  CROWD_SIDE = 0.0
end
# New things. Many at once are sorted into regions, single ones count as moving.
fn crowd_add(list) then
  var still = []
  for t in list then
    if t.shape != t.shape_was or t.look != t.look_was then
      dress(t)
    end
    var fits = crowd_fits(t)
    var moving = 1
    if fits and len_of(list) >= 40 then
      moving = 0 + crowd_moves(t)
    end
    crowd_place(t, moving)
    if not fits then
      crowd_role(t)
    elif moving then
      crowd_join(t, crowd_kind_of(t))
    else
      append_list(still, t)
    end
  end
  if len_of(still) == 0 then
    return 0
  end
  if CROWD_SIDE == 0 then        # about 200 things in each, if they were spread evenly
    var all = CrowdRegion()
    for t in still then
      crowd_reach(all, t.x, 0, t.z, 0)
    end
    CROWD_SIDE = clamp(((all.x1 - all.x0) * (all.z1 - all.z0) * 200 / len_of(still)) ^ 0.5, 16.0, 512.0)
  end
  for t in still then
    var far = (t.sx * t.sx + t.sy * t.sy + t.sz * t.sz) ^ 0.5 * 0.5
    var r = crowd_wide
    if far < CROWD_SIDE then
      r = crowd_region(floor(t.x / CROWD_SIDE), floor(t.z / CROWD_SIDE))
    end
    crowd_reach(r, t.x, t.y, t.z, far)
    r.big = clamp(r.big, far, 1000000000)
    if r.fresh == null then
      r.fresh = []
    end
    append_list(r.fresh, t)
  end
  # block after block, so a kind's things in neighbouring regions mostly lie next to each other in the order list
  var news = []
  var sorted = []
  for b in crowd_blocks then
    for r in b.inner then
      if r.fresh != null then
        append_list(sorted, r)
      end
    end
  end
  if crowd_wide.fresh != null then
    append_list(sorted, crowd_wide)
  end
  for r in sorted then
    var cells = []
    for t in r.fresh then
      var k = crowd_kind_of(t)
      var home = null
      for c in cells then
        if home == null then
          if crowd_same_kind(c.kind, k) then
            home = c
          end
        end
      end
      if home == null then
        home = CrowdCell()
        home.kind = k
        home.region = r
        append_list(cells, home)
        append_list(r.cells, home)
      end
      append_list(home.list, t)
    end
    r.fresh = null
    for c in cells then
      append_list(news, c)
    end
  end
  for k in crowd_kinds then
    k.runs = []
  end
  for c in news then
    append_list(c.kind.runs, c)
  end
  for k in crowd_kinds then
    for c in k.runs then
      c.room = len_of(c.list)
      c.start = order_room(c.room)
      if c.room >= 8 and not k.low_tried then
        crowd_low(k)
      end
      for i in range(0, c.room) then
        var t = c.list[i]
        t.crowd_kind = k
        t.crowd_cell = c
        t.crowd_at = i
        order_put(c.start + i, t.slot)
      end
    end
    k.runs = []
  end
  for b in crowd_blocks then
    for r in b.inner then
      if r.x1 >= r.x0 then
        crowd_reach(b, r.x0, r.y0, r.z0, 0)
        crowd_reach(b, r.x1, r.y1, r.z1, 0)
        b.big = clamp(b.big, r.big, 1000000000)
      end
    end
  end
end

# ---- coarse models for what is far away ----
var CROWD_FAR = 0.02             # half the size of a thing as part of half the picture's height: 14 points in 720
fn crowd_low(k) then
  k.low_tried = true
  var m = k.model
  if m.lods == null and m.tris > 20000 then      # shortcut: working that out takes longer than a loading picture may, give such models a LOD Group
    return 0
  end
  var small = null
  if contains(["ball", "capsule", "cylinder", "cone"], m.name) then
    small = crowd_round(m.name)
  elif ends_with(m.name, ".mesh") and m.tris >= 200 then
    small = lod_models(m)[2]
  end
  if small != null then
    var low = CrowdKind()
    low.model = small
    low.mode = k.mode
    low.pic = k.pic
    low.mat = k.mat
    low.loose = k.loose
    low.casts = k.casts
    low.low_tried = true
    crowd_shape(small)
    k.low = low
  end
end
var crowd_rounds = []
fn crowd_round(name) then        # a basic shape with 12 sides instead of 32
  for m in crowd_rounds then
    if m.name == name then
      return m
    end
  end
  var m = Model()
  m.name = name
  m.list = new_list()
  round_sides = 12
  if name == "cylinder" then
    round_mesh([[0, 0.5, 0, 1], [0.5, 0.5, 1, 0], [0.5, -0.5, 0, -1], [0, -0.5, 0, -1]], false)
  elif name == "cone" then
    round_mesh([[0, 0.5, 0.894, 0.447], [0.5, -0.5, 0, -1], [0, -0.5, 0, -1]], false)
  else
    var line = []
    var long = 0.25 * (name == "capsule")
    for i in range(0, 9) then
      var a = i * PI / 8
      append_list(line, [sin(a) * 0.5, cos(a) * (0.5 - long) + long * (1 - 2 * (i > 4)), sin(a), cos(a)])
      if i == 4 and long > 0 then
        append_list(line, [0.5, -0.25, 1, 0])
      end
    end
    round_mesh(line, true)
  end
  round_sides = 32
  end_list()
  append_list(crowd_rounds, m)
  return m
end
# Which regions are so far away that a coarse model will do. open: how far the view opens per metre.
fn crowd_fars(cam, open) then
  for b in crowd_blocks then
    var all = crowd_is_far(b, b.big, cam, open)
    for r in b.inner then
      r.far = all
      if not all then
        r.far = crowd_is_far(r, r.big, cam, open)
      end
    end
  end
end
fn crowd_is_far(r, big, cam, open) then
  var x = clamp(cam.x, r.x0, r.x1) - cam.x
  var y = clamp(cam.y, r.y0, r.y1) - cam.y
  var z = clamp(cam.z, r.z0, r.z1) - cam.z
  return big < (x * x + y * y + z * z) ^ 0.5 * open * CROWD_FAR
end

# ---- before every picture ----
# Notices who came and who went: the list of things is compared with the last one as C sees it.
fn crowd_list() then
  var n = len_of(things)
  var was = len_of(crowd_things)
  var at = peek_entries(things)
  var both = clamp(n, 0, was)
  if n == was then
    if n == 0 then
      return 0
    end
    if c_run(memcmp_f, SIG_PPI, [at, crowd_entries, n * 8]) == 0 then
      return 0
    end
  end
  var same = 0                   # how many at the beginning are the same
  if both > 0 then
    if c_run(memcmp_f, SIG_PPI, [at, crowd_entries, both * 8]) == 0 then
      same = both
    else
      var hi = both
      while hi - same > 1 then
        var mid = to_int((same + hi) / 2)
        if c_run(memcmp_f, SIG_PPI, [offset(at, same * 8), offset(crowd_entries, same * 8), (mid - same) * 8]) == 0 then
          same = mid
        else
          hi = mid
        end
      end
    end
  end
  crowd_turn = crowd_turn + 1
  var kept = 0
  for i in range(same, n) then
    var t = things[i]
    t.crowd_turn = crowd_turn
    kept = kept + (t.slot >= 0)
  end
  if same == 0 and kept == 0 then
    crowd_forget()
  end
  for i in range(same, len_of(crowd_things)) then
    var t = crowd_things[i]
    if t.crowd_turn != crowd_turn then
      crowd_part(t)
      crowd_unplace(t)
    end
  end
  while len_of(crowd_things) > same then
    pop_list(crowd_things)
  end
  var fresh = []
  for i in range(same, n) then
    var t = things[i]
    append_list(crowd_things, t)
    if t.slot < 0 then
      append_list(fresh, t)
    end
  end
  if n > crowd_entries_room then
    crowd_entries_room = n * 2
    crowd_entries = call(libc, "realloc", [P, P, I], [crowd_entries, crowd_entries_room * 8])
  end
  c_run(memcpy_f, SIG_PPPI, [offset(crowd_entries, same * 8), offset(peek_entries(things), same * 8), (n - same) * 8])
  if len_of(fresh) > 0 then
    crowd_add(fresh)
  end
end
# Collects everyone's variables and sees to what has changed: other looks, other company, no longer standing still.
var crowd_asked = 0
var crowd_loose = -1
fn crowd_look() then
  var many = len_of(crowd_things)
  var ask = 64
  if crowd_watch.lost then
    crowd_watch.lost = false
    ask = many
  end
  for i in range(0, clamp(ask, 0, many)) then
    crowd_asked = crowd_asked + 1
    if crowd_asked >= many then
      crowd_asked = 0
    end
    crowd_point(crowd_things[crowd_asked])
  end
  watch_look(crowd_watch)
  var again = false
  for row in crowd_who.news then
    for i in watch_who(crowd_who, row, 0, crowd_who.bytes) then
      var t = crowd_places[i]
      if t != null then
        if crowd_told != null then
          append_list(crowd_told, t)
        end
        crowd_point(t)
        if t.shape != t.shape_was or t.look != t.look_was then
          dress(t)
          again = true           # that may have changed its size or look_n
        elif t.crowd_kind != null then
          if t.crowd_kind.casts != (t.casts != 0) then
            append_list(crowd_redo, t)
          end
        end
      end
    end
    watch_keep(crowd_who, row)
  end
  var from = (PEEK_PLACE[0] - PEEK_HOW[0]) * FIELD
  for row in crowd_how.news then
    if crowd_rows[row] == 0 then
      for i in watch_who(crowd_how, row, from, PEEK_PLACE[1] * FIELD) then
        var t = crowd_places[i]
        if t != null then
          if t.crowd_cell != null and not t.crowd_fresh then
            crowd_roam(t)
            again = true
          end
        end
      end
    end
    watch_keep(crowd_how, row)
    crowd_dirty[row] = 1
  end
  if crowd_loose != loose_turn and still_test != null and len_of(decal_things) + len_of(stamps) > 0 then
    crowd_loose = loose_turn     # in the editor somebody may have got a component that moves it
    for t in things then
      if len_of(t.parts) > 0 or t.parent != 0 then
        append_list(crowd_redo, t)
      end
    end
  end
  if len_of(crowd_redo) > 0 then
    var list = crowd_redo
    crowd_redo = []
    for t in list then
      crowd_again(t)
    end
  end
  for t in crowd_fresh then
    t.crowd_fresh = false
  end
  if again then
    watch_look(crowd_watch)
    for row in crowd_how.news then
      watch_keep(crowd_how, row)
      crowd_dirty[row] = 1
    end
  end
  crowd_fresh = []
end
fn crowd_ready() then
  if crowd_watch == null then
    crowd_watch = new_watch([PEEK_WHO, PEEK_HOW])
    crowd_who = crowd_watch.parts[0]
    crowd_how = crowd_watch.parts[1]
    crowd_forget()
  end
end
# Everything up to date, and on the card. Gives false when this scene is drawn as always.
fn crowd_update(cam, open) then
  crowd_now = false
  if len_of(things) < CROWD_FROM * 2 and not many_on then     # a game decides when a scene starts (many.arc): to change while one plays makes it stand still for a moment
    return false
  end
  if not peek_ready() then
    return false
  end
  crowd_ready()
  crowd_list()
  if crowd_stale then
    crowd_stale = false
    for t in things then
      if t.shape != t.shape_was or t.look != t.look_was then
        dress(t)
      end
    end
  end
  crowd_look()
  crowd_send()
  crowd_fars(cam, open)
  if crowd_left then
    crowd_left = false
    crowd_rest = crowd_of(crowd_rest, 1)
    crowd_lamps = crowd_of(crowd_lamps, 2)
  end
  crowd_now = true
  return true
end
fn crowd_of(list, role) then
  var out = []
  for t in list then
    if t.crowd_role == role and t.slot >= 0 then
      append_list(out, t)
    end
  end
  return out
end

# ---- drawing ----
var crowd_pass = 0
fn crowd_run(k, start, many, todo) then
  if k.run_pass != crowd_pass then
    k.run_pass = crowd_pass
    k.runs = [start, many]
    append_list(todo, k)
    return 0
  end
  var n = len_of(k.runs)
  if k.runs[n - 2] + k.runs[n - 1] == start then
    k.runs[n - 1] = k.runs[n - 1] + many
  else
    append_list(k.runs, start)
    append_list(k.runs, many)
  end
end
fn crowd_region_runs(r, loose, todo) then
  for c in r.cells then
    var k = c.kind
    if (loose == 2 or k.loose == loose) and (k.casts or prog_now == scene_prog) then
      if r.far and k.low != null then
        k = k.low
      end
      crowd_run(k, c.start, len_of(c.list), todo)
    end
  end
end
# Draws all that the camera or light of land_see can see. loose: those that move about, or the others (2: both).
# glow: only what glows less. least: only what is larger than this part of its distance.
# cam: when hidden things are to be skipped, see occlusion.arc. Whole regions are asked for here, not single things.
# The picture itself. The modern graphics want everything twice, like hdr_solid(): first how far away it is, then its colours.
fn crowd_solid(loose, least, cam) then
  if hdr_now == null then
    return crowd_draw(loose, 1000000000.0, least, cam)
  end
  var was = [drawn, drawn_tris]
  gl_i("glEnable", 32926)
  call(gl, "glColorMask", [V, I, I, I, I], [0, 0, 0, 0])
  set1(at_u("uPass"), 4)
  crowd_first = cam != null
  crowd_draw(loose, 1000000000.0, least, null)
  crowd_first = false
  use_program(scene_prog)
  set1(at_u("uPass"), 0)
  call(gl, "glColorMask", [V, I, I, I, I], [1, 1, 1, 1])
  gl_i("glDepthFunc", 515)
  drawn = was[0]
  drawn_tris = was[1]
  crowd_draw(loose, 1000000000.0, least, cam)
  gl_i("glDepthFunc", 513)
  gl_i("glDisable", 32926)
end
var crowd_first = false          # regions that were hidden in the last picture are left out for now
fn crowd_draw(loose, glow, least, cam) then
  crowd_pass = crowd_pass + 1
  var todo = []
  var hidden = []
  crowd_region_runs(crowd_wide, loose, todo)
  for b in crowd_blocks then
    if crowd_sees(b) then
      for r in b.inner then
        if len_of(r.cells) > 0 then
          if crowd_sees(r) then
            if cam != null then
              if crowd_hides(r, cam) then
                append_list(hidden, r)
                continue
              end
            elif crowd_first and r.box != null then
              if r.box.hid then
                continue
              end
            end
            crowd_region_runs(r, loose, todo)
          end
        end
      end
    end
  end
  for k in crowd_kinds then
    if len_of(k.list) > 0 and (loose == 2 or k.loose == loose) and (k.casts or prog_now == scene_prog) then
      crowd_run(k, k.start, len_of(k.list), todo)
    end
  end
  crowd_show(todo, glow, least)
  crowd_not = 0
  if len_of(hidden) + len_of(crowd_seen) > 0 then
    var asked = occ_boxes(hidden)
    var tris = drawn_tris
    var many = drawn
    for i in range(0, len_of(hidden)) then
      crowd_pass = crowd_pass + 1
      todo = []
      crowd_region_runs(hidden[i], loose, todo)
      c_run(occ_if_f, SIG_II, [asked[i], 36371])
      crowd_show(todo, glow, least)
      c_run(occ_fi_f, SIG_V, NONE)
    end
    crowd_not = drawn - many
    drawn_tris = tris
    drawn = many
  end
end
var crowd_not = 0                # so many were in hidden regions
fn crowd_hides(r, cam) then
  var t = r.box
  if t == null then
    t = Thing()
    r.box = t
  end
  t.x = (r.x0 + r.x1) / 2
  t.y = (r.y0 + r.y1) / 2
  t.z = (r.z0 + r.z1) / 2
  t.sx = r.x1 - r.x0
  t.sy = r.y1 - r.y0
  t.sz = r.z1 - r.z0
  if occ_near(t, cam) then
    t.hid = false
  elif not t.hid then
    append_list(crowd_seen, t)   # asked later whether it still is
  end
  return t.hid
end
var crowd_seen = []
# Asks for the boxes of hidden regions, and for some of those that were seen.
fn occ_boxes(hidden) then
  use_program(0)
  call(gl, "glColorMask", [V, I, I, I, I], [0, 0, 0, 0])
  gl_i("glDepthMask", 0)
  var asked = []
  var box = mesh_for("box")
  for r in hidden then
    append_list(asked, occ_ask(r.box, box))
  end
  var i = draw_turn - to_int(draw_turn / 8) * 8
  while i < len_of(crowd_seen) then
    occ_ask(crowd_seen[i], box)
    i = i + 8
  end
  crowd_seen = []
  gl_i("glDepthMask", 1)
  call(gl, "glColorMask", [V, I, I, I, I], [1, 1, 1, 1])
  use_program(scene_prog)
  return asked
end
fn crowd_show(todo, glow, least) then
  if len_of(todo) == 0 then
    return 0
  end
  var u = crowd_u()
  set1(u[0], 1)
  set1(u[2], glow)
  if least > 0 then
    var m = land_see[1]
    set3(u[3], land_see[2], land_see[3], land_see[4])
    set3(u[4], m[2][0] * least, m[2][1] * least, m[2][2] * least)
  else
    set3(u[4], 0, 0, 0)
  end
  var picture = prog_now == scene_prog
  for k in todo then
    if picture then
      use_pictures(k.mode, k.model, k.pic)
    end
    if k.mat != null then
      use_graph(crowd_places[int_at(offset(crowd_order, k.runs[0] * 4))])
    end
    var shape = k.model.buffered
    c_run(bind_array_f, SIG_I, [shape[0]])
    var all = 0
    var i = 0
    while i < len_of(k.runs) then
      c_run(uniform1i_f, SIG_II, [u[1], k.runs[i]])
      c_run(instanced_f, SIG_IIII, [4, 0, shape[1], k.runs[i + 1]])
      all = all + k.runs[i + 1]
      i = i + 2
    end
    drawn = drawn + all
    if picture then
      drawn_tris = drawn_tris + shape[1] / 3 * all
    end
  end
  gl_i("glBindVertexArray", 0)
  set1(u[0], 0)
end
fn crowd_sees(r) then
  var x = r.x1 - r.x0
  var y = r.y1 - r.y0
  var z = r.z1 - r.z0
  return land_visible((r.x0 + r.x1) / 2, (r.y0 + r.y1) / 2, (r.z0 + r.z1) / 2, (x * x + y * y + z * z) ^ 0.5 / 2)
end
