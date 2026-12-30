# Decals: pictures and patterns laid over whatever is inside a box. After the solid things are drawn, every box is drawn
# once more with the scene's own shader, which reads the depth, finds the surface in the box and lights the decal like it.
# Nothing here costs time while a scene has no decal.
import "./post.arc"
import "./components/decal.arc"

var DECAL_PATTERNS = ["crack", "blood", "bullet", "dirt", "scorch", "arrow", "stripes", "ring", "puddle"]
var DECAL_MOST = 200             # how many stamps stay, from the project settings
class Decal
  var x = 0.0
  var y = 0.0
  var z = 0.0
  var rx = 0.0
  var ry = 0.0
  var rz = 0.0
  var wide = 1.0
  var high = 1.0
  var deep = 0.4
  var before = 0.0               # moves the box forward, out of the object it belongs to
  var down = false
  var what = "crack"             # a pattern, or the file of a picture
  var color = [1.0, 1.0, 1.0]
  var strength = 1.0
  var glow = 0.0
  var shine = 0.1
  var steepest = 75.0
  var variant = 0.0
  var moving = false
  var secs = 0.0                 # only for stamps: when it disappears, 0 = never
  var born = 0.0
  # remembered by the drawing
  var key = null
  var list = 0
  var pic = 0
end
var decal_things = []            # [thing, component, Decal]
var stamps = []                  # set by scripts, the oldest first

# ---- which things have a component of these two kinds ----
# Looked up again when something was added or removed, else only every tenth picture: the loop is all that a scene without them pays.
var marks_of = -1
var marks_age = 0
# Things with one of these move about, and decals on the scenery must not run over them.
var LOOSE_KINDS = ["physics_body", "first_person", "third_person", "top_down", "side_scroller", "nav_agent", "click_to_move", "car", "space_ship", "patrol", "path_walker", "wanderer", "hunter", "stalker", "mover", "follow_object", "projectile", "collectible", "spinner", "door", "mouse_drag"]
fn look_for_marks() then
  marks_age = marks_age + 1
  if marks_of == len_of(things) and marks_age < 10 and still_test == null then
    return 0
  end
  if marks_of != len_of(things) or marks_age > 9 and still_test != null then
    loose_turn = loose_turn + 1
  end
  if marks_age > 9 then
    marks_age = 0
  end
  marks_of = len_of(things)
  post_things = []
  var old = decal_things
  decal_things = []
  var list = things
  if many_on then
    list = with_all([], with_part("decal"))
    for t in with_part("post_volume") then
      many_into(list, t)
    end
  end
  for t in list then
    for p in t.parts then
      if p.kind == "post_volume" then
        append_list(post_things, [t, p])
      elif p.kind == "decal" then
        var d = null
        for o in old then
          if o[2].born == t.id then
            d = o[2]
          end
        end
        if d == null then
          d = Decal()
          d.born = t.id
        end
        append_list(decal_things, [t, p, d])
      end
    end
  end
  for o in old then                # the ready commands of those that are gone
    var kept = false
    for n in decal_things then
      if n[2].born == o[2].born then
        kept = true
      end
    end
    if not kept then
      drop_decal(o[2])
    end
  end
end
fn drop_decal(d) then
  if d.list > 0 then
    append_list(spare_lists, d.list)
    d.list = 0
  end
  d.key = null
end
fn clear_decals() then
  for d in stamps then
    drop_decal(d)
  end
  stamps = []
  marks_of = -1
  if decals_early then
    ready_decals()
  end
end
# Making the program can take a second or two the very first time on a computer, so games that stamp decals do it while a scene loads.
var decals_early = false         # .run.arc switches it on when a script of the project says stamp_decal
fn ready_decals() then
  if decal_prog == 0 then
    make_decal_program()
  end
end
var loose_turn = 0
fn is_loose(t) then                # it or what it hangs on. shortcut: things that only a script of the project moves count as scenery
  if t.pose != null then
    return true
  end
  if t.loose_turn == loose_turn then
    return t.loose
  end
  t.loose_turn = loose_turn
  t.loose = false
  for p in t.parts then
    if contains(LOOSE_KINDS, p.kind) then
      t.loose = true
    end
  end
  if t.parent != 0 and not t.loose then
    var o = thing_by_id(t.parent)
    if o != null then
      t.loose = is_loose(o)
    end
  end
  return t.loose
end

# ---- for scripts ----
# Lays a decal on a surface: a pattern or a picture, the place, the direction the surface faces, metres, seconds (0 = stays).
# The oldest disappear when there are more than the project settings allow. Gives back the decal: color, strength, glow, shine.
fn stamp_decal(what, x, y, z, nx, ny, nz, size, secs) then
  var d = Decal()
  var long = (nx * nx + ny * ny + nz * nz) ^ 0.5
  if long == 0 then
    ny = 1.0
    long = 1.0
  end
  var n = [nx / long, ny / long, nz / long]
  var side = [0.0, 1.0, 0.0]
  if abs(n[1]) > 0.9 then
    side = [0.0, 0.0, 0 - 1.0]
  end
  var right = [side[1] * n[2] - side[2] * n[1], side[2] * n[0] - side[0] * n[2], side[0] * n[1] - side[1] * n[0]]
  long = dot(right, right) ^ 0.5
  right = [right[0] / long, right[1] / long, right[2] / long]
  set_axes(d, [right, [n[1] * right[2] - n[2] * right[1], n[2] * right[0] - n[0] * right[2], n[0] * right[1] - n[1] * right[0]], n])
  d.x = x
  d.y = y
  d.z = z
  d.what = what
  d.wide = size + 0.0
  d.high = size + 0.0
  d.deep = clamp(size, 0.1, 1.0)
  d.secs = secs
  d.born = scene_time
  d.variant = random(0, 100)
  if contains(["crack", "blood", "bullet", "dirt", "scorch"], what) then     # these look better when no two lie the same way
    d.rz = d.rz + random(0, 360)
  end
  append_list(stamps, d)
  while len_of(stamps) > DECAL_MOST then
    drop_decal(stamps[0])
    stamps = tail_of(stamps)
  end
  return d
end
fn tail_of(list) then
  var out = []
  for i in range(1, len_of(list)) then
    append_list(out, list[i])
  end
  return out
end

# ---- the program ----
# scene.frag once more, with the part for decals. It takes every value over from the program of the scene, so whatever light a
# picture has, its decals have it too, and a scene without decals does not pay for them.
var decal_prog = 0
var decal_values = []            # [place in the scene's program, place here, how many numbers, number of the lamp or -1], sent for every picture
var decal_settings = []          # the same for project settings, sent when light_sent was renewed
var get_value_f = glf("glGetUniformfv")
var set_value_f = [null, glf("glUniform1fv"), glf("glUniform2fv"), glf("glUniform3fv"), glf("glUniform4fv")]
var SIG_GET = [V, I, I, P]
var SIG_SET = [V, I, I, P]
var value_buf = alloc(64)
fn make_decal_program() then
  SHADER_EXTRA = "#define DECAL"
  decal_prog = make_program(ROOT + "/shaders/scene.vert", ROOT + "/shaders/scene.frag")
  SHADER_EXTRA = ""
  match_decal_program()
end
var decal_like = 0               # the program of the scene it was matched to: the Shader Graph makes new ones
fn match_decal_program() then
  decal_like = scene_prog
  decal_values = []
  decal_settings = []
  use_program(decal_prog)
  var count = alloc(4)
  var kind = alloc(4)
  var name = alloc(256)
  call(gl, "glGetProgramiv", [V, I, I, P], [decal_prog, 35718, count])
  for i in range(0, int_at(count)) then
    call(gl, "glGetActiveUniform", [V, I, I, I, P, P, P, P], [decal_prog, i, 255, null, size_buf, kind, name])
    var word = string_at(call(libc, "strdup", [P, P], [name]))
    var many = int_at(size_buf)
    var numbers = index_in([5126, 35664, 35665, 35666], int_at(kind)) + 1
    var stem = split_string(word, "[")[0]
    for k in range(0, many) then
      if many > 1 then
        word = stem + "[" + to_string(k) + "]"
      end
      var from = uniform(scene_prog, word)
      var to = uniform(decal_prog, word)
      if from >= 0 and to >= 0 then
        if numbers < 1 then      # a texture: which unit it is on never changes
          call(gl, "glGetUniformiv", [V, I, I, P], [scene_prog, from, value_buf])
          gl_ii("glUniform1i", to, int_at(value_buf))
        elif contains(LIGHT_NAMES, word) then
          append_list(decal_settings, [from, to, numbers, -1])
        else
          append_list(decal_values, [from, to, numbers, [-1, k][many > 1 and cut(word, 0, 6) == "uLight"]])
        end
      end
    end
  end
  for b in [count, kind, name] then
    call(libc, "free", [V, P], [b])
  end
  if light_sent == 2 then          # 0 has to stay: then the scene itself did not get its light yet, and would remain black
    light_sent = 1
  end
end
fn take_values(list, lamps) then
  for v in list then
    if v[3] < lamps then
      c_run(get_value_f, SIG_GET, [scene_prog, v[0], value_buf])
      c_run(set_value_f[v[2]], SIG_SET, [v[1], 1, value_buf])
    end
  end
end

# ---- drawing ----
var decal_box = 0
var decal_pics = []              # [name, texture]: read with their see-through parts, so not the same as picture_named()
var coords_fn = glf("glMultiTexCoord2f")
fn decal_picture(name) then
  for p in decal_pics then
    if p[0] == name then
      return p[1]
    end
  end
  var path = asset_file("textures", name)
  var tex = 0
  if exists(path) then
    PIC_LAYERS = 4
    tex = load_texture(path)
    PIC_LAYERS = 3
  end
  append_list(decal_pics, [name, tex])
  return tex
end
fn decal_from(t, p, d) then
  var b = p.brain
  if b == null then
    b = PartDecal()
    b.pattern = val_of(p, "pattern", b.pattern)
    b.picture = val_of(p, "picture", b.picture)
    b.points = val_of(p, "points", b.points)
    b.width = text_number(p, "width", b.width)
    b.height = text_number(p, "height", b.height)
    b.depth = text_number(p, "depth", b.depth)
    b.paint_color = text_color(p, "paint_color")
    b.strength = text_number(p, "strength", b.strength)
    b.glow = text_number(p, "glow", b.glow)
    b.shine = text_number(p, "shine", b.shine)
    b.steepest = text_number(p, "steepest", b.steepest)
    b.variant = text_number(p, "variant", b.variant)
    b.on_moving = text_switch(p, "on_moving", b.on_moving)
  end
  d.x = t.x
  d.y = t.y
  d.z = t.z
  d.rx = t.rx
  d.ry = t.ry
  d.rz = t.rz
  d.wide = b.width
  d.high = b.height
  d.deep = b.depth
  d.down = b.points == "down"
  d.what = b.pattern
  if b.picture != "" then
    d.what = b.picture
  end
  d.color = b.paint_color
  d.strength = b.strength
  d.glow = b.glow
  d.shine = b.shine
  d.steepest = b.steepest
  d.variant = b.variant
  d.moving = b.on_moving
  d.before = 0.0
  if has_mesh(t) then              # on a visible object the box begins at its surface, so it never lies on the object itself
    d.before = b.depth / 2.0 + [t.sz, t.sy][d.down] / 2.0 + 0.002
  end
end
fn fresh_decal(d, k) then          # k: what is left of a stamp that is about to disappear
  var n = index_in(DECAL_PATTERNS, d.what) + 1
  d.pic = 0
  if n < 1 then
    d.pic = decal_picture(d.what)
    n = 50
  end
  if d.list == 0 then
    if len_of(spare_lists) > 0 then
      d.list = spare_lists[len_of(spare_lists) - 1]
      pop_list(spare_lists)
    else
      d.list = next_list
      next_list = next_list + 1
    end
  end
  gl_ii("glNewList", d.list, 4864)
  if n < 50 or d.pic != 0 then
    push()
    place_thing(d)
    if d.down then
      rotate(-90, 1, 0, 0)
    end
    if d.before != 0 then
      translate(0, 0, 0 - d.before)
    end
    scale(clamp(d.wide, 0.001, 1000), clamp(d.high, 0.001, 1000), clamp(d.deep, 0.001, 1000))
    color(d.color[0], d.color[1], d.color[2])
    material(d.glow, 95)
    c_run(coords_fn, [V, I, F, F], [33985, d.variant, d.shine])
    normal(n, d.strength * k, cos(clamp(d.steepest, 1, 90) * PI / 180))
    draw_list(decal_box)
    pop()
  end
  end_list()
end
# loose: those that also lie on things that move, drawn after these. lamps: how many shine in this picture.
fn draw_decals(m, wide, high, vx, vy, vw, vh, lamps, loose) then
  if decal_box == 0 then
    make_decal_box()
  end
  var now = []
  for q in decal_things then
    if q[0].on and q[1].on and not q[0].gone and q[0].visible then
      var d = q[2]
      decal_from(q[0], q[1], d)
      if d.moving == loose then
        var key = [d.x, d.y, d.z, d.rx, d.ry, d.rz, d.wide, d.high, d.deep, d.before, d.down, d.what, d.color[0], d.color[1], d.color[2], d.strength, d.glow, d.shine, d.steepest, d.variant]
        if same_key(key, d.key) == false then
          d.key = key
          fresh_decal(d, 1.0)
        end
        append_list(now, d)
      end
    end
  end
  if not loose then
    var over = false
    for d in stamps then
      if d.secs > 0 and scene_time - d.born > d.secs then
        over = true
      else
        var k = 1.0
        if d.secs > 0 then
          k = clamp((d.secs - (scene_time - d.born)) / clamp(d.secs * 0.3, 0.05, 2), 0, 1)
        end
        if d.key != k then
          fresh_decal(d, k)
          d.key = k
        end
        append_list(now, d)
      end
    end
    if over then
      var left = []
      for d in stamps then
        if d.secs > 0 and scene_time - d.born > d.secs then
          drop_decal(d)
        else
          append_list(left, d)
        end
      end
      stamps = left
    end
  end
  if len_of(now) == 0 then
    return 0
  end
  copy_depth(vx, vy, vw, vh)
  ready_decals()
  if decal_like != scene_prog then
    match_decal_program()
  end
  use_program(decal_prog)
  if light_sent == 1 then
    take_values(decal_settings, 1)
    light_sent = 2
  end
  take_values(decal_values, lamps)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDepthMask", 0)
  gl_i("glDepthFunc", 518)         # the back of a box behind the surface: also right with the camera inside the box
  gl_i("glEnable", 2884)
  gl_i("glCullFace", 1028)
  gl_ii("glPolygonMode", 1032, 6914)
  set_v(uniform(decal_prog, "uViewRight"), m[0])
  set_v(uniform(decal_prog, "uViewUp"), m[1])
  set_v(uniform(decal_prog, "uViewBack"), m[2])
  set3(uniform(decal_prog, "uOpen"), wide, high, 1)
  set1(uniform(decal_prog, "uPics"), 0)
  for d in now then
    if d.pic != 0 and d.pic != pic_now then
      pic_now = d.pic
      bind_texture(3, d.pic)
    end
    draw_list(d.list)
  end
  gl_i("glActiveTexture", 33984)
  use_program(scene_prog)
  gl_i("glCullFace", 1029)
  gl_i("glDisable", 2884)
  gl_i("glDepthFunc", 513)
  gl_i("glDepthMask", 1)
  gl_i("glDisable", 3042)
  drawn = drawn + len_of(now)
end
fn same_key(a, b) then
  if b == null then
    return false
  end
  for i in range(0, len_of(a)) then
    if a[i] != b[i] then
      return false
    end
  end
  return true
end
fn make_decal_box() then
  decal_box = new_list()
  begin_shape(QUADS)
  for s in [[0, 1, 2], [1, 2, 0], [2, 0, 1]] then
    for side in [-0.5, 0.5] then
      for c in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]] then
        var v = [0, 0, 0]
        v[s[0]] = side
        v[s[1]] = c[0] * side * 2
        v[s[2]] = c[1]
        vertex(v[0], v[1], v[2])
      end
    end
  end
  end_shape()
  end_list()
end
