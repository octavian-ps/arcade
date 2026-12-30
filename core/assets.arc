# Files of the project: their settings in the Inspector, the Viewer for models and textures, and prefabs opened alone.
import "./setup.arc"
import "./figure_panel.arc"

# ---- a prefab opened alone, away from the scene ----
var inside_prefab = ""           # the name of the opened one
var prefab_top = 0               # the id of its top object
var prefab_was = []              # its components before, so that copies keep what was changed on them
var prefab_saved = false         # it was saved at least once, the copies need an update
var outside = null               # the scene that waits meanwhile
fn enter_prefab(name) then
  if inside_prefab == name then
    return 0
  end
  if not exists(prefab_path(name)) then
    complain("The prefab file " + name + " is missing.")
    return 0
  end
  pose_off()
  anim_stop()
  back_to_scene()
  checkpoint()
  outside = [snapshot, undo, redo, saved, sel, [cam.x, cam.y, cam.z, cam.rx, cam.ry, cam_dist], world, work_light, folded]
  prefab_was = read_prefab(name)[0].parts
  world = World()
  world.fog = 0.0
  world.r = 0.30
  world.g = 0.36
  world.b = 0.44
  scene_from(read_text(prefab_path(name)), null)
  prefab_top = things[0].id
  prefab_saved = false
  inside_prefab = name
  work_light = false
  fresh_page(prefab_top)
  cam.rx = -20.0
  cam.ry = 30.0
  look_at_all()
  look_file = null
  show_tab("Scene")
end
fn fresh_page(id) then           # undo starts anew
  saved = scene_text()
  scene_text_now = saved
  snapshot = [saved, ids_now()]
  undo = []
  redo = []
  also = []
  folded = []
  sel = id
end
fn look_at_all() then            # so far away that everything is seen
  var lo = [100000.0, 100000.0, 100000.0]
  var hi = [-100000.0, -100000.0, -100000.0]
  for t in things then
    measure(t)
    var e = [[0.2, 0.2, 0.2], [t.hx, t.hy, t.hz]][has_mesh(t)]
    var c = [t.x, t.y, t.z]
    for i in [0, 1, 2] then
      lo[i] = clamp(c[i] - e[i], -100000.0, lo[i])
      hi[i] = clamp(c[i] + e[i], hi[i], 100000.0)
    end
  end
  var m = axes(cam.rx, cam.ry, 0)
  cam_dist = clamp(((hi[0] - lo[0]) ^ 2 + (hi[1] - lo[1]) ^ 2 + (hi[2] - lo[2]) ^ 2) ^ 0.5 * 1.3, 1.5, 200)
  cam.x = (lo[0] + hi[0]) / 2 + m[2][0] * cam_dist
  cam.y = (lo[1] + hi[1]) / 2 + m[2][1] * cam_dist
  cam.z = (lo[2] + hi[2]) / 2 + m[2][2] * cam_dist
end
fn save_prefab() then
  var top = thing_by_id(prefab_top)
  if top == null then
    return 0
  end
  if scene_text() != saved then
    if find_in(prefab_path(inside_prefab), "/addons/") >= 0 then
      say("This prefab belongs to an add-on. The project now has its own version.")
    end
    write_prefab(top, inside_prefab)
    saved = scene_text()
    scene_text_now = saved
    prefab_saved = true
    portraits = []
  end
end
# Back to the scene. Changes are kept unless keep is false; what was saved before stays saved.
fn leave_prefab(keep) then
  if inside_prefab == "" then
    return 0
  end
  pose_off()
  anim_stop()
  if keep then
    save_prefab()
  end
  var name = inside_prefab
  inside_prefab = ""
  world = outside[6]
  scene_from(outside[0][0], outside[0][1])
  snapshot = outside[0]
  undo = outside[1]
  redo = outside[2]
  saved = outside[3]
  sel = outside[4]
  also = []
  cam.x = outside[5][0]
  cam.y = outside[5][1]
  cam.z = outside[5][2]
  cam.rx = outside[5][3]
  cam.ry = outside[5][4]
  cam_dist = outside[5][5]
  work_light = outside[7]
  folded = outside[8]
  outside = null
  if prefab_saved then
    say("Saved prefab " + name + ". Copies updated: " + to_string(update_copies(name, 0, prefab_was)))
    checkpoint()
  end
  scene_text_now = scene_text()
  refresh_files()
end
fn back_to_scene() then
  leave_prefab(true)
end
# Everything in a prefab hangs on one object, which cannot be deleted.
fn guard_prefab() then
  if inside_prefab == "" then
    return 0
  end
  if thing_by_id(prefab_top) == null then
    restore(snapshot)
    say("The top object of a prefab has to stay.")
  end
  var changed = false
  for t in things then
    if t.parent == 0 and t.id != prefab_top then
      t.parent = prefab_top
      changed = true
    end
  end
  if thing_by_id(prefab_top).parent != 0 then
    thing_by_id(prefab_top).parent = 0
    changed = true
  end
  if changed then
    link_things()
  end
end
fn prefab_bar(x, y, w) then      # over the Scene view
  if inside_prefab == "" then
    return 0
  end
  fill(C_ACCENT, x, y, w, 26)
  icon("left", x + 8, y + 6, 14, C_OVER)
  if over(x, y, 96, 26) and clicked[1] then
    clicked[1] = 0
    do_action("back")
    return 0
  end
  bold("Scene", x + 28, y + 18, C_OVER)
  icon("cube", x + 100, y + 5, 16, C_OVER)
  bold(inside_prefab + ["", " *"][scene_text_now != saved], x + 122, y + 18, C_OVER)
  if ui_button("Discard", x + w - 152, y + 3, 70, 19) then
    clicked[1] = 0
    do_action("discard prefab")
  elif ui_button("Save", x + w - 76, y + 3, 70, 19) then
    clicked[1] = 0
    do_action("save")
  end
end

# ---- settings of files: [name, title, kind, usual, tip, options] ----
var SOUND_OPTS = [
  ["volume", "Volume", "slider", "1.0", "Times what a component or script says.", [0, 3]],
  ["pitch", "Pitch", "slider", "1.0", "2 is an octave higher and twice as fast.", [0.25, 4]],
  ["vary", "Vary the Pitch", "slider", "0.0", "A little different every time, so steps and shots do not sound the same.", [0, 0.5]],
  ["group", "Belongs To", "group", "auto", "Its group in the Mixer. Auto: loops that play everywhere are music, the rest are effects.", null],
  ["reach", "Reach", "slider", "1.0", "Times the reach a component or script says.", [0.1, 5]],
  ["echo", "Echo", "bool", "true", "Takes part in the echo of a room.", null]]
var CUT_OPTS = [
  ["start", "Cut the Start", "number", "0.0", "Seconds that are left out.", null],
  ["end", "Cut the End", "number", "0.0", "Seconds that are left out.", null],
  ["fade_in", "Fade In", "slider", "0.0", "Seconds. Only for 16 bit files.", [0, 3]],
  ["fade_out", "Fade Out", "slider", "0.0", "Seconds. Only for 16 bit files.", [0, 3]]]
var PICTURE_OPTS = [
  ["metres", "Metres", "number", "2.0", "Metres on the surface of an object.", null],
  ["shine", "Shine", "slider", "0.1", "0 is chalk, 1 is polished.", [0, 1]],
  ["metal", "Metal", "slider", "0.0", "", [0, 1]],
  ["relief", "Relief", "slider", "0.0", "Centimetres that dark parts lie deeper, such as the joints of a wall. Only with Graphics: modern.", [0, 10]],
  ["filter", "Filter", "choice", "project", "Pixels: sharp squares, for pixel art.", ["project", "smooth", "pixels"]],
  ["repeat", "Repeat", "choice", "tiled", "Mirrored hides the edges of pictures that do not fit together.", ["tiled", "mirrored"]]]
var PLACE_OPTS = [
  ["size", "Size", "number", "1.0", "Times its real size.", null],
  ["turn", "Rotation", "vector", "0,0,0", "For models that arrive lying down or facing backwards.", null],
  ["color", "Color", "color", "1,1,1", "", null],
  ["glow", "Emission", "slider", "0.0", "", [0, 1]],
  ["collider", "Collider", "choice", "project", "What it gets when it is dragged into the scene.", ["project", "exact", "box", "none"]]]
var SURFACE_OPTS = [
  ["bumps", "Bumps", "slider", "1.0", "How deep the small dents look.", [0, 3]],
  ["rough", "Roughness", "slider", "1.0", "Less shines more.", [0, 3]],
  ["metal", "Metal", "slider", "1.0", "", [0, 3]]]
var look_file = null             # the file shown in the Inspector: [kind, name, words]
var lively = false               # something moves by itself, so the editor keeps drawing
fn mark_key(a) then
  return [["models/", "sounds/"][a[0] == "sound"], "textures/"][a[0] == "picture"] + a[1]
end
fn file_rows(a, list) then
  for o in list then
    var key = mark_key(a)
    var now = mark_of(key, o[0], o[3])
    var new = value_row("file " + o[0], o[1], o[2], now, o[3], o[4], o[5])
    if new != now then
      set_mark(a, o[0], new, o[3])
    end
  end
end
fn set_mark(a, name, value, usual) then
  if value == usual then
    drop_mark(mark_key(a), name)
  else
    put_mark(mark_key(a), name, value)
  end
  mark_dirty(4)
  # and use it at once
  if a[0] == "sound" then
    forget_sound(asset_path(a))
  elif a[0] == "picture" then
    for f in pic_facts then
      if f[3] == asset_path(a) then
        gl_i("glActiveTexture", 33984)
        picture_params(f)
      end
    end
  elif a[0] == "model" then
    model_of(a[1]).traits = model_traits(a[1])
  end
end
fn reset_marks(a) then
  drop_mark(mark_key(a), "")
  set_mark(a, "", "", "")
  if a[0] == "model" then
    models_ready = without_model(a[1])       # its movements get their own speed back
    for t in things then
      if t.shape == a[1] then
        t.shape_was = ""
        crowd_stale = true
      end
    end
  end
  viewer_key = ""
end
fn without_model(name) then
  var out = []
  for m in models_ready then
    if m.name != name then
      append_list(out, m)
    end
  end
  return out
end
# What "Collider", "Size" and the others mean for a model that is placed now.
fn dress_model(t, name) then
  var key = "models/" + name
  var k = clamp(mark_number(key, "size", 1.0), 0.001, 1000)
  t.sx = t.sx * k
  t.sy = t.sy * k
  t.sz = t.sz * k
  var turn = read_numbers(mark_of(key, "turn", "0,0,0"))
  t.rx = turn[0]
  t.ry = turn[1]
  t.rz = turn[2]
  var c = mark_of(key, "color", "")
  if c != "" then
    c = read_numbers(c)
    t.r = c[0]
    t.g = c[1]
    t.b = c[2]
  end
  t.glow = mark_number(key, "glow", 0.0)
end
fn collider_rule(name) then
  var rule = mark_of("models/" + name, "collider", "project")
  if rule == "project" then
    return setting("place_collider")
  end
  return rule
end
fn bare_model(name) then         # a thing with this model in its real size
  var t = Thing()
  t.shape = name
  var real = model_of(name).size
  if real != null then
    t.sx = real[0]
    t.sy = real[1]
    t.sz = real[2]
    t.r = 1.0
    t.g = 1.0
    t.b = 1.0
  end
  return t
end

# ---- the Inspector for a file ----
var file_picture = null          # what has to be drawn in 3D after the rest: [list, x, y, w, h]
fn bytes_of(path) then
  var f = call(libc, "fopen", [P, S, S], [path, "rb"])
  if f == null then
    return 0
  end
  call(libc, "fseek", [I, P, I, I], [f, 0, 2])
  var n = call(libc, "ftell", [I, P], [f])
  call(libc, "fclose", [I, P], [f])
  return n
end
fn size_words(n) then
  if n > 1048576 then
    return num(round_to(n / 1048576.0, 0.1)) + " MB"
  end
  return num(round_to(n / 1024.0, 0.1)) + " KB"
end
fn fact(words, value) then
  var q = row(words, "")
  label(fit(value, q[2]), q[0], q[1] + 14, C_DIM)
end
fn wide_button(words) then
  ins_y = ins_y + 26
  return ui_button(words, ins_x + 18, ins_y - 24, ins_w - 36, 21)
end
fn file_cards(a) then
  var path = asset_path(a)
  if not exists(path) then
    look_file = null
    return 0
  end
  icon(file_icon(a[0]), ins_x + 10, ins_y + 9, 22, C_TEXT)
  bold(fit(a[2], ins_w - 80), ins_x + 42, ins_y + 17, C_WHITE)
  ink(C_DIM, 1)
  text(f_small, ["Texture", capital(a[0])][a[0] != "picture"] + ", " + size_words(bytes_of(path)), ins_x + 42, ins_y + 32)
  if icon_button("close", ins_x + ins_w - 26, ins_y + 8, 20, 20, false, "Back to the object") then
    look_file = null
  end
  ins_y = ins_y + 44
  if a[0] == "sound" then
    sound_cards(a, path)
  elif a[0] == "picture" then
    picture_cards(a, path)
  elif a[0] == "model" then
    model_cards(a)
  elif a[0] == "prefab" then
    prefab_cards(a)
  elif a[0] == "clip" or a[0] == "animator" then
    film_cards(a, path)
  elif a[0] == "effect" or a[0] == "screen" then
    if ui_button("Edit", ins_x + 12, ins_y, 90, 21) then
      open_asset(a)
      return 0
    end
    ins_y = ins_y + 30
    paragraph(["Drag it into the Scene to use it. By script: play_effect(\"" + a[1] + "\", x, y, z)", "Drag it into the Scene to use it. By script: show_screen(\"" + a[1] + "\")"][a[0] == "screen"], ins_x + 18, ins_y + 8, ins_w - 30, C_DIM)
  elif a[0] == "material" then
    material_cards(a)
  elif a[0] == "script" then
    script_cards(a, path)
  else
    scene_cards(a, path)
  end
  if contains(["sound", "picture", "model"], a[0]) then
    ins_y = ins_y + 8
    if wide_button("Reset to the Usual Values") then
      reset_marks(a)
    end
  end
end

# The form of a sound: [path, highest value of every column, seconds, samples per second, channels, bits]
var wave = ["", [], 0.0, 0, 0, 0]
fn read_wave(path) then
  if wave[0] == path then
    return wave
  end
  wave = [path, [], 0.0, 0, 0, 0]
  var spec = alloc(64)
  var data = alloc(8)
  var bytes = alloc(8)
  var file = call(sdl, "SDL_RWFromFile", [P, S, S], [path, "rb"])
  if file != null then
    if call(sdl, "SDL_LoadWAV_RW", [P, P, I, P, P, P], [file, 1, spec, data, bytes]) != null then
      var info = int_at(offset(spec, 4))
      var bits = info - to_int(info / 256) * 256
      var channels = to_int(info / 65536) - to_int(info / 16777216) * 256
      var n = int_at(bytes)
      var tops = []
      if bits == 16 then
        var step = to_int(n / 4 / 180)
        for c in range(0, 180) then
          var high = 0
          for i in range(0, 24) then           # shortcut: 24 looks per column, a very short click can be missed
            var v = floor(int_at(offset(pointer_at(data), (c * step + to_int(i * step / 24)) * 4)) / 65536.0)
            high = clamp(abs(v), high, 32768)
          end
          append_list(tops, high / 32768.0)
        end
      end
      wave = [path, tops, n / (int_at(spec) * channels * bits / 8.0), int_at(spec), channels, bits]
      call(sdl, "SDL_FreeWAV", [V, P], [pointer_at(data)])
    end
  end
  call(libc, "free", [V, P], [spec])
  call(libc, "free", [V, P], [data])
  call(libc, "free", [V, P], [bytes])
  return wave
end
fn sound_at_now(src) then        # seconds, or -1 when it is silent
  if src == 0 or not sound_on then
    return -1
  end
  call(al, "alGetSourcei", [V, I, I, P], [src, 4112, al_box])
  if int_at(al_box) != 4114 then
    return -1
  end
  call(al, "alGetSourcei", [V, I, I, P], [src, 4133, al_box])
  return int_at(al_box)
end
fn listen(a) then
  if not sound_on then
    open_sound()
  end
  play_wav(asset_path(a), setting("preview_loud"))
end
fn sound_cards(a, path) then
  var w = read_wave(path)
  var key = mark_key(a)
  var x = ins_x + 12
  var wide = ins_w - 24
  field_plate(x, ins_y, wide, 76)
  var secs = clamp(w[2], 0.001, 100000)
  var from = clamp(mark_number(key, "start", 0.0) / secs, 0, 1) * (wide - 4)
  var to = (wide - 4) - clamp(mark_number(key, "end", 0.0) / secs, 0, 1) * (wide - 4)
  var n = len_of(w[1])
  for i in range(0, n) then
    var cx = i * (wide - 4) / (n + 0.0)
    var c = shade("E0A458")
    if cx < from or cx > to then
      c = C_BUTTON
    end
    fill(c, x + 2 + cx, ins_y + 38 - w[1][i] * 34 - 0.5, (wide - 4) / (n + 0.0) * 0.8, w[1][i] * 68 + 1)
  end
  var src = sound_named(path)
  var at = sound_at_now(src)
  if at >= 0 then
    lively = true
    fill(C_WHITE, x + 2 + clamp(from + at / (w[3] + 0.001) / secs * (wide - 4), 0, wide - 5), ins_y + 2, 1.5, 72)
  end
  ins_y = ins_y + 82
  var half = floor((wide - 6) / 2)
  if ui_button("Play", x, ins_y, half, 22) then
    listen(a)
  end
  if ui_button("Stop", x + half + 6, ins_y, half, 22) and src != 0 then
    call(al, "alSourceStop", [V, I], [src])
  end
  ins_y = ins_y + 30
  if card("Sound", "sound", null, null, "") then
    file_rows(a, SOUND_OPTS)
  end
  if card("Cut and Fade", "scale", null, null, "The file itself stays as it is.") then
    file_rows(a, CUT_OPTS)
  end
  if card("About This File", "info", null, null, "") then
    fact("Length", num(round_to(w[2], 0.01)) + " seconds")
    fact("Samples", to_string(w[3]) + " per second, " + to_string(w[5]) + " bit")
    fact("Channels", ["2, left and right", "1, can have a place"][w[4] == 1])
    if w[4] == 2 then
      ins_y = ins_y + 2 + paragraph("Sounds with two channels cannot come from a place, they are always everywhere. Save it with one channel for that.", ins_x + 18, ins_y, ins_w - 30, C_DIM)
    end
  end
end
fn picture_cards(a, path) then
  var tex = picture_named(path)
  var f = facts_of(tex)
  if f != null then
    var side = clamp(ins_w - 24, 60, 260)
    var k = side / (clamp(f[1], f[2], 100000) + 0.0)
    plate(shade("2D2D2D"), ins_x + 12, ins_y, side, f[2] * k)
    image_2d(tex, ins_x + 12, ins_y, f[1] * k, f[2] * k, [1, 1, 1])
    ins_y = ins_y + f[2] * k + 8
  end
  if ui_button("Open", ins_x + 12, ins_y, 90, 21) then
    open_viewer(a)
  end
  if ui_button("Put on Selection", ins_x + 108, ins_y, 120, 21) then
    if thing_by_id(sel) == null then
      say("Select an object first.")
    else
      thing_by_id(sel).look = a[1]
    end
  end
  ins_y = ins_y + 30
  if card("Texture", "grid", null, null, "") then
    file_rows(a, PICTURE_OPTS)
  end
  if f != null then
    if card("About This File", "info", null, null, "") then
      fact("Pixels", to_string(f[1]) + " x " + to_string(f[2]))
    end
  end
end
fn portrait_row(list) then       # a place for a 3D picture
  var side = clamp(ins_w - 24, 60, 300)
  plate(shade("2D2D2D"), ins_x + 12, ins_y, side, 150)
  file_picture = [list, ins_x + 12, ins_y, side, 150]
  ins_y = ins_y + 158
end
fn model_cards(a) then
  portrait_row(portrait_of("model", a[1]))
  var m = model_of(a[1])
  if ui_button("Open", ins_x + 12, ins_y, 90, 21) then
    open_viewer(a)
  end
  if ui_button("Place in Scene", ins_x + 108, ins_y, 120, 21) then
    put_asset("model", a[1], spot_ahead())
  end
  ins_y = ins_y + 30
  if card("Placing", "move", null, null, "How it arrives in a scene.") then
    file_rows(a, PLACE_OPTS)
    if wide_button("Use This on All Copies in the Scene") then
      say("Changed " + to_string(refit_copies(a[1])) + " copies of " + a[2] + ".")
    end
    ins_y = ins_y + 4
  end
  if m.pic > 0 then
    if card("Surface", "ball", null, null, "Counts for every copy at once.") then
      file_rows(a, SURFACE_OPTS)
    end
  end
  if len_of(m.moves) > 0 then
    if card("Movements", "play", null, null, "How fast each one runs.") then
      for one in m.moves then
        var name = "speed " + one[0]
        var now = mark_of(mark_key(a), name, "1.0")
        var new = value_row("file " + name, one[0], "slider", now, "1.0", "Times the speed from Blender.", [0.1, 4])
        if new != now then
          one[3] = one[3] / clamp(to_float(now), 0.01, 100) * to_float(new)
          set_mark(a, name, new, "1.0")
        end
      end
      if m.kit != null then
        figure_moves(a, m)
      end
    end
  end
  if card("About This File", "info", null, null, "") then
    fact("Triangles", to_string(m.tris))
    if m.size != null then
      fact("Real Size", num(round_to(m.size[0], 0.01)) + " x " + num(round_to(m.size[1], 0.01)) + " x " + num(round_to(m.size[2], 0.01)) + " m")
    end
    if m.kit != null then
      fact("Materials", to_string(len_of(m.kit.coats)))
      fact("Bones", to_string(len_of(m.kit.bones)))
    end
    fact("Pictures", to_string((m.pic > 0) + (m.bump > 0) + (m.kind > 0)))
    fact("Copies Here", to_string(count_copies(a[1])))
  end
end
fn count_copies(name) then
  var n = 0
  for t in things then
    n = n + (t.shape == name)
  end
  return n
end
fn refit_copies(name) then
  var n = 0
  for t in things then
    if t.shape == name then
      measure(t)
      var low = t.y - t.hy
      var plain = bare_model(name)
      t.sx = plain.sx
      t.sy = plain.sy
      t.sz = plain.sz
      var turned = t.ry
      dress_model(t, name)
      t.ry = t.ry + turned                   # the way it looks stays, added to its own turn
      measure(t)
      t.y = low + t.hy
      n = n + 1
    end
  end
  return n
end
fn prefab_cards(a) then
  var list = portrait_of("prefab", a[1])
  portrait_row(list)
  if ui_button("Open Prefab", ins_x + 12, ins_y, 100, 21) then
    do_action("prefab " + a[1])
    return 0
  end
  if ui_button("Place in Scene", ins_x + 118, ins_y, 120, 21) then
    put_asset("prefab", a[1], spot_ahead())
  end
  ins_y = ins_y + 30
  if card("Inside", "list", null, null, "") then
    for i in range(0, clamp(len_of(list), 0, 20)) then
      var t = list[i]
      icon(thing_icon(t), ins_x + 18 + 12 * (i > 0), ins_y + 1, 14, C_BLUE)
      label(fit(t.name, ins_w - 60), ins_x + 38 + 12 * (i > 0), ins_y + 13, C_TEXT)
      ins_y = ins_y + 19
      for p in t.parts then
        var e = entry_of(p.kind)
        if e != null then
          ink(C_DIM, 1)
          text(f_small, e.title, ins_x + 50, ins_y + 11)
          ins_y = ins_y + 15
        end
      end
    end
    if len_of(list) > 20 then
      label("and " + to_string(len_of(list) - 20) + " more", ins_x + 38, ins_y + 13, C_DIM)
      ins_y = ins_y + 19
    end
    ins_y = ins_y + 4
  end
  if card("Copies", "cube", null, null, "") then
    var ids = []
    for t in things then
      if t.prefab == a[1] then
        append_list(ids, t.id)
      end
    end
    fact("In This Scene", to_string(len_of(ids)))
    if len_of(ids) > 0 then
      if wide_button("Select Them") then
        look_file = null
        sel = ids[0]
        also = without(ids, sel)
      end
    end
  end
end
fn script_cards(a, path) then
  if ui_button("Open", ins_x + 12, ins_y, 90, 21) then
    open_asset(a)
  end
  if ui_button("Add to Selection", ins_x + 108, ins_y, 120, 21) then
    if thing_by_id(sel) == null then
      say("Select an object first.")
    else
      give_component(thing_by_id(sel), a[1])
    end
  end
  ins_y = ins_y + 30
  var e = entry_of(a[1])
  if e != null then
    if card("What It Does", "info", null, null, "") then
      ins_y = ins_y + 6 + paragraph([e.about, "Write a comment into the first line, then it stands here."][e.about == ""], ins_x + 18, ins_y, ins_w - 30, C_TEXT)
    end
    if len_of(e.vars) > 0 then
      if card("Its Values", "list", null, null, "What it starts with. Change them per object, or in the script.") then
        for v in e.vars then
          fact(nice_name(v[0]), v[2])
        end
      end
    end
  end
  if card("Beginning", "script", null, null, "") then
    var rows = split_string(read_text(path), "\n")
    for i in range(0, clamp(len_of(rows), 0, 30)) then
      ink(C_TEXT, 1)
      text(f_small, fit(rows[i], ins_w - 40), ins_x + 14, ins_y + 11)
      ins_y = ins_y + 14
    end
    label(to_string(len_of(rows)) + " lines", ins_x + 14, ins_y + 16, C_DIM)
    ins_y = ins_y + 24
  end
end
fn film_cards(a, path) then
  if ui_button(["Edit", "Open"][a[0] == "animator"], ins_x + 12, ins_y, 90, 21) then
    open_asset(a)
    return 0
  end
  ins_y = ins_y + 30
  if card(["About This Clip", "About This Animator"][a[0] == "animator"], "info", null, null, "") then
    if a[0] == "clip" then
      var c = clip_from("", read_text(path))
      fact("Length", num(c.long) + " s, " + word_for(MODES, c.mode))
      fact("Properties", to_string(len_of(c.tracks)))
      fact("Signals", to_string(len_of(c.events)))
    else
      var s = states_from("", read_text(path))
      fact("States", to_string(len_of(s.states)))
      fact("First", s.first)
      fact("Transitions", to_string(len_of(s.ways)))
    end
  end
  paragraph("Drag it onto an object to use it there.", ins_x + 18, ins_y + 8, ins_w - 30, C_DIM)
end
fn scene_cards(a, path) then
  if ui_button("Open", ins_x + 12, ins_y, 90, 21) then
    open_asset(a)
    return 0
  end
  if ui_button("Start the Game Here", ins_x + 108, ins_y, 150, 21) then
    change_opt(setting_named("start_scene"), a[1])
  end
  ins_y = ins_y + 30
  if card("About This Scene", "info", null, null, "") then
    fact("Objects", to_string(len_of(split_string(read_text(path), "\nthing\t")) - 1))
    fact("First Scene", ["No", "Yes"][setting("start_scene") == a[1]])
  end
end

# ---- the Viewer: a model or texture alone, from all sides ----
var viewer_file = null
var viewer_key = ""              # what the studio was built for
var studio = []
var studio_world = World()
var view_eye = Thing()
var view_turn = 30.0
var view_high = 14.0
var view_far = 0.0               # 0 = as far as it fits
var view_shift = [0.0, 0.0]
var view_fit = 4.0
var view_mid = 0.5
var view_wire = false
var view_floor = true
var view_person = false
var view_spin = false
var view_sun = 40.0
var view_move = ""
var view_at = 0.0                # 0 to 1 inside the movement
var view_play = true
var view_drag = ""
fn open_viewer(a) then
  viewer_file = a
  look_file = a
  viewer_key = ""
  view_far = 0.0
  view_shift = [0.0, 0.0]
  view_move = ""
  view_turn = 30.0
  if a[0] == "model" then
    if len_of(model_of(a[1]).moves) > 0 then
      view_turn = 205.0                     # figures look away from us otherwise
    end
  end
  view_sun = view_turn + 12
  show_tab("Viewer")
end
fn studio_thing(shape, x, y, z, sx, sy, sz) then
  var t = Thing()
  t.shape = shape
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  t.sx = sx + 0.0
  t.sy = sy + 0.0
  t.sz = sz + 0.0
  return t
end
fn build_studio(a) then
  for t in studio then
    unbake(t)
  end
  studio = []
  var high = 1.5
  var wide = 3.4
  var side = 1.7
  if a[0] == "picture" or a[0] == "material" then
    for s in [["box", -0.95], ["ball", 0.95]] then
      var t = studio_thing(s[0], s[1], 0.75, 0, 1.5, 1.5, 1.5)
      t.look = a[1]
      t.r = 1.0
      t.g = 1.0
      t.b = 1.0
      append_list(studio, t)
    end
  else
    var t = bare_model(a[1])
    dress_model(t, a[1])
    measure(t)
    t.y = t.hy
    append_list(studio, t)
    high = t.hy * 2
    side = t.hx
    wide = clamp(t.hx, t.hz, 100000) * 2
  end
  view_mid = high / 2
  view_fit = clamp((high * high + wide * wide) ^ 0.5 * 1.25, 0.05, 100000)
  if view_person then
    append_list(studio, studio_thing("capsule", side + 0.6 + view_fit * 0.05, 0.875, 0, 0.5, 1.75, 0.5))
  end
  if view_floor then
    var s = clamp(view_fit * 6, 1, 100000)
    var f = studio_thing("box", 0, 0 - s * 0.005, 0, s, s * 0.01, s)
    f.r = 0.34
    f.g = 0.35
    f.b = 0.37
    append_list(studio, f)
  end
end
var view_bones = false
fn viewer_panel(x, y, w, h, dt) then
  fill(C_PANEL, x, y, w, 27)
  if viewer_file == null then
    label("Double-click a model or texture in the Project panel to see it here from all sides.", x + 14, y + 50, C_DIM)
    return 0
  end
  if not exists(asset_path(viewer_file)) then
    viewer_file = null
    return 0
  end
  var a = viewer_file
  icon(["model", "grid"][a[0] == "picture"], x + 8, y + 6, 15, C_TEXT)
  label(a[2], x + 29, y + 18, C_TEXT)
  var bx = x + w - 34
  if icon_button("search", bx, y + 3, 26, 21, false, "See all of it") then
    view_far = 0.0
    view_shift = [0.0, 0.0]
  end
  if icon_button("rotate", bx - 30, y + 3, 26, 21, view_spin, "Turn slowly") then
    view_spin = not view_spin
  end
  if icon_button("person", bx - 60, y + 3, 26, 21, view_person, "A person of 1.75 m beside it") then
    view_person = not view_person
    viewer_key = ""
  end
  if icon_button("grid", bx - 90, y + 3, 26, 21, view_floor, "Floor") then
    view_floor = not view_floor
    viewer_key = ""
  end
  if icon_button("wire", bx - 120, y + 3, 26, 21, view_wire, "Show the triangles") then
    view_wire = not view_wire
  end
  if icon_button("light", bx - 150, y + 3, 26, 21, false, "Drag with the right mouse button to move the light") then
    view_sun = view_sun + 45
  end
  if a[0] == "model" then
    if model_of(a[1]).kit != null then
      if icon_button("joint", bx - 180, y + 3, 26, 21, view_bones, "Show the bones") then
        view_bones = not view_bones
      end
    end
  end
  y = y + 27
  h = h - 27
  var key = a[0] + a[1]
  for f in file_marks then
    if f[0] == mark_key(a) then
      for v in f[1] then
        key = key + v[0] + v[1]
      end
    end
  end
  if key != viewer_key then
    build_studio(a)
    viewer_key = key
  end
  # the mouse
  var bar = 0
  var moves = []
  if a[0] == "model" then
    moves = model_of(a[1]).moves
  end
  if len_of(moves) > 0 then
    bar = 30
  end
  if over(x, y, w, h - bar) then
    if clicked[1] then
      view_drag = "turn"
    elif clicked[2] then
      view_drag = "shift"
    elif clicked[3] then
      view_drag = "light"
    end
    if wheel != 0 then
      view_far = clamp([view_far, view_fit][view_far == 0] * (1 - 0.12 * clamp(wheel, -4, 4)), view_fit * 0.1, view_fit * 12)
    end
  end
  if not button[1] and not button[2] and not button[3] then
    view_drag = ""
  end
  var far = [view_far, view_fit][view_far == 0]
  if view_drag == "turn" then
    view_turn = view_turn - look_x * 0.4
    view_high = clamp(view_high + look_y * 0.4, -89, 89)
  elif view_drag == "light" then
    view_sun = view_sun + look_x * 0.6
  elif view_drag == "shift" then
    view_shift[0] = view_shift[0] - look_x * far * 1.2 / h
    view_shift[1] = view_shift[1] + look_y * far * 1.2 / h
  elif view_spin then
    view_turn = view_turn + dt * setting("viewer_spin")
    lively = true
  end
  view_eye.rx = 0 - view_high
  view_eye.ry = view_turn
  var m = axes(view_eye.rx, view_eye.ry, 0)
  view_eye.x = m[2][0] * far + m[0][0] * view_shift[0] + m[1][0] * view_shift[1]
  view_eye.y = view_mid + m[2][1] * far + m[0][1] * view_shift[0] + m[1][1] * view_shift[1]
  view_eye.z = m[2][2] * far + m[0][2] * view_shift[0] + m[1][2] * view_shift[1]
  var figure = false
  if len_of(moves) > 0 then
    var one = moves[0]
    for o in moves then
      if o[0] == view_move then
        one = o
      end
    end
    view_move = one[0]
    if view_play then
      lively = true
      view_at = view_at + dt * one[3] / one[2]
      view_at = view_at - floor(view_at)
    end
    var at = clamp(view_at, 0, 0.99999) * one[2]
    var next = to_int(at) + 1
    if next >= one[2] then
      next = 0
    end
    if model_of(a[1]).kit != null then
      figure_show(studio[0], one, view_at)
      figure = true
    else
      studio[0].pose = [one[1] + to_int(at), one[1] + next, at - to_int(at)]
    end
    unbake(studio[0])
  end
  # the picture: the scene steps aside for a moment
  var keep = [things, world, wireframe, REACH]
  things = studio
  studio_world.sun_turn = view_sun
  studio_world.sun_height = 48.0
  var back = setting("viewer_color")
  studio_world.r = back[0]
  studio_world.g = back[1]
  studio_world.b = back[2]
  studio_world.ambient = setting("viewer_light")
  studio_world.fog = 0.0
  studio_world.bloom = 0.0
  world = studio_world
  wireframe = view_wire
  REACH = clamp(view_fit * 2.5, 0.5, 400)
  var k = win_w / (ui_w + 0.0)
  draw_scene(view_eye, to_int(x * k), to_int((ui_h - y - h + bar) * k), to_int(w * k), to_int((h - bar) * k))
  if figure and view_bones then
    figure_bones(studio[0])
  end
  things = keep[0]
  world = keep[1]
  wireframe = keep[2]
  REACH = keep[3]
  unclip()
  begin_2d()
  var facts = []
  if a[0] == "model" then
    var o = model_of(a[1])
    facts = [to_string(o.tris) + " triangles", num(round_to(studio[0].sx, 0.01)) + " x " + num(round_to(studio[0].sy, 0.01)) + " x " + num(round_to(studio[0].sz, 0.01)) + " m"]
  elif a[0] == "picture" then
    var f = facts_of(picture_named(asset_path(a)))
    if f != null then
      facts = [to_string(f[1]) + " x " + to_string(f[2]) + " pixels", num(round_to(1 / f[4], 0.01)) + " m per picture"]
    end
  end
  var fy = y + 20
  for f in facts then
    label(f, x + 12, fy, C_OVER)
    fy = fy + 17
  end
  if bar > 0 then
    fill(C_PANEL, x, y + h - bar, w, bar)
    if icon_button(["play", "pause"][view_play], x + 6, y + h - 26, 26, 21, false, "") then
      view_play = not view_play
    end
    var list = []
    for o in moves then
      append_list(list, [o[0], o[0]])
    end
    view_move = ui_choice("view move", view_move, view_move, list, x + 38, y + h - 25, 130, 19)
    var at = ui_slider("view at", round_to(view_at, 0.005), 0, 1, x + 176, y + h - 25, clamp(w - 190, 90, 400), 19)
    if drag_id == "view at" then
      view_play = false
      view_at = at
    end
  end
end
