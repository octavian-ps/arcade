# Graphics: Modern. The scene goes into a target that holds bright light (16 bit floats, several samples per pixel). At the very end
# it is joined, gets bloom, eyes that adapt, the curve that turns light into colours, and clean edges, and lands in the window.
# Its surfaces and its sky are in shaders/modern.glsl, the end in shaders/finish.frag. With Graphics: Classic nothing here runs.
var modern_card = -1             # whether the graphics card can do it, -1 = not asked yet
var EYES = [0.0, 0.5, 1.6]       # how strongly eyes adapt, the darkest and the brightest
class HdrView                    # what belongs to one view of the scene: the editor has several
  var w = 0
  var h = 0
  var samples = 0
  var game = 0
  var used = 0
  var many = []                  # [framebuffer, colour, depth], several samples per pixel
  var one = []                   # the same with one: after the picture it is what the next one mirrors
  var flat = 0                   # the finished colours, before their edges are cleaned
  var blooms = []                # [texture, w, h], each half as large as the one before
  var eyes = []                  # two pictures of one pixel: how far the eyes have adapted
  var turn = 0
  var clock = -1.0
  var cam = null                 # where it was seen from: [eye, its directions, wide, high]
end
var hdr_views = []
var hdr_now = null               # the view that is being drawn
var hdr_fb = [0, 0]              # for passes, and for copies of the depth
var finish_prog = 0
var finish_u = []
var FINISH_NAMES = ["uMode", "uSize", "uGive", "uTint", "exposure", "tone_curve"]
var hdr_u = []
var HDR_NAMES = ["uHdr", "uOldOpen", "uSunTint", "uRelief"]
var sky_map = 0                  # the sky as a cube, its smaller sizes are blurred
var sky_key = ""
var SKY_PIXELS = 128
var cloud_noise = 0
var behind_tex = 0               # what lies behind glass and water
fn finish_at(name) then
  return finish_u[index_in(FINISH_NAMES, name)]
end
# Which kind of graphics the project wants, and whether this card can do it.
fn modern_wanted() then
  var want = setting("graphics")
  if want == "classic" then
    return want
  end
  if modern_card < 0 then
    modern_card = 0
    var v = null
    try
      v = hdr_view(64, 64, 0)
      modern_card = v != null
    catch p then
      modern_card = 0
    end
    if modern_card == 0 then
      print("Graphics: Modern needs a newer graphics card, so this one shows Classic.")
    end
  end
  return ["classic", want][modern_card]
end
# After a change of the setting: the shaders of the scene once more.
fn modern_apply() then
  EYES = [setting("eyes_adapt"), clamp(setting("eyes_dark"), 0.05, 1), clamp(setting("eyes_bright"), 1, 20)]
  if scene_prog == 0 then
    return 0
  end
  var want = modern_wanted()
  if want == MODERN then
    return 0
  end
  MODERN = want
  var old = scene_prog
  scene_prog = make_program(ROOT + "/shaders/scene.vert", ROOT + "/shaders/scene.frag")
  if graph_plain != null then
    if old != graph_plain[0] then
      gl_i("glDeleteProgram", old)
    end
    old = graph_plain[0]
    graph_plain[0] = scene_prog
    graph_dirty = len_of(graph_list) > 0
  end
  gl_i("glDeleteProgram", old)
  land_uniforms = []
  scene_places()
  light_sent = 0
  gi_live = null                 # its commands speak of the old program
  if decal_prog != 0 then
    gl_i("glDeleteProgram", decal_prog)
    decal_prog = 0
  end
  hdr_views = drop_views()
end
fn drop_views() then
  for v in hdr_views then
    empty_view(v)
  end
  return []
end
# The places of the values above in the program of the scene.
fn hdr_places() then
  hdr_u = []
  for n in HDR_NAMES then
    append_list(hdr_u, uniform(scene_prog, n))
  end
  if MODERN == "classic" then
    return 0
  end
  var unit = 23
  for n in ["uSkyMap", "uOldPic", "uOldDeep", "uBehind", "uCloud"] then
    gl_ii("glUniform1i", uniform(scene_prog, n), unit)
    unit = unit + 1
  end
  sky_key = ""
end

# ---- targets ----
fn free_texture(tex) then
  put_int(size_buf, tex)
  call(gl, "glDeleteTextures", [V, I, P], [1, size_buf])
end
fn empty_view(v) then
  for l in [v.many, v.one] then
    if len_of(l) > 0 then
      put_int(size_buf, l[0])
      call(gl, "glDeleteFramebuffers", [V, I, P], [1, size_buf])
      free_texture(l[1])
      free_texture(l[2])
    end
  end
  for b in v.blooms then
    free_texture(b[0])
  end
  for t in with_all(v.eyes, [v.flat]) then
    free_texture(t)
  end
  v.many = []
  v.one = []
  v.blooms = []
  v.eyes = []
  v.flat = 0
  v.cam = null
end
fn whole_target() then
  return call(gl, "glCheckFramebufferStatus", [I, I], [36160]) == 36053
end
fn hdr_view(w, h, game) then     # null when the card has no room for it
  var samples = clamp(to_int(setting("msaa")), 1, 16)
  call(gl, "glGetIntegerv", [V, I, P], [36183, size_buf])
  samples = clamp(samples, 1, int_at(size_buf))
  var v = null
  for o in hdr_views then
    if o.w == w and o.h == h and o.game == game and o.samples == samples then
      v = o
    end
  end
  if v != null then
    v.used = draw_turn
    return v
  end
  if len_of(hdr_views) < 4 then
    v = HdrView()
    append_list(hdr_views, v)
  else                           # the one not used for longest changes its size
    v = hdr_views[0]
    for o in hdr_views then
      if o.used < v.used then
        v = o
      end
    end
    empty_view(v)
  end
  v.w = w
  v.h = h
  v.samples = samples
  v.game = game
  v.used = draw_turn
  v.clock = -1.0
  gl_i("glActiveTexture", 33984)
  v.many = [gen("glGenFramebuffers"), gen("glGenTextures"), gen("glGenTextures")]
  gl_ii("glBindFramebuffer", 36160, v.many[0])
  for q in [[1, 34842, 36064], [2, 33190, 36096]] then
    gl_ii("glBindTexture", 37120, v.many[q[0]])
    call(gl, "glTexImage2DMultisample", [V, I, I, I, I, I, I], [37120, samples, q[1], w, h, 1])
    call(gl, "glFramebufferTexture2D", [V, I, I, I, I, I], [36160, q[2], 37120, v.many[q[0]], 0])
  end
  var good = whole_target()
  v.one = [gen("glGenFramebuffers"), gen("glGenTextures"), gen("glGenTextures")]
  gl_ii("glBindFramebuffer", 36160, v.one[0])
  tex_image(v.one[1], 34842, w, h, 6408, 5131, null)
  tex_filter(9987, 9729)
  gl_i("glGenerateMipmap", 3553)
  attach_texture(36064, v.one[1])
  tex_image(v.one[2], 33190, w, h, 6402, 5126, null)
  tex_filter(9728, 9728)
  attach_texture(36096, v.one[2])
  good = good and whole_target()
  v.flat = gen("glGenTextures")
  tex_image(v.flat, 32856, w, h, 6408, 5121, null)
  tex_filter(9729, 9729)
  for i in [0, 1] then
    append_list(v.eyes, gen("glGenTextures"))
    tex_image(v.eyes[i], 33326, 1, 1, 6403, 5126, null)
    tex_filter(9728, 9728)
  end
  var bw = half_of(w)
  var bh = half_of(h)
  while len_of(v.blooms) < 7 and bh > 3 then
    var t = gen("glGenTextures")
    tex_image(t, 35898, bw, bh, 6407, 5131, null)
    tex_filter(9729, 9729)
    append_list(v.blooms, [t, bw, bh])
    bw = half_of(bw)
    bh = half_of(bh)
  end
  gl_ii("glBindFramebuffer", 36160, 0)
  if not good then
    empty_view(v)
    hdr_views = without_view(v)
    return null
  end
  return v
end
fn without_view(v) then
  var out = []
  for o in hdr_views then
    if o.w > 0 and len_of(o.many) > 0 then
      append_list(out, o)
    end
  end
  return out
end
# The depth (inner 33190) or the colours of a target with several samples, as a usual texture. copy_screen() asks for it.
fn hdr_copy(tex, inner, w, h) then
  var deep = inner == 33190
  if hdr_fb[0] == 0 then
    setup_finish()
  end
  var kept = null
  for c in copied then
    if c[0] == tex then
      kept = c
    end
  end
  if kept == null then
    kept = [tex, 0, 0, 0]
    append_list(copied, kept)
  end
  if kept[1] != inner or kept[2] != w or kept[3] != h then
    tex_image(tex, inner, w, h, [6408, 6402][deep], 5126, null)
    kept[1] = inner
    kept[2] = w
    kept[3] = h
  end
  gl_ii("glBindFramebuffer", 36009, hdr_fb[deep])
  call(gl, "glFramebufferTexture2D", [V, I, I, I, I, I], [36009, [36064, 36096][deep], 3553, tex, 0])
  call(gl, "glBlitFramebuffer", [V, I, I, I, I, I, I, I, I, I, I], [0, 0, w, h, 0, 0, w, h, [16384, 256][deep], 9728])
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
end

# ---- the passes ----
fn setup_finish() then
  hdr_fb = [gen("glGenFramebuffers"), gen("glGenFramebuffers")]
  gl_ii("glBindFramebuffer", 36160, hdr_fb[1])
  gl_i("glDrawBuffer", 0)
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
  finish_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/finish.frag")
  finish_u = []
  for n in FINISH_NAMES then
    append_list(finish_u, uniform(finish_prog, n))
  end
  use_program(finish_prog)
  for n in [["uPicture", 0], ["uSecond", 26], ["uAdapt", 28], ["uMany", 29], ["uManyDeep", 30]] then
    gl_ii("glUniform1i", uniform(finish_prog, n[0]), n[1])
  end
  # a cube of soft noise for clouds, made once
  cloud_noise = gen("glGenTextures")
  gl_i("glActiveTexture", 33984 + 27)
  gl_ii("glBindTexture", 32879, cloud_noise)
  call(gl, "glTexImage3D", [V, I, I, I, I, I, I, I, I, I, P], [32879, 0, 33321, 64, 64, 64, 0, 6403, 5121, null])
  gl_ii("glBindFramebuffer", 36160, hdr_fb[0])
  call(gl, "glViewport", [V, I, I, I, I], [0, 0, 64, 64])
  gl_i("glDisable", 3089)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  set1(finish_at("uMode"), 6)
  for i in range(0, 64) then
    call(gl, "glFramebufferTextureLayer", [V, I, I, I, I, I], [36160, 36064, cloud_noise, 0, i])
    set3(finish_at("uGive"), (i + 0.5) / 64, 0, 0)
    screen_quad()
  end
  gl_i("glGenerateMipmap", 32879)
  gl_i("glActiveTexture", 33984)
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
end
fn finish_pass(mode, tex, w, h, a, b, c) then
  bind_texture(0, tex)
  set1(finish_at("uMode"), mode)
  set3(finish_at("uSize"), w, h, 0)
  set3(finish_at("uGive"), a, b, c)
  screen_quad()
end
fn finish_into(tex, w, h) then
  bind_framebuffer(hdr_fb[0], w, h)
  attach_texture(36064, tex)
end
# How much of the sunlight of a clear noon is left when the sun stands lower: it becomes orange.
fn sun_tint() then
  var up = clamp(world.sun_height, 1.0, 90.0)
  var way = 1 / (sin(up * PI / 180) + 0.15 * (up + 3.885) ^ -1.253) - 1.3
  var c = [2.718282 ^ (-0.045 * way), 2.718282 ^ (-0.105 * way), 2.718282 ^ (-0.24 * way)]
  if way < 0 then
    return [1.0, 1.0, 1.0]
  end
  return [1.0, c[1] / c[0], c[2] / c[0]]
end
# The sky as a cube, made again when something about it has changed.
fn draw_sky_map(sun) then
  var key = to_string([to_int(world.r * 500), to_int(world.g * 500), to_int(world.b * 500), to_int(sun[2][0] * 400), to_int(sun[2][1] * 400), to_int(sun[2][2] * 400), to_int(world.sun * SUN_TIMES * 100)])
  if key == sky_key then
    return 0
  end
  sky_key = key
  gl_i("glActiveTexture", 33984 + 23)
  if sky_map == 0 then
    sky_map = gen("glGenTextures")
    gl_ii("glBindTexture", 34067, sky_map)
    for i in range(0, 6) then
      call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [34069 + i, 0, 34842, SKY_PIXELS, SKY_PIXELS, 0, 6408, 5131, null])
    end
    for p in [[10241, 9987], [10240, 9729], [10242, 33071], [10243, 33071], [32882, 33071]] then
      call(gl, "glTexParameteri", [V, I, I, I], [34067, p[0], p[1]])
    end
    gl_i("glGenerateMipmap", 34067)
  end
  gl_ii("glBindTexture", 34067, sky_map)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3089)
  bind_framebuffer(hdr_fb[0], SKY_PIXELS, SKY_PIXELS)
  matrix_mode(5889)
  matrix_mode(5888)
  material(0, 0)
  set1(at_u("uPass"), 3)
  # right, up and back of the six sides, the way OpenGL lays them
  var ways = [[[0, 0, -1], [0, -1, 0], [-1, 0, 0]], [[0, 0, 1], [0, -1, 0], [1, 0, 0]], [[1, 0, 0], [0, 0, 1], [0, -1, 0]], [[1, 0, 0], [0, 0, -1], [0, 1, 0]], [[1, 0, 0], [0, -1, 0], [0, 0, -1]], [[-1, 0, 0], [0, -1, 0], [0, 0, 1]]]
  for i in range(0, 6) then
    call(gl, "glFramebufferTexture2D", [V, I, I, I, I, I], [36160, 36064, 34069 + i, sky_map, 0])
    set_v(at_u("uViewRight"), ways[i][0])
    set_v(at_u("uViewUp"), ways[i][1])
    set_v(at_u("uViewBack"), ways[i][2])
    screen_quad()
  end
  set1(at_u("uPass"), 0)
  gl_i("glActiveTexture", 33984 + 23)
  gl_i("glGenerateMipmap", 34067)
  gl_i("glActiveTexture", 33984)
  gl_i("glEnable", 2929)
end
# Before the scene: everything goes into its target from now on. Called with the program of the scene, its lamps already sent.
fn hdr_begin(cam, m, wide, high, sun, w, h) then
  hdr_now = null
  if hdr_fb[0] == 0 then
    setup_finish()
    use_program(scene_prog)
  end
  gl_i("glEnable", 34895)          # cubes without seams
  set_v(hdr_u[2], sun_tint())
  draw_sky_map(sun)
  set1(hdr_u[0], 0)
  set3(hdr_u[1], 1, 1, 0)
  if wireframe or flat_now then      # a flat scene shows its pictures as they were painted: no exposure and no curve
    return null
  end
  var v = hdr_view(w, h, cam.shape == "camera")
  if v == null then
    return null
  end
  hdr_now = v
  SCREEN_FB = v.many[0]
  SCREEN_MANY = true
  set1(hdr_u[0], 1)
  set_v(at_u("uViewRight"), m[0])
  set_v(at_u("uViewUp"), m[1])
  set_v(at_u("uViewBack"), m[2])
  if v.cam != null then
    var o = v.cam
    bind_texture(24, v.one[1])
    bind_texture(25, v.one[2])
    gl_i("glActiveTexture", 33984)
    set3(hdr_u[1], o[2], o[3], 1)
    set_v(at_u("uOldEye"), o[0])
    set_v(at_u("uOldRight"), o[1][0])
    set_v(at_u("uOldUp"), o[1][1])
    set_v(at_u("uOldBack"), o[1][2])
  end
  v.cam = [[cam.x, cam.y, cam.z], m, wide, high]
  return v
end
# Solid things: first only how far away they are, then their surfaces. So the long shader runs once for every pixel, not once for
# everything that lies behind it as well.
fn hdr_solid(list, cam) then
  if hdr_now != null then
    gl_i("glEnable", 32926)        # the edges of leaves use the samples of a pixel
  end
  call(gl, "glColorMask", [V, I, I, I, I], [0, 0, 0, 0])
  set1(at_u("uPass"), 4)
  if OCCLUSION then
    var shown = []
    for t in list then
      if not t.hid then
        append_list(shown, t)
      end
    end
    draw_seen(shown)
  else
    draw_seen(list)
    gl_i("glDepthMask", 0)
  end
  set1(at_u("uPass"), 0)
  call(gl, "glColorMask", [V, I, I, I, I], [1, 1, 1, 1])
  gl_i("glDepthFunc", 515)
  var was = [drawn, drawn_tris]
  draw_most(list, cam)
  if not OCCLUSION then          # counted once, not twice
    drawn = was[0]
    drawn_tris = was[1]
  end
  gl_i("glDepthMask", 1)
  gl_i("glDepthFunc", 513)
  gl_i("glDisable", 32926)
end
# Before glass and water: what lies behind them.
fn hdr_behind(v) then
  copy_depth(0, 0, v.w, v.h)
  if behind_tex == 0 then
    behind_tex = gen("glGenTextures")
  end
  bind_texture(26, behind_tex)
  hdr_copy(behind_tex, 34842, v.w, v.h)
  tex_filter(9729, 9729)
  gl_i("glActiveTexture", 33984)
end
# The samples of every pixel become one. What follows draws into that.
fn hdr_join(v) then
  use_program(scene_prog)
  set1(hdr_u[0], 0)
  set3(hdr_u[1], 1, 1, 0)
  gl_i("glDisable", 3042)
  gl_i("glDepthFunc", 519)
  SCREEN_FB = v.one[0]
  SCREEN_MANY = false
  gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
  for q in [[29, 1], [30, 2]] then
    gl_i("glActiveTexture", 33984 + q[0])
    gl_ii("glBindTexture", 37120, v.many[q[1]])
  end
  bind_texture(24, 0)                          # it is drawn into now
  bind_texture(25, 0)
  use_program(finish_prog)
  set1(finish_at("uMode"), 0)
  set3(finish_at("uSize"), v.w, v.h, v.samples)
  set3(finish_at("uGive"), setting("exposure"), 0, 0)
  bind_texture(0, 0)
  screen_quad()
  gl_i("glDepthFunc", 513)
end
# From light to the window. x, y: where the view lies in it.
fn hdr_finish(v, x, y) then
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  gl_i("glDisable", 3089)
  bind_texture(0, v.one[1])
  gl_i("glGenerateMipmap", 3553)               # rough surfaces mirror the smaller sizes, and the eyes measure them
  use_program(finish_prog)
  set1(finish_at("exposure"), setting("exposure"))
  set1(finish_at("tone_curve"), index_in(setting_named("tone_curve").options, setting("tone_curve")))
  # the eyes
  var pace = 1.0
  if v.clock >= 0 then
    pace = 1 - 2.718282 ^ (-2.2 * clamp(scene_time - v.clock, 0, 1))
    if scene_time < v.clock then
      pace = 1.0
    end
  end
  v.clock = scene_time
  bind_texture(28, v.eyes[v.turn])
  v.turn = 1 - v.turn
  finish_into(v.eyes[v.turn], 1, 1)
  set3(finish_at("uTint"), pace, 0, 0)
  finish_pass(3, v.one[1], v.w, v.h, EYES[0], EYES[1], EYES[2])
  bind_texture(28, v.eyes[v.turn])
  # bloom: down through all sizes and up again
  var strong = world.bloom * BLOOM_TIMES * BLOOM_ON
  var n = len_of(v.blooms)
  if strong > 0 and n > 1 then
    var from = [v.one[1], v.w, v.h]
    for i in range(0, n) then
      var b = v.blooms[i]
      finish_into(b[0], b[1], b[2])
      finish_pass(1, from[0], from[1], from[2], i == 0, 0, 0)
      from = b
    end
    gl_i("glEnable", 3042)
    call(gl, "glBlendColor", [V, F, F, F, F], [0, 0, 0, 0.62])
    gl_ii("glBlendFunc", 32771, 32772)
    for i in range(0, n - 1) then
      var k = n - 2 - i
      var b = v.blooms[k]
      finish_into(b[0], b[1], b[2])
      finish_pass(2, v.blooms[k + 1][0], v.blooms[k + 1][1], v.blooms[k + 1][2], BLOOM_WIDE, 1, 0)
    end
    gl_i("glDisable", 3042)
    gl_ii("glBlendFunc", 770, 771)
    bind_texture(26, v.blooms[0][0])
  end
  # colours of the screen, then clean edges and the window. The depth goes along: what is drawn over the scene needs it
  finish_into(v.flat, v.w, v.h)
  set3(finish_at("uTint"), BLOOM_TINT[0], BLOOM_TINT[1], BLOOM_TINT[2])
  finish_pass(4, v.one[1], v.w, v.h, clamp(strong * 0.24 * (n > 1), 0, 0.9), 0, 0)
  SCREEN_FB = 0
  hdr_now = null
  gl_ii("glBindFramebuffer", 36160, 0)
  call(gl, "glViewport", [V, I, I, I, I], [x, y, v.w, v.h])
  call(gl, "glScissor", [V, I, I, I, I], [x, y, v.w, v.h])
  gl_i("glEnable", 3089)
  gl_i("glEnable", 2929)
  gl_i("glDepthFunc", 519)
  bind_texture(26, v.one[2])
  finish_pass(5, v.flat, v.w, v.h, 0.35, 0, 0)
  gl_i("glDepthFunc", 513)
  bind_texture(24, v.one[1])
  bind_texture(25, v.one[2])
  gl_i("glActiveTexture", 33984)
  gl_i("glUseProgram", 0)
end
