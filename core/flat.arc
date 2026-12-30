# 2D: cameras without perspective, sprites in layers, parallax, lamps and shadows for them, water and trails.
# Everything lies in the plane of X and Y and looks towards +Z. Only used through render.arc.
# Sprites are drawn after all solid 3D things, in the order of their layers and in as few steps as possible.
# Files *.frames say how a picture is cut and which movements it has, see the lower half.

# ---- cameras without perspective ----
# A camera with the look "flat": sy = metres from top to bottom, sx = zoom, sz = rows of big pixels (1 = off).
var FLAT_FAR = 10000.0           # what is seen is chosen from so far away: from there everything looks flat
var flat_now = false             # the picture being drawn has no perspective
var flat_back = 0.0              # how much further away the eye that chooses is
fn is_flat(cam) then
  return cam.look == "flat"
end
fn flat_half(cam) then           # metres from the middle to the upper edge
  return clamp(cam.sy, 0.01, 100000) * cam.sx * 0.5 * FLAT_WIDER
end
var FLAT_WIDER = 1.0             # Big Pixels show a little more, so that every pixel stays square
fn copy_eye(cam, by) then        # the same camera, moved backwards
  var m = axes(cam.rx, cam.ry, cam.rz)
  var e = Thing()
  e.shape = cam.shape
  e.look = cam.look
  e.x = cam.x + m[2][0] * by
  e.y = cam.y + m[2][1] * by
  e.z = cam.z + m[2][2] * by
  e.rx = cam.rx
  e.ry = cam.ry
  e.rz = cam.rz
  e.sx = cam.sx
  e.sy = cam.sy
  e.sz = cam.sz
  return e
end
# [the camera itself, the one that chooses, how far that one opens per metre, where the picture begins]
# The camera of the editor's 2D view already stands far away, so that all its tools work as they are.
fn flat_eyes(cam) then
  if cam.shape == "camera" then
    return [cam, copy_eye(cam, FLAT_FAR), flat_half(cam) / FLAT_FAR, 0.05]
  end
  return [copy_eye(cam, 20 - FLAT_FAR), cam, VIEW_TAN, -280.0]
end
fn flat_projection(half, wide, from) then
  call(gl, "glOrtho", [V, D, D, D, D, D, D], [0 - wide, wide, 0 - half, half, from, from + 600.0])
end
# How far a view opens to the top and to the side at this distance, in metres. For cameras of both kinds.
fn view_opens(cam, far) then
  if is_flat(cam) then
    return flat_half(cam)
  end
  return HALF_TAN * cam.sx * far
end
# The ray under a place of the picture, a and b from -1 to 1 (b upwards, a in halves of the height): [x, y, z, dx, dy, dz]
fn view_ray(cam, a, b) then
  var m = axes(cam.rx, cam.ry, cam.rz)
  if is_flat(cam) then
    var k = flat_half(cam)
    a = a * k
    b = b * k
    return [cam.x + m[0][0] * a + m[1][0] * b, cam.y + m[0][1] * a + m[1][1] * b, cam.z + m[0][2] * a + m[1][2] * b, 0 - m[2][0], 0 - m[2][1], 0 - m[2][2]]
  end
  a = a * HALF_TAN * cam.sx
  b = b * HALF_TAN * cam.sx
  return [cam.x, cam.y, cam.z, m[0][0] * a + m[1][0] * b - m[2][0], m[0][1] * a + m[1][1] * b - m[2][1], m[0][2] * a + m[1][2] * b - m[2][2]]
end

# ---- what is drawn ----
class FlatItem
  var t = null                   # the thing
  var s = null                   # its values: the running component, or a FlatLook in the editor
  var kind = ""                  # sprite, map, water, trail, effect
  var way = null                 # the values of its Parallax, or null
  var slot = -1                  # its place in the table on the card
  var key = -1.0                 # changes with everything the card has to know
  var spot = -1.0                # the same for its place alone, which is quicker to send
  var order = -1.0
  var place = 0                  # among the others, decides between equals
  var layer = ""
  var base = 0.0
  var by_height = 0
  var picture = ""
  var part = ""
  var bump_name = ""
  var pic = null                 # FlatPic
  var cell = 0
  var bump = 0
  var seen = 0                   # the turn it was found in, for the editor
  var texts = []                 # the editor's values as text
  var texts2 = []                # the edges of a light blocker
end
class FlatLook                   # the values of a component in the editor
  var picture = ""
  var part = "0"
  var pixels = 32.0
  var pivot = "middle"
  var flip_x = false
  var flip_y = false
  var color = [1.0, 1.0, 1.0]
  var alpha = 1.0
  var layer = "Main"
  var order = 0.0
  var light = "all"
  var glow = 0.0
  var flash = 0.0
  var normal_map = ""
  var repeat_x = 1.0
  var repeat_y = 1.0
  var move_x = 0.5               # parallax
  var move_y = 0.5
  var endless_x = false
  var endless_y = false
  var drift_x = 0.0
  var drift_y = 0.0
  var strength = 1.0             # lamps, mood and dark areas
  var reach = 6.0
  var soft = 1.0
  var angle = 360.0
  var edge = 20.0
  var shadows = true
  var shadow_soft = 0.5
  var soak = 0.6
  var haze = 0.0
  var flicker = 0.0
  var front = 1.5
  var darkness = 0.8
  var shape = "auto"
  var deep_color = [0.05, 0.2, 0.3]      # water
  var waves = 0.12
  var wave_speed = 1.0
  var mirror = 0.4
  var foam = 0.6
  var rings = []
  var points = []
  var on = true
end
var FLAT_KINDS = [["sprite", "sprite"], ["flat_layer", "map"], ["water_2d", "water"], ["trail_2d", "trail"]]
var flat_items = []              # in the order they are drawn
var flat_lamps = []              # the same class, for lamp_2d
var flat_moods = []              # mood_2d
var flat_darks = []              # dark_area
var flat_walls = []              # light_blocker
var flat_live = false            # the game registers its components, the editor looks for them before every picture
var flat_mixed = true            # the order has to be worked out again
var flat_runs = []               # what is drawn together: [first, how many, item]
var flat_free = []               # places in the table that are free
var flat_slots = 0
var flat_layers = []             # names, the first one lies at the back
var flat_heights = []            # those where the lower thing covers the higher one
var flat_order_n = 0
var flat_turn = 0
var flat_ms = 0.0
fn flat_reset() then             # a new scene of the game
  flat_items = []
  flat_lamps = []
  flat_moods = []
  flat_darks = []
  flat_walls = []
  flat_free = []
  flat_slots = 0
  flat_mixed = true
  flat_live = true
end
fn read_flat_layers() then
  flat_layers = []
  for n in split_string(setting("layers_2d"), ",") then
    if trim(n) != "" then
      append_list(flat_layers, trim(n))
    end
  end
  flat_heights = []
  for n in split_string(setting("layers_by_height"), ",") then
    append_list(flat_heights, trim(n))
  end
  for f in flat_items then
    f.layer = ""
  end
end
fn flat_add(t, s, kind) then     # called by the start of the components
  var own = null
  if kind == "sprite" then
    own = part_of(t, "sprite")
    if own.flat != null and own.brain != null then             # its collider has asked for it already
      return own.flat
    end
  end
  var f = FlatItem()
  if own != null then
    own.flat = f
  end
  f.t = t
  f.s = s
  f.kind = kind
  f.place = t.id * 10 + len_of(t.parts)
  if kind == "lamp" then
    append_list(flat_lamps, f)
  elif kind == "mood" then
    append_list(flat_moods, f)
  elif kind == "dark" then
    append_list(flat_darks, f)
  elif kind == "wall" then
    append_list(flat_walls, f)
  else
    if kind == "map" and tiles_of(t) == null then
      f.kind = "effect"
    end
    if f.kind != "sprite" then
      t.flat = f                 # the usual drawing leaves it out
    end
    var par = part_of(t, "parallax")
    if par != null then
      f.way = par.brain
    end
    append_list(flat_items, f)
    flat_mixed = true
  end
  return f
end
fn flat_drop(f) then
  if f.slot >= 0 then
    append_list(flat_free, f.slot)
    f.slot = -1
  end
  if f.kind != "sprite" then
    f.t.flat = null
  end
  flat_mixed = true
end
fn flat_of(t) then               # what draws the sprite of a thing, or null
  var p = part_of(t, "sprite")
  if p == null then
    return null
  end
  if p.flat == null and p.brain != null then   # colliders are made before the components start
    flat_add(t, p.brain, "sprite")
  end
  return p.flat
end
fn flat_left(list) then          # without those whose thing is gone
  var gone = false
  for f in list then
    if f.t.gone then
      gone = true
      break
    end
  end
  if not gone then
    return list
  end
  var out = []
  for f in list then
    if f.t.gone then
      flat_drop(f)
    else
      append_list(out, f)
    end
  end
  return out
end

# ---- in the editor: the values stand in the scene as text ----
fn flat_text(p, name, usual) then
  for v in p.vals then
    if v != null then
      if v[0] == name then
        return v[1]
      end
    end
  end
  return usual
end
fn flat_number(p, name, usual) then
  for v in p.vals then
    if v[0] == name then
      return file_number(v[1])
    end
  end
  return usual
end
fn flat_yes(p, name, usual) then
  for v in p.vals then
    if v[0] == name then
      return v[1] == "true"
    end
  end
  return usual
end
fn flat_color(p, name, usual) then
  for v in p.vals then
    if v[0] == name then
      var out = []
      for w in split_string(v[1] + ",0,0", ",") then
        append_list(out, file_number(w))
      end
      return out
    end
  end
  return usual
end
fn flat_read(p, s) then          # fills a FlatLook
  s.picture = flat_text(p, "picture", "")
  s.part = flat_text(p, "part", "0")
  s.pixels = flat_number(p, "pixels", 32.0)
  s.pivot = flat_text(p, "pivot", "middle")
  s.flip_x = flat_yes(p, "flip_x", false)
  s.flip_y = flat_yes(p, "flip_y", false)
  s.alpha = flat_number(p, "alpha", [1.0, 0.75][p.kind == "water_2d"])
  s.layer = flat_text(p, "layer", ["Main", "Front"][p.kind == "water_2d"])
  s.order = flat_number(p, "order", 0.0)
  s.light = flat_text(p, "light", "all")
  s.glow = flat_number(p, "glow", 0.0)
  s.normal_map = flat_text(p, "normal_map", "")
  s.repeat_x = flat_number(p, "repeat_x", 1.0)
  s.repeat_y = flat_number(p, "repeat_y", 1.0)
  if p.kind == "parallax" then
    s.move_x = flat_number(p, "move_x", 0.5)
    s.move_y = flat_number(p, "move_y", 0.5)
    s.endless_x = flat_yes(p, "endless_x", true)
    s.endless_y = flat_yes(p, "endless_y", false)
    s.drift_x = flat_number(p, "drift_x", 0.0)
    s.drift_y = flat_number(p, "drift_y", 0.0)
  elif p.kind == "lamp_2d" then
    s.color = flat_color(p, "color", [1.0, 0.85, 0.6])
    s.strength = flat_number(p, "strength", 1.0)
    s.reach = flat_number(p, "reach", 6.0)
    s.soft = flat_number(p, "soft", 1.0)
    s.angle = flat_number(p, "angle", 360.0)
    s.edge = flat_number(p, "edge", 20.0)
    s.shadows = flat_yes(p, "shadows", true)
    s.shadow_soft = flat_number(p, "shadow_soft", 0.5)
    s.soak = flat_number(p, "soak", 0.6)
    s.haze = flat_number(p, "haze", 0.0)
    s.flicker = flat_number(p, "flicker", 0.0)
    s.front = flat_number(p, "front", 1.5)
    s.on = flat_yes(p, "at_start", true)
  elif p.kind == "mood_2d" then
    s.color = flat_color(p, "color", [0.45, 0.5, 0.75])
    s.strength = flat_number(p, "strength", 0.6)
  elif p.kind == "dark_area" then
    s.darkness = flat_number(p, "darkness", 0.8)
    s.soft = flat_number(p, "soft", 1.0)
  elif p.kind == "light_blocker" then
    s.shape = flat_text(p, "shape", "auto")
  elif p.kind == "water_2d" then
    s.color = flat_color(p, "color", [0.25, 0.6, 0.7])
    s.deep_color = flat_color(p, "deep_color", [0.05, 0.2, 0.3])
    s.waves = flat_number(p, "waves", 0.12)
    s.wave_speed = flat_number(p, "wave_speed", 1.0)
    s.mirror = flat_number(p, "mirror", 0.4)
    s.foam = flat_number(p, "foam", 0.6)
  else
    s.color = flat_color(p, "color", [1.0, 1.0, 1.0])
  end
end
fn flat_same_vals(a, b) then
  var n = len_of(a)
  if n != len_of(b) then
    return false
  end
  for i in range(0, n) then
    if a[i][1] != b[i][1] or a[i][0] != b[i][0] then
      return false
    end
  end
  return true
end
fn flat_seek(p, t, kind) then    # the item of a component, kept in the component
  var f = p.flat
  if f == null then
    f = flat_add(t, FlatLook(), kind)
    f.texts = null
    p.flat = f
  end
  if f.texts == null then
    f.texts = [["", ""]]
  end
  if not flat_same_vals(p.vals, f.texts) then
    flat_read(p, f.s)
    f.texts = []
    for v in p.vals then
      append_list(f.texts, [v[0], v[1]])
    end
    f.key = -1.0
    f.part = "?"
  end
  f.seen = flat_turn
  return f
end
fn flat_look_round() then        # the editor: which of these components are there now?
  flat_turn = flat_turn + 1
  for t in things then
    for p in t.parts then
      var k = p.kind
      if k == "sprite" or k == "flat_layer" or k == "water_2d" or k == "trail_2d" then
        if p.on and t.on then
          var f = flat_seek(p, t, FLAT_KINDS[index_in(["sprite", "flat_layer", "water_2d", "trail_2d"], k)][1])
          f.way = null
          if k == "sprite" and len_of(t.parts) > 1 then
            for q in t.parts then
              if q.kind == "parallax" and q.on then
                if q.flat == null then
                  q.flat = FlatItem()
                  q.flat.s = FlatLook()
                end
                flat_read(q, q.flat.s)
                f.way = q.flat.s
              end
            end
          end
        end
      elif k == "lamp_2d" or k == "mood_2d" or k == "dark_area" or k == "light_blocker" then
        if p.on and t.on then
          flat_seek(p, t, ["lamp", "mood", "dark", "wall"][index_in(["lamp_2d", "mood_2d", "dark_area", "light_blocker"], k)])
        end
      end
    end
  end
  flat_items = flat_found(flat_items)
  flat_lamps = flat_found(flat_lamps)
  flat_moods = flat_found(flat_moods)
  flat_darks = flat_found(flat_darks)
  flat_walls = flat_found(flat_walls)
end
fn flat_found(list) then
  var out = []
  for f in list then
    if f.seen == flat_turn then
      append_list(out, f)
    else
      for p in f.t.parts then
        if p.flat != null then
          if p.flat.place == f.place and p.flat.seen == f.seen and p.flat.kind == f.kind then
            p.flat = null
          end
        end
      end
      flat_drop(f)
    end
  end
  return out
end

# ---- pictures ----
class FlatPic                    # a picture with its parts and movements
  var name = ""
  var tex = 0                    # colours already multiplied with alpha, so soft edges have no dark rim
  var w = 1
  var h = 1
  var file = ""                  # the picture itself
  var pixels = 0.0               # per metre, 0 = the sprite says it
  var bump = ""
  var cells = []                 # [x, y, w, h, pivot x, pivot y, name], y from the top, pivot from the lower left
  var moves = []                 # FlatMove
  var version = 0
end
class FlatMove
  var name = ""
  var speed = 10.0               # pictures per second
  var loop = "loop"              # loop, once, back
  var frames = []                # numbers of parts
  var events = []                # [place in the movement, signal]
end
var flat_pics = []
var flat_texs = []               # [path, texture, w, h, filter]
var flat_soak = 0                # program that multiplies with alpha
var flat_fb = 0
fn flat_texture(file) then       # [texture, w, h]
  if file == "" then
    return [0, 1, 1]
  end
  var filter = mark_of(mark_name(file), "filter", "project")
  if filter == "project" then
    filter = ["crisp", "smooth"][SMOOTH_PICS != 0]
  end
  for s in flat_texs then
    if s[0] == file then
      if s[4] != filter then
        s[4] = filter
        flat_filter(s)
      end
      return [s[1], s[2], s[3]]
    end
  end
  var raw = tile_sheet(file)
  if raw[0] == 0 then
    append_list(flat_texs, [file, 0, 1, 1, filter])
    return [0, 1, 1]
  end
  if flat_soak == 0 then
    flat_soak = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/flat_soak.frag")
    flat_fb = gen("glGenFramebuffers")
  end
  gl_i("glPushAttrib", 1048575)
  call(gl, "glGetIntegerv", [V, I, P], [36006, size_buf])
  var back = int_at(size_buf)
  gl_i("glDisable", 2929)
  gl_i("glDisable", 3042)
  gl_i("glDisable", 3089)
  gl_i("glActiveTexture", 33984)
  var tex = gen("glGenTextures")
  tex_image(tex, 32856, raw[1], raw[2], 6408, 5121, null)
  tex_filter(9728, 9728)
  bind_framebuffer(flat_fb, raw[1], raw[2])
  attach_texture(36064, tex)
  gl_ii("glBindTexture", 3553, raw[0])
  tex_filter(9728, 9728)
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 33085, 0])
  var was = prog_now
  use_program(flat_soak)
  screen_quad()
  gl_ii("glBindFramebuffer", 36160, back)
  call(gl, "glPopAttrib", SIG_V, NONE)
  gl_i("glUseProgram", was)
  var s = [file, tex, raw[1], raw[2], filter]
  append_list(flat_texs, s)
  flat_filter(s)
  return [tex, raw[1], raw[2]]
end
fn flat_filter(s) then
  if s[1] == 0 then
    return 0
  end
  gl_i("glActiveTexture", 33984)
  gl_ii("glBindTexture", 3553, s[1])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 33085, 3])         # shortcut: 3 smaller versions, or neighbours on a sheet would run into each other
  if s[4] == "smooth" then
    tex_filter(9987, 9729)
  else
    tex_filter(9986, 9728)
  end
  call(gl, "glGenerateMipmap", [V, I], [3553])
end
fn flat_pic(name) then           # of a picture or a .frames file
  for p in flat_pics then
    if p.name == name then
      return p
    end
  end
  var p = FlatPic()
  p.name = name
  p.file = name
  if ends_with(name, ".frames") then
    read_frames(p, name)
  end
  append_list(flat_pics, p)
  flat_dress(p)
  return p
end
fn flat_dress(p) then            # the picture itself, and a cell for all of it when nothing is cut
  var tex = flat_texture(p.file)
  p.tex = tex[0]
  p.w = tex[1]
  p.h = tex[2]
  if len_of(p.cells) == 0 then
    append_list(p.cells, [0, 0, p.w, p.h, -1.0, -1.0, ""])
  end
  p.version = p.version + 1
  for f in flat_items then
    f.picture = "?"
  end
end
fn flat_forget(name) then        # a file has changed: read it again
  var left = []
  for s in flat_texs then
    if s[0] != name then
      append_list(left, s)
    end
  end
  flat_texs = left
  for p in flat_pics then
    if p.name == name or p.file == name then
      if ends_with(p.name, ".frames") then
        p.cells = []
        p.moves = []
        read_frames(p, p.name)
      else
        p.cells = []
      end
      flat_dress(p)
    end
  end
end

# ---- .frames files: how a picture is cut, and its movements ----
fn read_frames(p, name) then
  var path = asset_file("textures", name)
  if not exists(path) then
    print("Sprite file not found: " + name)
    p.file = ""
    return 0
  end
  frames_from(p, read_text(path))
end
fn rest_of(words, from) then     # the words from this one on, as one text again
  var out = []
  for i in range(from, len_of(words)) then
    append_list(out, words[i])
  end
  return join(out, " ")
end
fn frames_from(p, text) then
  p.cells = []
  p.moves = []
  p.file = ""
  p.bump = ""
  for line in split_string(join(split_string(text, "\r"), ""), "\n") then
    var w = split_string(line, " ")
    var n = len_of(w)
    if w[0] == "picture" then
      p.file = rest_of(w, 1)
    elif w[0] == "normal" then
      p.bump = rest_of(w, 1)
    elif w[0] == "pixels" and n > 1 then
      p.pixels = clamp(file_number(w[1]), 0.1, 10000)
    elif w[0] == "part" and n > 6 then
      var c = []
      for i in range(1, 7) then
        append_list(c, clamp(file_number(w[i]), -16000, 16000))
      end
      append_list(c, rest_of(w, 7))
      append_list(p.cells, c)
    elif w[0] == "move" and n > 4 then
      var m = FlatMove()
      m.speed = clamp(file_number(w[1]), 0, 240)
      m.loop = w[2]
      for q in split_string(w[3], ",") then
        if whole_number(q) then
          append_list(m.frames, to_int(q))
        end
      end
      m.name = rest_of(w, 4)
      append_list(p.moves, m)
    elif w[0] == "event" and n > 2 and len_of(p.moves) > 0 then
      append_list(p.moves[len_of(p.moves) - 1].events, [to_int(file_number(w[1])), rest_of(w, 2)])
    end
  end
  for m in p.moves then          # a number too high never stops a game
    var good = []
    for q in m.frames then
      if q < len_of(p.cells) then
        append_list(good, q)
      end
    end
    m.frames = good
  end
end
fn frames_text(p) then
  var out = ["arcade-frames 1", "picture " + p.file, "pixels " + num(p.pixels)]
  if p.bump != "" then
    append_list(out, "normal " + p.bump)
  end
  for c in p.cells then
    append_list(out, trim("part " + num(c[0]) + " " + num(c[1]) + " " + num(c[2]) + " " + num(c[3]) + " " + num(c[4]) + " " + num(c[5]) + " " + c[6]))
  end
  for m in p.moves then
    var list = []
    for q in m.frames then
      append_list(list, to_string(q))
    end
    append_list(out, "move " + num(m.speed) + " " + m.loop + " " + join(list, ",") + " " + m.name)
    for e in m.events then
      append_list(out, "event " + to_string(e[0]) + " " + e[1])
    end
  end
  return join(out, "\n") + "\n"
end
fn move_named(p, name) then
  for m in p.moves then
    if m.name == name then
      return m
    end
  end
  return null
end
# Which picture of a movement is seen after so many seconds: a place in m.frames.
fn move_place(m, secs) then
  var n = len_of(m.frames)
  if n < 2 then
    return 0
  end
  var i = to_int(secs * m.speed + 0.0001)
  if m.loop == "once" then
    return clamp(i, 0, n - 1)
  elif m.loop == "back" then     # there and back again
    var all = n * 2 - 2
    i = i - to_int(i / all) * all
    return [i, all - i][i >= n]
  end
  return i - to_int(i / n) * n
end
fn cell_named(p, part) then      # a number or the name of a part
  if typeof(part) != "string" then
    return to_int(clamp(part, 0, len_of(p.cells) - 1))
  end
  for i in range(0, len_of(p.cells)) then
    if p.cells[i][6] == part and part != "" then
      return i
    end
  end
  return to_int(clamp(file_number(part), 0, len_of(p.cells) - 1))
end
fn cell_2d(p, c, x, y, w, h, tint) then        # on the flat screen: a part of the picture, as large as it fits in there
  var k = w / clamp(c[2], 1, 100000)
  if c[3] * k > h then
    k = h / c[3]
  end
  var a = c[2] * k
  var b = c[3] * k
  cut_2d(p, c, x + (w - a) / 2, y + (h - b) / 2, a, b, tint)
end
fn cut_2d(p, c, x, y, w, h, tint) then
  gl_i("glEnable", 3553)
  gl_ii("glBindTexture", 3553, p.tex)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 1, 771)
  ink(tint, 1)
  begin_shape(QUADS)
  for q in [[0, 0], [1, 0], [1, 1], [0, 1]] then
    c_run(texcoord_f, SIG_FF, [(c[0] + q[0] * c[2]) / (p.w + 0.0), (c[1] + q[1] * c[3]) / (p.h + 0.0)])
    vertex(x + q[0] * w, y + q[1] * h, 0)
  end
  end_shape()
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 3553)
end
var PIVOTS = [["middle", 0.5, 0.5], ["bottom", 0.5, 0.0], ["top", 0.5, 1.0], ["left", 0.0, 0.5], ["right", 1.0, 0.5], ["lower left", 0.0, 0.0]]
fn pivot_of(f) then              # [x, y] from the lower left corner, 0 to 1
  var c = f.pic.cells[f.cell]
  if c[4] >= 0 then
    return [c[4], c[5]]
  end
  for p in PIVOTS then
    if p[0] == f.s.pivot then
      return [p[1], p[2]]
    end
  end
  return [0.5, 0.5]
end
fn sprite_size(f) then           # metres: width and height
  var c = f.pic.cells[f.cell]
  var k = 1.0 / clamp(f.s.pixels, 0.01, 100000)
  if f.pic.pixels > 0 then
    k = 1.0 / f.pic.pixels
  end
  return [c[2] * k * f.t.sx * clamp(f.s.repeat_x, 0.01, 60), c[3] * k * f.t.sy * clamp(f.s.repeat_y, 0.01, 60)]
end

# ---- the table on the card: 4 cells of 4 whole numbers for every sprite ----
var flat_prog = 0
var flat_u = []
var FLAT_NAMES = ["uMode", "uFirst", "uPicSize", "uPlain", "uHasBump", "uLit", "uView", "uClock", "uWater", "uWaterMore", "uShallow", "uDeepInk", "uInkAll", "uHasWay"]
var flat_table = 0               # texture with the numbers
var flat_orders = 0              # texture with the order
var flat_mem = null
var flat_order_mem = null
var flat_room = 0                # sprites there is room for
var flat_low = 1000000           # rows of the table that have to be sent
var flat_high = -1
var flat_white = 0
var swprintf_f = __dl_sym(libc, "swprintf")
var SIG_CELLS = [I, P, I, P, I, I, I, I, I, I, I, I, I, I, I, I, I, I, I, I]
var SIG_SPRITE = [I, P, I, P, I, I, I, I, I, I, I, I, I, I, I, I, I, I, I]
var SIG_PLACE = [I, P, I, P, I, I, I]
var cells_form = null            # shortcut: swprintf with 16 times %lc writes 16 whole numbers at once, needs glibc
var sprite_form = null           # and a 0 behind them, so of the 16 numbers of a sprite the 4th and the 16th stay empty
var place_form = null
fn flat_setup() then
  flat_prog = make_program(ROOT + "/shaders/flat.vert", ROOT + "/shaders/flat.frag")
  use_program(flat_prog)
  for n in FLAT_NAMES then
    append_list(flat_u, uniform(flat_prog, n))
  end
  var unit = 20
  for n in ["uBump", "uLamp", "uMood", "uWay", "uTable", "uOrder", "uBehind"] then
    gl_ii("glUniform1i", uniform(flat_prog, n), unit)
    unit = unit + 1
  end
  cells_form = alloc(16 * 12 + 4)
  for i in range(0, 16) then
    put_int(offset(cells_form, i * 12), 37)
    put_int(offset(cells_form, i * 12 + 4), 108)
    put_int(offset(cells_form, i * 12 + 8), 99)
  end
  sprite_form = offset(cells_form, 12)
  place_form = offset(cells_form, 13 * 12)
  flat_table = gen("glGenTextures")
  flat_orders = gen("glGenTextures")
  flat_white = gen("glGenTextures")
  gl_i("glActiveTexture", 33984)
  put_int(size_buf2, -1)
  tex_image(flat_white, 32856, 1, 1, 6408, 5121, size_buf2)
  tex_filter(9728, 9728)
end
fn flat_more_room(n) then        # the table grows, everything is sent again
  var rows = 4
  while rows * 256 < n then
    rows = rows * 2
  end
  if flat_mem != null then
    call(libc, "free", [V, P], [flat_mem])
    call(libc, "free", [V, P], [flat_order_mem])
  end
  flat_room = rows * 256
  flat_mem = alloc(rows * 1024 * 16 + 64)
  flat_order_mem = alloc(flat_room * 4 + 128)
  gl_i("glActiveTexture", 33984 + 24)
  tex_image(flat_table, 36226, 1024, rows, 36249, 5124, flat_mem)
  tex_filter(9728, 9728)
  gl_i("glActiveTexture", 33984 + 25)
  tex_image(flat_orders, 33333, 256, rows, 36244, 5124, flat_order_mem)
  tex_filter(9728, 9728)
  for f in flat_items then
    f.key = -1.0
  end
  flat_mixed = true
end
fn flat_dress_item(f) then       # the picture, its part and the normal map
  var s = f.s
  f.picture = s.picture
  f.part = s.part
  f.bump_name = s.normal_map
  f.pic = flat_pic(s.picture)
  f.cell = cell_named(f.pic, s.part)
  f.key = -1.0
  var b = s.normal_map
  if b == "" then
    b = f.pic.bump
  end
  f.bump = 0
  if b != "" then
    f.bump = flat_texture(b)[0]
  end
  flat_mixed = true
end
fn flat_layer_number(name) then  # an unknown layer counts as Main
  var i = index_in(flat_layers, name)
  if i < 0 then
    i = clamp(index_in(flat_layers, "Main"), 0, 100)
  end
  return i
end
fn flat_write(f, x, y, copies, off, seen) then
  var s = f.s
  var t = f.t
  var c = f.pic.cells[f.cell]
  var k = 10000.0 / clamp(s.pixels, 0.01, 100000)
  if f.pic.pixels > 0 then
    k = 10000.0 / f.pic.pixels
  end
  var p = pivot_of(f)
  var nx = clamp(s.repeat_x, 0.01, 60)
  var ny = clamp(s.repeat_y, 0.01, 60)
  if copies != null then
    if copies[0] > 0 then
      nx = copies[0]
      p = [(p[0] + off[0]) / nx, p[1]]
    end
    if copies[1] > 0 then
      ny = copies[1]
      p = [p[0], (p[1] + off[1]) / ny]
    end
  end
  var a = clamp(s.alpha, 0, 1) * 127 * seen + 0.5
  var ink = to_int(clamp(s.color[0], 0, 1) * 255 + 0.5) + to_int(clamp(s.color[1], 0, 1) * 255 + 0.5) * 256 + to_int(clamp(s.color[2], 0, 1) * 255 + 0.5) * 65536 + to_int(a) * 16777216
  var light = 2
  if s.light == "mood only" then
    light = 1
  elif s.light == "none" then
    light = 0
  end
  var g = f.slot * 64
  c_run(swprintf_f, SIG_SPRITE, [offset(flat_mem, g), 16, sprite_form,
    x * 10000, y * 10000, t.rz * 100, 0,
    c[2] * k * t.sx * [1, -1][s.flip_x == true], c[3] * k * t.sy * [1, -1][s.flip_y == true], to_int(clamp(p[0], -7, 7) * 4000 + 32000) + to_int(clamp(p[1], -7, 7) * 4000 + 32000) * 65536 - 2147483648, floor(t.z * 1000) * 4 + light,
    c[0] * 16, c[1] * 16, (c[0] + c[2]) * 16, (c[1] + c[3]) * 16,
    ink, to_int(clamp(s.glow, 0, 8) * 1000) + to_int(clamp(s.flash, 0, 1) * 255) * 65536, to_int(nx * 1000) + to_int(ny * 1000) * 65536 - 2147483648])
  flat_row(f.slot)
end
fn flat_row(slot) then           # this row has to be sent
  var row = to_int(slot / 256)
  if row < flat_low then
    flat_low = row
  end
  if row > flat_high then
    flat_high = row
  end
end
# Where a sprite with parallax is seen from this camera: [x, y, copies or null, how many of them lie before it]
fn flat_wander(f, cam, half, wide) then
  var w = f.way
  var t = f.t
  var x = t.x
  var y = t.y
  if cam.shape == "camera" then
    x = x + (cam.x - x) * w.move_x + w.drift_x * scene_time
    y = y + (cam.y - y) * w.move_y + w.drift_y * scene_time
  end
  if not w.endless_x and not w.endless_y then
    return [x, y, null, null]
  end
  var size = sprite_size(f)
  var n = [0, 0]
  var off = [0, 0]
  if w.endless_x and size[0] > 0.01 then
    x = x + floor((cam.x - x) / size[0] + 0.5) * size[0]
    off[0] = clamp(to_int(wide / size[0]) + 1, 1, 30)
    n[0] = off[0] * 2 + 1
  end
  if w.endless_y and size[1] > 0.01 then
    y = y + floor((cam.y - y) / size[1] + 0.5) * size[1]
    off[1] = clamp(to_int(half / size[1]) + 1, 1, 30)
    n[1] = off[1] * 2 + 1
  end
  return [x, y, n, off]
end
fn flat_refresh(cam, half, wide) then          # what has changed since the last picture goes to the card
  if len_of(flat_items) - len_of(flat_free) + 8 > flat_room then
    flat_more_room(len_of(flat_items) * 2 + 64)
  end
  for f in flat_items then
    var t = f.t
    var s = f.s
    if s.layer != f.layer then
      f.layer = s.layer
      f.base = flat_layer_number(s.layer) * 1000000000.0
      f.by_height = contains(flat_heights, s.layer)
    end
    var order = f.base + s.order * 100000.0 - t.y * f.by_height
    if order != f.order then
      f.order = order
      flat_mixed = true
    end
    if f.kind == "sprite" then
      if s.picture != f.picture or s.part != f.part or s.normal_map != f.bump_name then
        if s.picture == f.picture and s.normal_map == f.bump_name and f.pic != null then
          f.part = s.part
          f.cell = cell_named(f.pic, s.part)
        else
          flat_dress_item(f)
        end
        f.key = -1.0
      end
      var c = s.color
      var seen = t.on and t.visible
      var spot = t.x * 1.1317 + t.y * 2.3719 + t.rz * 0.9117
      var key = t.z * 3.7131 + t.sx * 5.1913 + t.sy * 6.8371 + s.alpha * 8.0911 + (c[0] * 9.3133 + c[1] * 10.717 + c[2] * 12.119) + s.flip_x * 131.13 + s.flip_y * 257.7 + s.glow * 17.31 + s.flash * 19.77 + seen * 1023.9 + s.repeat_x * 23.17 + s.repeat_y * 29.31
      if f.way != null then
        var at = flat_wander(f, cam, half, wide)
        key = key + spot + at[0] * 3.3331 + at[1] * 7.7717 + wide * 13.31
        if key != f.key then
          f.key = key
          flat_slot(f)
          flat_write(f, at[0], at[1], at[2], at[3], seen)
        end
      elif key != f.key then
        f.key = key
        f.spot = spot
        flat_slot(f)
        flat_write(f, t.x, t.y, null, null, seen)
      elif spot != f.spot then
        f.spot = spot
        c_run(swprintf_f, SIG_PLACE, [offset(flat_mem, f.slot * 64), 4, place_form, t.x * 10000, t.y * 10000, t.rz * 100])
        flat_row(f.slot)
      end
    end
  end
  gl_ii("glPixelStorei", 3317, 4)
  if flat_mixed then
    flat_sort()
  end
  if flat_high >= 0 then
    bind_texture(24, flat_table)
    call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, flat_low, 1024, flat_high - flat_low + 1, 36249, 5124, offset(flat_mem, flat_low * 16384)])
    flat_low = 1000000
    flat_high = -1
  end
end
fn flat_slot(f) then
  if f.slot < 0 then
    if len_of(flat_free) > 0 then
      f.slot = flat_free[len_of(flat_free) - 1]
      pop_list(flat_free)
    else
      f.slot = flat_slots
      flat_slots = flat_slots + 1
    end
    flat_mixed = true
  end
end
fn flat_sort() then              # nearly in order already, so this takes few steps
  flat_mixed = false
  var n = len_of(flat_items)
  var moved = 0
  for i in range(1, n) then
    var f = flat_items[i]
    var a = f.order
    if flat_items[i - 1].order > a or (flat_items[i - 1].order == a and flat_items[i - 1].place > f.place) then
      var k = i
      while k > 0 then
        var o = flat_items[k - 1]
        if o.order < a or (o.order == a and o.place <= f.place) then
          break
        end
        flat_items[k] = o
        k = k - 1
        moved = moved + 1
      end
      flat_items[k] = f
      if moved > n * 12 then     # everything is new: a quicker way
        flat_items = flat_merge(flat_items)
        break
      end
    end
  end
  flat_runs = []
  var row = []
  var count = 0
  var now = null                 # the run being filled
  for f in flat_items then
    if f.kind == "sprite" then
      if f.pic.tex != 0 and f.slot >= 0 then
        var fits = false
        if now != null then
          fits = now[2].pic.tex == f.pic.tex and now[2].bump == f.bump
        end
        if not fits then
          now = [count, 0, f]
          append_list(flat_runs, now)
        end
        now[1] = now[1] + 1
        append_list(row, f.slot)
        count = count + 1
        if len_of(row) == 16 then
          flat_put_order(row, count)
          row = []
        end
      end
    else
      now = null
      append_list(flat_runs, [0, 0, f])
    end
  end
  if len_of(row) > 0 then
    var all = count - len_of(row) + 16
    while len_of(row) < 16 then
      append_list(row, 0)
    end
    flat_put_order(row, all)
  end
  flat_order_n = count
  if count > 0 then
    bind_texture(25, flat_orders)
    call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, 0, 256, clamp(to_int((count + 255) / 256), 1, flat_room / 256), 36244, 5124, flat_order_mem])
  end
end
fn flat_put_order(r, count) then
  c_run(swprintf_f, SIG_CELLS, [offset(flat_order_mem, (count - 16) * 4), 17, cells_form, r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], r[8], r[9], r[10], r[11], r[12], r[13], r[14], r[15]])
end
fn flat_merge(list) then
  var n = len_of(list)
  var wide = 1
  while wide < n then
    var out = []
    var at = 0
    while at < n then
      var a = at
      var b = clamp(at + wide, 0, n)
      var a_end = b
      var b_end = clamp(at + wide * 2, 0, n)
      while a < a_end or b < b_end then
        var left = false
        if b >= b_end then
          left = true
        elif a < a_end then
          var p = list[a]
          var q = list[b]
          left = p.order < q.order or (p.order == q.order and p.place <= q.place)
        end
        if left then
          append_list(out, list[a])
          a = a + 1
        else
          append_list(out, list[b])
          b = b + 1
        end
      end
      at = at + wide * 2
    end
    list = out
    wide = wide * 2
  end
  return list
end

# ---- drawing, called by draw_scene ----
fn flat_uni(name) then
  return flat_u[index_in(FLAT_NAMES, name)]
end
var flat_effect = 0              # id of the thing whose effect is drawn now, 0 = those without a layer
fn flat_leaves(r) then           # draw_fx: is it not the turn of this effect?
  var own = 0
  if r.of != null then
    if r.of.flat != null then
      own = r.of.id
    end
  end
  return own != flat_effect
end
fn draw_flat(cam, m, half, wide, vx, vy, vw, vh) then
  if not flat_live then
    flat_look_round()
  elif len_of(flat_items) > 0 or len_of(flat_lamps) > 0 then
    flat_items = flat_left(flat_items)
    flat_lamps = flat_left(flat_lamps)
    flat_moods = flat_left(flat_moods)
    flat_darks = flat_left(flat_darks)
    flat_walls = flat_left(flat_walls)
  end
  if len_of(flat_items) == 0 then
    return 0
  end
  if len_of(flat_layers) == 0 then
    read_flat_layers()
  end
  var from = perf_counter()
  if flat_prog == 0 then
    flat_setup()
  end
  if fx_prog == 0 then           # for its square
    setup_fx()
  end
  if not flat_now then           # with perspective: what is seen at the distance of the plane
    var far = abs(cam.z)
    half = half * far
    wide = wide * far
  end
  flat_refresh(cam, half, wide)
  var lit = flat_light(cam, half, wide, vx, vy, vw, vh)       # in flat_light.arc
  use_program(flat_prog)
  matrix_mode(5888)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 1, 771)
  gl_i("glDepthMask", 0)
  gl_i("glDepthFunc", 515)
  bind_texture(24, flat_table)
  bind_texture(25, flat_orders)
  set1(flat_uni("uLit"), lit)
  set1(flat_uni("uInkAll"), 1)
  set3(flat_uni("uView"), vx, vy, vh)
  set3(flat_uni("uClock"), vw, scene_time, vh / (half * 2.0))
  set1(flat_uni("uPlain"), 0)
  set1(flat_uni("uMode"), 0)
  gl_i("glBindVertexArray", fx_square[0])
  for r in flat_runs then
    var f = r[2]
    if f.kind == "sprite" then
      bind_texture(20, f.bump)
      set1(flat_uni("uHasBump"), f.bump != 0)
      set1(flat_uni("uFirst"), r[0])
      set3(flat_uni("uPicSize"), f.pic.w, f.pic.h, 0)
      gl_i("glActiveTexture", 33984)
      gl_ii("glBindTexture", 3553, f.pic.tex)
      c_run(instanced_f, SIG_IIII, [QUADS, 0, 4, r[1]])
      drawn = drawn + 1
      drawn_tris = drawn_tris + r[1] * 2
    elif f.t.on and f.t.visible then
      gl_i("glBindVertexArray", 0)
      set1(flat_uni("uHasBump"), 0)
      flat_special(f, cam, half, wide, vx, vy, vw, vh)
      use_program(flat_prog)
      gl_i("glEnable", 3042)
      gl_ii("glBlendFunc", 1, 771)
      gl_i("glDepthMask", 0)
      set1(flat_uni("uMode"), 0)
      gl_i("glBindVertexArray", fx_square[0])
    end
  end
  gl_i("glBindVertexArray", 0)
  flat_haze(cam, half, wide)
  gl_i("glDepthMask", 1)
  gl_i("glDisable", 3042)
  gl_i("glActiveTexture", 33984)
  use_program(scene_prog)
  flat_ms = perf_counter() - from
end
fn flat_special(f, cam, half, wide, vx, vy, vw, vh) then
  var t = f.t
  var s = f.s
  if f.kind == "map" then
    var l = tiles_of(t)
    if l == null then
      return 0
    end
    set1(flat_uni("uMode"), 1)
    set1(flat_uni("uPlain"), [2, 1, 0][index_in(["all", "mood only", "none"], s.light)])
    if s.normal_map != "" then
      var bump = flat_texture(s.normal_map)[0]
      bind_texture(20, bump)
      set1(flat_uni("uHasBump"), bump != 0)
    end
    gl_i("glActiveTexture", 33984)
    gl_ii("glBindTexture", 3553, [flat_white, l.tex[0]][l.tex[0] != 0])
    push()
    place_thing(t)
    scale(t.sx, t.sy, t.sz)
    color(t.r, t.g, t.b)
    draw_list(l.list)
    var all = len_of(l.moments)
    if all > 0 then
      color(t.r, t.g, t.b)
      var n = to_int(scene_time * l.speed)
      draw_list(l.moments[clamp(n - to_int(n / all) * all, 0, all - 1)])
    end
    pop()
  elif f.kind == "water" then
    flat_water(f, half, vx, vy, vw, vh)
  elif f.kind == "trail" then
    flat_trail(f)
  elif f.kind == "effect" then
    flat_effect = t.id
    draw_fx(cam, vx, vy, vw, vh)
    flat_effect = 0
  end
end
var flat_behind = 0
fn flat_water(f, half, vx, vy, vw, vh) then
  var t = f.t
  var s = f.s
  if flat_behind == 0 then
    flat_behind = gen("glGenTextures")
  end
  bind_texture(26, flat_behind)
  copy_screen(flat_behind, 32849, vx, vy, vw, vh)
  tex_filter(9729, 9729)
  set1(flat_uni("uMode"), 3)
  set1(flat_uni("uPlain"), 2)
  set3(flat_uni("uWater"), t.sx, t.sy, s.waves)
  set3(flat_uni("uWaterMore"), s.wave_speed, s.mirror, s.foam)
  set3(flat_uni("uShallow"), s.color[0], s.color[1], s.color[2])
  set3(flat_uni("uDeepInk"), s.deep_color[0], s.deep_color[1], s.deep_color[2])
  set1(flat_uni("uInkAll"), clamp(s.alpha, 0, 1))
  push()
  place_thing(t)
  scale(t.sx, t.sy, 1)
  # the surface is a line of 96 points, so that rings can lift it
  begin_shape(8)
  for i in range(0, 97) then
    var a = i / 96.0 - 0.5
    var up = 0.0
    for r in s.rings then        # [x from the middle in metres, seconds, strength]
      var d = abs(a * t.sx - r[0]) - r[1] * 3.0
      up = up + r[2] * cos(d * 4.0) * clamp(1 - abs(d) * 0.6, 0, 1) * clamp(1 - r[1] / 1.6, 0, 1)
    end
    c_run(uv_f, SIG_UV, [33985, a + 0.5, 1])
    vertex(a, 0.5 + up / t.sy, 0)
    c_run(uv_f, SIG_UV, [33985, a + 0.5, 0])
    vertex(a, -0.5, 0)
  end
  end_shape()
  pop()
  set1(flat_uni("uInkAll"), 1)
end
fn flat_trail(f) then            # s.points: [x, y, seconds], the newest last
  var s = f.s
  var n = len_of(s.points)
  if n < 2 then
    return 0
  end
  set1(flat_uni("uMode"), 2)
  set1(flat_uni("uPlain"), 0)
  begin_shape(8)
  for i in range(0, n) then
    var p = s.points[i]
    var a = s.points[clamp(i - 1, 0, n - 1)]
    var b = s.points[clamp(i + 1, 0, n - 1)]
    var dx = b[0] - a[0]
    var dy = b[1] - a[1]
    var long = (dx * dx + dy * dy) ^ 0.5 + 0.0001
    var k = clamp(1 - p[2] / clamp(s.seconds, 0.01, 1000), 0, 1)
    var w = s.width * 0.5 * (s.end_width + (1 - s.end_width) * k) / long
    c_run(color4_f, SIG_FFFF, [s.color[0], s.color[1], s.color[2], clamp(s.alpha * k, 0, 1)])
    c_run(uv_f, SIG_UV, [33985, s.glow, 0])
    vertex(p[0] - dy * w, p[1] + dx * w, f.t.z)
    vertex(p[0] + dy * w, p[1] - dx * w, f.t.z)
  end
  end_shape()
end
