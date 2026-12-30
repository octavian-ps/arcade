# ARCADE: the editor window. Start it with editor.sh.
import "./addons.arc"
import "./extras.arc"
import "./explain.arc"
import "./sound.arc"
import "./assets.arc"
import "./visual_panel.arc"
import "./table_panel.arc"

var saved = ""                  # the scene as it is on disk
var snapshot = null             # [text, ids] after the last finished change, for undo
var undo = []
var redo = []
var pid = ""
var log_size = -1
var log_wait = 0
var extra = []                  # messages from the editor itself
var naming = ""                 # "script" or "scene" while a name is being typed
var typing_on = true
var scene_text_now = ""
var share_file = ""

var toast = ["", 0.0, false]     # the last message, shown in the picture for a moment: words, seconds left, is it an error
fn say(words) then
  toast = [words, setting("toast_secs"), false]
  append_list(extra, [words, "", 0, 0, []])
  log_size = -1
end
fn beep() then
  if not sound_on then            # the sound device is only opened when something is to be heard
    open_sound()
  end
  tone(420, 260, 0.18, 0.5)
end
fn complain(words) then
  toast = [words, setting("toast_secs") * 2, true]
  if setting("error_beep") then
    beep()
  end
  append_list(extra, [words, "", 0, 1, []])
  log_size = -1
end
fn refresh_files() then
  load_catalog(ROOT, PROJECT)            # reads which files there are, too
  addon_files = setting("addon_files")
  read_assets()
  scripts = asset_names("script", ".arc")
  visuals = asset_names("visual", ".visual")
  scenes = asset_names("scene", ".scene")
  models = asset_names("model", "")
  texture_files = asset_names("picture", "")
  prefabs = asset_names("prefab", ".prefab")
  sounds_list = asset_names("sound", "")
  clips = asset_names("clip", ".anim")
  animators = asset_names("animator", ".states")
  effects_list = asset_names("effect", ".fx")
  screens_list = asset_names("screen", ".ui")
  read_materials()
  read_tables()
  read_talks()
  portraits = []
  read_addons()
end
var addon_files = 1
var IDLE_WAIT = 250
var EDIT_FPS = 0

# ---- scene: open, save, undo ----
fn ids_now() then
  var out = []
  for t in things then
    append_list(out, t.id)
  end
  return out
end
fn open_scene_file(name) then
  pose_off()
  anim_stop()
  if inside_prefab != "" then
    back_to_scene()
    save_all()
  end
  scene_file = name
  write_text(PROJECT + "/.last", name)
  scene_from(read_text(scene_path(name)), null)
  load_light(name)
  saved = scene_text()
  scene_text_now = saved
  snapshot = [saved, ids_now(), films()]
  undo = []
  redo = []
  sel = 0
  also = []
  flat_open_scene()              # in flat_view.arc
  work_light = is_dark() and setting("work_auto")
  look_for_autosave()
  nav_for = ""
  folded = []
  for t in things then                   # large groups begin closed, so the list stays short
    if len_of(t.kids) > 5 then
      append_list(folded, t.id)
    end
  end
end
fn save_code() then
  if code_dirty and code_file != "" then
    if setting("code_trim") then
      for i in range(0, len_of(lines)) then
        lines[i] = cut(lines[i], 0, indent_of(lines[i])) + trim(lines[i])
        if trim(lines[i]) == "" then
          lines[i] = ""
        end
      end
      set_cursor(cur_l, cur_c, false)
    end
    write_text(code_file, code_text())
    code_dirty = false
    load_catalog(ROOT, PROJECT)
    if setting("code_check") then
      check_code()
    end
  end
end
fn take_portrait() then          # the picture the Hub shows
  for t in things then
    if t.shape == "camera" and t.on then
      var wire = wireframe
      wireframe = false
      draw_scene(t, 0, 0, 480, 270)
      wireframe = wire
      save_picture(PROJECT + "/thumb.rgb")
      unclip()
      begin_2d()
      return 0
    end
  end
end
fn save_all() then
  pose_off()
  keep_clip()
  keep_plan()
  save_code()
  save_lands()
  keep_fx()
  keep_ui()
  keep_visual()
  keep_material()
  keep_table()
  keep_talk()
  if inside_prefab != "" then
    save_prefab()
    return 0
  end
  var now = scene_text()
  if now != saved then
    write_text(scene_path(scene_file), now)
    if scene_file == "main" then
      take_portrait()
    end
    saved = now
    scene_text_now = now
    drop_autosave()
  end
end
# Asks Arc itself whether the open script is written correctly.
fn check_code() then
  bad_line = -1
  call(libc, "setenv", [I, S, S, I], ["CHECK_FILE", code_file, 1])
  system("cd \"$ENGINE_PROJECT\"; \"$ENGINE_ROOT/arc/arc\" -n --skip-evaluation \"$CHECK_FILE\" > .check 2>&1")
  extra = read_messages(read_text(PROJECT + "/.check"))
  bad_words = ""
  for l in extra then
    if l[1] != "" then
      bad_line = l[2] - 1
      bad_words = split_string(l[0], "   (")[0]
    end
  end
  if len_of(extra) == 0 then       # what Arc allows, but nobody means
    for t in why_traps(code_text()) then
      append_list(extra, ["Careful: " + t[1] + "   (" + base_name(code_file) + ":" + to_string(t[0] + 1) + ")", code_file, t[0] + 1, 0, [["fix", t[2]], ["page", "traps"]]])
    end
  end
  log_size = -1
end
fn restore(state) then
  pose_off()
  if len_of(state) > 2 then
    put_films(state[2])
  end
  var keep = sel
  scene_from(state[0], state[1])
  snapshot = state
  sel = 0
  if thing_by_id(keep) != null then
    sel = keep
  end
  forget_gone()
end
# Called when the hand is off the mouse: anything that changed since last time becomes one undo step.
fn checkpoint() then
  guard_prefab()                     # before it is remembered: a prefab without its top object could not be restored
  var now = scene_text()
  var film = films()
  if now != snapshot[0] or films_changed(snapshot, film) then
    keep_clip()
    keep_plan()
    keep_fx()
    keep_ui()
    keep_visual()
    keep_material()
    keep_table()
    keep_talk()
    append_list(undo, snapshot)
    var most = clamp(setting("undo_steps"), 1, 100000)
    if len_of(undo) > most then
      var kept = []
      for i in range(len_of(undo) - most, len_of(undo)) then
        append_list(kept, undo[i])
      end
      undo = kept
    end
    redo = []
    snapshot = [now, ids_now(), film]
  else
    snapshot = [snapshot[0], snapshot[1], film]        # another clip was opened: nothing to undo
  end
end
# The open clip and Animator, the terrains, the open effect and screen, for undo: [name, text, name, text, terrains, name, text, name, text]
fn films() then
  var out = ["", "", "", "", land_states(), "", "", "", "", "", "", "", "", "", "", "", "", sp_state()[0], sp_state()[1]]
  if tab != null then
    out[13] = tab.name
    out[14] = open_table_text()
  end
  if talk_state[0] != null then
    out[15] = talk_state[0].name
    out[16] = talk_text(talk_state[0])
  end
  if mat_state[0] != null then
    out[11] = mat_state[0].name
    out[12] = material_text(mat_state[0])
  end
  if viz != null then
    out[9] = viz.name
    out[10] = visual_text(viz)
  end
  if anim != null then
    out[0] = anim.name
    out[1] = clip_text(anim)
  end
  if plan != null then
    out[2] = plan.name
    out[3] = states_text(plan)
  end
  if fxe != null then
    out[5] = fxe.name
    out[6] = fx_text(fxe)
  end
  if uie != null then
    out[7] = uie.name
    out[8] = ui_file_text(uie)
  end
  return out
end
fn films_changed(before, now) then
  if len_of(before) < 3 then
    return 0
  end
  var b = before[2]
  if lands_changed(b[4], now[4]) then
    return 1
  end
  if (b[5] == now[5] and b[6] != now[6]) or (b[7] == now[7] and b[8] != now[8]) or (b[9] == now[9] and b[10] != now[10]) or (b[11] == now[11] and b[12] != now[12]) or (b[13] == now[13] and b[14] != now[14]) or (b[15] == now[15] and b[16] != now[16]) or (b[17] == now[17] and b[18] != now[18]) then
    return 1
  end
  return (b[0] == now[0] and b[1] != now[1]) or (b[2] == now[2] and b[3] != now[3])
end
fn put_films(f) then
  put_lands(f[4])
  put_fx([f[5], f[6]])
  put_ui([f[7], f[8]])
  put_visual([f[9], f[10]])
  put_material([f[11], f[12]])
  put_table([f[13], f[14]])
  put_talk([f[15], f[16]])
  put_sp(f[17], f[18])           # in flat_panel.arc
  if f[0] != "" then
    var now = ""
    if anim != null then
      now = clip_text(anim)
    end
    if now != f[1] then
      var at = anim_at
      if anim == null then
        open_clip(f[0])
      elif anim.name != f[0] then
        open_clip(f[0])
      end
      anim = clip_from(f[0], f[1])
      anim_at = at
      anim_track = -1
      tl_drag = null
      keep_clip()
    end
  end
  if f[2] != "" then
    var now = ""
    if plan != null then
      now = states_text(plan)
    end
    if now != f[3] then
      if plan == null then
        open_plan(f[2])
      elif plan.name != f[2] then
        open_plan(f[2])
      end
      plan = states_from(f[2], f[3])
      plan_sel = null
      plan_drag = null
      keep_plan()
    end
  end
end
fn undo_scene(from, to) then
  checkpoint()
  if len_of(from) > 0 then
    append_list(to, snapshot)
    var s = from[len_of(from) - 1]
    pop_list(from)
    restore(s)
  end
end

# ---- the game runs as its own program, so a crash never takes the editor along ----
fn start_run() then
  back_to_scene()
  save_all()
  if not code_broken() then
    extra = []
  end
  tracing = setting("explain_errors")
  var problem = build_project(ROOT, PROJECT, scene_file)
  tracing = false
  if problem != "" then
    complain("Error: " + problem)
    show_tab("Console")
    return 0
  end
  for l in left_out then
    complain(l)
  end
  if share_mem != null then
    call(libc, "munmap", [I, P, I], [share_mem, SHARE_BYTES])
  end
  share_file = "/dev/shm/arcade-" + to_string(call(libc, "getpid", [I], []))
  call(libc, "unlink", [I, S], [share_file])
  open_share(share_file)
  shown_picture = 0
  paused = false
  share_set(0, 1280)
  share_set(4, 720)
  call(libc, "setenv", [I, S, S, I], ["GAME_SHARE", share_file, 1])
  set_env("TEST_MUTE", setting_named("test_mute").now)
  set_env("TEST_SPEED", num(setting("test_speed")))
  stats_on = stats_on or setting("test_fps")
  call(libc, "setenv", [I, S, S, I], ["EDITOR_PID", to_string(call(libc, "getpid", [I], [])), 1])
  system("cd \"$ENGINE_PROJECT\"; SDL_NO_SIGNAL_HANDLERS=1 SDL_VIDEODRIVER=offscreen \"$ENGINE_ROOT/arc/arc\" -n .run.arc > .log 2>&1 & echo $! > \"$ENGINE_PROJECT/.pid\"")
  pid = trim(split_string(read_text(PROJECT + "/.pid"), "\n")[0])
  running = true
  game_focus = true
  log_size = -1
  if setting("play_shows") then
    show_tab("Game")
  end
  if setting("play_large") then
    show_tab("Game")
    maximized = tab_dock("Game")
  end
end
fn code_broken() then
  return bad_line >= 0 and len_of(extra) > 0
end
fn stop_run() then
  if running and is_alive() then
    system("kill " + to_string(to_int(pid)))
  end
end
fn is_alive() then
  return access("/proc/" + pid, 0) == 0
end
# "File ./scripts/player.arc, line 5, column 2" -> [path of the file, 5]
fn place_in(line) then
  if cut(line, 0, 5) == "File " then
    var b = split_string(line, ", line ")
    if len_of(b) > 1 then
      var path = cut(b[0], 5, len_of(b[0]))
      var copy = split_string(path, ".debug/")          # the copy that remembers its lines
      if len_of(copy) == 2 then
        var e = entry_of(cut(copy[1], 0, len_of(copy[1]) - 4))
        if e != null then
          path = e.path
        end
      end
      if cut(path, 0, 2) == "./" then
        path = PROJECT + cut(path, 1, len_of(path))
      end
      if find_in(path, PROJECT + "/") == 0 and not ends_with(path, "/.run.arc") then
        return [path, to_int(split_string(b[1], ",")[0])]
      end
    end
  end
  return ["", 0]
end
# Turns program output into console lines. An error and the place it happened become one line.
fn base_name(path) then
  var p = split_string(path, "/")
  return p[len_of(p) - 1]
end
var NOTE_KINDS = ["why", "fix", "who", "value", "arc", "page"]
fn read_messages(s) then           # [text, file, line, is it an error, notes: [[kind, words], ...]]
  var out = []
  var in_error = false
  for l in split_string(s, "\n") then
    if trim(l) != "" then
      var at = place_in(l)
      var note = split_string(trim(l), ": ")
      if at[0] != "" and len_of(out) > 0 and in_error then
        var last = out[len_of(out) - 1]
        if last[1] == "" then
          last[1] = at[0]
          last[2] = at[1]
        end
      elif in_error and cut(l, 0, 2) == "  " and l[2] != " " and contains(NOTE_KINDS, note[0]) and len_of(note) > 1 then
        append_list(out[len_of(out) - 1][4], [note[0], cut(trim(l), len_of(note[0]) + 2, 100000)])
      elif find_in(l, "Error: ") >= 0 or cut(l, 0, 19) == "Illegal Character: " then
        in_error = true
        if cut(l, 0, 7) == "Error: " then
          l = cut(l, 7, len_of(l))
        end
        append_list(out, [l, "", 0, 1, []])
      elif not (in_error and (l[0] == " " or cut(l, 0, 5) == "File ")) then     # not the quoted code
        in_error = false
        append_list(out, [l, "", 0, 0, []])
      end
    end
  end
  for l in out then
    if l[3] and l[1] != "" then
      if len_of(l[4]) == 0 then
        explain_message(l)
      end
      if find_in(l[1], "/.visual/") >= 0 then
        l[0] = l[0] + "   (" + block_title(l[1], l[2]) + ")"
      else
        l[0] = l[0] + "   (" + base_name(l[1]) + ":" + to_string(l[2]) + ")"
      end
    end
  end
  return out
end
fn explain_message(l) then         # what Arc itself has written becomes words that help
  var p = split_string(l[0], ": ")
  var message = l[0]
  if find_in(p[0], "Error") >= 0 and len_of(p) > 1 then
    message = cut(message, len_of(p[0]) + 2, len_of(message))
  end
  var w = explain_error(message, read_text(l[1]), l[2] - 1)
  l[0] = w.says
  for n in w.notes then
    if n[0] == "line" then
      l[2] = to_int(n[1])          # Arc often notices a mistake only much later
    else
      append_list(l[4], n)
    end
  end
  append_list(l[4], ["page", w.page])
end
fn read_log() then
  var ended = running and not is_alive()
  var s = read_text(PROJECT + "/.log")
  if len_of(s) != log_size or ended then
    log_size = len_of(s)
    log_lines = copy_list(extra)
    var place = null
    for l in read_messages(s) then
      append_list(log_lines, l)
      if l[1] != "" then
        place = [l[1], l[2], split_string(l[0], "   (")[0]]
      end
    end
    if place != null and ended and setting("error_beep") then
      beep()
    end
    var most = clamp(setting("console_max"), 10, 1000000)
    if len_of(log_lines) > most then
      var kept = []
      for i in range(len_of(log_lines) - most, len_of(log_lines)) then
        append_list(kept, log_lines[i])
      end
      log_lines = kept
    end
    if ended then
      running = false
      paused = false
      call(libc, "unlink", [I, S], [share_file])
      if setting("play_large") then
        maximized = -1
      end
      if is_shown("Game") and setting("end_shows") then
        show_tab("Scene")
      end
      for i in range(0, len_of(log_lines)) then
        if log_lines[i][3] then
          log_sel = i
        end
      end
      if place != null and setting("error_shows") then            # the game broke: show the guilty line
        show_place(place)
        show_tab("Console")
        active_tab = ["Script", "Visual"][find_in(place[0], "/.visual/") >= 0]
      end
    end
  end
end
fn show_place(at) then
  var path = at[0]
  if exists(path) and find_in(path, "/.visual/") >= 0 then
    var words = "Something went wrong here."
    if len_of(at) > 2 then
      words = at[2]
    end
    show_block(path, at[1], words)
  elif exists(path) then
    if path != code_file then
      save_code()
      open_code(path)
    end
    bad_line = at[1] - 1
    bad_words = ""
    if len_of(at) > 2 then
      bad_words = at[2]
    end
    set_cursor(bad_line, 0, false)
    see_cursor(20)
    show_tab("Script")
  end
end

# ---- adding and changing things ----
fn free_name(word) then
  if find_thing(word) == null then
    return word
  end
  var n = 1
  while find_thing(word + " (" + to_string(n) + ")") != null then
    n = n + 1
  end
  return word + " (" + to_string(n) + ")"
end
fn find_thing(name) then
  for t in things then
    if t.name == name then
      return t
    end
  end
  return null
end
fn add_thing(shape) then
  var word = word_for(SHAPE_WORDS, shape)
  if shape == "light" then
    word = "Point Light"
  elif shape == "spot" then
    word = "Spot Light"
  elif shape == "camera" then
    word = "Camera"
  elif shape == "empty" then
    word = "GameObject"
  end
  var at = spot_ahead()
  var t = new_thing(free_name(word), shape)
  var size = clamp(setting("new_size"), 0.01, 1000)
  t.x = at[0]
  t.y = 0.5 * size
  t.z = at[2]
  if shape == "light" or shape == "spot" then
    t.y = 3.0
    if shape == "spot" then
      t.y = 5.0
      t.rx = -90.0
      t.sx = 2.0
    end
    var c = setting("new_light")
    t.r = c[0]
    t.g = c[1]
    t.b = c[2]
    t.sx = t.sx * setting("new_light_power")
    t.sy = t.sy * setting("new_light_reach")
  elif shape == "camera" then
    like_view(t)
  elif shape == "empty" then
    t.y = 0.0
  else
    var c = setting("new_color")
    t.r = c[0]
    t.g = c[1]
    t.b = c[2]
    t.look = setting("new_look")
    t.sx = size
    t.sy = size
    t.sz = size
    if shape == "capsule" then
      t.sy = 2.0 * size
      t.y = 1.0 * size
    end
    if setting("new_collider") then
      add_part(t, collider_for(shape))
    end
    if setting("new_body") then
      add_part(t, "physics_body")
    end
  end
  var ground = ground_under(t.x, t.z)
  if ground != null and shape != "camera" then
    t.y = t.y + ground
  end
  if flat_view then
    flat_place(t)
  end
  link_things()
  sel = t.id
  return t
end
# Ready-made objects with everything they need.
fn ragdoll_kit() then             # a figure made of simple shapes, hanging in the air
  var top = add_thing("empty")
  top.name = free_name("Ragdoll")
  top.y = 0.0
  var p = add_part(top, "ragdoll")
  set_val(p, "when", "start")
  set_val(p, "vanish_after", "0")
  for o in [["Body", "box", 0, 1.15, 0.5, 0.65, 0.28, 0.8, 0.3, 0.25], ["Head", "ball", 0, 1.65, 0.32, 0.34, 0.32, 0.9, 0.7, 0.55], ["Arm Left", "capsule", -0.34, 1.15, 0.15, 0.65, 0.15, 0.9, 0.7, 0.55], ["Arm Right", "capsule", 0.34, 1.15, 0.15, 0.65, 0.15, 0.9, 0.7, 0.55], ["Leg Left", "capsule", -0.14, 0.42, 0.19, 0.84, 0.19, 0.2, 0.25, 0.5], ["Leg Right", "capsule", 0.14, 0.42, 0.19, 0.84, 0.19, 0.2, 0.25, 0.5]] then
    var t = add_thing(o[1])
    t.name = o[0]
    t.x = top.x + o[2]
    t.y = 1.0 + o[3]
    t.z = top.z
    t.sx = o[4]
    t.sy = o[5]
    t.sz = o[6]
    t.r = o[7]
    t.g = o[8]
    t.b = o[9]
    t.parts = []
    t.parent = top.id
  end
  link_things()
  sel = top.id
  say("Press Play and it falls. For your own figures choose When: it dies.")
end
fn add_kit(what) then
  if what == "first" or what == "third" then
    if find_thing("Player") != null then
      complain("There is already a Player in this scene.")
      return 0
    end
    var eye = null
    for t in things then
      if t.shape == "camera" and eye == null then
        eye = t
      end
    end
    if eye == null then
      eye = add_thing("camera")
    end
    var t = add_thing("capsule")
    t.name = "Player"
    t.sx = 0.8
    t.sy = 1.8
    t.sz = 0.8
    t.y = 0.95
    t.r = 0.2
    t.g = 0.55
    t.b = 0.9
    add_part(t, "physics_body")
    if what == "first" then
      add_part(t, "first_person")
      add_part(t, "crosshair")
      add_part(t, "gun")
      say("The Player looks through " + eye.name + ". WASD walks, the left mouse button shoots.")
    else
      add_part(t, "third_person")
      if part_of(eye, "follow_camera") == null then
        add_part(eye, "follow_camera")
      end
      say("Added a Player. " + eye.name + " follows it now.")
    end
    add_part(t, "fall_limit")
    add_part(t, "footsteps")
  elif what == "area" then
    var t = add_thing("spot")
    t.name = free_name("Area Light")
    t.sz = 1.4
    var p = add_part(t, "light_settings")
    set_val(p, "panel_width", "2.0")
    set_val(p, "panel_height", "1.0")
  elif what == "mirror" or what == "volume" then
    var t = add_thing("empty")
    t.name = free_name(["Reflection Probe", "Light Volume"][what == "volume"])
    t.y = 2.5
    add_part(t, ["reflection_probe", "light_volume"][what == "volume"])
    say("Set the size of the room, then press Bake Light in the Lighting panel.")
  elif what == "post" then
    var t = add_thing("empty")
    t.name = free_name("Post Processing Volume")
    set_val(add_part(t, "post_volume"), "ready_look", "cinema")
    say("Choose a look in the Inspector, or switch on single effects. The Game view shows it.")
  elif what == "decal" then
    var t = add_thing("empty")
    t.name = free_name("Decal")
    add_part(t, "decal")
    say("Move it onto a surface: the pattern lies on whatever is inside its box.")
  elif what == "vcam" or what == "orbitcam" or what == "railcam" or what == "camzone" then
    add_camera_kit(what)
  elif what == "crate" then
    var t = add_thing("box")
    t.name = free_name("Crate")
    t.look = "wood"
    t.r = 0.75
    t.g = 0.5
    t.b = 0.28
    add_part(t, "physics_body")
  elif what == "ragdoll" then
    ragdoll_kit()
  elif what == "terrain" then
    new_terrain()
  elif what == "shapes" then
    level_menu()                   # in level.arc
  elif what == "tilemap" or what == "tilefloor" then
    new_tilemap(what == "tilemap") # in tile_panel.arc
  elif what == "zone" then
    var t = add_thing("empty")
    t.name = free_name("Trigger Zone")
    t.sx = 3.0
    t.sy = 2.0
    t.sz = 3.0
    t.y = 1.0
    set_val(add_part(t, "box_collider"), "trigger", "true")
    add_part(t, "touch_signal")
  elif what == "fire" then
    var t = add_thing("light")
    t.name = free_name("Fire")
    t.y = 0.4
    t.r = 1.0
    t.g = 0.5
    t.b = 0.15
    t.sx = 1.6
    add_part(t, "particles")
    add_part(t, "flicker")
  elif find_in(what, "flat_") == 0 then
    flat_kit(what)               # in flat_view.arc
  end
end
var thing_clip = ""
fn paste_things() then
  if thing_clip == "" then
    say("Copy an object first.")
    return 0
  end
  var made = things_from(thing_clip, null)
  shift_family(made, 0.5, 0, 0.5 * (not flat_view))
  made[0].name = free_name(split_string(made[0].name, " (")[0])
  sel = made[0].id
end
# Lets a thing down onto whatever is under it.
fn to_ground(t) then
  link_things()
  measure(t)
  var ids = []
  for b in branch(t) then
    append_list(ids, b.id)
  end
  var top = -100000.0
  for o in things then
    if has_mesh(o) and o.on and not contains(ids, o.id) then
      measure(o)
      var high = o.y + o.hy
      if land_of(o) != null then
        high = ground_height(t.x, t.z)
      elif own_shape(o) != null or tiles_of(o) != null then
        high = shape_floor(o, t)
      end
      if abs(o.x - t.x) < o.hx and abs(o.z - t.z) < o.hz and high <= t.y + 0.01 and high > top then
        top = high
      end
    end
  end
  if top < -99999 then
    say("There is nothing under " + t.name + ".")
  else
    stand_at(t, t.x, top, t.z)
  end
end
fn like_view(t) then
  if flat_view then
    t.x = round_to(cam.x, 0.01)
    t.y = round_to(cam.y, 0.01)
    return 0
  end
  t.x = round_to(cam.x, 0.01)
  t.y = round_to(cam.y, 0.01)
  t.z = round_to(cam.z, 0.01)
  t.rx = round_to(cam.rx, 0.1)
  t.ry = round_to(cam.ry, 0.1)
  t.rz = 0.0
end
# Puts a prefab or model into the scene, standing on the given point.
fn random_part() then            # 0 to 1
  return randint(10000) / 10000.0
end
fn put_asset(kind, name, at) then
  var t = null
  if kind == "picture" or kind == "frames" then
    put_sprite(name, [at[0], at[1] + 0.5 * (not flat_view), at[2]])
    return 0
  end
  if kind == "prefab" and name == inside_prefab then
    say("A prefab cannot contain itself.")
    return 0
  end
  look_file = null
  if kind == "prefab" then
    t = add_prefab(name, at[0], at[1], at[2])
    if setting("place_turn") > 0 then
      t.ry = t.ry + random_part() * setting("place_turn")
    end
    if setting("place_vary") > 0 then
      var k = 1 + (random_part() * 2 - 1) * setting("place_vary")
      t.sx = t.sx * k
      t.sy = t.sy * k
      t.sz = t.sz * k
    end
    follow(t)                      # its children turn and grow along
  elif kind == "effect" then
    t = new_thing(free_name(nice_name(name)), "empty")
    set_val(add_part(t, "particle_effect"), "effect", name)
    var f = fx_named(name)
    if f != null then                     # what falls from the sky begins up there
      for l in f.layers then
        if l.v[7] == "box" and l.v[15][1] < -0.5 then
          at = [at[0], at[1] + clamp(abs(l.v[15][1]) * l.v[2] * 0.6, 0, 12), at[2]]
          break
        end
      end
    end
    t.x = at[0] + 0.0
    t.y = at[1] + 0.05
    t.z = at[2] + 0.0
    sel = t.id
    active_tab = "Scene"
    return 0
  elif kind == "screen" then
    t = new_thing(free_name(nice_name(name)), "empty")
    set_val(add_part(t, "ui_screen"), "screen", name)
    sel = t.id
    active_tab = "Scene"
    return 0
  else
    t = new_thing(free_name(capital(join(split_string(split_string(name, ".")[0], "_"), " "))), name)
    var real = model_of(name).size
    if real != null then                 # models from Blender know how big they are and which colours they have
      t.sx = real[0]
      t.sy = real[1]
      t.sz = real[2]
      t.r = 1.0
      t.g = 1.0
      t.b = 1.0
    end
    dress_model(t, name)
    var moving = len_of(model_of(name).moves) > 0
    if moving then
      add_part(t, "animation_player")
      set_val(t.parts[0], "movement", first_move(model_of(name)))
    end
    var rule = level_rule(name, collider_rule(name))
    if rule == "tiles" then
      add_part(t, "tile_collider")
    elif rule == "box" then
      add_part(t, "box_collider")
    elif rule == "exact" then
      var hull = add_part(t, ["mesh_collider", "capsule_collider"][moving])
      if moving and model_of(name).kit != null then
        figure_collider(t, hull)
      end
    end
  end
  if flat_view then
    shift_family(branch(t), at[0] - t.x, at[1] - t.y, 0 - t.z)
  else
    stand_at(t, at[0], at[1], at[2])
  end
  sel = t.id
  active_tab = "Scene"
end
fn delete_thing(t) then
  var ids = []
  for b in branch(t) then
    append_list(ids, b.id)
  end
  var left = []
  for o in things then
    if not contains(ids, o.id) then
      append_list(left, o)
    end
  end
  things = left
  if contains(ids, sel) then
    sel = 0
  end
  link_things()
end
fn double_thing(t) then
  var n = copy_family(t, t.x + 1, t.y, t.z)
  n.parent = t.parent
  n.name = free_name(split_string(t.name, " (")[0])
  link_things()
  sel = n.id
end
fn hang_on(id, parent) then
  var t = thing_by_id(id)
  if t == null or id == parent then
    return 0
  end
  for b in branch(t) then
    if b.id == parent then
      say("An object cannot be the child of its own child.")
      return 0
    end
  end
  t.parent = parent
  folded = without(folded, parent)
  link_things()
end

# ---- prefabs ----
# The topmost prefab this thing belongs to, or null.
fn prefab_root(t) then
  var found = null
  while t != null then
    if t.prefab != "-" then
      found = t
    end
    if t.parent == 0 then
      return found
    end
    t = thing_by_id(t.parent)
  end
  return found
end
fn file_name(words) then
  var out = ""
  for c in split_string(words, " (")[0] then
    if is_letter(c) and char_at(c, 0) > 0 then
      out = out + c
    else
      out = out + "_"
    end
  end
  return out
end
fn write_prefab(t, name) then
  pose_off()
  var kept = t.prefab
  t.prefab = "-"
  write_text(own_file(prefab_path(name)), lines_for(branch(t)))
  t.prefab = kept
end
fn make_prefab(t) then
  if t == null then                # nothing to make it from: offer something to start with
    open_menu("action", prefab_menu(), mouse_x, mouse_y, 170)
    return 0
  end
  var word = file_name(t.name)
  var name = word
  var n = 1
  while exists(prefab_path(name)) then
    n = n + 1
    name = word + "_" + to_string(n)
  end
  write_prefab(t, name)
  t.prefab = name
  refresh_files()
  asset_find = ""
  asset_sel = name
  show_tab("Project")
  say("Created prefab " + name + ".")
end
# Builds one instance again from its file. Name, place, rotation and parent stay, and so do component values
# that were changed on its top object. before: the components the prefab had until now.
# shortcut: other changes made to a single instance are lost; compare field by field when more is needed
# A prefab without an object in the scene: made there for a moment, written, and taken out again.
fn start_prefab(what, name) then
  if exists(prefab_path(name)) then
    complain("There is already a prefab named " + name + ".")
    return 0
  end
  back_to_scene()
  var was = sel
  sel = 0
  if ends_with(what, ".mesh") or ends_with(what, ".obj") then
    put_asset("model", what, [0, 0, 0])
  elif contains(["crate", "zone", "fire"], what) then
    add_kit(what)
  else
    add_thing(what)
  end
  var t = thing_by_id(sel)
  t.name = join(split_string(name, "_"), " ")
  t.x = 0.0
  t.z = 0.0
  write_prefab(t, name)
  delete_thing(t)
  sel = was
  refresh_files()
  asset_find = ""
  asset_sel = name
  show_tab("Project")
  if setting("prefab_opens") then
    enter_prefab(name)
    say("Created prefab " + name + ". Build it here, then press Scene at the top left to go back.")
  else
    say("Created prefab " + name + ". Double-click it to open it.")
  end
end
# A copy beside the original, with the next free number.
fn double_asset(a) then
  var from = asset_path(a)
  var ending = base_name(from)
  ending = cut(ending, find_in(ending, "."), len_of(ending))
  if a[0] == "clip" or a[0] == "animator" then
    keep_clip()
    keep_plan()
  end
  var dir = cut(own_file(from), 0, len_of(own_file(from)) - len_of(last_name(from)) - 1)
  var n = 2
  while exists(dir + "/" + a[2] + "_" + to_string(n) + ending) or file_named(a[2] + "_" + to_string(n) + ending) != "" then
    n = n + 1
  end
  var name = a[2] + "_" + to_string(n)
  if contains(["scene", "prefab", "effect", "screen", "visual", "material", "table", "talk"], a[0]) then
    save_all()
  elif a[0] == "script" then
    save_code()
  end
  set_env("ASSET", from)
  set_env("ASSET_TO", dir + "/" + name + ending)
  system("mkdir -p \"$(dirname \"$ASSET_TO\")\" && cp -- \"$ASSET\" \"$ASSET_TO\"")
  if a[0] == "script" then            # two classes with one name would get in each other's way
    var text = read_text(dir + "/" + name + ending)
    write_text(dir + "/" + name + ending, join(split_string(text, "class " + class_word(capital(a[2])) + "\n"), "class " + class_word(capital(name)) + "\n"))
  end
  refresh_files()
  asset_sel = [name, name + ending][contains(["sound", "picture", "material", "frames"], a[0])]
  say("Created " + name + ".")
end
# Lets the desktop ask for files. The answer lands in .chosen, watch_chosen takes it from there.
var choosing = false
fn choose_files() then
  choosing = true
  call(libc, "unlink", [I, S], [PROJECT + "/.chosen"])
  system("(if command -v kdialog > /dev/null; then kdialog --title 'Import into Arcade' --multiple --separate-output --getopenfilename \"$HOME\" 'Models, textures and sounds (*.blend *.glb *.gltf *.fbx *.stl *.ply *.obj *.mesh *.png *.webp *.wav)'; elif command -v zenity > /dev/null; then zenity --file-selection --multiple --separator='\n' --title='Import into Arcade'; else echo NOWINDOW; fi > \"$ENGINE_PROJECT/.chosen.new\" 2> /dev/null; mv \"$ENGINE_PROJECT/.chosen.new\" \"$ENGINE_PROJECT/.chosen\") &")
end
fn watch_chosen() then
  if not choosing then
    return 0
  end
  if not exists(PROJECT + "/.chosen") then
    return 0
  end
  choosing = false
  for l in split_string(read_text(PROJECT + "/.chosen"), "\n") then
    if l == "NOWINDOW" then
      complain("Drop the files onto this window instead: neither kdialog nor zenity is installed.")
    elif trim(l) != "" then
      append_list(dropped, l)
    end
  end
  call(libc, "unlink", [I, S], [PROJECT + "/.chosen"])
end
# Right click on a file: what the menu's entries do.
fn file_action(what) then
  var a = asset_menu
  var t = thing_by_id(sel)
  if a == null then
    return 0
  end
  if what == "place asset" and a[0] == "sound" then
    var box = add_thing("empty")
    box.name = free_name(capital(a[2]))
    set_val(add_part(box, "sound_source"), "sound_name", a[1])
    show_tab("Scene")
  elif what == "place asset" then
    put_asset(a[0], a[1], spot_ahead())
    show_tab("Scene")
  elif what == "pick copies" then
    var ids = []
    for o in things then
      if o.prefab == a[1] then
        append_list(ids, o.id)
      end
    end
    if len_of(ids) > 0 then
      look_file = null
      sel = ids[0]
      also = without(ids, sel)
    end
    say(to_string(len_of(ids)) + " copies of " + a[2] + " in this scene.")
  elif what == "use asset" and t == null then
    say("Select an object first.")
  elif what == "use asset" and contains(["clip", "animator", "effect", "screen", "talk"], a[0]) then
    give_film(t, a[0], a[1])
  elif what == "use asset" and a[0] == "script" then
    give_component(t, a[1])
    say("Added " + a[2] + " to " + t.name + ".")
  elif what == "use asset" then
    t.look = a[1]
    say("Put " + a[2] + " on " + t.name + ".")
  elif what == "first scene" then
    change_opt(setting_named("start_scene"), a[1])
    say("The finished game starts with " + a[2] + ".")
  elif what == "double asset" then
    double_asset(a)
  elif what == "look asset" then
    look_file = a
    look_down = 0.0
    show_tab("Inspector")
  elif what == "copy name" then
    clipboard_set(a[1])
    say("Copied " + a[1] + ".")
  elif what == "show asset" then
    show_in_files(asset_path(a))
  end
end
fn open_help(place) then         # a page of the manual, with the part behind #
  # not every desktop hands the part behind # to the browser, so a small page leads there
  system("mkdir -p \"$ENGINE_PROJECT/.debug\"")
  write_text(PROJECT + "/.debug/help.html", "<!DOCTYPE html><meta charset=utf-8><title>Arcade</title><script>location.replace(\"file://\" + encodeURI(" + "\"" + ROOT + "/docs/\") + \"" + place + "\")</script>")
  system("xdg-open \"$ENGINE_PROJECT/.debug/help.html\" > /dev/null 2>&1 &")
end
fn show_in_files(path) then      # file managers that can, mark the file; others open its folder
  set_env("ASSET", path)
  system("(gdbus call --session --dest org.freedesktop.FileManager1 --object-path /org/freedesktop/FileManager1 --method org.freedesktop.FileManager1.ShowItems \"['file://$ASSET']\" '' || xdg-open \"$(dirname \"$ASSET\")\") > /dev/null 2>&1 &")
end
fn pick_these(ids) then
  look_file = null
  if len_of(ids) == 0 then
    sel = 0
    also = []
    return 0
  end
  sel = ids[0]
  also = without(ids, sel)
end
# One small step. Left, right and away are meant the way the Scene view looks, along the closest axis.
fn nudge(t, way) then
  if flat_view then
    way = [way, "up", "down"][1 + index_in(["ahead", "near"], way)]
  end
  var step = setting("nudge")
  if snap_on then
    step = snap_size
  end
  var turn = round_to(cam.ry, 90) * PI / 180
  var i = index_in(["left", "right", "ahead", "near"], way)
  var d = [0.0, step * [1, -1][way == "down"], 0.0]
  if i >= 0 then
    var side = [-1, 1, 0, 0][i] * step
    var back = [0, 0, -1, 1][i] * step
    d = [round_to(cos(turn), 1) * side + round_to(sin(turn), 1) * back, 0.0, round_to(cos(turn), 1) * back - round_to(sin(turn), 1) * side]
  end
  t.x = round_to(t.x + d[0], 0.0001)
  t.y = round_to(t.y + d[1], 0.0001)
  t.z = round_to(t.z + d[2], 0.0001)
  move_others(d[0], d[1], d[2])
  follow_parents()
end
fn renew(old, before) then
  var t = add_prefab(old.prefab, old.x, old.y, old.z)
  t.name = old.name
  t.active = old.active
  t.parent = old.parent
  for p in old.parts then
    var new = part_of(t, p.kind)
    if new != null then
      var was = null
      for b in before then
        if b.kind == p.kind and was == null then
          was = b
        end
      end
      for v in p.vals then
        var usual = ""
        if was != null then
          usual = value_of(was, v[0], "")
        end
        if v[1] != usual then
          set_val(new, v[0], v[1])
        end
      end
    end
  end
  t.last = placement(t)
  t.rx = old.rx
  t.ry = old.ry
  t.rz = old.rz
  link_things()
  follow(t)
  if sel == old.id then
    sel = t.id
  end
  delete_thing(old)
end
fn renew_all(name, except, before) then
  var list = []
  for t in things then
    if t.prefab == name and t.id != except then
      append_list(list, t)
    end
  end
  for t in list then
    renew(t, before)
  end
  return len_of(list)
end
fn apply_prefab(root) then
  if inside_prefab != "" then
    say("Open " + root.prefab + " itself to change it, or go back to the scene.")
    return 0
  end
  var name = root.prefab
  var before = read_prefab(name)[0].parts
  if find_in(prefab_path(name), "/addons/") >= 0 then
    say("This prefab belongs to an add-on. The project now has its own version.")
  end
  write_prefab(root, name)
  say("Applied to prefab " + name + ". Other instances updated: " + to_string(update_copies(name, root.id, before)))
end
# Builds every copy again, in the open scene and in the files of the others. except: the id of one that stays.
fn update_copies(name, except, before) then
  var count = renew_all(name, except, before)
  var here = [things, next_id, world, sel]
  for f in scenes then
    if f != scene_file + ".scene" then
      world = World()
      scene_from(read_text(asset_file("", f)), null)
      var changed = renew_all(name, 0, before)
      if changed then
        write_text(asset_file("", f), scene_text())
        count = count + changed
      end
    end
  end
  things = here[0]
  next_id = here[1]
  world = here[2]
  sel = here[3]
  link_things()
  forget_gone()                    # the copies were built again, so the old ones are no longer selected
  portraits = []
  return count
end

# ---- files ----
fn create_file(kind, name) then
  if kind == "folder" then
    create_folder(name)
    return 0
  end
  for c in name then
    if not is_letter(c) then
      complain("Names may only use letters, numbers and _.")
      return 0
    end
  end
  var first = char_at(name, 0)
  if first >= 48 and first <= 57 then
    complain("A name cannot start with a number.")
    return 0
  end
  if kind == "addon" then
    create_addon(name)
    return 0
  end
  if kind == "prefab" then
    start_prefab(prefab_start, name)
    return 0
  end
  if kind == "effect" or kind == "screen" then
    if exists([fx_path(name), screen_path(name)][kind == "screen"]) then
      complain("There is already one with the name " + name + ".")
    elif kind == "effect" then
      create_effect(name)
    else
      create_screen(name, screen_start)
    end
    return 0
  end
  if kind == "clip" or kind == "animator" then
    create_film(kind, name)
    return 0
  end
  if kind == "visual" then
    create_visual(name, visual_begin)
    return 0
  end
  if kind == "material" then
    create_material(name, mat_begin)
    return 0
  end
  if kind == "table" then
    create_table(name)
    return 0
  end
  if kind == "talk" then
    create_talk(name)
    return 0
  end
  if kind == "script" then
    var path = asset_file("scripts", name + ".arc")
    if entry_of(name) != null then
      if entry_of(name).source != "" then
        complain("There is already a visual script named " + name + ".")
        return 0
      end
    end
    if not exists(path) then
      var kind = setting("new_script")
      if kind != "example" then
        var inside = ""
        if kind != "nothing" then
          inside = "  fn start(self, me) then\n    \n  end\n  fn update(self, me, dt) then\n    \n  end\n"
        end
        write_text(path, "class " + class_word(capital(name)) + "\n" + inside + "end\n")
      end
    end
    if not exists(path) then
      write_text(path, "# What this component does, in one sentence.\nclass " + class_word(capital(name)) + "\n  var speed = 60.0      # Degrees per second.\n\n  # runs once at the beginning\n  fn start(self, me) then\n    print(\"Hello from \" + me.name)\n  end\n\n  # runs every frame, dt = seconds since the last frame\n  fn update(self, me, dt) then\n    me.ry = me.ry + self.speed * dt\n  end\nend\n")
    end
    save_code()
    open_code(path)
    show_tab("Script")
    load_catalog(ROOT, PROJECT)
    if thing_by_id(sel) != null and setting("script_attach") then
      give_component(thing_by_id(sel), name)
    end
  else
    save_all()
    if not exists(scene_path(name)) then
      var text = read_text(ROOT + "/core/new.scene")
      write_text(scene_path(name), text)
      open_scene_file(name)
      if setting("new_sky") != "Usual" then
        use_sky(setting("new_sky"))
        write_text(scene_path(name), scene_text())
      end
    end
    open_scene_file(name)
    show_tab("Scene")
  end
  refresh_files()
end
fn open_asset(a) then
  if a[0] == "folder" then
    go_folder(a[1])
  elif a[0] == "light" then
    show_tab("Lighting")
  elif a[0] == "nav" then
    show_tab("Navigation")
  elif a[0] == "material" then
    open_material(a[2])
    show_tab("Shader")
  elif a[0] == "table" then
    open_table(a[1])
    show_tab("Tables")
  elif a[0] == "talk" then
    open_talk_file(a[1])
    show_tab("Talk")
  elif a[0] == "other" then
    set_env("ASSET", asset_path(a))
    system("xdg-open \"$ASSET\" > /dev/null 2>&1 &")
  elif a[0] == "visual" then
    open_visual(a[1])
    show_tab("Visual")
  elif a[0] == "script" then
    save_code()
    if setting("code_app") != "" then
      set_env("CODE_APP", setting("code_app"))
      set_env("ASSET", asset_path(a))
      system("cd \"$ENGINE_PROJECT\"; $CODE_APP \"$ASSET\" > /dev/null 2>&1 &")
      return 0
    end
    open_code(asset_path(a))
    show_tab("Script")
  elif a[0] == "scene" then
    save_all()
    open_scene_file(a[1])
    show_tab("Scene")
  elif a[0] == "sound" then
    look_file = a
    listen(a)
  elif a[0] == "prefab" then
    enter_prefab(a[1])
  elif a[0] == "frames" then
    open_frames(a[1])
  elif a[0] == "clip" then
    if follow_selection() == null then
      look_file = a
      say("Select an object with an Animation to edit this clip, or drop the clip onto one.")
    else
      open_clip(a[1])
      show_tab("Animation")
    end
  elif a[0] == "effect" then
    open_fx(a[1])
    show_tab("Particles")
  elif a[0] == "screen" then
    open_screen(a[1])
    show_tab("UI")
  elif a[0] == "animator" then
    follow_plan()
    open_plan(a[1])
    show_tab("Animator")
  else
    open_viewer(a)
  end
end
fn asset_path(a) then
  if a[0] == "folder" then
    return PROJECT + "/" + a[1]
  elif a[0] == "frames" then
    return asset_file("textures", a[1])
  elif a[0] == "scene" then
    return scene_path(a[1])
  elif a[0] == "prefab" then
    return prefab_path(a[1])
  elif a[0] == "script" then
    return asset_file("scripts", a[1] + ".arc")
  elif a[0] == "visual" then
    return visual_path(a[1])
  elif a[0] == "picture" then
    return asset_file("textures", a[1])
  elif a[0] == "clip" then
    return clip_path(a[1])
  elif a[0] == "animator" then
    return states_path(a[1])
  elif a[0] == "effect" then
    return fx_path(a[1])
  elif a[0] == "screen" then
    return screen_path(a[1])
  elif a[0] == "light" then
    return light_path(a[1])
  elif a[0] == "nav" then
    return nav_path(a[1])
  elif a[0] == "table" or a[0] == "talk" then
    return asset_file(a[0] + "s", a[1] + "." + a[0])
  end
  return asset_file(a[0] + "s", a[1])
end
fn trash_asset(a) then
  back_to_scene()
  if a[0] == "folder" then
    trash_folder(a[1])
    return 0
  end
  if a[0] == "scene" and a[1] == scene_file then
    complain("Open another scene before moving this one to the trash.")
    return 0
  end
  if find_in(asset_path(a), "/addons/") >= 0 then
    complain(a[2] + " belongs to an add-on. Switch the add-on off in the Add-ons panel instead.")
    return 0
  end
  if a[0] == "clip" and anim != null then
    keep_clip()
    if anim.name == a[1] then
      anim = null                    # or it would be written again
      anim_stop()
    end
  elif a[0] == "animator" and plan != null then
    if plan.name == a[1] then
      plan = null
    end
  end
  if a[0] == "effect" then
    keep_fx()
    fxe = null
    fx_files = []
  elif a[0] == "screen" then
    keep_ui()
    uie = null
    ui_files = []
  end
  if a[0] == "visual" then
    keep_visual()
    viz = null
  end
  if a[0] == "material" then
    keep_material()
    if open_material_name() == a[2] then
      close_material()
    end
  end
  if a[0] == "table" or a[0] == "talk" then
    forget_open(a[0], a[1])
  end
  if asset_path(a) == code_file then
    save_code()
    code_file = ""
  end
  var path = asset_path(a)
  call(libc, "setenv", [I, S, S, I], ["ASSET", path, 1])
  system("gio trash -- \"$ASSET\"")
  if exists(path) then
    complain("Could not move " + a[2] + " to the trash.")
  else
    say("Moved " + a[2] + " to the trash.")
  end
  refresh_files()
end
# Gives a file of the project a new name, and everything that mentions it too.
fn rename_asset(a, name) then
  if a[0] == "folder" then
    rename_folder(a[1], name)
    return 0
  end
  if a[0] == "light" or a[0] == "nav" then
    complain("This file has the name of its scene. Rename the scene instead.")
    return 0
  end
  if not only_letters(name, "") then
    complain("Names may only use letters, numbers and _.")
    return 0
  end
  var ending = [".arc", ".prefab", ".scene", ".obj", ".wav", ".anim", ".states", ".fx", ".ui", ".visual", ".mat", ".table", ".talk", ".frames"][clamp(index_in(["script", "prefab", "scene", "model", "sound", "clip", "animator", "effect", "screen", "visual", "material", "table", "talk", "frames"], a[0]), 0, 13)]
  if ends_with(a[1], ".mesh") then
    ending = ".mesh"
  elif ends_with(a[1], ".land") then
    ending = ".land"
  elif ends_with(a[1], ".shape") then
    ending = ".shape"
  elif ends_with(a[1], ".tiles") then
    ending = ".tiles"
  elif a[0] == "picture" then
    ending = cut(a[1], find_in(a[1], "."), len_of(a[1]))
  end
  if a[0] == "other" then
    ending = ["", cut(a[1], find_in(a[1], "."), len_of(a[1]))][find_in(a[1], ".") > 0]
  end
  var from = asset_path(a)
  var folder_path = cut(from, 0, len_of(from) - len_of(base_name(from)))
  var to = folder_path + name + ending
  if exists(to) or file_named(name + ending) != "" then
    complain("There is already a file named " + name + ending + ".")
    return 0
  end
  if a[0] == "scene" and a[1] == "main" then
    complain("The scene main has to keep its name, the game starts with it.")
    return 0
  end
  back_to_scene()
  save_all()
  if call(libc, "rename", [I, S, S], [from, to]) != 0 then
    complain("Could not rename " + a[2] + ".")
    return 0
  end
  if code_file == from then
    code_file = to
  end
  if a[0] == "visual" then
    viz = null
  end
  read_files(PROJECT)
  var old = a[1]
  var new = name
  if contains(["model", "sound", "picture", "material", "frames"], a[0]) then
    new = name + ending
  end
  var pairs = [["\t", "\t"], ["\t", ";"], ["|", ";"], ["=", ";"], ["=", "|"], ["=", "\n"]]
  if a[0] == "material" then           # an object can have values of its own behind the name
    append_list(pairs, ["\t", "?"])
    material_renamed(old, new)
  elif a[0] == "picture" then
    append_list(pairs, ["=", "\t"])
    append_list(pairs, ["=", "&"])
  end
  # scenes and prefabs name their scripts, prefabs, models and sounds between separators
  var files = []
  for f in project_files then
    if ends_with(f, ".scene") or ends_with(f, ".prefab") or (ends_with(f, ".mat") and a[0] == "picture") then
      append_list(files, PROJECT + "/" + f)
    end
  end
  for f in files then
    var text = read_text(f)
    var out = text
    for pair in pairs then
      out = join(split_string(out, pair[0] + old + pair[1]), pair[0] + new + pair[1])
    end
    if out != text then
      write_text(f, out)
    end
  end
  if a[0] == "clip" then               # Animators name their clips
    for f in project_files then
      if ends_with(f, ".states") then
        var s = states_from("", read_text(PROJECT + "/" + f))
        for one in s.states then
          if one[1] == old then
            one[1] = new
          end
        end
        write_text(PROJECT + "/" + f, states_text(s))
      end
    end
  end
  for f in project_files then          # buttons name the screens they open, blocks name everything
    if (a[0] == "screen" and ends_with(f, ".ui")) or ends_with(f, ".visual") then
      var words = read_text(PROJECT + "/" + f)
      var now = words
      if ends_with(f, ".ui") then
        now = join(split_string(words, "\ntarget\t" + old + "\n"), "\ntarget\t" + new + "\n")
      elif contains(["prefab", "scene", "sound", "clip", "effect", "screen", "picture", "table", "talk"], a[0]) then
        now = visual_renamed(words, a[0], old, new)
      elif a[0] == "script" or a[0] == "visual" then
        now = join(split_string(join(split_string(words, "\tof:" + old + "."), "\tof:" + new + "."), "\tto:" + old + "."), "\tto:" + new + ".")
      end
      if now != words then
        write_text(PROJECT + "/" + f, now)
        viz = null                       # read again when it is opened
      end
    end
  end
  forget_open(a[0], old)
  renamed_in_tables(a[0], old, new)
  if a[0] == "picture" then
    picture_renamed(old, new)          # in level.arc
    frames_renamed(old, new)           # in flat_panel.arc
  end
  fxe = null
  uie = null
  fx_files = []
  ui_files = []
  if a[0] == "clip" or a[0] == "animator" then
    anim = null
    plan = null
    anim_root = 0
    plan_of = 0
  end
  for f in file_marks then             # its own settings move along
    if f[0] == mark_key(a) and contains(["model", "sound", "picture"], a[0]) then
      f[0] = mark_key([a[0], new, ""])
      mark_dirty(4)
    end
  end
  if a[0] == "scene" then
    for e in [[".light", light_path(old)], [".nav", nav_path(old)]] then
      if file_named(old + e[0]) != "" then
        call(libc, "rename", [I, S, S], [e[1], cut(e[1], 0, len_of(e[1]) - len_of(last_name(e[1]))) + new + e[0]])
      end
    end
    nav_for = ""
  end
  if a[0] == "scene" and setting("start_scene") == old then
    put_setting("start_scene", new)
  end
  look_file = null
  refresh_files()
  if a[0] == "scene" and scene_file == old then
    scene_file = new
  end
  open_scene_file(scene_file)
  say("Renamed " + a[2] + " to " + name + ".")
end
fn import_files() then
  for path in dropped then
    var name = last_name(path)
    var known = false
    for ending in [".obj", ".mesh", ".png", ".webp", ".wav"] then
      known = known or ends_with(path, ending)
    end
    if not known then
      var form = lower(cut(name, clamp(len_of(name) - 5, 0, 9999), len_of(name)))
      if ends_with(form, ".glb") or ends_with(form, ".gltf") or ends_with(form, ".fbx") or ends_with(form, "blend") or ends_with(form, ".stl") or ends_with(form, ".ply") then
        import_with_blender(path, name)
      else
        complain("Arcade can import .blend .glb .gltf .fbx .stl .ply .obj .mesh models, .png and .webp pictures and .wav sounds, not " + name)
      end
    elif exists(asset_file("", name)) then
      complain("There is already a file named " + name + ".")
    else
      call(libc, "setenv", [I, S, S, I], ["ASSET", path, 1])
      call(libc, "setenv", [I, S, S, I], ["ASSET_TO", PROJECT + "/" + new_folder, 1])
      system("cp -- \"$ASSET\" \"$ASSET_TO/\"; case \"$ASSET\" in *.mesh) for t in .webp _n.webp _k.webp; do cp -n -- \"${ASSET%.mesh}$t\" \"$ASSET_TO/\"; done ;; esac 2> /dev/null")
      if ends_with(name, ".mesh") then
        for f in kit_files(path) then
          call(libc, "setenv", [I, S, S, I], ["ASSET", cut(path, 0, len_of(path) - len_of(name)) + f, 1])
          system("cp -n -- \"$ASSET\" \"$ASSET_TO/\" 2> /dev/null")
        end
      end
      say("Imported " + name + ".")
      asset_find = ""
      refresh_files()
    end
  end
end

# ---- folders: as many as you like, with your own names ----
var visual_begin = ""            # the ready visual script a new one starts as
fn go_folder(place) then         # "" the project itself, "enemies/bats", or "@addons"
  folder = place
  asset_top = 0
  asset_sel = ""
  asset_many = []
  asset_find = ""
  new_folder = ""
  if place != "" and place != "@addons" then
    new_folder = place + "/"
    var way = ""                     # opens it in the tree
    for p in split_string(place, "/") then
      way = way + p
      if way != place and not contains(open_folders, way) then
        append_list(open_folders, way)
      end
      way = way + "/"
    end
  end
end
fn folder_name_good(name) then
  if name == "" or name[0] == " " or name[len_of(name) - 1] == " " then
    return false
  end
  for c in name then
    if not is_letter(c) and c != " " and c != "-" then
      return false
    end
  end
  return true
end
fn folder_free(inside, name) then   # says why not
  if not folder_name_good(name) then
    complain("Folder names may use letters, numbers, spaces, - and _.")
    return false
  end
  if inside == "" and contains(["addons", "build", "pictures"], name) then
    complain("The engine uses the folder " + name + " itself. Choose another name.")
    return false
  end
  if exists(PROJECT + "/" + inside + name) then
    complain("There is already something named " + name + " here.")
    return false
  end
  return true
end
fn create_folder(name) then
  name = trim(name)
  if folder_free(new_folder, name) then
    call(libc, "mkdir", [I, S, I], [PROJECT + "/" + new_folder + name, 493])
    refresh_files()
    asset_sel = new_folder + name
    show_tab("Project")
    say("Created the folder " + name + ". Drag files onto it to put them in.")
  end
end
fn folder_above(path) then       # "a/b/c" -> "a/b"
  var name = last_name(path)
  return cut(path, 0, clamp(len_of(path) - len_of(name) - 1, 0, 9999))
end
fn paths_moved(from, to) then    # open files follow when their folder gets another place
  if find_in(code_file, PROJECT + "/" + from + "/") == 0 then
    code_file = PROJECT + "/" + to + cut(code_file, len_of(PROJECT + "/" + from), len_of(code_file))
  end
  viz = null
  if folder == from or find_in(folder, from + "/") == 0 then
    go_folder(to + cut(folder, len_of(from), len_of(folder)))
  end
  var open = []
  for f in open_folders then
    if f == from or find_in(f, from + "/") == 0 then
      f = to + cut(f, len_of(from), len_of(f))
    end
    append_list(open, f)
  end
  open_folders = open
end
fn rename_folder(path, name) then
  var inside = folder_above(path)
  if inside != "" then
    inside = inside + "/"
  end
  if name == last_name(path) or not folder_free(inside, name) then
    return 0
  end
  save_open_files()
  if call(libc, "rename", [I, S, S], [PROJECT + "/" + path, PROJECT + "/" + inside + name]) != 0 then
    complain("Could not rename " + path + ".")
    return 0
  end
  paths_moved(path, inside + name)
  refresh_files()
  say("Renamed the folder to " + name + ".")
end
fn save_open_files() then        # before files move
  save_code()
  keep_clip()
  keep_plan()
  keep_fx()
  keep_ui()
  keep_visual()
  keep_material()
  keep_table()
  keep_talk()
end
fn trash_folder(path) then
  if find_in(asset_file("", scene_file + ".scene"), PROJECT + "/" + path + "/") == 0 then
    complain("The open scene is in this folder. Open another scene first.")
    return 0
  end
  save_open_files()
  set_env("ASSET", PROJECT + "/" + path)
  system("gio trash -- \"$ASSET\"")
  if exists(PROJECT + "/" + path) then
    complain("Could not move " + path + " to the trash.")
    return 0
  end
  if find_in(code_file, PROJECT + "/" + path + "/") == 0 then
    code_file = ""
  end
  viz = null
  anim = null
  plan = null
  fxe = null
  uie = null
  fx_files = []
  ui_files = []
  if folder == path or find_in(folder, path + "/") == 0 then
    go_folder(folder_above(path))
  end
  refresh_files()
  say("Moved the folder " + last_name(path) + " with everything in it to the trash.")
end
fn full_folder() then            # is the chosen one a folder with files in it?
  if asset_menu == null then
    return false
  end
  return asset_menu[0] == "folder" and files_under(asset_menu[1]) > 0
end
fn files_under(path) then
  var n = 0
  for f in project_files then
    n = n + (find_in(f, path + "/") == 0)
  end
  return n
end
# Puts files and folders into another folder: list of [kind, name, words]. Everything finds them by their names there.
fn move_assets(list, place) then
  save_open_files()
  var to = PROJECT + "/"
  if place != "" then
    to = to + place + "/"
  end
  var count = 0
  for a in list then
    var from = asset_path(a)
    var name = last_name(from)
    if find_in(from, "/addons/") >= 0 or find_in(from, PROJECT + "/") != 0 then
      complain(a[2] + " belongs to an add-on and stays there.")
    elif a[0] == "scene" and a[1] == "main" then
      complain("The scene main stays at the top: the engine knows the project by it.")
    elif a[0] == "folder" and (place == a[1] or find_in(place, a[1] + "/") == 0) then
      complain("A folder cannot go into itself.")
    elif from != to + name then
      if exists(to + name) then
        complain("There is already something named " + name + " there.")
      elif call(libc, "rename", [I, S, S], [from, to + name]) != 0 then
        complain("Could not move " + name + ".")
      else
        count = count + 1
        if a[0] == "folder" then
          paths_moved(a[1], [place + "/", ""][place == ""] + name)
        elif code_file == from then
          code_file = to + name
        elif a[0] == "visual" then
          viz = null
        elif a[0] == "model" then            # its pictures go along
          var word = split_string(name, ".")[0]
          var old = cut(from, 0, len_of(from) - len_of(name))
          for f in with_first([word + ".webp", word + "_n.webp", word + "_k.webp"], kit_files(to + name)) then
            if exists(old + f) and not exists(to + f) then
              call(libc, "rename", [I, S, S], [old + f, to + f])
            end
          end
        end
      end
    end
  end
  asset_many = []
  look_file = null
  refresh_files()
  if count > 0 then
    say("Moved " + [to_string(count) + " files", "1 file"][count == 1] + " to " + [place, "the top of the project"][place == ""] + ".")
  end
end

# ---- everything the menus and buttons can do ----
fn addon_switch(name) then
  set_env("ADDON_PATH", PROJECT + "/addons/" + name + "/.off")
  system("if [ -e \"$ADDON_PATH\" ]; then rm -- \"$ADDON_PATH\"; else : > \"$ADDON_PATH\"; fi")
  refresh_files()
end
# reset, remove, up, down, copy, paste, new, edit and own, from the menu of a component
fn part_action(t, what, i) then
  if i >= len_of(t.parts) then
    return 0
  end
  var p = t.parts[i]
  edit_shape = -1
  if what == "reset" then
    p.vals = []
  elif what == "remove" then
    var left = []
    for k in range(0, len_of(t.parts)) then
      if k != i then
        append_list(left, t.parts[k])
      end
    end
    t.parts = left
  elif what == "up" or what == "down" then
    var j = i + 1 - 2 * (what == "up")
    if j >= 0 and j < len_of(t.parts) then
      t.parts[i] = t.parts[j]
      t.parts[j] = p
    end
  elif what == "copy" then
    part_clip = [p.kind, copy_vals(p.vals)]
  elif what == "paste" then
    if part_clip[0] == p.kind then
      p.vals = copy_vals(part_clip[1])
    else
      say("The copied values are from another kind of component.")
    end
  elif what == "new" then
    add_part(t, part_clip[0]).vals = copy_vals(part_clip[1])
  elif what == "edit" then
    var e = entry_of(p.kind)
    if e.source != "" then
      open_visual(e.kind)
      show_tab("Visual")
      return 0
    end
    save_code()
    open_code(e.path)
    show_tab("Script")
  elif what == "own" then
    var e = entry_of(p.kind)
    var path = asset_file("scripts", p.kind + ".arc")
    write_text(path, read_text(e.path))
    refresh_files()
    save_code()
    open_code(path)
    show_tab("Script")
    say("This project now has its own version of " + e.title + ". It replaces the built-in one here.")
  end
end
fn copy_vals(vals) then
  var out = []
  for v in vals then
    append_list(out, copy_list(v))
  end
  return out
end
var prefab_start = "empty"       # what the prefab that is being named starts with
fn name_new_prefab(start, name) then
  prefab_start = start
  naming = "prefab"
  var word = name
  var n = 1
  while exists(prefab_path(name)) then
    n = n + 1
    name = word + "_" + to_string(n)
  end
  focus_on("new name", name)
end
# A new clip or Animator, given to the chosen object at once.
fn create_film(kind, name) then
  var ending = [".anim", ".states"][kind == "animator"]
  if exists(asset_file("animations", name + ending)) then
    complain("There is already a file named " + name + ending + ".")
    return 0
  end
  var t = thing_by_id(sel)
  if kind == "clip" then
    write_text(asset_file("animations", name + ending), clip_text(Clip()))
    if t != null then
      if anim_thing(t) == null then
        give_film(t, kind, name)
      elif value_of_clip(anim_thing(t)) == "" then
        give_film(anim_thing(t), kind, name)
      end
      anim_root = anim_thing(t).id
    end
    refresh_files()
    open_clip(name)
    anim_on = t != null
    show_tab("Animation")
  else
    var s = States()
    if t != null then                  # what the object plays already becomes the first state
      var p = part_of(t, "animation")
      if p != null then
        if value_of(p, "clip", "") != "" then
          s.states = [[nice_name(value_of(p, "clip", "")), value_of(p, "clip", ""), 1.0, 240.0, 60.0]]
          s.first = s.states[0][0]
        end
        var left = []
        for q in t.parts then
          if q.kind != "animation" then
            append_list(left, q)
          end
        end
        t.parts = left
      end
      plan_of = t.id
    end
    write_text(asset_file("animations", name + ending), states_text(s))
    if t != null then
      give_film(t, kind, name)
    end
    refresh_files()
    open_plan(name)
    show_tab("Animator")
  end
  save_layout()
end
fn value_of_clip(t) then         # what its Animation plays; an Animator chooses its clips itself
  if part_of(t, "animation") == null then
    return "-"
  end
  return value_of(part_of(t, "animation"), "clip", "")
end
fn give_film(t, kind, name) then
  var part = ["animation", "animator", "particle_effect", "ui_screen", "conversation"][index_in(["clip", "animator", "effect", "screen", "talk"], kind)]
  var p = part_of(t, part)
  if p == null then
    p = add_part(t, part)
  end
  set_val(p, ["clip", "states", "effect", "screen", "talk"][index_in(["clip", "animator", "effect", "screen", "talk"], kind)], name)
  say(t.name + [" plays ", " shows "][kind == "screen" or kind == "talk"] + name + " now.")
end
fn do_action(what) then
  pose_off()
  var w = split_string(what + " -", " ")
  var t = thing_by_id(sel)
  var rest = cut(what, len_of(w[0]) + 1, len_of(what))
  if what == "save" then
    save_all()
  elif what == "back" then
    back_to_scene()
  elif what == "discard prefab" then
    leave_prefab(false)
  elif w[0] == "prefab" then
    enter_prefab(rest)
  elif w[0] == "tool" then
    tool = w[1]
  elif w[0] == "flip" then
    flip(w[1])
  elif what == "work light" then
    work_light = not work_light
  elif what == "settings" then
    open_settings("General")
  elif what == "project settings" then
    open_settings("Game")
  elif w[0] == "option" then
    set_find = rest
    set_top = 0.0
    show_tab("Settings")
  elif what == "undo" then
    undo_scene(undo, redo)
  elif what == "redo" then
    undo_scene(redo, undo)
  elif what == "play" then
    if running then
      stop_run()
    else
      start_run()
    end
  elif what == "pause" then
    if running then
      paused = not paused
      share_set(8, paused)
    end
  elif what == "step" then
    if running then
      paused = true
      share_set(8, 1)
      share_set(12, share_get(12) + 1)
    end
  elif what == "quit" then
    quit = true
  elif what == "new script" or what == "new scene" or what == "new addon" then
    naming = w[1]
    focus_on("new name", ["new_scene", "new_script", "my_addon"][(naming == "script") + (naming == "addon") * 2])
  elif what == "new clip" or what == "new animator" then
    naming = w[1]
    var word = "my_" + naming
    if t != null then
      word = lower(file_name(t.name)) + ["", "_states"][naming == "animator"]
    end
    var name = word
    var n = 1
    while exists(asset_file("animations", name + [".anim", ".states"][naming == "animator"])) then
      n = n + 1
      name = word + "_" + to_string(n)
    end
    focus_on("new name", name)
  elif what == "new effect" or (w[0] == "new" and w[1] == "screen") then
    naming = w[1]
    screen_start = "Empty"
    if len_of(rest) > 7 and naming == "screen" then        # "new screen Main Menu"
      screen_start = cut(rest, 7, len_of(rest))
    end
    var word = ["my_effect", ["my_screen", lower(file_name(screen_start))][screen_start != "Empty"]][naming == "screen"]
    var name = word
    var n = 1
    while exists([fx_path(name), screen_path(name)][naming == "screen"]) then
      n = n + 1
      name = word + "_" + to_string(n)
    end
    focus_on("new name", name)
  elif what == "visual code" then
    open_visual(asset_menu[1])
    viz_action("code")
  elif w[0] == "viz" then
    viz_action(rest)
  elif w[0] == "mat" then
    mat_action(rest)
  elif w[0] == "table" then
    table_action(rest)
  elif what == "talk to selection" then
    talk_to_selection()
  elif w[0] == "talk" then
    talk_action(rest)
  elif what == "new table" or what == "new talk" then
    naming = w[1]
    var name = w[1]
    var n = 1
    while contains([tables_list, talks_list][w[1] == "talk"], name) then
      n = n + 1
      name = w[1] + "_" + to_string(n)
    end
    focus_on("new name", name)
  elif w[0] == "new" and w[1] == "material" then     # "new material" or "new material Lava"
    mat_begin = cut(rest, 9, len_of(rest))
    var word = [file_name(mat_begin), "Material"][mat_begin == ""]
    var name = word
    var n = 1
    while file_named(name + ".mat") != "" then
      n = n + 1
      name = word + "_" + to_string(n)
    end
    naming = "material"
    focus_on("new name", name)
  elif w[0] == "new" and w[1] == "visual" then       # "new visual" or "new visual first_person"
    visual_begin = cut(rest, 7, len_of(rest))
    var word = "my_script"
    if visual_begin != "" then
      word = visual_begin
    elif t != null then
      word = lower(file_name(t.name))
    end
    var name = word
    var n = 1
    while entry_of(name) != null then
      n = n + 1
      name = word + "_" + to_string(n)
    end
    naming = "visual"
    focus_on("new name", name)
  elif what == "new folder" then
    naming = "folder"
    focus_on("new name", "New Folder")
  elif what == "own blocks" then
    viz_new_own_file()
  elif what == "go up" then
    go_folder(folder_above(folder))
  elif what == "trash many" then
    for a in copy_list(asset_many) then
      trash_asset(a)
    end
    asset_many = []
  elif w[0] == "fx" then
    fx_action(rest)
  elif w[0] == "ui" then
    ui_action(rest)
  elif w[0] == "effect" then
    put_asset("effect", rest, spot_ahead())
  elif w[0] == "anim" then
    anim_action(rest)
  elif w[0] == "plan" then
    plan_action(rest)
  elif what == "new prefab" then
    open_menu("action", prefab_menu(), mouse_x, mouse_y, 170)
  elif w[0] == "start" then
    name_new_prefab(w[2], file_name(word_for(PREFAB_STARTS, w[2])))
  elif what == "model prefab" then
    name_new_prefab(asset_menu[1], file_name(capital(asset_menu[2])))
  elif what == "view asset" then
    open_viewer(asset_menu)
  elif contains(["place asset", "pick copies", "use asset", "first scene", "double asset", "look asset", "copy name", "show asset"], what) then
    file_action(what)
  elif what == "import" then
    choose_files()
  elif w[0] == "folder" then
    open_asset(["folder", rest, rest])
  elif what == "rename asset" then
    if find_in(asset_path(asset_menu), "/addons/") >= 0 then
      complain(asset_menu[2] + " belongs to an add-on and keeps its name.")
    else
      naming = "rename"
      focus_on("new name", split_string(asset_menu[2], ".")[0])
    end
  elif what == "paste" then
    paste_things()
  elif what == "manual" then
    system("xdg-open \"$ENGINE_ROOT/docs/index.html\" > /dev/null 2>&1 &")
  elif what == "help visual" then
    open_help("visual-scripting.html")
  elif what == "how to" then
    system("xdg-open \"$ENGINE_ROOT/docs/how-to.html\" > /dev/null 2>&1 &")
  elif what == "hub" then
    system("\"$ENGINE_ROOT/editor.sh\" > /dev/null 2>&1 &")
  elif what == "restore autosave" then
    restore_autosave()
  elif what == "export" then
    export_game("file")
  elif what == "export folder" then
    export_game("folder")
  elif what == "find" then
    open_finder()
  elif what == "blender addon" then
    system("xdg-open \"$ENGINE_ROOT/tools\" > /dev/null 2>&1 &")
    say("In Blender: Edit > Preferences > Add-ons > Install from Disk, then choose arcade_export.py from this folder.")
  elif w[0] == "sky" then
    use_sky(rest)
  elif what == "select all" then
    also = []
    for o in things then
      if o.parent == 0 then
        append_list(also, o.id)
      end
    end
    if len_of(also) > 0 then
      sel = also[0]
      also = without(also, sel)
    end
  elif what == "show all" then
    for o in things then
      o.visible = 1
    end
  elif w[0] == "from" then
    flat_mode(false)
    if w[1] == "front" then
      view_from(0, 0)
    elif w[1] == "side" then
      view_from(0, 90)
    elif w[1] == "back" then
      view_from(0, 180)
    elif w[1] == "left" then
      view_from(0, -90)
    elif w[1] == "below" then
      view_from(89.9, 0)
    else
      view_from(-89.9, 0)
    end
  elif w[0] == "kit" then
    add_kit(w[1])
  elif w[0] == "draw" then
    start_block(rest)
  elif w[0] == "addon" then
    addon_switch(w[2])
  elif what == "refresh" then
    refresh_files()
  elif w[0] == "show" and w[1] == "folder" then
    set_env("ASSET", PROJECT + "/" + new_folder)
    system("xdg-open \"$ASSET\" > /dev/null 2>&1 &")
  elif what == "show files" then
    system("xdg-open \"$ENGINE_PROJECT\" > /dev/null 2>&1 &")
  elif what == "cut asset" then
    frames_for(asset_menu[1])    # in flat_panel.arc
  elif what == "open asset" then
    open_asset(asset_menu)
  elif what == "trash asset" and full_folder() then
    open_menu("action", [["", "Move " + asset_menu[2] + " and its " + to_string(files_under(asset_menu[1])) + " files to the trash?"], ["trash now", "Move to Trash"], ["nothing", "Keep It"]], mouse_x, mouse_y, 160)
  elif what == "trash asset" and setting("ask_trash") then
    open_menu("action", [["", "Move " + asset_menu[2] + " to the trash?"], ["trash now", "Move to Trash"], ["nothing", "Keep It"]], mouse_x, mouse_y, 160)
  elif what == "trash asset" or what == "trash now" then
    trash_asset(asset_menu)
  elif what == "error help" then
    if log_sel < len_of(log_lines) then
      var place = "errors.html"
      for n in log_lines[log_sel][4] then
        if n[0] == "page" and n[1] != "" then
          place = "errors.html#" + n[1]
        end
      end
      open_help(place)
    end
  elif what == "clear log" then
    log_sel = -1
    extra = []
    if not running then
      write_text(PROJECT + "/.log", "")
    end
    log_size = -1
    log_lines = []
  elif what == "reset layout" then
    standard_layout()
    save_layout()
  elif w[0] == "maximize" then
    if maximized == to_int(w[1]) then
      maximized = -1
    else
      maximized = to_int(w[1])
    end
  elif w[0] == "close" then
    close_tab(rest)
    save_layout()
  elif w[0] == "window" then
    show_tab(rest)
    save_layout()
  elif w[0] == "scene" then
    open_asset(["scene", rest, rest])
  elif w[0] == "component" and t == null then
    say("Select an object first.")
  elif w[0] == "component" then
    open_adder(cut(rest, 0, len_of(rest)), docks[2].x + 20, docks[2].y + 80)
  elif w[0] == "add" and w[1] != "child" then
    add_thing(w[1])
  elif what == "make prefab" then
    make_prefab(t)
  elif contains(["bake", "stop bake", "delete light"], what) then
    light_action(what)
  elif contains(["bake nav", "stop nav", "delete nav", "show nav", "nav agent", "nav link"], what) then
    nav_action(what)
  elif what == "wire" then
    wireframe = not wireframe
  elif what == "large" then
    if maximized >= 0 then
      maximized = -1
    else
      maximized = tab_dock(active_tab)
    end
  elif what == "pick others" then
    var ids = []
    for o in things then
      if not is_picked(o.id) and o.parent == 0 then
        append_list(ids, o.id)
      end
    end
    pick_these(ids)
  elif t == null then
    say("Select an object first.")
  elif what == "pick parent" then
    if t.parent != 0 then
      pick_these([t.parent])
    end
  elif what == "pick kids" then
    var ids = []
    for o in t.kids then
      append_list(ids, o.id)
    end
    if len_of(ids) > 0 then
      pick_these(ids)
    end
  elif what == "pick alike" then
    var ids = [t.id]
    for o in things then
      if o.id != t.id and split_string(o.name, " (")[0] == split_string(t.name, " (")[0] then
        append_list(ids, o.id)
      end
    end
    pick_these(ids)
  elif w[0] == "nudge" then
    nudge(t, w[1])
  elif what == "turn left" or what == "turn right" then
    for o in picks() then
      o.ry = round_to(o.ry + [90, -90][what == "turn right"], 0.01)
    end
    follow_parents()
  elif what == "no turn" then
    for o in picks() then
      o.rx = 0.0
      o.rz = 0.0
    end
    follow_parents()
  elif what == "usual size" then
    for o in picks() then
      o.sx = 1.0
      o.sy = 1.0
      o.sz = 1.0
    end
    follow_parents()
  elif what == "hide" or (len_of(also) > 0 and (what == "delete" or what == "double" or what == "copy" or what == "to ground")) then
    for_all_picked(what)
  elif what == "isolate" then
    for o in things then
      o.visible = 0
    end
    for p in picks() then
      for b in branch(p) then
        b.visible = 1
      end
    end
  elif what == "repeat" then
    naming = "repeat"
    focus_on("new name", "5  " + num(round_to(clamp(t.sx, 1, 100), 0.01)) + " 0 0")
  elif what == "add child" then
    var n = add_thing("empty")
    n.x = t.x
    n.y = t.y
    n.z = t.z
    hang_on(n.id, t.id)
  elif what == "rename" then
    renaming = t.id
    show_tab("Hierarchy")
    focus_on("rename", t.name)
  elif what == "double" then
    double_thing(t)
  elif what == "copy" then
    thing_clip = lines_for(branch(t))
    say("Copied " + t.name + ".")
  elif what == "to ground" then
    to_ground(t)
  elif w[0] == "part" then
    part_action(t, w[1], to_int(w[2]))
  elif what == "delete" then
    delete_thing(t)
  elif what == "unparent" then
    hang_on(t.id, 0)
  elif what == "frame" then
    look_at_thing(t)
  elif what == "align" then
    like_view(t)
  elif w[1] == "prefab" then
    var root = prefab_root(t)
    if root != null then
      if w[0] == "unpack" then
        root.prefab = "-"
      elif not exists(prefab_path(root.prefab)) and w[0] == "revert" then
        complain("The prefab file " + root.prefab + " is missing.")
      elif w[0] == "apply" then
        apply_prefab(root)
      else
        sel = root.id
        root.parts = []
        renew(root, [])
        forget_gone()
      end
    end
  elif what == "reset place" then
    t.x = 0.0
    t.y = 0.0
    t.z = 0.0
    t.rx = 0.0
    t.ry = 0.0
    t.rz = 0.0
    if has_mesh(t) or t.shape == "empty" then
      t.sx = 1.0
      t.sy = 1.0
      t.sz = 1.0
    end
  elif what == "remove mesh" then
    t.shape = "empty"
  end
end

# ---- the menu row, the play buttons and the status line ----
var MENUS = ["File", "Edit", "Assets", "GameObject", "Component", "Window", "Help"]
var bar_open = -1
fn bar_menu(name) then
  return with_keys(menu_entries(name))
end
fn menu_entries(name) then
  if name == "File" then
    var list = [["new scene", "New Scene..."], ["save", "Save"], ["restore autosave", "Restore Autosave"], ["export", "Build Game (.arc)"], ["export folder", "Build Game with Arc"], ["-", ""], ["", "Open Scene"]]
    for s in scenes then
      append_list(list, ["scene " + cut(s, 0, len_of(s) - 6), cut(s, 0, len_of(s) - 6)])
    end
    append_list(list, ["-", ""])
    append_list(list, ["hub", "Open Hub"])
    append_list(list, ["quit", "Quit"])
    return list
  elif name == "Edit" then
    return [["undo", "Undo"], ["redo", "Redo"], ["-", ""], ["rename", "Rename"], ["copy", "Copy"], ["paste", "Paste"], ["double", "Duplicate"], ["delete", "Delete"], ["select all", "Select All"], ["repeat", "Repeat in a Row..."], ["find", "Search Everything"], ["-", ""], ["settings", "Preferences..."], ["project settings", "Project Settings..."], ["-", ""], ["frame", "Frame Selected"], ["hide", "Hide in Editor"], ["isolate", "Show Only This"], ["show all", "Show All"], ["from front", "View from Front"], ["from side", "View from Side"], ["from top", "View from Top"], ["-", ""], ["play", "Play"], ["pause", "Pause"], ["step", "Step"]]
  elif name == "Assets" then
    return [["new visual", "Create Visual Script..."], ["new folder", "Create Folder..."], ["-", ""], ["new script", "Create Arc Script..."], ["own blocks", "Create Own Blocks in Arc"], ["new scene", "Create Scene..."], ["new prefab", "Create Prefab..."], ["make prefab", "Create Prefab from Selection"], ["new clip", "Create Animation Clip..."], ["new animator", "Create Animator..."], ["new material", "Create Material..."], ["new effect", "Create Particle Effect..."], ["new screen", "Create UI Screen..."], ["new table", "Create Table..."], ["new talk", "Create Talk..."], ["import", "Import Files..."], ["-", ""], ["show files", "Show in Files"], ["refresh", "Refresh"], ["blender addon", "Blender Add-on..."]]
  elif name == "GameObject" then
    var list = copy_list(ADD_MENU)
    append_list(list, ["-", ""])
    append_list(list, ["add child", "Create Empty Child"])
    append_list(list, ["unparent", "Clear Parent"])
    append_list(list, ["align", "Align with View"])
    append_list(list, ["to ground", "Drop to Ground"])
    return list
  elif name == "Component" then
    var list = [["component ", "Add..."], ["-", ""]]
    for g in groups() then
      append_list(list, ["component " + g, g])
    end
    append_list(list, ["-", ""])
    append_list(list, ["new visual", "New Visual Script..."])
    append_list(list, ["new script", "New Arc Script..."])
    return list
  elif name == "Window" then
    var list = []
    for t in ALL_TABS then
      append_list(list, ["window " + t, t])
    end
    append_list(list, ["-", ""])
    append_list(list, ["reset layout", "Reset Layout"])
    return list
  end
  return [["manual", "Manual"], ["how to", "How Do I ...?"], ["help visual", "Visual Scripting"], ["window Commands", "Script Commands"], ["-", ""], ["", "Scene view"], ["", "Right mouse + WASD: fly"], ["", "Middle mouse: pan"], ["", "Alt + left mouse: orbit"], ["", "Mouse wheel: zoom"], ["", "Shortcuts: Edit > Preferences"], ["", "Ctrl while dragging: snap"], ["", "Double-click a tab: maximize"]]
end
fn menu_row() then
  fill(C_GAP, 0, 0, ui_w, MENU_H)
  var x = 6
  for i in range(0, len_of(MENUS)) then
    var w = to_int(text_width(f_ui, MENUS[i])) + 18
    var hot = in_box([x, 0, w, MENU_H]) and shield == null
    if menu == null then
      bar_open = -1
    end
    if hot or bar_open == i then
      plate(shade("464646"), x, 7, w, MENU_H - 14)
    end
    if hot then
      if clicked[1] or (bar_open >= 0 and bar_open != i) then
        open_menu("action", bar_menu(MENUS[i]), x, MENU_H - 4, 180)
        bar_open = i
      end
    end
    label(MENUS[i], x + 9, 24, C_TEXT)
    x = x + w
  end
  # play, pause and step in the middle, or right of the menus in a small window
  var mid = clamp(floor(ui_w / 2) - 54, x + 12, 99999)
  play_row(mid)
  var words = fit(last_name(PROJECT) + "  -  " + [scene_file, "Prefab " + inside_prefab][inside_prefab != ""], clamp(ui_w - mid - 130, 0, 9999))
  label(words, ui_w - text_width(f_ui, words) - 12, 24, C_DIM)
end
fn play_row(left) then
  plate(shade("2E2E2E"), left - 4, 4, 116, MENU_H - 8)
  var i = 0
  for b in [["play", running, "Play  " + key_for("play")], ["pause", paused, "Pause  " + key_for("pause")], ["step", false, "Step one frame  " + key_for("step")]] then
    var x = left + i * 36
    var c = null
    if b[1] then
      c = [shade("2F8F57"), C_ACCENT][b[0] == "pause"]
    elif over(x, 7, 35, 24) then
      c = shade("505050")
    end
    if over(x, 7, 35, 24) then
      hint(b[2], b[2])
      if clicked[1] then
        do_action(b[0])
      end
    end
    if c != null then
      plate(c, x, 7, 35, 24)
    end
    icon(b[0], x + 9, 11, 16, [[C_TEXT, shade("5FD98A")][b[0] == "play"], C_OVER][b[1] != 0])
    i = i + 1
  end
end
fn draw_toast(dt) then
  if toast[1] <= 0 or not setting("toasts_on") then
    return 0
  end
  lively = true
  toast[1] = toast[1] - dt
  var words = fit(toast[0], ui_w - 120)
  var w = text_width(f_ui, words) + 46
  var x = floor((ui_w - w) / 2)
  var y = [ui_h - STATUS_H - 52, MENU_H + 14][setting("toast_top")]
  plate([C_ACCENT, C_RED][toast[2]], x - 1, y - 1, w + 2, 34)
  plate(shade("2B2B2B"), x, y, w, 32)
  icon(["info", "error"][toast[2]], x + 10, y + 9, 14, [C_ACCENT, C_RED][toast[2]])
  label(words, x + 32, y + 21, C_WHITE)
end
fn status_row() then
  if STATUS_H == 0 then
    return 0
  end
  var y = ui_h - STATUS_H
  fill(C_STRIP, 0, y, ui_w, STATUS_H)
  if len_of(log_lines) > 0 then
    var l = log_lines[len_of(log_lines) - 1]
    var c = C_TEXT
    if l[3] then
      c = C_RED
      icon("error", 8, y + 4, 14, C_RED)
      icon("mark", 8, y + 4, 14, C_WHITE)
    else
      icon("info", 8, y + 4, 14, C_DIM)
    end
    label(fit(l[0], ui_w - 240), 28, y + 15, c)
    if over(0, y, ui_w - 200, STATUS_H) and clicked[1] then
      show_tab("Console")
    end
  end
  var words = ""
  if paused then
    words = "Paused"
  elif running and game_focus then
    words = "Playing, Esc frees the mouse"
  elif running then
    words = "Playing"
  elif scene_text_now != saved or code_dirty or lands_unsaved() then
    words = "Unsaved changes"
  end
  label(words, ui_w - text_width(f_ui, words) - 12, y + 15, C_DIM)
end
fn name_window() then
  if naming == "" then
    return 0
  end
  shield = null
  var x = floor(ui_w / 2) - 170
  var y = floor(ui_h / 2) - 70
  ink([0, 0, 0], 0.4)
  rect(0, 0, ui_w, ui_h)
  plate(shade("111111"), x - 1, y - 1, 342, 122)
  plate(shade("3C3C3C"), x, y, 340, 120)
  bold(["New Scene", "New Arc Script", "New Add-on", "Rename", "How many more, and the step x y z", "New Prefab", "New Animation Clip", "New Animator", "New Particle Effect", "New UI Screen", "New Visual Script", "New Folder", "New Material", "New Table", "New Talk"][index_in(["scene", "script", "addon", "rename", "repeat", "prefab", "clip", "animator", "effect", "screen", "visual", "folder", "material", "table", "talk"], naming)], x + 16, y + 26, C_WHITE)
  var sure = ui_button(["Create", "Rename"][naming == "rename"], x + 236, y + 82, 88, 24)
  if ui_button("Cancel", x + 140, y + 82, 88, 24) then
    naming = ""
    focus = ""
    return 0
  end
  var name = ui_text("new name", "", x + 16, y + 42, 308, 24)
  if focus != "new name" then
    if name != "" then               # Enter, or a click on Create
      var kind = naming
      if sure or not clicked[1] then
        naming = ""
        if kind == "repeat" then
          if thing_by_id(sel) != null then
            repeat_thing(thing_by_id(sel), name)
          end
        elif kind == "rename" then
          rename_asset(asset_menu, name)
        else
          create_file(kind, name)
        end
      else
        focus_on("new name", name)
      end
    else
      naming = ""
    end
  end
end

# ---- one frame ----
fn shortcuts() then
  if catching != "" or (len_of(hits) == 0 and len_of(fresh) == 0) then
    return 0
  end
  var free = not contains(["Script", "Settings", "Viewer", "Animation", "Animator", "Lighting", "Particles", "UI", "Visual", "Shader", "Tables", "Talk"], active_tab) and focus == "" and not flying and menu == null and naming == "" and not finder and adder == null
  var film = contains(["Animation", "Animator", "Particles", "UI", "Lighting", "Visual", "Shader", "Tables", "Talk"], active_tab) and focus == "" and menu == null and naming == "" and not finder
  if free and not tap then
    if level_keys() then           # in level.arc
      return 0
    end
  end
  for s in all_settings then
    if s.kind == "keys" then
      var o = s.options
      if o[1] or free or (film and contains(["undo", "redo"], o[0])) then
        if combo_hit(s.now, [fresh, hits][o[2]]) and (not tap or contains(["play", "pause", "step"], o[0])) and (naming == "" and not finder) then
          run_shortcut(o[0])
          if focus != "" then            # a field opened: the key must not land in it
            hits = []
            fresh = []
            typed = ""
          end
          return 0
        end
      end
    end
  end
  if free and not tap and was_hit(fresh, "esc") then
    also = []
    if edit_shape >= 0 then
      edit_shape = -1
    elif sel == 0 and inside_prefab != "" then
      back_to_scene()
    else
      sel = 0
    end
  end
end
fn run_shortcut(what) then
  if active_tab == "Project" and asset_pick != null then      # there these two mean the file
    if what == "delete" or what == "rename" then
      asset_menu = asset_pick
      do_action([what + " asset", "trash asset"][what == "delete"])
      return 0
    end
  end
  if sel == 0 and contains(["double", "copy", "repeat", "delete", "rename", "frame", "to ground", "hide", "isolate", "align"], what) then
    return 0
  end
  do_action(what)
end
var was_focused = true
fn editor_frame(dt) then
  tip = ""
  lively = false
  cursor = 0
  if focused and not was_focused then     # another program may have changed files
    refresh_files()
  end
  was_focused = focused
  materials_tick(dt)
  keep_prefs()
  guard_prefab()
  clip_box = null
  place_docks()
  if tap and clicked[1] and not grabbed and is_shown("Game") then
    var g = docks[tab_dock("Game")]
    if not in_box([g.x, g.y + TAB_H, g.w, g.h - TAB_H]) then
      game_focus = false               # a click elsewhere gives the keyboard back
    end
  end
  route_input()
  shortcuts()
  if tap then
    hits = []
    fresh = []
    typed = ""
    wheel = 0
    if grabbed then
      clicked = [0, 0, 0, 0, 0, 0]
    end
  end
  menu_input()
  color_input()
  if viz_find != null and not is_shown("Visual") then
    viz_find = null
  end
  if mat_state[11] != null and not is_shown("Shader") then
    mat_state[11] = null
  end
  if talk_state[11] != null and not is_shown("Talk") then
    talk_state[11] = null
  end
  if naming != "" or addon_ask != null or finder then
    shield = [0, 0, ui_w, ui_h]
  elif adder != null then
    shield = [adder[0], adder[1], 300, 430]
  elif viz_find != null then
    shield = [viz_find[0], viz_find[1], 540, 430]
  elif mat_state[11] != null then
    shield = [mat_state[11][0], mat_state[11][1], 540, 430]
  elif talk_state[11] != null then
    shield = [talk_state[11][0], talk_state[11][1], 540, 430]
  end
  watch_addon()
  watch_import()
  watch_chosen()
  autosave(dt)
  if menu != null then
    shield = [menu[2], menu_top(), menu[4], menu_height()]
  end
  if picked != null then
    if picked[0] == "action" then
      var what = picked[1]
      picked = null
      do_action(what)
    end
  end
  carry_move()
  if len_of(dropped) > 0 then
    import_files()
    dropped = []
  end
  unclip()
  begin_2d()
  fill(C_GAP, 0, 0, ui_w, ui_h)
  move_gaps()
  place_docks()
  menu_row()
  bake_tick()
  nav_tick()
  # every panel, the 3D ones first: they clear their part of the picture
  pose_on()
  for i in [1, 0, 2, 3] then
    if docks[i].w > 0 and len_of(docks[i].tabs) > 0 then
      var p = dock_frame(i)
      draw_panel(p[0], p[1], p[2], p[3], p[4], dt)
    end
  end
  pose_off()
  status_row()
  drop_tabs()
  draw_color_window()
  name_window()
  finder_window()
  addon_window()
  if sel == 0 then
    adder = null
  end
  adder_window()
  blocks_window()
  mat_window()
  talk_window()
  shield = null
  draw_menu()
  if tip != "" and carry == null and menu == null then
    var w = text_width(f_ui, tip) + 16
    var x = clamp(mouse_x + 14, 0, ui_w - w)
    var y = clamp(mouse_y + 20, 0, ui_h - 26)
    plate(shade("111111"), x - 1, y - 1, w + 2, 24)
    plate(shade("4A4A4A"), x, y, w, 22)
    label(tip, x + 8, y + 15, C_WHITE)
  end
  draw_toast(dt)
  draw_carry()
  set_cursor_shape()
  if events > 0 then
    if not button[1] and (focus == "" or adder != null) and color_id == "" and viz_drag == null and viz_find == null and mat_state[6] == null and mat_state[11] == null and talk_state[6] == null and talk_state[11] == null and not tap then
      checkpoint()
    end
    scene_text_now = scene_text()
  end
  var want = (is_shown("Script") and active_tab == "Script" and not tap) or focus != "" or (is_shown("Tables") and active_tab == "Tables" and not tap)
  if want != typing_on then
    typing(want)
    typing_on = want
  end
end
fn draw_panel(name, x, y, w, h, dt) then
  if h < 30 then
    return 0
  end
  if name == "Settings" then
    settings_panel(x, y, w, h)
  elif name == "Viewer" then
    viewer_panel(x, y, w, h, dt)
  elif name == "Hierarchy" then
    hierarchy_panel(x, y, w, h)
  elif name == "Scene" then
    play_scene_fx(dt)
    scene_panel(x, y, w, h, dt)
    fx_runs = []
  elif name == "Game" then
    game_panel(x, y, w, h)
  elif name == "Script" then
    script_panel(x, y, w, h)
  elif name == "Inspector" then
    inspector_panel(x, y, w, h)
  elif name == "Add-ons" then
    addons_panel(x, y, w, h)
  elif name == "Commands" then
    commands_panel(x, y, w, h)
  elif name == "Animation" then
    animation_panel(x, y, w, h, dt)
  elif name == "Animator" then
    animator_panel(x, y, w, h)
  elif name == "Lighting" then
    lighting_panel(x, y, w, h)
  elif name == "Particles" then
    particles_panel(x, y, w, h, dt)
  elif name == "Navigation" then
    navigation_panel(x, y, w, h)
  elif name == "Mixer" then
    mixer_panel(x, y, w, h, dt)
  elif name == "Shader" then
    shader_panel(x, y, w, h, dt)
  elif name == "Tables" then
    table_panel(x, y, w, h)
  elif name == "Talk" then
    talk_panel(x, y, w, h)
  elif name == "Profiler" then
    profiler_panel(x, y, w, h, dt)
  elif name == "UI" then
    screen_panel(x, y, w, h)
  elif name == "Visual" then
    visual_panel(x, y, w, h)
  elif name == "Sprites" then
    sprites_panel(x, y, w, h, dt)
  elif name == "Project" then
    project_panel(x, y, w, h)
  else
    console_panel(x, y, w, h)
  end
  unclip()
end

fn open_editor() then
  load_prefs()
  load_settings(PROJECT + "/project.txt", 1)
  load_file_marks()
  WIN_MSAA = to_int(setting("edit_msaa"))
  WIN_VSYNC = setting("edit_vsync")
  win_w = 1600
  win_h = 960
  open_window("Arcade", false)
  if setting("start_large") then
    call(sdl, "SDL_MaximizeWindow", [V, P], [window])
  end
  setup_scene_drawing()
  make_icons()
  GRAPH_WAIT = false
  apply_all()
  load_layout()
  cam.x = 6.0
  cam.y = 6.0
  cam.z = 13.0
  cam.rx = -22.0
  cam.ry = 22.0
  refresh_files()
  var first = trim(read_text(PROJECT + "/.last"))
  if first == "" or not setting("reopen_scene") or not exists(scene_path(first)) then
    first = "main"
  end
  open_scene_file(first)
  call(libc, "unlink", [I, S], [PROJECT + "/.log"])
end
fn wait_for_input(ms) then
  call(sdl, "SDL_WaitEventTimeout", [I, P, I], [null, ms])
end
