# Light: the shadows of lamps, light in the air, dark corners, and light that bounces (probes and mirrors).
# Only used through render.arc, which imports this file. Shaders: scene.frag and light.frag.

# ---- lamps ----
class LitLamp
  var t = null
  var near = 0.0                 # how close to what is looked at, squared
  var far = 0.0                  # how far its light goes
  var mode = "mixed"             # these come from its component Light Settings
  var shadows = true
  var size = 0.08
  var air = 1.0
  var bounce = 1.0
  var heat = 0.0
  var pattern = "none"
  var wide = 0.0
  var high = 0.0
  var way = null                 # its directions, only for spot lights
  var open = 1.03                # how wide its shadow pictures see
  var tile = -1                  # its first shadow picture
end
var PATTERNS = ["none", "blinds", "window", "leaves", "water", "fan"]
fn lamp_of(t) then
  var l = LitLamp()
  l.t = t
  var p = part_of(t, "light_settings")
  if p != null then
    if p.on then
      if p.brain != null then
        var b = p.brain
        l.mode = b.mode
        l.shadows = b.shadows
        l.size = b.size
        l.air = b.air
        l.bounce = b.bounce
        l.heat = b.temperature
        l.pattern = b.pattern
        l.wide = b.panel_width
        l.high = b.panel_height
      else
        l.mode = val_of(p, "mode", "mixed")
        l.shadows = val_of(p, "shadows", "true") == "true"
        l.size = to_float(val_of(p, "size", "0.08"))
        l.air = to_float(val_of(p, "air", "1"))
        l.bounce = to_float(val_of(p, "bounce", "1"))
        l.heat = to_float(val_of(p, "temperature", "0"))
        l.pattern = val_of(p, "pattern", "none")
        l.wide = to_float(val_of(p, "panel_width", "0"))
        l.high = to_float(val_of(p, "panel_height", "0"))
      end
    end
  end
  if t.shape == "spot" then
    l.way = axes(t.rx, t.ry, t.rz)
    var half = clamp(cone_of(t), 1, 78)
    if l.wide > 0 and l.high > 0 then
      half = 66
    end
    l.open = sin(half * PI / 180) / cos(half * PI / 180) * 1.03
  else
    l.wide = 0.0
  end
  return l
end
fn val_of(p, name, usual) then
  for v in p.vals then
    if v != null then
      if v[0] == name then
        return v[1]
      end
    end
  end
  return usual
end
# The colour of something that glows at so many Kelvin: 1900 a candle, 2700 a bulb, 6500 daylight, 12000 a blue sky.
fn heat_color(k) then
  k = clamp(k, 1000, 20000) / 100.0
  if k <= 66 then
    var b = 0.0
    if k > 19 then
      b = 0.5432 * natural_log(k - 10) - 1.1962
    end
    return [1.0, clamp(0.39008 * natural_log(k) - 0.63184, 0, 1), clamp(b, 0, 1)]
  end
  return [clamp(1.2929 * (k - 60) ^ -0.1332, 0, 1), clamp(1.1299 * (k - 60) ^ -0.0755, 0, 1), 1.0]
end
fn natural_log(x) then
  return call(libm, "log", SIG_D, [x])
end

# ---- shadow pictures of lamps: one big picture, cut into squares. A spot light needs one, a point light six ----
var LAMP_GRID = 1                # squares per row
var LAMP_RENEW = 8               # that many squares are drawn again per picture; lamps that move come first
var lamp_size = 2048             # pixels of the whole picture
var lamp_homes = []                   # [id of the lamp, its first square, how many, where the lamp was]
var lamp_home_turn = 0
var POINT_WAYS = [               # the same as lampPlace() in scene.frag
  [[0, 0, 1], [0, 1, 0], [-1, 0, 0]], [[0, 0, -1], [0, 1, 0], [1, 0, 0]],
  [[1, 0, 0], [0, 0, 1], [0, -1, 0]], [[1, 0, 0], [0, 0, -1], [0, 1, 0]],
  [[-1, 0, 0], [0, 1, 0], [0, 0, -1]], [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
]
fn lamp_home_of(id) then
  for h in lamp_homes then
    if h[0] == id then
      return h
    end
  end
  return null
end
fn free_squares(need) then
  var used = []
  for i in range(0, LAMP_GRID * LAMP_GRID) then
    append_list(used, 0)
  end
  for h in lamp_homes then
    for i in range(h[1], h[1] + h[2]) then
      used[i] = 1
    end
  end
  var row = 0
  for i in range(0, len_of(used)) then
    row = (row + 1) * (used[i] == 0)
    if row == need then
      return i - need + 1
    end
  end
  return -1
end
# The nearest lamps get squares first. One that already has some keeps them.
fn give_squares(lamps) then
  var safe = []
  for l in lamps then
    var need = 1 + 5 * (l.t.shape == "light")
    if l.shadows and need <= LAMP_GRID * LAMP_GRID then
      var h = lamp_home_of(l.t.id)
      if h == null then
        var at = free_squares(need)
        if at < 0 then
          lamp_homes = copy_list(safe)
          at = free_squares(need)
        end
        if at >= 0 then
          h = [l.t.id, at, need, null]
          append_list(lamp_homes, h)
        end
      end
      if h != null then
        l.tile = h[1]
        append_list(safe, h)
      end
    end
  end
end
fn draw_square(l, side) then
  var m = l.way
  if l.t.shape == "light" then
    m = POINT_WAYS[side]
  end
  var n = l.tile + side
  var px = to_int(lamp_size / LAMP_GRID)
  var row = to_int(n / LAMP_GRID)
  set_sun(u_shadow, m, [l.t.x, l.t.y, l.t.z])
  set1(u_tan, l.open)
  call(gl, "glViewport", [V, I, I, I, I], [(n - row * LAMP_GRID) * px, row * px, px, px])
  call(gl, "glScissor", [V, I, I, I, I], [(n - row * LAMP_GRID) * px, row * px, px, px])
  gl_i("glClear", 256)
  for t in seen_from_here(l.t.x, l.t.y, l.t.z, m, l.open, l.open, clamp(l.far, 1, 45)) then
    if t.look_n != 12 and not t.sheer and t.casts and (t.glow < 0.3 or l.t.shape == "spot") then      # the bulb around a lamp does not darken it
      if t.mat != null then
        use_graph(t)
      end
      draw_shape(t, t.model, u_blend2)
      drawn = drawn + 1
    end
  end
  if crowd_now then
    crowd_draw(2, [0.3, 1000000000.0][l.t.shape == "spot"], 0, null)
  end
end
fn draw_lamp_shadows(lamps, all) then
  var waiting = []
  gl_i("glEnable", 3089)
  for l in lamps then
    if l.tile >= 0 then
      var h = lamp_home_of(l.t.id)
      var key = to_string([l.tile, l.t.x, l.t.y, l.t.z, l.t.rx, l.t.ry, l.t.rz, l.open, l.far])
      for side in range(0, h[2]) then
        if h[3] != key or all then
          draw_square(l, side)
        else
          append_list(waiting, [l, side])
        end
      end
      h[3] = key
    end
  end
  var n = len_of(waiting)
  for i in range(0, clamp(LAMP_RENEW, 0, n)) then
    if lamp_home_turn >= n then
      lamp_home_turn = 0
    end
    draw_square(waiting[lamp_home_turn][0], waiting[lamp_home_turn][1])
    lamp_home_turn = lamp_home_turn + 1
  end
  gl_i("glDisable", 3089)
end

# ---- what the scene shader has to know about lamps ----
var u_lamp = []                  # 32 lamps, the places of their nine values
var u_lamps = 0
var LIGHT_U = []                       # the other new values, see U_NAMES
var U_NAMES = ["uCenters[0]", "uCenters[1]", "uCenters[2]", "uReaches", "uCascades", "uGrid", "uPass", "uCorners", "uOldEye", "uOldRight", "uOldUp", "uOldBack", "uViewRight", "uViewUp", "uViewBack", "uOpen", "uGiMin", "uGiStep", "uGiCount", "uGi", "uMirrors"]
fn at_u(name) then
  return LIGHT_U[index_in(U_NAMES, name)]
end
fn set_v(loc, v) then
  set3(loc, v[0], v[1], v[2])
end
fn lamp_power(l) then            # its colour times its strength
  var k = l.t.sx * 6.0 * LAMP_TIMES
  var c = [l.t.r ^ 2.2 * k, l.t.g ^ 2.2 * k, l.t.b ^ 2.2 * k]
  if l.heat > 0 then
    var h = heat_color(l.heat)
    c = [c[0] * h[0] ^ 2.2, c[1] * h[1] ^ 2.2, c[2] * h[2] ^ 2.2]
  end
  return c
end
fn lamp_cone(l) then
  var reach = clamp(l.t.sy * LAMP_REACH, 0.05, 100)
  if l.t.shape == "light" then
    return [0.35 / reach ^ 2, -2, 1]
  end
  var edge = cos(cone_of(l.t) * PI / 180)
  return [0.35 / reach ^ 2 * 0.3, edge, 1 / (1.0001 - edge) * 2.5]
end
fn send_lamps(lamps, bouncing) then
  set1(u_lamps, len_of(lamps))
  for i in range(0, len_of(lamps)) then
    var l = lamps[i]
    var u = u_lamp[i]
    var c = lamp_power(l)
    if bouncing then
      c = [c[0] * l.bounce, c[1] * l.bounce, c[2] * l.bounce]
    end
    set3(u[0], l.t.x, l.t.y, l.t.z)
    set_v(u[1], c)
    set_v(u[3], lamp_cone(l))
    if l.way != null then
      set_v(u[2], l.way[2])
      set_v(u[4], l.way[0])
      set_v(u[5], l.way[1])
    end
    set3(u[6], l.tile, l.open, l.size)
    set3(u[7], index_in(PATTERNS, l.pattern), l.wide / 2.0, l.high / 2.0)
    set1(u[8], l.air)
  end
end

# ---- light in the air and dark corners: sheets over the finished picture ----
var AIR_LIGHT = 0.0
var AO_STRONG = 0.0
var AO_REACH = 0.6
var sheet_prog = 0
var sheet_u = []
var SHEET_NAMES = ["uMode", "uGiMin", "uGiStep", "uGiCount", "uFrom", "uExposure", "uCurve", "uBaked", "uOpen", "uCornerSet", "uSize"]
var sheet_lamp = []
fn at_s(name) then
  return sheet_u[index_in(SHEET_NAMES, name)]
end
class LightSheet                      # what belongs to one view of the scene: the editor has several
  var w = 0
  var h = 0
  var game = 0
  var used = 0
  var fb = 0
  var depth = 0
  var small = []                 # three pictures of half the size
  var cam = null                 # where the dark corners were seen from: [eye, its directions, wide, high]
end
var light_sheets = []
fn setup_sheets() then
  sheet_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/light.frag")
  for n in SHEET_NAMES then
    append_list(sheet_u, uniform(sheet_prog, n))
  end
  for i in range(0, 32) then
    var n = "[" + to_string(i) + "]"
    append_list(sheet_lamp, [uniform(sheet_prog, "uLampPos" + n), uniform(sheet_prog, "uLampCol" + n), uniform(sheet_prog, "uLampDir" + n), uniform(sheet_prog, "uLampCone" + n)])
  end
  use_program(sheet_prog)
  gl_ii("glUniform1i", uniform(sheet_prog, "uTiles"), 0)
  gl_ii("glUniform1i", uniform(sheet_prog, "uSecond"), 8)
end
fn sheet_for(w, h, game) then
  var s = null
  for o in light_sheets then
    if o.w == w and o.h == h and o.game == game then
      s = o
    end
  end
  if s == null then
    if len_of(light_sheets) < 4 then
      s = LightSheet()
      s.fb = gen("glGenFramebuffers")
      s.depth = gen("glGenTextures")
      s.small = [gen("glGenTextures"), gen("glGenTextures"), gen("glGenTextures")]
      append_list(light_sheets, s)
    else                         # the one not used for longest changes its size
      s = light_sheets[0]
      for o in light_sheets then
        if o.used < s.used then
          s = o
        end
      end
    end
    s.w = w
    s.h = h
    s.game = game
    s.cam = null
    gl_i("glActiveTexture", 33984)
    for t in s.small then
      tex_image(t, 34842, half_of(w), half_of(h), 6408, 5126, null)
      tex_filter(9729, 9729)
    end
  end
  s.used = draw_turn
  return s
end
fn half_of(n) then
  return clamp(to_int((n + 1) / 2), 1, 100000)
end
fn sheet_pass(s, to, from, mode) then
  bind_framebuffer(s.fb, half_of(s.w), half_of(s.h))
  attach_texture(36064, s.small[to])
  bind_texture(0, from)
  set1(at_s("uMode"), mode)
  screen_quad()
end
# After the scene is drawn, before bloom. m: directions of the camera.
fn draw_sheets(s, cam, m, wide, high, vx, vy) then
  gl_i("glDisable", 3089)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  bind_texture(8, s.depth)
  copy_screen(s.depth, 33190, vx, vy, s.w, s.h)
  tex_filter(9728, 9728)
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 34892, 0])
  if AO_STRONG > 0 then
    use_program(sheet_prog)
    set3(at_s("uOpen"), wide, high, 0)
    set3(at_s("uCornerSet"), AO_REACH, 16, 1)
    set3(at_s("uSize"), s.w, s.h, 0)
    sheet_pass(s, 0, s.depth, 2)
    set3(at_s("uSize"), half_of(s.w), half_of(s.h), 0)
    sheet_pass(s, 1, s.small[0], 3)
    s.cam = [[cam.x, cam.y, cam.z], m, wide, high]
  end
  if AIR_LIGHT > 0 and not wireframe then
    use_program(scene_prog)
    set_v(at_u("uViewRight"), m[0])
    set_v(at_u("uViewUp"), m[1])
    set_v(at_u("uViewBack"), m[2])
    set3(at_u("uOpen"), wide, high, 0.5)
    set1(at_u("uPass"), 2)
    bind_framebuffer(s.fb, half_of(s.w), half_of(s.h))
    attach_texture(36064, s.small[2])
    matrix_mode(5889)
    matrix_mode(5888)
    material(0, 0)                  # particles leave theirs behind, and the shader treats them differently
    screen_quad()
    set1(at_u("uPass"), 0)
    use_program(sheet_prog)
    set1(at_s("uMode"), 4)
    set1(at_s("uExposure"), setting("exposure"))
    set1(at_s("uCurve"), index_in(setting_named("tone_curve").options, setting("tone_curve")))
    if hdr_now != null then
      set1(at_s("uCurve"), 9)
    end
    set3(at_s("uSize"), half_of(s.w), half_of(s.h), 0)
    bind_texture(0, s.small[2])
    gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
    call(gl, "glViewport", [V, I, I, I, I], [vx, vy, s.w, s.h])
    gl_i("glEnable", 3042)
    gl_ii("glBlendFunc", 1, [769, 1][hdr_now != null])           # added, but on the screen never beyond white
    screen_quad()
    gl_ii("glBlendFunc", 770, 771)
    gl_i("glDisable", 3042)
  end
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
  call(gl, "glViewport", [V, I, I, I, I], [vx, vy, s.w, s.h])
  gl_i("glActiveTexture", 33984)
  gl_i("glEnable", 3089)
  gl_i("glEnable", 2929)
end

# ---- light that bounces ----
# A grid of probes fills the scene. Each looks into six directions at the lit scene and keeps how much light
# comes from where (three 3D pictures) and how far away things are (a fourth one, so that no light leaks through walls).
# Doing that again with the first result lets the light bounce once more.
class LightProbes
  var from = null                # the first probe
  var step = null                # metres between them
  var count = null
  var pics = []                  # red, green, blue: average and direction. The fourth: distances
  var ready = false
  var mirrors = []               # Reflection Probes: [middle, half the size]
  var mirror_pic = 0
  var mirror_px = 128
  var key = ""                   # what the scene looked like
end
var gi = null
var gi_note = ""                 # why there is none, for the Lighting panel
var GI_MODE = "baked"
var GI_STRONG = 1.0
var GI_SPEED = 48
var gi_show = true               # off under the work light
var gi_fb = 0
var gi_fb_deep = 0
var gi_atlas = null                 # [framebuffer, colour, depth, wide, high]: what the probes see at the moment
var side_lists = null            # the six directions of a probe
fn make_texture3(tex, w, h, d, filter) then
  gl_ii("glBindTexture", 32879, tex)
  call(gl, "glTexImage3D", [V, I, I, I, I, I, I, I, I, I, P], [32879, 0, 34842, w, h, d, 0, 6408, 5126, null])
  for p in [[10241, filter], [10240, filter], [10242, 33071], [10243, 33071], [32882, 33071]] then
    call(gl, "glTexParameteri", [V, I, I, I], [32879, p[0], p[1]])
  end
end
fn drop_texture(t) then
  if t > 0 then
    put_int(size_buf, t)
    call(gl, "glDeleteTextures", [V, I, P], [1, size_buf])
  end
end
fn drop_probes(g) then
  if g != null then
    for t in g.pics then
      drop_texture(t)
    end
    drop_texture(g.mirror_pic)
  end
end
fn new_probes(from, step, count) then
  var g = LightProbes()
  g.from = from
  g.step = step
  g.count = count
  gl_i("glActiveTexture", 33984)
  for i in [0, 1, 2, 3] then
    var tex = gen("glGenTextures")
    append_list(g.pics, tex)
    if i < 3 then
      make_texture3(tex, count[0], count[1], count[2], 9728)
    else
      make_texture3(tex, count[0] * 8, count[1] * 8, count[2], 9729)
    end
  end
  return g
end
fn setup_probes() then
  gi_fb = gen("glGenFramebuffers")
  gi_fb_deep = gen("glGenFramebuffers")
  var three = alloc(12)
  for i in [0, 1, 2] then
    put_int(offset(three, i * 4), 36064 + i)
  end
  gl_ii("glBindFramebuffer", 36160, gi_fb)
  call(gl, "glDrawBuffers", [V, I, P], [3, three])
  gl_ii("glBindFramebuffer", 36160, 0)
  side_lists = []
  for turn in [[90, 1], [-90, 1], [-90, 0], [90, 0], [180, 0], [180, 2]] then      # see RIGHT and UP in light.frag
    append_list(side_lists, new_list())
    matrix_mode(5889)
    call(gl, "glFrustum", [V, D, D, D, D, D, D], [-0.05, 0.05, -0.05, 0.05, 0.05, 600])
    if turn[1] == 1 then
      rotate(180, 0, 0, 1)
      rotate(turn[0], 0, 1, 0)
    elif turn[1] == 0 then
      rotate(turn[0], 1, 0, 0)
    else
      rotate(turn[0], 0, 0, 1)
    end
    end_list()
  end
  gl_i("glEnable", 34895)          # no seams in what mirrors show
end
fn need_atlas(w, h) then
  if gi_atlas == null then
    gi_atlas = [gen("glGenFramebuffers"), gen("glGenTextures"), gen("glGenRenderbuffers"), 0, 0]
  end
  if gi_atlas[3] < w or gi_atlas[4] < h then
    gi_atlas[3] = clamp(gi_atlas[3], w, 100000)
    gi_atlas[4] = clamp(gi_atlas[4], h, 100000)
    gl_i("glActiveTexture", 33984)
    tex_image(gi_atlas[1], 34842, gi_atlas[3], gi_atlas[4], 6408, 5126, null)
    tex_filter(9728, 9728)
    gl_ii("glBindRenderbuffer", 36161, gi_atlas[2])
    call(gl, "glRenderbufferStorage", [V, I, I, I, I], [36161, 33190, gi_atlas[3], gi_atlas[4]])
    gl_ii("glBindFramebuffer", 36160, gi_atlas[0])
    attach_texture(36064, gi_atlas[1])
    call(gl, "glFramebufferRenderbuffer", [V, I, I, I, I], [36160, 36096, 36161, gi_atlas[2]])
  end
end
# One command that draws the sky and all these things.
fn compile_scenery(list, old) then
  var n = old
  if n == 0 then
    n = next_list
    next_list = next_list + 1
  end
  for t in list then
    if t.shape != t.shape_was or t.look != t.look_was or t.lod > 0 then
      dress(t)
    end
  end
  graph_now = -1
  gl_ii("glNewList", n, 4864)
  matrix_mode(5888)
  gl_i("glDepthMask", 0)
  set1(u_pics, 0)
  push()
  scale(290, 290, 290)             # shortcut: scenes beyond 290 m from the middle bake a wrong sky; nobody builds that large yet
  material(0, 99)
  draw_list(mesh_for("ball"))
  pop()
  gl_i("glDepthMask", 1)
  pics_now = -1
  pic_now = 0
  for t in list then
    var m = t.model
    if t.pic != 0 then
      use_pictures(2, m, t.pic)
    elif m.pic != 0 then
      use_pictures(m.mode, m, m.pic)
    else
      use_pictures(0, m, 0)
    end
    if t.mat != null then
      use_graph(t)
    end
    if m.skins == null then
      draw_fresh(t, m, u_blend)
    else
      draw_skins(t, m)
    end
  end
  end_list()
  graph_now = -1
  pics_now = -1
  pic_now = 0
  return n
end
# Tells the scene shader about the probes. on = false: nothing bounces.
fn send_probes(g, on) then
  var use = false
  if g != null and on then
    use = g.ready
  end
  if not use then
    set1(at_u("uGi"), 0)
    set1(at_u("uMirrors"), 0)
    return 0
  end
  set1(at_u("uGi"), GI_STRONG)
  set_v(at_u("uGiMin"), g.from)
  set_v(at_u("uGiStep"), g.step)
  set_v(at_u("uGiCount"), g.count)
  for i in [0, 1, 2, 3] then
    gl_i("glActiveTexture", 33984 + 10 + i)
    gl_ii("glBindTexture", 32879, g.pics[i])
  end
  if g.mirror_pic > 0 then
    set1(at_u("uMirrors"), len_of(g.mirrors))
    gl_i("glActiveTexture", 33984 + 14)
    gl_ii("glBindTexture", 36873, g.mirror_pic)
    for i in range(0, len_of(g.mirrors)) then
      var n = "[" + to_string(i) + "]"
      set_v(uniform(scene_prog, "uMirrorAt" + n), g.mirrors[i][0])
      set_v(uniform(scene_prog, "uMirrorHalf" + n), g.mirrors[i][1])
    end
  else
    set1(at_u("uMirrors"), 0)
  end
  gl_i("glActiveTexture", 33984)
end
fn attach_layer(point, tex, layer) then
  call(gl, "glFramebufferTextureLayer", [V, I, I, I, I, I], [36160, point, tex, 0, layer])
end
# Works out some rows of probes. The scene shader must already know the sun and the lamps.
# keep: how much of the old light stays. deep: also measure distances. hidden: lamps that only exist in the probes.
fn light_probes(g, row, rows, layer, px, scenery, keep, deep, hidden) then
  var nx = g.count[0]
  need_atlas(nx * 3 * px, rows * 2 * px)
  bind_framebuffer(gi_atlas[0], gi_atlas[3], gi_atlas[4])
  gl_i("glDisable", 3089)
  gl_i("glDisable", 3042)
  gl_i("glEnable", 2929)
  gl_i("glClear", 16640)
  use_program(scene_prog)
  set1(at_u("uPass"), 1)
  var vp = __dl_sym(gl, "glViewport")
  var sig = [V, I, I, I, I]
  for j in range(0, rows) then
    for i in range(0, nx) then
      var x = g.from[0] + i * g.step[0]
      var y = g.from[1] + (row + j) * g.step[1]
      var z = g.from[2] + layer * g.step[2]
      set3(u_scene[5], x, y, z)
      for side in range(0, 6) then
        var low = to_int(side / 3)
        c_run(vp, sig, [(i * 3 + side - low * 3) * px, (j * 2 + low) * px, px, px])
        draw_list(side_lists[side])
        translate(-x, -y, -z)
        draw_list(scenery)
      end
    end
  end
  set1(at_u("uPass"), 0)
  gl_i("glDisable", 2929)
  matrix_mode(5889)
  matrix_mode(5888)
  use_program(sheet_prog)
  bind_texture(0, gi_atlas[1])
  set_v(at_s("uGiMin"), g.from)
  set_v(at_s("uGiStep"), g.step)
  set_v(at_s("uGiCount"), g.count)
  set3(at_s("uFrom"), row, layer, px)
  set1(at_s("uBaked"), len_of(hidden))
  for i in range(0, len_of(hidden)) then
    var l = hidden[i]
    set3(sheet_lamp[i][0], l.t.x, l.t.y, l.t.z)
    set_v(sheet_lamp[i][1], lamp_power(l))
    set_v(sheet_lamp[i][3], lamp_cone(l))
    if l.way != null then
      set_v(sheet_lamp[i][2], l.way[2])
    end
  end
  if deep then
    gl_ii("glBindFramebuffer", 36160, gi_fb_deep)
    attach_layer(36064, g.pics[3], layer)
    call(gl, "glViewport", [V, I, I, I, I], [0, row * 8, nx * 8, rows * 8])
    set1(at_s("uMode"), 1)
    screen_quad()
  end
  gl_ii("glBindFramebuffer", 36160, gi_fb)
  for i in [0, 1, 2] then
    attach_layer(36064 + i, g.pics[i], layer)
  end
  call(gl, "glViewport", [V, I, I, I, I], [0, row, nx, rows])
  if keep > 0 then
    gl_i("glEnable", 3042)
    call(gl, "glBlendColor", [V, F, F, F, F], [0, 0, 0, 1 - keep])
    gl_ii("glBlendFunc", 32771, 32772)
  end
  set1(at_s("uMode"), 0)
  screen_quad()
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 3042)
  gl_i("glEnable", 2929)
  gl_ii("glBindFramebuffer", 36160, 0)
  use_program(scene_prog)
end

# ---- where probes go ----
var still_test = null            # the editor knows which components move things
fn is_scenery(t) then
  if not t.visible or not t.on or not has_mesh(t) then
    return false
  end
  var o = t
  var first = true
  while o != null then
    var p = part_of(o, "bake_options")
    if p != null then
      var how = val_of(p, "in_the_bake", "automatic")
      if how != "automatic" then
        return how == "always"
      end
    end
    if still_test != null then
      if not still_test(o) then
        return false
      end
    end
    if o.parent == 0 then
      return true
    end
    o = thing_by_id(o.parent)
  end
  return true
end
fn scenery_list() then
  var out = []
  for t in things then
    if is_scenery(t) then
      if t.shape != t.shape_was or t.look != t.look_was or t.lod > 0 then
        dress(t)
      end
      if t.model != null and t.look_n != 12 and t.look_n != 10 and not t.sheer and t.pose == null then
        append_list(out, t)
      end
    end
  end
  return out
end
# The box the probes fill: the component Light Volume, or everything that is built, without endless grounds.
fn probe_box(list) then
  for t in things then
    var p = part_of(t, "light_volume")
    if p != null and t.on then
      if p.on then
        var half = [to_float(val_of(p, "width", "20")) / 2, to_float(val_of(p, "height", "6")) / 2, to_float(val_of(p, "depth", "20")) / 2]
        return [[t.x - half[0], t.y - half[1], t.z - half[2]], [t.x + half[0], t.y + half[1], t.z + half[2]]]
      end
    end
  end
  for limit in [30.0, 100000.0] then
    var lo = [100000.0, 100000.0, 100000.0]
    var hi = [-100000.0, -100000.0, -100000.0]
    for t in list then
      measure(t)
      if t.hx < limit and t.hz < limit then
        var c = [t.x, t.y, t.z]
        var e = [t.hx, t.hy, t.hz]
        for i in [0, 1, 2] then
          lo[i] = clamp(c[i] - e[i], -100000.0, lo[i])
          hi[i] = clamp(c[i] + e[i], hi[i], 100000.0)
        end
      end
    end
    if hi[0] > lo[0] then
      for i in [0, 1, 2] then                                                   # shortcut: at most 160 m, larger worlds place a Light Volume
        var mid = (lo[i] + hi[i]) / 2
        lo[i] = clamp(lo[i], mid - 80, mid)
        hi[i] = clamp(hi[i] + (i == 1) * 0.6, mid, mid + 80)
      end
      return [lo, hi]
    end
  end
  return null
end
# Probes for a box: as close as wanted, or as close as the highest number allows.
fn plan_probes(box, apart, most) then
  apart = clamp(apart, 0.15, 50)
  var count = null
  while count == null then
    count = []
    for i in [0, 1, 2] then
      append_list(count, clamp(to_int((box[1][i] - box[0][i]) / apart + 0.999), 1, 1000) + 1)
    end
    if count[0] * count[1] * count[2] > most and (count[0] > 2 or count[1] > 2 or count[2] > 2) then
      apart = apart * 1.06
      count = null
    end
  end
  var from = []
  var step = []
  for i in [0, 1, 2] then        # the outermost ones stand just inside, so floors and walls do not swallow them
    var size = box[1][i] - box[0][i]
    var inset = clamp(size * 0.05, 0.02, 0.12)
    append_list(from, box[0][i] + inset)
    append_list(step, clamp((size - 2 * inset) / (count[i] - 1), 0.05, 1000))
  end
  return [from, step, count]
end
fn lamps_for_probes(list) then   # shortcut: the 32 strongest lamps bounce, more would need several rounds
  var all = []
  for t in things then
    if (t.shape == "light" or t.shape == "spot") and t.on and t.visible and t.sx > 0 then
      var l = lamp_of(t)
      l.far = clamp(t.sy * LAMP_REACH, 0.05, 100) * 4.6 * [1, 1.9][t.shape == "spot"]
      if l.mode != "realtime" and l.bounce > 0 then
        l.near = 0 - t.sx * t.sy
        append_list(all, l)
      end
    end
  end
  return nearest_lamps(all, 32)
end
fn nearest_lamps(all, most) then
  var out = []
  var taken = []
  while len_of(out) < most and len_of(out) < len_of(all) then
    var best = -1
    for i in range(0, len_of(all)) then
      if not contains(taken, i) then
        if best < 0 then
          best = i
        elif all[i].near < all[best].near then
          best = i
        end
      end
    end
    append_list(taken, best)
    append_list(out, all[best])
  end
  return out
end

# ---- baking: the same, but thorough, and saved in lighting/SCENE.light ----
class LightBake
  var g = null
  var list = 0                   # the command that draws the scenery
  var lamps = []
  var hidden = []
  var round = 0
  var rounds = 1
  var layer = 0
  var row = 0
  var done = 0
  var all = 1
  var px = 16
  var sun = null
  var sun_at = null
  var reach = 1.0
  var pics = []                  # its own shadow pictures: [framebuffer, picture] of the sun and of the lamps
  var began = 0.0
  var secs = 0.0                 # how long it took
end
var gi_bake = null
fn start_bake() then
  var list = scenery_list()
  graph_ready()
  var box = probe_box(list)
  if box == null then
    gi_note = "There is nothing to bake: no object stands still in this scene."
    return false
  end
  gi_note = ""
  var p = plan_probes(box, setting("gi_distance"), setting("gi_most"))
  stop_bake()
  var b = LightBake()
  b.began = perf_counter()
  b.g = new_probes(p[0], p[1], p[2])
  b.g.key = scene_key()
  b.px = to_int(setting("gi_detail"))
  b.rounds = to_int(setting("gi_bounces"))
  b.all = p[2][2] * b.rounds
  b.list = compile_scenery(list, 0)
  b.lamps = lamps_for_probes(list)
  for l in b.lamps then
    if l.mode == "baked" then
      append_list(b.hidden, l)
    end
  end
  # shadow pictures that hold the whole box and every lamp
  b.sun = axes(-world.sun_height, world.sun_turn, 0)
  b.sun_at = [(box[0][0] + box[1][0]) / 2, (box[0][1] + box[1][1]) / 2, (box[0][2] + box[1][2]) / 2]
  b.reach = ((box[1][0] - box[0][0]) ^ 2 + (box[1][1] - box[0][1]) ^ 2 + (box[1][2] - box[0][2]) ^ 2) ^ 0.5 / 2 + 1
  gl_i("glActiveTexture", 33984)
  b.pics = [make_shadow_map(4096, 4096), make_shadow_map(4096, 4096)]
  gl_i("glEnable", 2929)           # the editor has just drawn flat panels: without this the pictures stay empty
  gl_i("glDisable", 3042)
  matrix_mode(5888)
  use_program(shadow_prog)
  if world.sun > 0 then
    draw_sun_shadow(b.pics[0][0], 0, 4096, b.sun, b.sun_at, b.reach, true)
  end
  var keep = [lamp_homes, LAMP_GRID, lamp_size, lamp_home_turn]
  lamp_homes = []
  LAMP_GRID = 14
  lamp_size = 4096
  give_squares(b.lamps)
  bind_framebuffer(b.pics[1][0], 4096, 4096)
  draw_lamp_shadows(b.lamps, true)
  lamp_homes = keep[0]
  LAMP_GRID = keep[1]
  lamp_size = keep[2]
  lamp_home_turn = keep[3]
  gl_ii("glBindFramebuffer", 36160, 0)
  gi_bake = b
  return true
end
fn stop_bake() then
  if gi_bake != null then
    for p in gi_bake.pics then
      drop_texture(p[1])
      put_int(size_buf, p[0])
      call(gl, "glDeleteFramebuffers", [V, I, P], [1, size_buf])
    end
    call(gl, "glDeleteLists", [V, I, I], [gi_bake.list, 1])
    if gi == null then
      drop_probes(gi_bake.g)
    elif gi.pics[0] != gi_bake.g.pics[0] then
      drop_probes(gi_bake.g)
    end
    gi_bake = null
  end
end
# Bakes for about so many seconds. Call it again until bake is null.
fn bake_some(secs) then
  var until = perf_counter() + secs
  var b = gi_bake
  use_program(scene_prog)
  light_sent = send_settings(scene_prog, LIGHT_NAMES)
  set_sun(u_scene, b.sun, b.sun_at)
  set1(at_u("uCascades"), world.sun > 0 and SUN_SHADOWS)
  set_v(at_u("uCenters[0]"), b.sun_at)
  set3(at_u("uReaches"), b.reach, b.reach, b.reach)
  set3(u_soft, 1.0 / 4096, 0.0011, 1.0 / 4096)
  set1(at_u("uGrid"), 14)
  set3(at_u("uCorners"), 0, 0, 0)
  send_sky()
  send_lamps(b.lamps, true)
  shadow_units(b.pics[0][1], b.pics[1][1])
  var g = b.g
  while gi_bake != null and perf_counter() < until then
    send_probes(g, b.round > 0)
    set1(at_u("uGi"), b.round > 0)                 # Strength is only for looking: light must not grow with each bounce
    set1(at_u("uMirrors"), 0)
    var rows = clamp(to_int(120 / g.count[0]), 1, g.count[1] - b.row)
    light_probes(g, b.row, rows, b.layer, b.px, b.list, 0, b.round == 0, b.hidden)
    call(gl, "glFinish", SIG_V, NONE)
    b.row = b.row + rows
    if b.row >= g.count[1] then
      b.row = 0
      b.layer = b.layer + 1
      b.done = b.done + 1
      if b.layer >= g.count[2] then
        b.layer = 0
        b.round = b.round + 1
        if b.round == 1 then                 # from here on it can be seen
          g.ready = true
          drop_probes(gi)
          gi = g
        end
        if b.round >= b.rounds then
          send_probes(g, true)
          set1(at_u("uMirrors"), 0)
          bake_mirrors(g, b.list)
          b.secs = perf_counter() - b.began
          gi_note = "Baked " + to_string(g.count[0] * g.count[1] * g.count[2]) + " light probes in " + num(round_to(b.secs, 0.1)) + " seconds."
          save_light(g)
          stop_bake()
        end
      end
    end
  end
  shadow_units(shadow_tex, spot_tex)
  use_program(scene_prog)
  set1(at_u("uPass"), 0)
  gl_i("glUseProgram", 0)
end
# What shiny things mirror: every Reflection Probe looks around once.
fn bake_mirrors(g, list) then
  g.mirrors = []
  for t in things then
    var p = part_of(t, "reflection_probe")
    if p != null and t.on and len_of(g.mirrors) < 8 then
      if p.on then
        append_list(g.mirrors, [[t.x, t.y, t.z], [to_float(val_of(p, "width", "10")) / 2, to_float(val_of(p, "height", "5")) / 2, to_float(val_of(p, "depth", "10")) / 2]])
      end
    end
  end
  if len_of(g.mirrors) == 0 then
    return 0
  end
  var px = to_int(setting("mirror_detail"))
  g.mirror_px = px
  make_mirrors(g, null)
  need_atlas(px, px)
  use_program(scene_prog)
  set1(at_u("uPass"), 1)
  var fb = gen("glGenFramebuffers")
  bind_framebuffer(fb, px, px)
  call(gl, "glFramebufferRenderbuffer", [V, I, I, I, I], [36160, 36096, 36161, gi_atlas[2]])
  gl_i("glEnable", 2929)
  for i in range(0, len_of(g.mirrors)) then
    var at = g.mirrors[i][0]
    set_v(u_scene[5], at)
    for side in range(0, 6) then
      attach_layer(36064, g.mirror_pic, i * 6 + side)
      gl_i("glClear", 16640)
      draw_list(side_lists[side])
      translate(-at[0], -at[1], -at[2])
      draw_list(list)
    end
  end
  gl_ii("glBindFramebuffer", 36160, 0)
  put_int(size_buf, fb)
  call(gl, "glDeleteFramebuffers", [V, I, P], [1, size_buf])
  gl_i("glActiveTexture", 33984 + 14)
  gl_ii("glBindTexture", 36873, g.mirror_pic)
  gl_i("glGenerateMipmap", 36873)
  gl_i("glActiveTexture", 33984)
  set1(at_u("uPass"), 0)
end
fn make_mirrors(g, data) then
  g.mirror_pic = gen("glGenTextures")
  gl_i("glActiveTexture", 33984 + 14)
  gl_ii("glBindTexture", 36873, g.mirror_pic)
  call(gl, "glTexImage3D", [V, I, I, I, I, I, I, I, I, I, P], [36873, 0, 34842, g.mirror_px, g.mirror_px, len_of(g.mirrors) * 6, 0, 6408, 5131, data])
  call(gl, "glTexParameteri", [V, I, I, I], [36873, 10241, 9987])
  call(gl, "glTexParameteri", [V, I, I, I], [36873, 10240, 9729])
  if data != null then
    gl_i("glGenerateMipmap", 36873)
  end
  gl_i("glActiveTexture", 33984)
end
# A text that changes when something changes that baked light depends on.
fn scene_key() then
  var sum = 0.0
  var n = 0
  for t in things then
    var lamp = t.shape == "light" or t.shape == "spot"
    var counts = lamp and t.on
    if not lamp then
      counts = is_scenery(t)
    end
    if counts then
      n = n + 1
      sum = sum + (t.x * 1.13 + t.y * 2.37 + t.z * 3.71 + t.rx * 0.417 + t.ry * 0.733 + t.rz * 0.911 + t.sx * 5.19 + t.sy * 6.83 + t.sz * 7.57 + t.r * 8.09 + t.g * 9.31 + t.b * 10.7 + t.glow * 11.9) * (1 + n * 0.0137)
      if t.model != null then
        if t.model.own != null then
          sum = sum + own_stamp(t.model.own) * n
        end
      end
    end
  end
  return num(sum) + " " + to_string(n) + " " + num(world.sun * 7 + world.sun_height + world.sun_turn * 1.7 + world.ambient * 3) + " " + num(world.r + world.g * 3 + world.b * 7)
end

# ---- the file ----
var light_scene = ""             # the scene whose light is loaded
var light_of_box = null
fn light_path(name) then
  var at = asset_file("lighting", name + ".light")
  if exists(at) then
    return at
  end
  var scene = scene_path(name)       # next to its scene
  return cut(scene, 0, len_of(scene) - 6) + ".light"
end
fn three_text(v) then
  return num(v[0]) + "," + num(v[1]) + "," + num(v[2])
end
fn text_three(s) then
  var out = []
  for w in split_string(s, ",") then
    append_list(out, to_float(w))
  end
  return out
end
fn save_light(g) then
  var head = "arcade light 1\n" + three_text(g.from) + "\n" + three_text(g.step) + "\n" + three_text(g.count) + "\n" + g.key + "\n" + to_string(g.mirror_px) + "\n"
  for m in g.mirrors then
    head = head + three_text(m[0]) + ";" + three_text(m[1]) + "\n"
  end
  var n = g.count[0] * g.count[1] * g.count[2]
  var f = call(libc, "fopen", [P, S, S], [light_path(light_scene), "wb"])
  if f == null then
    gi_note = "The baked light could not be saved next to its scene."
    return false
  end
  var buf = alloc(2048)
  call(libc, "strncpy", [P, P, S, I], [buf, head, 2047])
  var ok = call(libc, "fwrite", [I, P, I, I, P], [buf, 1, 2048, f]) == 2048
  call(libc, "free", [V, P], [buf])
  gl_i("glActiveTexture", 33984)
  for i in [0, 1, 2, 3] then
    ok = write_texture(32879, g.pics[i], n * 8 * [1, 64][i == 3], f) and ok
  end
  if len_of(g.mirrors) > 0 then
    ok = write_texture(36873, g.mirror_pic, g.mirror_px * g.mirror_px * 6 * len_of(g.mirrors) * 8, f) and ok
  end
  if call(libc, "fclose", [I, P], [f]) != 0 or not ok then
    gi_note = "The baked light could not be saved. Is the disk full?"
    call(libc, "unlink", [I, S], [light_path(light_scene)])
    return false
  end
  return true
end
fn write_texture(kind, tex, bytes, f) then
  var buf = alloc(bytes)
  gl_ii("glBindTexture", kind, tex)
  call(gl, "glGetTexImage", [V, I, I, I, I, P], [kind, 0, 6408, 5131, buf])
  var n = call(libc, "fwrite", [I, P, I, I, P], [buf, 1, bytes, f])
  call(libc, "free", [V, P], [buf])
  return n == bytes
end
# Call it when a scene has been opened.
fn load_light(name) then
  stop_bake()
  drop_probes(gi)
  gi = null
  gi_live = null
  gi_note = ""
  light_scene = name
  if not exists(light_path(name)) then
    return false
  end
  var d = load_bytes(light_path(name))
  var h = [""]
  if d[1] > 2048 then
    h = split_string(string_at(call(libc, "strndup", [P, P, I], [d[0], 2047])), "\n")          # Arc frees what string_at gets
  end
  if h[0] == "arcade light 1" and len_of(h) > 6 then
    var count = text_three(h[3])
    for i in [0, 1, 2] then
      count[i] = to_int(count[i])
    end
    var mirrors = []
    for i in range(6, len_of(h) - 1) then
      var p = split_string(h[i], ";")
      append_list(mirrors, [text_three(p[0]), text_three(p[1])])
    end
    var n = count[0] * count[1] * count[2]
    var px = to_int(h[5])
    if n > 0 and d[1] == 2048 + n * 8 * 67 + px * px * 6 * len_of(mirrors) * 8 then
      var g = new_probes(text_three(h[1]), text_three(h[2]), count)
      g.key = h[4]
      var at = offset(d[0], 2048)
      for i in [0, 1, 2, 3] then
        var k = [1, 8][i == 3]
        gl_ii("glBindTexture", 32879, g.pics[i])
        call(gl, "glTexSubImage3D", [V, I, I, I, I, I, I, I, I, I, I, P], [32879, 0, 0, 0, 0, count[0] * k, count[1] * k, count[2], 6408, 5131, at])
        at = offset(at, n * 8 * k * k)
      end
      g.mirrors = mirrors
      g.mirror_px = px
      if len_of(mirrors) > 0 then
        make_mirrors(g, at)
      end
      g.ready = true
      gi = g
    end
  end
  call(libc, "free", [V, P], [d[0]])
  if gi == null then
    gi_note = "The file lighting/" + name + ".light is damaged. Bake again."
    print(gi_note)
  end
  return gi != null
end

# ---- the same while the game runs: a few probes per picture ----
class LiveLight
  var g = null
  var list = 0
  var row = 0
  var layer = 0
  var round = 0
end
var gi_live = null
fn live_step(lamps) then
  if gi_live == null then
    var box = probe_box(scenery_now())
    if box == null then
      return 0
    end
    var p = plan_probes(box, clamp(setting("gi_distance"), 1.0, 50), clamp(setting("gi_most"), 8, 1500))
    gi_live = LiveLight()
    gi_live.g = new_probes(p[0], p[1], p[2])
    drop_probes(gi)
    gi = gi_live.g
  end
  var g = gi_live.g
  var left = to_int(GI_SPEED)
  while left > 0 then
    if gi_live.row == 0 and gi_live.layer == 0 then          # a new round: things may have moved
      gi_live.list = compile_scenery(scenery_now(), gi_live.list)
    end
    send_probes(g, gi_live.round > 0)
    set1(at_u("uGi"), gi_live.round > 0)
    set1(at_u("uMirrors"), 0)
    light_probes(g, gi_live.row, 1, gi_live.layer, 8, gi_live.list, [0, 0.7][gi_live.round > 1], true, [])
    left = left - g.count[0]
    gi_live.row = gi_live.row + 1
    if gi_live.row >= g.count[1] then
      gi_live.row = 0
      gi_live.layer = gi_live.layer + 1
      if gi_live.layer >= g.count[2] then
        gi_live.layer = 0
        gi_live.round = gi_live.round + 1
        g.ready = true
        left = 0
      end
    end
  end
end
fn scenery_now() then            # everything that can be seen, also what moves
  var out = []
  for t in things then
    if t.visible and t.on and has_mesh(t) then
      if t.shape != t.shape_was or t.look != t.look_was then
        dress(t)
      end
      if t.model != null and t.look_n != 12 and t.look_n != 10 and not t.sheer and t.pose == null then
        append_list(out, t)
      end
    end
  end
  return out
end
fn light_places() then           # where the scene shader keeps its values about light
  u_lamp = []
  for i in range(0, 32) then
    var n = "[" + to_string(i) + "]"
    var u = []
    for name in ["uLightPos", "uLightCol", "uLightDir", "uLightCone", "uLightRight", "uLightUp", "uLightMore", "uLightKind", "uLightAir"] then
      append_list(u, uniform(scene_prog, name + n))
    end
    append_list(u_lamp, u)
  end
  u_lamps = uniform(scene_prog, "uLights")
  LIGHT_U = []
  for n in U_NAMES then
    append_list(LIGHT_U, uniform(scene_prog, n))
  end
  use_program(scene_prog)
  var unit = 6
  for n in ["uShadowDeep", "uSpotDeep", "uDepth", "uCorner", "uGiR", "uGiG", "uGiB", "uGiDeep", "uMirror"] then
    gl_ii("glUniform1i", uniform(scene_prog, n), unit)
    unit = unit + 1
  end
end
fn setup_light() then
  # units 6 and 7 read the depth itself, although the pictures there are made for comparing
  call(gl, "glGenSamplers", [V, I, P], [1, size_buf])
  var plain = int_at(size_buf)
  for p in [[34892, 0], [10241, 9728], [10240, 9728], [10242, 33071], [10243, 33071]] then
    call(gl, "glSamplerParameteri", [V, I, I, I], [plain, p[0], p[1]])
  end
  gl_ii("glBindSampler", 6, plain)
  gl_ii("glBindSampler", 7, plain)
  setup_sheets()
  setup_probes()
end
fn shadow_units(sun, lamps) then
  bind_texture(1, sun)
  bind_texture(6, sun)
  bind_texture(2, lamps)
  bind_texture(7, lamps)
  gl_i("glActiveTexture", 33984)
end
