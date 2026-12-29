# More for the editor: several objects at once, autosave, skies, rows of copies, Blender import, export, search.
import "./view.arc"

# ---- several objects at once: sel is the one the Inspector shows, also holds the others ----
var also = []
fn toggle_pick(id) then
  if sel == 0 then
    sel = id
  elif id == sel then
    sel = 0
    if len_of(also) > 0 then
      sel = also[0]
      also = without(also, sel)
    end
  elif contains(also, id) then
    also = without(also, id)
  else
    append_list(also, sel)
    sel = id
  end
end
fn is_picked(id) then
  return id == sel or contains(also, id)
end
# Everything that is selected, without children whose parent is selected too.
fn picks() then
  var out = []
  for t in things then
    if is_picked(t.id) then
      var up = thing_by_id(t.parent)
      var free = true
      while up != null then
        if is_picked(up.id) then
          free = false
        end
        up = thing_by_id(up.parent)
      end
      if free then
        append_list(out, t)
      end
    end
  end
  return out
end
fn forget_gone() then            # after undo or delete
  var left = []
  for id in also then
    if thing_by_id(id) != null and id != sel then
      append_list(left, id)
    end
  end
  also = left
end
# Moves the others as far as the one that was dragged.
fn move_others(x, y, z) then
  if x != 0 or y != 0 or z != 0 then
    for t in picks() then
      if t.id != sel then
        t.x = t.x + x
        t.y = t.y + y
        t.z = t.z + z
      end
    end
  end
end
fn for_all_picked(what) then
  var list = picks()
  if what == "delete" then
    for t in list then
      delete_thing(t)
    end
    also = []
  elif what == "double" then
    var made = []
    for t in list then
      double_thing(t)
      append_list(made, sel)
    end
    also = without(made, sel)
  elif what == "copy" then
    thing_clip = ""
    for t in list then
      thing_clip = thing_clip + lines_for(branch(t))
    end
    say("Copied " + to_string(len_of(list)) + " objects.")
  elif what == "to ground" then
    for t in list then
      to_ground(t)
    end
  elif what == "hide" then
    for t in list then
      for b in branch(t) then
        b.visible = 0
      end
    end
  end
end

# ---- a row of copies: "5  2 0 0" makes five more, each 2 metres further along x ----
fn repeat_thing(t, words) then
  var n = []
  for w in split_string(words, " ") then
    if w != "" then
      if not is_number(w) then
        complain("Repeat needs numbers: how many, then the step in x, y and z. For example  5 2 0 0")
        return 0
      end
      append_list(n, to_float(w))
    end
  end
  while len_of(n) < 4 then
    append_list(n, 0.0)
  end
  var name = split_string(t.name, " (")[0]
  for i in range(1, to_int(clamp(n[0], 1, 500)) + 1) then
    var c = copy_family(t, t.x + n[1] * i, t.y + n[2] * i, t.z + n[3] * i)
    c.parent = t.parent
    c.name = name
  end
  link_things()
end

# ---- ready skies: sun direction, height, strength, sky colour, ambient, fog, bloom ----
var SKIES = [
  ["Day", [35, 50, 1.0, 0.55, 0.72, 0.95, 0.5, 0.004, 0.25]],
  ["Sunset", [70, 9, 1.1, 0.95, 0.55, 0.35, 0.45, 0.012, 0.55]],
  ["Overcast", [20, 60, 0.35, 0.62, 0.66, 0.70, 0.9, 0.018, 0.2]],
  ["Night", [40, 40, 0.12, 0.03, 0.05, 0.11, 0.6, 0.015, 0.6]],
  ["Thick Fog", [30, 45, 0.25, 0.60, 0.62, 0.62, 0.8, 0.09, 0.3]],
  ["Horror", [40, 50, 0.0, 0.010, 0.013, 0.017, 0.9, 0.028, 0.55]],
  ["Space", [60, 25, 1.4, 0.004, 0.004, 0.010, 0.25, 0.0, 0.7]]]
fn use_sky(name) then
  for s in SKIES then
    if s[0] == name then
      var v = s[1]
      world.sun_turn = v[0]
      world.sun_height = v[1]
      world.sun = v[2]
      world.r = v[3]
      world.g = v[4]
      world.b = v[5]
      world.ambient = v[6]
      world.fog = v[7]
      world.bloom = v[8]
    end
  end
end

# ---- autosave: a copy next to the project, never over the scene itself ----
var auto_clock = 0.0
var auto_text = ""
fn auto_path() then
  return PROJECT + "/.autosave/" + scene_file + ".scene"
end
fn autosave(dt) then
  auto_clock = auto_clock + dt
  if auto_clock > setting("autosave_every") and setting("autosave_on") and inside_prefab == "" then
    auto_clock = 0.0
    if scene_text_now != saved and scene_text_now != auto_text then
      call(libc, "mkdir", [I, S, I], [PROJECT + "/.autosave", 493])
      write_text(auto_path(), scene_text_now)
      auto_text = scene_text_now
    end
  end
end
fn drop_autosave() then
  auto_text = ""
  call(libc, "unlink", [I, S], [auto_path()])
end
fn look_for_autosave() then
  if exists(auto_path()) then
    if read_text(auto_path()) == saved then
      drop_autosave()
    else
      say("There is unsaved work from last time. File > Restore Autosave brings it back.")
    end
  end
end
fn restore_autosave() then
  back_to_scene()
  if not exists(auto_path()) then
    say("There is no autosave for this scene.")
    return 0
  end
  checkpoint()
  scene_from(read_text(auto_path()), null)
  sel = 0
  also = []
  checkpoint()                       # so Undo leads back
  say("Restored. Save to keep it, or undo.")
end

# ---- 3D files from anywhere, through Blender in the background ----
var importing = ""
fn import_with_blender(path, name) then
  if importing != "" then
    complain("Wait until " + importing + " is ready.")
    return 0
  end
  set_env("IMPORT_TO", "./" + new_folder)
  set_env("BLENDER", setting("blender_path"))
  set_env("BAKE_SIZE", setting("blender_picture"))
  call(libc, "setenv", [I, S, S, I], ["ASSET", path, 1])
  system("cd \"$ENGINE_PROJECT\"; rm -f .import; PATH=\"$PATH:$HOME/.local/bin\"; b=\"${BLENDER:-blender}\"; ( if command -v \"$b\" > /dev/null; then case \"$ASSET\" in *.blend) \"$b\" -b --factory-startup --disable-autoexec \"$ASSET\" -P \"$ENGINE_ROOT/tools/arcade_export.py\" -- \"$IMPORT_TO\" \"$BAKE_SIZE\" ;; *) \"$b\" -b --factory-startup -P \"$ENGINE_ROOT/tools/arcade_export.py\" -- \"$ASSET\" \"$IMPORT_TO\" \"$BAKE_SIZE\" ;; esac; else echo NOBLENDER; fi; echo FINISHED ) > .import 2>&1 &")
  importing = name
  say("Blender is preparing " + name + "...")
end
fn watch_import() then
  if importing == "" then
    return 0
  end
  var text = read_text(PROJECT + "/.import")
  if find_in(text, "FINISHED") < 0 then
    return 0
  end
  var made = find_in(text, "ARCADE ")
  if find_in(text, "NOBLENDER") >= 0 then
    complain("This kind of file needs Blender, and Blender was not found. Only .mesh and .obj work without it.")
  elif made < 0 then
    complain("Blender could not read " + importing + ". The file .import in the project says why.")
  else
    say("Imported " + split_string(cut(text, made + 7, len_of(text)), "\n")[0])
    models_ready = []
    refresh_files()
  end
  importing = ""
end

# ---- one .arc file, or a folder that brings Arc along ----
fn export_game(kind) then
  back_to_scene()
  save_all()
  for pair in [["BUILD_NAME", "build_name"], ["BUILD_VERSION", "build_version"], ["BUILD_AUTHOR", "build_author"], ["BUILD_NOTE", "build_note"], ["BUILD_ZIP", "build_zip"]] then
    set_env(pair[0], setting_named(pair[1]).now)
  end
  set_env("BUILD_KIND", kind)
  var words = read_text_of("\"$ENGINE_ROOT/tools/export_game.sh\" \"$ENGINE_PROJECT\"")
  if find_in(words, "READY ") >= 0 then
    say("Built the game: " + trim(split_string(words, "READY ")[1]))
  else
    complain("Could not build the game: " + trim(words))
  end
end
fn read_text_of(command) then
  system(command + " > \"$ENGINE_PROJECT/.out\" 2>&1")
  var out = read_text(PROJECT + "/.out")
  call(libc, "unlink", [I, S], [PROJECT + "/.out"])
  return out
end

# ---- views from the sides ----
fn view_from(rx, ry) then
  var at = [0.0, 0.0, 0.0]
  var far = 12.0
  var t = thing_by_id(sel)
  if t != null then
    at = [t.x, t.y, t.z]
    far = clamp(((t.x - cam.x) ^ 2 + (t.y - cam.y) ^ 2 + (t.z - cam.z) ^ 2) ^ 0.5, 2, 80)
  end
  var m = axes(rx, ry, 0)
  cam.rx = rx + 0.0
  cam.ry = ry + 0.0
  cam.x = at[0] + m[2][0] * far
  cam.y = at[1] + m[2][1] * far
  cam.z = at[2] + m[2][2] * far
end

# ---- Ctrl+K: everything by its name ----
var finder = false
var finder_at = 0
var finder_was = ""
var finder_rows = []
fn open_finder() then
  finder = true
  finder_at = 0
  finder_was = "?"
  menu = null
  adder = null
  focus_on("finder", "")
end
fn find_everything(need) then
  var out = []
  need = lower(trim(need))
  for m in MENUS then
    for i in bar_menu(m) then
      if i[0] != "-" and i[0] != "" and find_in(lower(m + " " + i[1]), need) >= 0 then
        append_list(out, ["action", i[0], i[1], m])
      end
    end
  end
  if need != "" then
    for t in things then
      if find_in(lower(t.name), need) >= 0 and len_of(out) < 60 then
        append_list(out, ["thing", t.id, t.name, "Object"])
      end
    end
    for e in catalog then
      if find_in(lower(e.title), need) >= 0 and sel != 0 then
        append_list(out, ["give", e.kind, "Add " + e.title, "Component"])
      end
    end
    for s in all_settings then
      if find_in(lower(s.title), need) >= 0 and len_of(out) < 90 then
        append_list(out, ["action", "option " + s.title, s.title, "Settings, " + s.page])
      end
    end
    for s in scripts then
      if find_in(lower(s), need) >= 0 then
        append_list(out, ["script", cut(s, 0, len_of(s) - 4), s, "Script"])
      end
    end
  end
  return out
end
fn finder_window() then
  if not finder then
    return 0
  end
  shield = null
  var w = 460
  var h = 384
  var x = floor(ui_w / 2) - 230
  var y = 90
  focus = "finder"
  if was_hit(hits, "esc") or (clicked[1] and not in_box([x, y, w, h])) then
    finder = false
    focus = ""
    clicked[1] = 0
    hits = []
    fresh = []
    return 0
  end
  ink([0, 0, 0], 0.35)
  rect(x + 4, y + 5, w, h)
  plate(shade("111111"), x - 1, y - 1, w + 2, h + 2)
  plate(shade("3C3C3C"), x, y, w, h)
  draw_typing(x + 8, y + 8, w - 16, 24)
  focus = "finder"
  if focus_text == "" then
    label("Search commands, objects, components and scripts", x + 16, y + 24, C_DIM)
  end
  if focus_text != finder_was then
    finder_was = focus_text
    finder_at = 0
    finder_rows = find_everything(focus_text)
  end
  finder_at = clamp(finder_at + was_hit(hits, "down") - was_hit(hits, "up"), 0, clamp(len_of(finder_rows) - 1, 0, 9999))
  var top = clamp(finder_at - 12, 0, 9999)
  var chosen = null
  for i in range(0, 14) then
    if top + i < len_of(finder_rows) then
      var r = finder_rows[top + i]
      var ry = y + 42 + i * 24
      if over(x, ry, w, 24) then
        if look_x != 0 or look_y != 0 then
          finder_at = top + i
        end
        if clicked[1] then
          chosen = r
        end
      end
      if top + i == finder_at then
        fill(C_SELECT, x + 4, ry, w - 8, 24)
      end
      label(fit(r[2], w - 130), x + 16, ry + 16, C_TEXT)
      label(r[3], x + w - 16 - text_width(f_ui, r[3]), ry + 16, C_DIM)
    end
  end
  if len_of(finder_rows) == 0 then
    label("Nothing found.", x + 16, y + 58, C_DIM)
  elif was_hit(hits, "enter") then
    chosen = finder_rows[finder_at]
  end
  hits = []
  fresh = []
  clicked[1] = 0
  if chosen != null then
    finder = false
    focus = ""
    if chosen[0] == "action" then
      do_action(chosen[1])
    elif chosen[0] == "thing" then
      sel = chosen[1]
      also = []
      look_at_thing(thing_by_id(sel))
    elif chosen[0] == "give" then
      give_component(thing_by_id(sel), chosen[1])
    else
      open_asset(["script", chosen[1], chosen[1]])
    end
  end
end
