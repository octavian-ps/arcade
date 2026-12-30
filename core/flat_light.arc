# Lamps, shadows, mood and dark areas for 2D. Before the sprites are drawn, all lamps are painted into small pictures as
# large as half the view: how much light, and from which side it comes. The sprites only have to look there.
# Shadows: for every lamp one row of a picture says how far the light gets in each of 1024 directions.

var FLAT_LAMPS_MOST = 64
var FLAT_LIT = true              # the work light of the editor shows everything as it was painted
var lamp_u = []
var lamp_prog2 = 0
var LAMP2_NAMES = ["uKind", "uPos", "uInk", "uShape", "uCone", "uSide", "uRow", "uAreaSize"]
var shade_prog2 = 0
var shade2_u = []
var flat_sheets = []             # [w, h, framebuffer, lamps, ways, framebuffer, mood, turn]
var flat_polar = [0, 0]          # framebuffer and picture of the shadows
var wall_table = 0
var wall_mem = null
var wall_rows = 0
var wall_many = 0                # edges in the table
var wall_stamp = ""
fn flat_light_setup() then
  lamp_prog2 = make_program(ROOT + "/shaders/flat_lamp.vert", ROOT + "/shaders/flat_lamp.frag")
  for n in LAMP2_NAMES then
    append_list(lamp_u, uniform(lamp_prog2, n))
  end
  use_program(lamp_prog2)
  gl_ii("glUniform1i", uniform(lamp_prog2, "uPolar"), 27)
  shade_prog2 = make_program(ROOT + "/shaders/flat_shade.vert", ROOT + "/shaders/flat_shade.frag")
  use_program(shade_prog2)
  gl_ii("glUniform1i", uniform(shade_prog2, "uWalls"), 28)
  shade2_u = [uniform(shade_prog2, "uFrom")]
  flat_polar = [gen("glGenFramebuffers"), gen("glGenTextures")]
  gl_i("glActiveTexture", 33984 + 27)
  tex_image(flat_polar[1], 33326, 1024, FLAT_LAMPS_MOST, 6403, 5126, null)
  tex_filter(9728, 9728)
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10242, 10497])
  gl_ii("glBindFramebuffer", 36160, flat_polar[0])
  attach_texture(36064, flat_polar[1])
  wall_table = gen("glGenTextures")
end
fn lamp_uni(name) then
  return lamp_u[index_in(LAMP2_NAMES, name)]
end
fn flat_sheet_for(w, h) then
  for s in flat_sheets then
    if s[0] == w and s[1] == h then
      s[7] = draw_turn
      return s
    end
  end
  var s = null
  if len_of(flat_sheets) < 4 then
    s = [w, h, gen("glGenFramebuffers"), gen("glGenTextures"), gen("glGenTextures"), gen("glGenFramebuffers"), gen("glGenTextures"), draw_turn]
    append_list(flat_sheets, s)
  else                           # the one not used for longest changes its size
    s = flat_sheets[0]
    for o in flat_sheets then
      if o[7] < s[7] then
        s = o
      end
    end
    s[0] = w
    s[1] = h
    s[7] = draw_turn
  end
  gl_i("glActiveTexture", 33984)
  for i in [3, 4, 6] then
    tex_image(s[i], 34842, w, h, 6408, 5126, null)
    tex_filter(9729, 9729)
  end
  gl_ii("glBindFramebuffer", 36160, s[2])
  attach_texture(36064, s[3])
  attach_texture(36065, s[4])
  put_int(size_buf, 36064)
  put_int(size_buf2, 36065)
  put_int(offset(size_buf, 4), 36065)
  gl_two(2)
  gl_ii("glBindFramebuffer", 36160, s[5])
  attach_texture(36064, s[6])
  return s
end
fn gl_two(n) then                # into so many pictures at once
  call(gl, "glDrawBuffers", [V, I, P], [n, size_buf])
end

# ---- what stands in the light ----
# The edges of a blocker in the world, counterclockwise: [x, y, x, y] in tenths of a millimetre.
fn wall_edges(f) then
  var t = f.t
  var a = t.rz * PI / 180
  var c = cos(a)
  var s = sin(a)
  var out = []
  for shape in wall_shapes(f) then
    var n = len_of(shape)
    var w = []
    for p in shape then
      append_list(w, [(t.x + p[0] * c - p[1] * s) * 10000, (t.y + p[0] * s + p[1] * c) * 10000])
    end
    for i in range(0, n) then
      var q = w[[i + 1, 0][i + 1 == n]]
      append_list(out, [w[i][0], w[i][1], q[0], q[1]])
    end
  end
  return out
end
fn wall_shapes(f) then           # polygons seen from the thing, in metres
  var t = f.t
  var l = tiles_of(t)
  if l != null then
    var out = []
    for i in range(0, len_of(l.chunks)) then
      for b in tile_boxes(l, i, true) then
        var x0 = (b[0] / (l.w + 0.0) - 0.5) * t.sx
        var y0 = (b[1] / (l.h + 0.0) - 0.5) * t.sy
        append_list(out, box_corners(x0, y0, x0 + b[2] / (l.w + 0.0) * t.sx, y0 + b[3] / (l.h + 0.0) * t.sy))
      end
    end
    return out
  end
  var kind = f.s.shape
  var sprite = flat_of(t)
  if sprite != null then
    if sprite.pic == null then
      flat_dress_item(sprite)
    end
  end
  if kind == "auto" then
    var poly = part_of(t, "collider_2d")
    if poly != null then
      return poly_shapes(t, poly)
    end
    kind = "box"
  end
  if kind == "outline" and sprite != null then
    return [sprite_outline(sprite)]
  end
  var x0 = 0 - t.sx / 2
  var y0 = 0 - t.sy / 2
  var x1 = t.sx / 2
  var y1 = t.sy / 2
  if sprite != null then
    var size = sprite_size(sprite)
    var p = pivot_of(sprite)
    x0 = 0 - p[0] * size[0]
    y0 = 0 - p[1] * size[1]
    x1 = x0 + size[0]
    y1 = y0 + size[1]
  end
  if kind == "circle" then
    var ring2 = []
    for i in range(0, 20) then
      append_list(ring2, [(x0 + x1) / 2 + cos(i * PI / 10) * (x1 - x0) / 2, (y0 + y1) / 2 + sin(i * PI / 10) * (y1 - y0) / 2])
    end
    return [ring2]
  end
  return [box_corners(x0, y0, x1, y1)]
end
fn box_corners(x0, y0, x1, y1) then
  return [[x0, y0], [x1, y0], [x1, y1], [x0, y1]]
end
fn walls_refresh() then          # shortcut: when one blocker moves, all edges are written again: about 1 ms for 2000 of them
  var stale = false
  for f in flat_walls then
    var t = f.t
    var l = null
    var v = 0
    if ends_with(t.shape, ".tiles") then
      l = tiles_of(t)
      v = l.version
    end
    var key = t.x * 1.13 + t.y * 2.37 + t.rz * 0.711 + t.sx * 5.19 + t.sy * 6.83 + v * 1023.7 + (t.on and t.visible) * 77.7
    var shape = f.s.shape
    if key != f.key or shape != f.part then
      f.key = key
      f.part = shape
      f.texts2 = []
      if t.on and t.visible then
        f.texts2 = wall_edges(f)
      end
      stale = true
    end
  end
  var stamp = to_string(len_of(flat_walls))
  if not stale and stamp == wall_stamp then
    return 0
  end
  wall_stamp = stamp
  var all = []
  for f in flat_walls then
    for e in f.texts2 then
      append_list(all, e)
    end
  end
  wall_many = len_of(all)
  while len_of(all) == 0 or len_of(all) / 4 != to_int(len_of(all) / 4) * 1.0 then
    append_list(all, [0, 0, 0, 0])
  end
  var rows = to_int((len_of(all) + 1023) / 1024)
  gl_i("glActiveTexture", 33984 + 28)
  if rows > wall_rows then
    wall_rows = rows * 2
    if wall_mem != null then
      call(libc, "free", [V, P], [wall_mem])
    end
    wall_mem = alloc(wall_rows * 1024 * 16 + 128)
  end
  for i in range(0, to_int(len_of(all) / 4)) then
    var a = all[i * 4]
    var b = all[i * 4 + 1]
    var c = all[i * 4 + 2]
    var d = all[i * 4 + 3]
    c_run(swprintf_f, SIG_CELLS, [offset(wall_mem, i * 64), 17, cells_form, a[0], a[1], a[2], a[3], b[0], b[1], b[2], b[3], c[0], c[1], c[2], c[3], d[0], d[1], d[2], d[3]])
  end
  gl_ii("glPixelStorei", 3317, 4)
  tex_image(wall_table, 36226, 1024, wall_rows, 36249, 5124, wall_mem)
  tex_filter(9728, 9728)
end

# ---- painting the light ----
var lamps_now = []               # [item, row of its shadow or -1, strength]
fn lamp_flicker(f) then
  var k = f.s.flicker
  if k <= 0 then
    return 1.0
  end
  var t = scene_time * 9 + f.t.id * 7.7
  return 1 - clamp(k, 0, 1) * (0.5 + 0.22 * sin(t) + 0.17 * sin(t * 2.3 + 1) + 0.11 * sin(t * 5.1 + 2)) * 0.6
end
fn flat_light(cam, half, wide, vx, vy, vw, vh) then        # paints the pictures. 0 = there is no light: everything looks as it was made
  lamps_now = []
  if len_of(flat_lamps) + len_of(flat_moods) + len_of(flat_darks) == 0 or not FLAT_LIT then
    return 0
  end
  if lamp_prog2 == 0 then
    call(gl, "glGetIntegerv", [V, I, P], [36006, size_buf])
    var here = int_at(size_buf)
    flat_light_setup()
    gl_ii("glBindFramebuffer", 36160, here)
  end
  for f in flat_lamps then
    var t = f.t
    var s = f.s
    if t.on and t.visible and s.on and s.strength > 0 and s.reach > 0.01 and len_of(lamps_now) < FLAT_LAMPS_MOST then
      if abs(t.x - cam.x) < wide + s.reach and abs(t.y - cam.y) < half + s.reach or cam.rz != 0 then
        append_list(lamps_now, [f, -1, s.strength * lamp_flicker(f)])
      end
    end
  end
  call(gl, "glGetIntegerv", [V, I, P], [36006, size_buf])
  var back = int_at(size_buf)
  gl_i("glPushAttrib", 1048575)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3089)
  gl_i("glDepthMask", 0)
  gl_i("glEnable", 3042)
  if len_of(flat_walls) > 0 then
    walls_refresh()
    if wall_many > 0 then
      flat_shadows()
    end
  end
  var w = clamp(to_int(vw / 2), 8, 8192)
  var h = clamp(to_int(vh / 2), 8, 8192)
  var sheet = flat_sheet_for(w, h)
  bind_framebuffer(sheet[5], w, h)
  var r = 1.0
  var g = 1.0
  var b = 1.0
  var many = 0
  for f in flat_moods then
    if f.t.on then
      many = many + 1
      if many == 1 then
        r = 0.0
        g = 0.0
        b = 0.0
      end
      r = r + f.s.color[0] * f.s.strength
      g = g + f.s.color[1] * f.s.strength
      b = b + f.s.color[2] * f.s.strength
    end
  end
  call(gl, "glClearColor", [V, F, F, F, F], [r, g, b, 1])
  gl_i("glClear", 16384)
  use_program(lamp_prog2)
  bind_texture(27, flat_polar[1])
  if len_of(flat_darks) > 0 then
    set1(lamp_uni("uKind"), 0)
    gl_ii("glBlendFunc", 0, 768)
    for f in flat_darks then
      var t = f.t
      if t.on and t.visible then
        set3(lamp_uni("uAreaSize"), t.sx / 2, t.sy / 2, clamp(f.s.soft, 0.01, 1000))
        set3(lamp_uni("uInk"), clamp(f.s.darkness, 0, 1), 0, 0)
        push()
        place_thing(t)
        lamp_square(t.sx / 2, t.sy / 2)
        pop()
      end
    end
  end
  bind_framebuffer(sheet[2], w, h)
  call(gl, "glClearColor", [V, F, F, F, F], [0, 0, 0, 0])
  gl_i("glClear", 16384)
  gl_ii("glBlendFunc", 1, 1)
  for l in lamps_now then
    lamp_paint(l, 1)
  end
  gl_ii("glBindFramebuffer", 36160, back)
  call(gl, "glPopAttrib", SIG_V, NONE)
  bind_texture(21, sheet[3])
  bind_texture(22, sheet[6])
  bind_texture(23, sheet[4])
  return 1
end
fn lamp_square(a, b) then
  begin_shape(QUADS)
  vertex(0 - a, 0 - b, 0)
  vertex(a, 0 - b, 0)
  vertex(a, b, 0)
  vertex(0 - a, b, 0)
  end_shape()
end
fn lamp_paint(l, kind) then      # kind 1: into the pictures of light, 2: its haze over the finished picture
  var t = l[0].t
  var s = l[0].s
  var k = l[2]
  if kind == 2 then
    k = k * s.haze
  end
  set1(lamp_uni("uKind"), kind)
  set3(lamp_uni("uPos"), t.x, t.y, t.z)
  set3(lamp_uni("uInk"), s.color[0] * k, s.color[1] * k, s.color[2] * k)
  set3(lamp_uni("uShape"), s.reach, clamp(s.soft, 0, 1), clamp(s.front, 0.05, 1000))
  set3(lamp_uni("uCone"), clamp(s.angle, 1, 360) / 2, clamp(s.edge, 0.1, 180), 0)
  var a = t.rz * PI / 180
  set3(lamp_uni("uSide"), sin(a), 0 - cos(a), 0)
  set3(lamp_uni("uRow"), [-1, (l[1] + 0.5) / FLAT_LAMPS_MOST][l[1] >= 0], clamp(s.shadow_soft, 0, 1), clamp(s.soak, 0.01, 100))
  push()
  translate(t.x, t.y, t.z)
  lamp_square(s.reach, s.reach)
  pop()
end
fn flat_shadows() then           # one row for every lamp: how far its light gets in each direction
  use_program(shade_prog2)
  bind_texture(28, wall_table)
  gl_ii("glBindFramebuffer", 36160, flat_polar[0])
  call(gl, "glViewport", [V, I, I, I, I], [0, 0, 1024, FLAT_LAMPS_MOST])
  call(gl, "glClearColor", [V, F, F, F, F], [100000, 0, 0, 0])
  gl_i("glClear", 16384)
  gl_ii("glBlendFunc", 1, 1)
  gl_i("glBlendEquation", 32775)           # the nearest one counts
  gl_i("glBindVertexArray", fx_square[0])
  var row = 0
  for l in lamps_now then
    if l[0].s.shadows then
      l[1] = row
      call(gl, "glViewport", [V, I, I, I, I], [0, row, 1024, 1])
      set3(shade2_u[0], l[0].t.x, l[0].t.y, l[0].s.reach)
      c_run(instanced_f, SIG_IIII, [QUADS, 0, 4, wall_many * 2])
      row = row + 1
    end
  end
  gl_i("glBindVertexArray", 0)
  gl_i("glBlendEquation", 32774)
end
fn flat_haze(cam, half, wide) then
  var any = false
  for l in lamps_now then
    if l[0].s.haze > 0 then
      if not any then
        any = true
        use_program(lamp_prog2)
        bind_texture(27, flat_polar[1])
        gl_i("glDisable", 2929)
        gl_ii("glBlendFunc", 1, 769)       # brightens, but white stays white
      end
      lamp_paint(l, 2)
    end
  end
  if any then
    gl_i("glEnable", 2929)
  end
end
