# Post Processing Volumes: what a camera sees of them, blended, and the pass for focus, motion blur and color.
# Nothing here costs time while a scene has no volume: post_things is empty then.
import "./components/post_volume.arc"

var post_things = []             # [thing, component], see look_for_marks() in decals.arc
# The mixed values: 0 bloom, 1 where bloom begins, 2 dark corners, 3 grain, 4 fringe, 5 blur out of focus, 6 its distance,
# 7 its range, 8 motion blur, 9 exposure, 10 contrast, 11 saturation, 12 temperature, 13 magenta, 14 lift, 15 gamma, 16 gain,
# 17-19 color of the shadows, 20-22 color of the highlights
var POST_PLAIN = [0.0, 0.8, 0.0, 0.0, 0.0, 0.0, 5.0, 2.0, 0.0, 0.0, 1.0, 1.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0]
var POST_READY = [
  ["cinema", [[0, 0.45], [1, 0.82], [2, 0.45], [3, 0.03], [10, 1.12], [11, 0.95], [17, 0.80], [18, 0.98], [19, 1.15], [20, 1.05], [21, 1.0], [22, 0.92]]],
  ["horror", [[2, 0.95], [3, 0.12], [4, 0.35], [9, -0.35], [10, 1.18], [11, 0.45], [12, -0.12], [13, -0.10], [17, 0.80], [18, 1.05], [19, 1.0]]],
  ["dream", [[0, 0.65], [1, 0.78], [2, 0.15], [5, 0.6], [6, 6.0], [7, 6.0], [9, 0.25], [10, 0.88], [11, 1.12], [12, 0.08], [13, 0.12], [14, 0.05]]],
  ["old film", [[2, 0.8], [3, 0.22], [4, 0.25], [10, 1.15], [11, 0.12], [12, 0.45], [14, 0.04], [16, 0.95]]],
  ["noir", [[2, 0.75], [3, 0.10], [10, 1.4], [11, 0.0], [15, 0.92]]],
  ["warm evening", [[0, 0.45], [1, 0.82], [2, 0.3], [9, 0.1], [11, 1.12], [12, 0.38], [17, 1.05], [18, 0.92], [19, 1.05]]],
  ["cold night", [[2, 0.5], [9, -0.7], [10, 1.08], [11, 0.65], [12, -0.5], [20, 0.9], [21, 0.98], [22, 1.1]]],
  ["neon", [[0, 0.7], [1, 0.82], [2, 0.4], [4, 0.5], [10, 1.15], [11, 1.4], [13, 0.15], [17, 0.9], [18, 0.75], [19, 1.35]]]
]
fn post_ready(name) then
  for r in POST_READY then
    if r[0] == name then
      return r[1]
    end
  end
  return []
end
# What a volume switches on: [number of the value, value]. b: its script object.
fn post_values(b, cam) then
  var out = with_all([], post_ready(b.ready_look))
  if b.use_bloom then
    out = with_all(out, [[0, b.bloom], [1, b.bloom_from]])
  end
  if b.use_vignette then
    append_list(out, [2, b.vignette])
  end
  if b.use_grain then
    append_list(out, [3, b.grain])
  end
  if b.use_fringe then
    append_list(out, [4, b.fringe])
  end
  if b.use_focus then
    var far = b.focus_distance
    if b.focus_on != "" then
      var o = post_target(b.focus_on)
      if o != null then
        var m = axes(cam.rx, cam.ry, cam.rz)
        far = 0 - dot([o.x - cam.x, o.y - cam.y, o.z - cam.z], m[2])
      end
    end
    out = with_all(out, [[5, b.focus_blur], [6, clamp(far, 0.05, 600)], [7, b.focus_range]])
  end
  if b.use_motion_blur then
    append_list(out, [8, b.motion_blur])
  end
  if b.use_color then
    var s = b.shadows_color
    var l = b.highlights_color
    out = with_all(out, [[9, b.exposure], [10, b.contrast], [11, b.saturation], [12, b.temperature], [13, b.green_magenta], [14, b.lift], [15, clamp(b.gamma, 0.1, 10)], [16, b.gain], [17, s[0]], [18, s[1]], [19, s[2]], [20, l[0]], [21, l[1]], [22, l[2]]])
  end
  return out
end
fn post_target(name) then
  for t in things then
    if t.name == name and t.on then
      return t
    end
  end
  return null
end
# In the editor components are only text, so a script object is filled with it.
fn text_number(p, name, usual) then
  var v = val_of(p, name, null)
  if v == null then
    return usual + 0.0
  end
  return to_float(v)
end
fn text_switch(p, name, usual) then
  return val_of(p, name, ["false", "true"][usual]) == "true"
end
fn text_color(p, name) then
  return read_numbers(val_of(p, name, "1,1,1"))
end
fn post_from_text(p) then
  var b = PartPostVolume()
  b.ready_look = val_of(p, "ready_look", b.ready_look)
  b.everywhere = text_switch(p, "everywhere", b.everywhere)
  b.width = text_number(p, "width", b.width)
  b.height = text_number(p, "height", b.height)
  b.depth = text_number(p, "depth", b.depth)
  b.blend_distance = text_number(p, "blend_distance", b.blend_distance)
  b.strength = text_number(p, "strength", b.strength)
  b.priority = text_number(p, "priority", b.priority)
  b.use_bloom = text_switch(p, "use_bloom", b.use_bloom)
  b.bloom = text_number(p, "bloom", b.bloom)
  b.bloom_from = text_number(p, "bloom_from", b.bloom_from)
  b.use_vignette = text_switch(p, "use_vignette", b.use_vignette)
  b.vignette = text_number(p, "vignette", b.vignette)
  b.use_grain = text_switch(p, "use_grain", b.use_grain)
  b.grain = text_number(p, "grain", b.grain)
  b.use_fringe = text_switch(p, "use_fringe", b.use_fringe)
  b.fringe = text_number(p, "fringe", b.fringe)
  b.use_focus = text_switch(p, "use_focus", b.use_focus)
  b.focus_distance = text_number(p, "focus_distance", b.focus_distance)
  b.focus_on = val_of(p, "focus_on", b.focus_on)
  b.focus_range = text_number(p, "focus_range", b.focus_range)
  b.focus_blur = text_number(p, "focus_blur", b.focus_blur)
  b.use_motion_blur = text_switch(p, "use_motion_blur", b.use_motion_blur)
  b.motion_blur = text_number(p, "motion_blur", b.motion_blur)
  b.use_color = text_switch(p, "use_color", b.use_color)
  b.exposure = text_number(p, "exposure", b.exposure)
  b.contrast = text_number(p, "contrast", b.contrast)
  b.saturation = text_number(p, "saturation", b.saturation)
  b.temperature = text_number(p, "temperature", b.temperature)
  b.green_magenta = text_number(p, "green_magenta", b.green_magenta)
  b.lift = text_number(p, "lift", b.lift)
  b.gamma = text_number(p, "gamma", b.gamma)
  b.gain = text_number(p, "gain", b.gain)
  b.shadows_color = text_color(p, "shadows_color")
  b.highlights_color = text_color(p, "highlights_color")
  return b
end
# How much of a volume the camera gets, 0 to 1. The box turns with its object.
fn post_share(t, b, cam) then
  if b.everywhere then
    return clamp(b.strength, 0, 1)
  end
  var m = axes(t.rx, t.ry, t.rz)
  var rel = [cam.x - t.x, cam.y - t.y, cam.z - t.z]
  var half = [b.width / 2.0, b.height / 2.0, b.depth / 2.0]
  var far = 0.0
  for i in [0, 1, 2] then
    far = far + clamp(abs(dot(rel, m[i])) - half[i], 0, 1000000) ^ 2
  end
  far = far ^ 0.5
  if far == 0 then
    return clamp(b.strength, 0, 1)
  end
  return clamp(b.strength, 0, 1) * clamp(1 - far / clamp(b.blend_distance, 0.001, 1000000), 0, 1)
end
# All volumes this camera sees, mixed into one list of values, or null when there are none.
fn post_mix(cam) then
  var hits = []                    # [priority, share, component object, component], the lowest priority first
  for q in post_things then
    if q[0].on and q[1].on and not q[0].gone then
      var b = q[1].brain
      if b == null then
        b = post_from_text(q[1])
      end
      var share = post_share(q[0], b, cam)
      if share > 0 then
        append_list(hits, [b.priority, share, b])
        var i = len_of(hits) - 1
        while i > 0 then
          if hits[i - 1][0] <= hits[i][0] then
            break
          end
          var one = hits[i]
          hits[i] = hits[i - 1]
          hits[i - 1] = one
          i = i - 1
        end
      end
    end
  end
  if len_of(hits) == 0 then
    return null
  end
  var mix = with_all([], POST_PLAIN)
  mix[0] = world.bloom + 0.0
  mix[1] = BLOOM_FROM
  if LOOK != null then
    mix[2] = LOOK[4]
    mix[3] = LOOK[5]
    mix[4] = LOOK[6]
  end
  for h in hits then
    var sharp = mix[5] == 0        # nothing is out of focus yet, so there is no distance to come from
    for v in post_values(h[2], cam) then
      var i = v[0]
      if sharp and (i == 6 or i == 7) then
        mix[i] = v[1]
      else
        mix[i] = mix[i] + (v[1] - mix[i]) * h[1]
      end
    end
  end
  return mix
end
# Puts the mixed values where bloom() and post_effects() look for them. Gives back what was there.
fn post_on(mix, cam) then
  var was = [world.bloom, BLOOM_FROM, LOOK]
  world.bloom = mix[0]
  if cam.shape != "camera" then
    if not setting("view_bloom") then
      world.bloom = 0.0
    end
  end
  BLOOM_FROM = mix[1]
  var l = LOOK
  if l == null and mix[2] + mix[3] + mix[4] > 0 then
    l = [1.0, 1.0, 1.0, [1, 1, 1], 0.0, 0.0, 0.0]
  end
  if l != null then
    LOOK = [l[0], l[1], l[2], l[3], mix[2], mix[3], mix[4]]
  end
  return was
end
fn post_off(was) then
  world.bloom = was[0]
  BLOOM_FROM = was[1]
  LOOK = was[2]
end

# ---- the depth of the picture so far, as a texture ----
var deep_tex = 0
fn copy_depth(vx, vy, vw, vh) then       # stays on unit 8, where scene.frag looks for it
  if deep_tex == 0 then
    deep_tex = gen("glGenTextures")
  end
  bind_texture(8, deep_tex)
  copy_screen(deep_tex, 33190, vx, vy, vw, vh)
  tex_filter(9728, 9728)
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 34892, 0])
  gl_i("glActiveTexture", 33984)
end

# ---- focus, motion blur and color ----
var lens_prog = 0
var lens_u = []
var LENS_NAMES = ["uMode", "uOpen", "uFocus", "uSize", "uRight", "uUp", "uBack", "uOldRight", "uOldUp", "uOldBack", "uMoved", "uOldOpen", "uLight", "uGreen", "uDark", "uBright", "uLift"]
var lens_tex = []                # the picture, and two of half its size: with the blur of every place, and blurred
var lens_fb = 0
var lens_last = []               # [vx, vy, vw, vh, camera], where every view looked from the last time
fn lens_v(name, v) then
  set3(lens_u[index_in(LENS_NAMES, name)], v[0], v[1], v[2])
end
fn lens_was(vx, vy, vw, vh, now) then
  for l in lens_last then
    if l[0] == vx and l[1] == vy and l[2] == vw and l[3] == vh then
      var old = l[4]
      l[4] = now
      return old
    end
  end
  if len_of(lens_last) > 7 then
    lens_last = []
  end
  append_list(lens_last, [vx, vy, vw, vh, now])
  return now
end
fn lens(mix, cam, m, wide, high, vx, vy, vw, vh) then
  var focus = mix[5] > 0.01 and not flat_now
  var moving = mix[8] > 0.01 and not flat_now
  var old = null
  if moving then
    old = lens_was(vx, vy, vw, vh, [[cam.x, cam.y, cam.z], m, wide, high])
    var gone = [cam.x - old[0][0], cam.y - old[0][1], cam.z - old[0][2]]
    if dot(gone, gone) > 9 or dot(m[2], old[1][2]) < 0.5 then       # a cut or a jump, not a movement
      moving = false
    end
  end
  var colored = false
  for i in range(9, 23) then
    if mix[i] != POST_PLAIN[i] then
      colored = true
    end
  end
  if not focus and not moving and not colored then
    return 0
  end
  if lens_prog == 0 then
    lens_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/lens.frag")
    for n in LENS_NAMES then
      append_list(lens_u, uniform(lens_prog, n))
    end
    lens_fb = gen("glGenFramebuffers")
    lens_tex = [gen("glGenTextures"), gen("glGenTextures"), gen("glGenTextures")]
    use_program(lens_prog)
    gl_ii("glUniform1i", uniform(lens_prog, "uDepth"), 8)
    gl_ii("glUniform1i", uniform(lens_prog, "uSoft"), 9)
  end
  if focus or moving then
    copy_depth(vx, vy, vw, vh)
  end
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  bind_texture(0, lens_tex[0])
  copy_screen(lens_tex[0], 32849, vx, vy, vw, vh)
  tex_filter(9729, 9729)
  use_program(lens_prog)
  lens_v("uOpen", [wide, high, 0])
  lens_v("uFocus", [mix[6], mix[7], [0.0, mix[5]][focus]])
  lens_v("uSize", [vw, vh, 0.02 * vh])
  if focus then
    var w = half_of(vw)
    var h = half_of(vh)
    gl_i("glDisable", 3089)
    for i in [1, 2] then
      bind_texture(9, lens_tex[i])
      tex_image(lens_tex[i], 32856, w, h, 6408, 5121, null)
      tex_filter(9729, 9729)
    end
    bind_framebuffer(lens_fb, w, h)
    lens_v("uMode", [0, 0, 0])
    attach_texture(36064, lens_tex[1])
    bind_texture(9, 0)
    screen_quad()
    lens_v("uMode", [1, 0, 0])
    attach_texture(36064, lens_tex[2])
    bind_texture(9, lens_tex[1])
    screen_quad()
    bind_texture(9, lens_tex[2])
    gl_i("glActiveTexture", 33984)
    gl_ii("glBindFramebuffer", 36160, SCREEN_FB)
    call(gl, "glViewport", [V, I, I, I, I], [vx, vy, vw, vh])
    gl_i("glEnable", 3089)
  end
  lens_v("uMode", [2, [0.0, mix[8]][moving], 0])
  if moving then
    lens_v("uRight", m[0])
    lens_v("uUp", m[1])
    lens_v("uBack", m[2])
    lens_v("uOldRight", old[1][0])
    lens_v("uOldUp", old[1][1])
    lens_v("uOldBack", old[1][2])
    lens_v("uMoved", [cam.x - old[0][0], cam.y - old[0][1], cam.z - old[0][2]])
    lens_v("uOldOpen", [old[2], old[3], 0])
  end
  lens_v("uLight", [2 ^ mix[9], mix[10], mix[11]])
  lens_v("uGreen", [mix[12], mix[13], 0])
  lens_v("uLift", [mix[14], 1 / mix[15], mix[16]])
  lens_v("uDark", [mix[17], mix[18], mix[19]])
  lens_v("uBright", [mix[20], mix[21], mix[22]])
  screen_quad()
  gl_i("glEnable", 2929)
  gl_i("glUseProgram", 0)
end
