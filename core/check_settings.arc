# Checks the settings, the Inspector for files, the Viewer and prefabs opened alone. Run it with ./check.sh
import "./editor.arc"

var bad = 0
var count = 0
var ENGINE_DIR = getenv("ENGINE_ROOT")
fn expect(ok, what) then
  if not ok then
    bad = bad + 1
    print("FAILED:", what)
  end
end
fn near(a, b) then
  return abs(a - b) < 0.02
end
LAYOUT_FILE = PROJECT + "/.layout"
system("mkdir -p \"$ENGINE_PROJECT/models\"; cp \"$ENGINE_ROOT\"/templates/dead-circuit/models/barrel* \"$ENGINE_ROOT\"/templates/dead-circuit/models/lineman* \"$ENGINE_PROJECT/models/\"; mkdir -p \"$ENGINE_PROJECT/sounds\" \"$ENGINE_PROJECT/textures\"; cp \"$ENGINE_ROOT/templates/dead-circuit/sounds/ding.wav\" \"$ENGINE_PROJECT/sounds/\"; cp \"$ENGINE_ROOT/templates/dead-circuit/models/barrel.webp\" \"$ENGINE_PROJECT/textures/paint.webp\"")
open_editor()
fn frame() then
  events = 1
  editor_frame(0.016)
  for i in range(0, 6) then
    clicked[i] = 0
    released[i] = 0
  end
  hits = []
  fresh = []
  typed = ""
  look_x = 0.0
  look_y = 0.0
  wheel = 0
end
fn picture(name) then
  frame()
  if getenv("TEST_PICTURES") != "" then
    editor_frame(0.016)
    screenshot(getenv("TEST_PICTURES") + "/" + name + ".ppm")
  end
end
fn click(x, y, times) then       # with a moment between down and up, like a hand
  mouse_x = x
  mouse_y = y
  frame()
  for i in range(1, times + 1) then
    button[1] = 1
    clicked[1] = 1
    clicks = i
    frame()
    button[1] = 0
    released[1] = 1
    frame()
  end
end
fn tap_key(names) then
  var p = split_string(names, "+")
  for k in [["ctrl", 352], ["shift", 353], ["alt", 354]] then
    held[k[1]] = contains(p, k[0])
  end
  hits = [key_number(p[len_of(p) - 1])]
  fresh = [key_number(p[len_of(p) - 1])]
  frame()
  for k in [352, 353, 354] then
    held[k] = 0
  end
end

# ---- the list itself ----
var seen = []
var idle_ones = []
for s in all_settings then
  expect(not contains(seen, s.key), "two settings are called " + s.key)
  append_list(seen, s.key)
  expect(checked(s, s.usual) == s.usual, "the usual value of " + s.key + " is allowed")
  if s.kind != "keys" then
    set_env("SET_KEY", s.key)
    if to_int(to_float(trim(read_text_of("grep -oh \"\\\"$SET_KEY\\\"\" \"$ENGINE_ROOT\"/core/[!c]*.arc \"$ENGINE_ROOT\"/core/code.arc | wc -l")))) < 2 then
      append_list(idle_ones, s.key)
    end
  end
end
expect(len_of(idle_ones) == 0, "these settings do nothing: " + join(idle_ones, " "))
print(len_of(all_settings), "settings")

# ---- saving, loading, and files somebody broke ----
put_setting("fly_speed", "12.5")
put_setting("title", "My Title")
put_setting("grid_on", "false")
expect(grid_on == 0, "a switch works at once")
frame()
expect(find_in(read_text(PREFS_FILE), "fly_speed\t12.5") >= 0, "settings of the editor are saved")
expect(read_text(PROJECT + "/project.txt") == "title\tMy Title\n", "only what was changed is saved in the project")
load_prefs()
expect(setting("fly_speed") == 12.5 and setting("title") == "My Title", "settings are loaded")
write_text(PREFS_FILE, "fly_speed\t1.2.3\ngrid_step\t.\ntheme\tpurple\naccent\t1,2\nview_angle\t9999\nnonsense\nunknown\t5\ntips_on\t7\n")
load_prefs()
expect(setting("fly_speed") == 7.0 and setting("theme") == "dark" and setting("view_angle") == 110 and setting("tips_on"), "a broken file changes nothing")
expect(len_of(setting("accent")) == 3, "a broken colour is not used")
load_settings("/nowhere", 0)
apply_all()

# ---- every page draws, and a click changes something ----
for own in [0, 1] then
  for p in pages_of(own) then
    open_settings(p)
    frame()
    set_top = 9999.0
    frame()
  end
end
for t in ["black", "soft", "light", "dark"] then
  put_setting("theme", t)
  frame()
end
open_settings("Shortcuts")
picture("shortcuts")
var d = docks[1]
var left = clamp(floor(d.w * 0.26), 120, 190)
var row_w = clamp(d.w - left - 1 - BAR_W - 26, 200, 700)
var field_x = d.x + left + 1 + floor(row_w * 0.38) + 10
click(field_x, d.y + TAB_H + 8 + 28 + 8, 1)
expect(catching == "key play", "a click waits for new keys")
tap_key("ctrl+shift+j")
expect(setting("key play") == "ctrl+shift+j" and catching == "" and not running, "new keys are taken")
expect(key_for("play") == "Ctrl+Shift+J", "menus show the new keys")
put_setting("key play", "f5 ctrl+p")
open_settings("General")
click(field_x, d.y + TAB_H + 8 + 28 + 8, 1)
expect(setting("autosave_on") == 0, "a click switches a setting")
put_setting("autosave_on", "true")
set_find = "shadow"
picture("search")
set_find = ""
use_quality("Low")
expect(setting("shadow_size") == "1024" and SHADOW_SIZE == 1024, "the quality sets several at once")
use_quality("Usual")
expect(setting("graphics") == "classic", "the quality leaves classic alone")
change_opt(setting_named("ao_strong"), "0.3")
change_opt(setting_named("graphics"), "modern")
expect(setting("shading") == "real" and setting("sun_parts") == "3" and setting("ao_strong") == 0.3, "modern takes finer light along, but not what was set by hand")
frame()
use_quality("Low")
expect(setting("graphics") == "modern fast", "and has a cheaper step")
use_quality("Usual")
change_opt(setting_named("graphics"), "classic")
change_opt(setting_named("ao_strong"), "0")
expect(setting("shading") == "classic" and setting("sun_parts") == "1" and setting("max_lights") == 8, "classic takes it back")
frame()
for l in FINISHED_LOOKS then
  for p in l[1] then
    expect(checked(setting_named(p[0]), p[1]) == p[1], l[0] + " may set " + p[0])
  end
end
use_look("Comic")
frame()
expect(setting("drawn_lines") == 1 and setting("scanlines") == 0 and find_in(read_text(PROJECT + "/project.txt"), "drawn_lines") >= 0, "a finished look sets and saves several at once")
use_look("None")
expect(setting("drawn_lines") == 0, "and none takes it back")
expect(setting("msaa") == "4" and SHADOW_SIZE == 2048, "and back")
put_setting("ui_scale", "1.5")
picture("large")
expect(ui_w == to_int(win_w / 1.5), "everything can be larger")
put_setting("ui_scale", "1.0")
expect(ui_w == win_w, "and normal again")

# ---- shortcuts ----
show_tab("Scene")
active_tab = "Scene"
tap_key("r")
expect(tool == "scale", "R is the scale tool")
tap_key("ctrl+w")
expect(tool == "scale", "Ctrl+W is not W")
tap_key("w")
tap_key("n")
expect(tool == "move" and snap_on == 1, "N switches snapping")
tap_key("n")
tap_key("ctrl+,")
expect(is_shown("Settings"), "Ctrl+, opens the settings")
do_action("add box")
active_tab = "Settings"
tap_key("delete")
expect(thing_by_id(sel) != null, "Delete in the settings does not delete objects")
active_tab = "Scene"
tap_key("delete")
expect(sel == 0, "Delete in the scene does")

# ---- actions ----
read_actions("jump=space;fire=mouse1;bad=nokey")
expect(key_number("jump") == 32 and key_number("fire") == 501 and len_of(ACTIONS) == 2, "names for keys")
put_setting("actions", "jump=space")
open_settings("Input")
picture("input")
expect(setting("actions") == "jump=space", "drawing the actions keeps them")

# ---- a sound: one click shows its settings ----
show_tab("Project")
go_folder("sounds")
asset_top = 0
var pd = docks[3]
var ax = pd.x + clamp(floor(pd.w * 0.24), 110, 260) + 1 + 8 + 30
var ay = pd.y + TAB_H + 29 + 21 + 8 + 30
click(ax, ay, 1)
expect(look_file != null, "one click opens the Inspector for a file")
if look_file != null then
  expect(look_file[0] == "sound" and not sound_on, "one click does not play it")
end
picture("sound")
click(ax, ay, 2)
expect(sound_on == 0 or sound_named(asset_file("sounds", "ding.wav")) > 0, "a double click plays it")
var ding = ["sound", "ding.wav", "ding"]
var ding_path = asset_file("sounds", "ding.wav")
fn sound_bytes() then
  load_wav(ding_path)
  for s in sounds then
    if s[0] == ding_path then
      call(al, "alGetBufferi", [V, I, I, P], [s[2], 8196, al_box])
      return int_at(al_box)
    end
  end
  return 0
end
if sound_on then
  var all = sound_bytes()
  var w = read_wave(ding_path)
  set_mark(ding, "start", "0.1", "0.0")
  set_mark(ding, "end", "0.2", "0.0")
  set_mark(ding, "fade_in", "0.05", "0.0")
  set_mark(ding, "volume", "0.5", "1.0")
  expect(abs(all - sound_bytes() - to_int(0.1 * w[3]) * w[4] * 2 - to_int(0.2 * w[3]) * w[4] * 2) < 4, "the ends are cut off")
  expect(sound_traits(ding_path)[0] == 0.5, "the volume belongs to the file")
  # the fade: silent at first, unchanged later
  var data = load_bytes(ding_path)
  var clip_part = cut_sound(ding_path, offset(data[0], 44), data[1] - 44, w[3], w[4] * 2, 16)
  expect(int_at(clip_part[0]) == 0, "a fade begins silent")
  set_mark(ding, "start", "500", "0.0")
  expect(sound_bytes() == all, "cutting away everything is not possible")
  reset_marks(ding)
  expect(sound_bytes() == all and len_of(file_marks) == 0, "back to the usual values")
end

# ---- a texture ----
var paint = ["picture", "paint.webp", "paint"]
open_asset(paint)
expect(is_shown("Viewer") and viewer_file[1] == "paint.webp", "a double click opens the Viewer")
picture("texture")
set_mark(paint, "metres", "4.0", "2.0")
set_mark(paint, "filter", "pixels", "project")
var tex = picture_named(asset_file("textures", "paint.webp"))
expect(near(facts_of(tex)[4], 0.25), "metres per picture")
gl_ii("glBindTexture", 3553, tex)
call(gl, "glGetTexParameteriv", [V, I, I, P], [3553, 10240, size_buf])
expect(int_at(size_buf) == 9728, "pixels stay sharp")
frame()
load_file_marks()
expect(mark_of("textures/paint.webp", "metres", "") == "4.0", "settings of files are saved")

# ---- a model ----
var man = ["model", "lineman.mesh", "lineman"]
open_asset(man)
picture("viewer")
var before = view_at
frame()
expect(view_at != before and lively, "its movement plays")
expect(studio[0].pose != null and len_of(things) > 0 and not contains(things, studio[0]), "the studio leaves the scene alone")
var barrel = ["model", "barrel.mesh", "barrel"]
set_mark(barrel, "size", "2.0", "1.0")
set_mark(barrel, "collider", "box", "project")
put_asset("model", "barrel.mesh", [0, 0, 0])
expect(near(thing_by_id(sel).sy, 1.779) and part_of(thing_by_id(sel), "box_collider") != null, "a model arrives the way its settings say")
set_mark(barrel, "size", "1.0", "1.0")
expect(refit_copies("barrel.mesh") == 1 and near(thing_by_id(sel).sy, 0.8895), "copies can follow")
set_mark(barrel, "bumps", "2.0", "1.0")
expect(model_of("barrel.mesh").traits[0] == 2, "the surface changes at once")
rename_asset(barrel, "tonne")
expect(mark_of("models/tonne.mesh", "bumps", "") == "2.0" and mark_of("models/barrel.mesh", "bumps", "") == "", "settings move along with a new name")
reset_marks(["model", "tonne.mesh", "tonne"])

# ---- the other files in the Inspector ----
look_file = ["script", list_files(PROJECT + "/scripts", ".arc")[0], ""]
look_file[1] = cut(look_file[1], 0, len_of(look_file[1]) - 4)
look_file[2] = look_file[1]
picture("script")
look_file = ["scene", "main", "main"]
picture("scenefile")

# ---- right clicks: a hand that clicks through the menus ----
fn right_click(x, y) then
  mouse_x = x
  mouse_y = y
  frame()
  button[3] = 1
  clicked[3] = 1
  frame()
  button[3] = 0
  released[3] = 1
  frame()
end
fn menu_click(words) then          # clicks the entry that begins with these words
  if menu == null then
    expect(false, "a menu with " + words)
    return 0
  end
  var y = menu_top() + 4
  for o in menu[1] then
    if cut(o[1], 0, len_of(words)) == words and o[0] != "" then
      click(menu[2] + 30, y + 8, 1)
      frame()
      return 1
    end
    y = y + option_height(o)
  end
  menu = null
  expect(false, "the menu offers " + words)
end
look_file = null
sel = 0
go_folder("")
show_tab("Project")
frame()
pd = docks[3]
var free_x = pd.x + pd.w - 60
var free_y = pd.y + pd.h - 30
count = len_of(things)
put_setting("prefab_opens", "false")
right_click(free_x, free_y)
picture("menu")
menu_click("Prefab...")
picture("menu2")
menu_click("Cube")
expect(naming == "prefab", "a new prefab asks for its name")
frame()
picture("menu3")
tap_key("enter")
frame()
expect(exists(prefab_path("Cube")) and len_of(things) == count and sel == 0, "a prefab without anything selected, and the scene is as before")
expect(folder == "" and exists(PROJECT + "/Cube.prefab") and toast[1] > 0 and not toast[2], "it lands in the open folder, and it is said")
fn cell_of(name) then            # the how manieth picture in the open folder it is
  var n = 0
  for list in [folders_in(folder), assets_in(folder)] then
    for a in list then
      if a[1] == name then
        return n
      end
      n = n + 1
    end
  end
  return n
end
var cube_x = pd.x + clamp(floor(pd.w * 0.24), 110, 260) + 1 + 8 + 30 + cell_of("Cube") * floor(setting("thumb_size") + 18)
right_click(cube_x, pd.y + TAB_H + 29 + 21 + 8 + 30)
picture("menu4")
menu_click("Place in Scene")
expect(len_of(things) == count + 1 and thing_by_id(sel).prefab == "Cube", "and placed with a right click")
expect(part_of(thing_by_id(sel), "box_collider") != null, "a cube comes with its collider")
asset_menu = ["prefab", "Cube", "Cube"]
do_action("double asset")
expect(exists(prefab_path("Cube_2")), "files can be duplicated")
do_action("pick copies")
expect(len_of(picks()) == 1, "copies are found")
do_action("start prefab box")
frame()
tap_key("enter")
frame()
expect(exists(prefab_path("Cube_3")), "the next free name is offered")
sel = 0
do_action("make prefab")
expect(menu != null, "without a selection it offers what to start with")
menu = null
put_setting("prefab_opens", "true")
start_prefab("crate", "Falling_Box")
expect(inside_prefab == "Falling_Box" and part_of(things[0], "physics_body") != null, "a new prefab opens at once")
do_action("back")
expect(len_of(things) == count + 1, "and leads back to the scene")
start_prefab("barrel.mesh", "Fass")
do_action("back")
expect(read_prefab("Fass")[0].shape == "barrel.mesh", "a model becomes a prefab")
look_file = null
for f in project_folders then      # the folders on the left have one too
  right_click(pd.x + 60, pd.y + TAB_H + 29 + 4 + 19 * (index_in(project_folders, f) + 1) + 8)
  expect(folder == f and menu != null, "a right click on the folder " + f)
  menu = null
end
asset_menu = ["script", scripts[0], ""]
asset_menu[1] = cut(scripts[0], 0, len_of(scripts[0]) - 4)
asset_menu[2] = asset_menu[1]
do_action("double asset")
expect(exists(PROJECT + "/scripts/" + asset_menu[1] + "_2.arc"), "scripts too")
write_text(PROJECT + "/.chosen", ENGINE_DIR + "/templates/dead-circuit/sounds/him1.wav\n")
choosing = true
frame()
frame()
expect(contains(sounds_list, "him1.wav"), "chosen files are imported")
show_tab("Scene")
frame()
right_click(docks[1].x + docks[1].w / 2, docks[1].y + docks[1].h / 2)
expect(menu != null and not flying, "a short right click in the scene opens a menu")
picture("menu5")
menu = null
sel = 0

# ---- a prefab opened alone ----
do_action("add box")
var box = thing_by_id(sel)
box.name = "Lamp"
box.x = 5.0
do_action("add child")
thing_by_id(sel).name = "Hook"
sel = box.id
do_action("make prefab")
put_asset("prefab", "Lamp", [9, 0, 0])
thing_by_id(sel).name = "Second"
checkpoint()
save_all()
write_text(PROJECT + "/other.scene", scene_text())
refresh_files()
var full = scene_text()
count = len_of(things)
look_file = ["prefab", "Lamp", "Lamp"]
picture("prefabfile")
open_asset(["prefab", "Lamp", "Lamp"])
expect(inside_prefab == "Lamp" and len_of(things) == 2 and is_shown("Scene"), "a prefab opens alone")
picture("prefab")
scene_text_now = scene_text() + "x"
auto_clock = 99999.0
autosave(0.1)
expect(not exists(auto_path()), "a prefab is never saved as the scene")
sel = prefab_top
do_action("delete")
frame()
expect(thing_by_id(prefab_top) != null and len_of(things) == 2, "its top object cannot be deleted")
do_action("add ball")
frame()
expect(thing_by_id(sel).parent == prefab_top, "new objects hang on its top object")
put_asset("prefab", "Lamp", [0, 0, 0])
expect(len_of(things) == 3, "it cannot contain itself")
checkpoint()
do_action("undo")
expect(len_of(things) == 2, "undo works inside")
do_action("redo")
expect(len_of(things) == 3, "redo too")
do_action("back")
expect(inside_prefab == "" and len_of(things) == count + 2, "both copies got the new part")
expect(find_thing("Second") != null and near(find_thing("Second").x, 9), "copies keep name and place")
expect(len_of(split_string(read_text(PROJECT + "/other.scene"), "\nthing\t")) - 1 == count + 2, "copies in other scenes too")
do_action("undo")
expect(scene_text() == full, "undo takes the update of the copies back")
do_action("redo")
full = scene_text()
var file_was = read_text(prefab_path("Lamp"))
do_action("prefab Lamp")
do_action("add ball")
frame()
do_action("discard prefab")
expect(scene_text() == full and read_text(prefab_path("Lamp")) == file_was, "discard changes nothing")
do_action("prefab Lamp")
thing_by_id(prefab_top).sy = 3.0
open_scene_file("other")
expect(inside_prefab == "" and near(find_thing("Second").sy, 3), "opening a scene keeps the prefab")
open_scene_file("main")
expect(near(find_thing("Second").sy, 3), "and saves the scene it was opened from")
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")

# ---- what the editor's own settings change in its picture ----
var size = win_w * win_h * 3
var before = alloc(size)
var after_it = alloc(size)
fn shot(into) then
  frame()
  gl_ii("glPixelStorei", 3333, 1)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, win_w, win_h, 6407, 5121, into])
end
fn differs() then
  return call(libc, "memcmp", [I, P, P, I], [before, after_it, size]) != 0
end
fn other_value(s) then
  if s.kind == "bool" then
    return ["true", "false"][s.usual == "true"]
  elif s.kind == "slider" then
    return num(s.options[(to_float(s.usual) != s.options[1])])
  elif s.kind == "choice" then
    return s.options[(s.usual == s.options[0])]
  elif s.kind == "color" then
    return "0.9,0.1,0.5"
  end
  return num(to_float(s.usual) * 0.5 + 3)
end
fn editor_usual() then
  for s in all_settings then
    if not s.own then
      s.now = s.usual
    end
  end
  setting_named("toasts_on").now = "true"
end
# the places in the editor where a setting may be seen
fn go_to(place) then
  menu = null
  toast = ["", 0.0, false]
  mouse_x = 5.0
  mouse_y = 5.0
  held_time = 0
  maximized = -1
  if place == "scene" then
    show_tab("Scene")
    show_tab("Project")
    go_folder("prefabs")
    toast = ["Something happened", 100.0, false]
  elif place == "console" then
    show_tab("Scene")
    show_tab("Console")
    open_menu("action", [["undo", "Undo"], ["redo", "Redo"]], 500, 300, 160)
  elif place == "script" then
    show_tab("Script")
  end
end
do_action("discard prefab")
open_scene_file("main")
cam.x = 0.0
cam.y = 6.0
cam.z = 14.0
cam.rx = -20.0
cam.ry = 0.0
do_action("add box")
var shown = thing_by_id(sel)
shown.x = 0.0
shown.z = 5.0
add_part(shown, "trigger_zone")
add_part(shown, "patrol")
do_action("add light")
thing_by_id(sel).x = 1.0
thing_by_id(sel).z = 4.0
thing_by_id(sel).y = 2.0
also = []
sel = shown.id
world.fog = 0.05
setting_named("saturation").now = "0"
apply_graphics()
write_text(PROJECT + "/scripts/long.arc", "class Long\n  fn update(self, me, dt) then\n    if dt > 1 then\n      # words, \"text\" and 12\n      me.x = me.x + 12\n      say(\"text\", 2)\n    end\n  end\nend\n")
open_code(PROJECT + "/scripts/long.arc")
set_cursor(4, 8, false)
complain("A mistake")
var ELSEWHERE = ["ui_font", "lod_view", "code_font", "tips_on", "tip_wait", "edit_msaa", "edit_vsync", "toast_secs", "viewer_spin", "viewer_color", "viewer_light", "work_auto", "code_tab", "code_indent", "code_pairs", "code_wheel", "code_trim", "code_check", "code_app", "whole_prefab", "addon_files", "cam_preview", "preview_size", "work_strong", "grid_step", "live_effects", "explain_errors"]
var PARTNERS = [["panel_tint", "panel_tinted", "1"], ["zone_ink", "all_colliders", "true"], ["hull_ink", "all_colliders", "true"], ["icon_far", "icon_size", "30"], ["toast_top", "toasts_on", "true"]]
var editor_seen = 0
fn seen_change(s) then
  for place in ["scene", "console", "script"] then
    editor_usual()
    for t in PARTNERS then
      if t[0] == s.key then
        setting_named(t[1]).now = t[2]
      end
    end
    apply_all()
    go_to(place)
    frame()
    go_to(place)
    shot(before)
    s.now = other_value(s)
    apply_all()
    frame()
    go_to(place)
    shot(after_it)
    if differs() then
      return true
    end
  end
  return false
end
editor_usual()
apply_all()
go_to("scene")
frame()
go_to("scene")
shot(before)
frame()
go_to("scene")
shot(after_it)
expect(not differs(), "the editor draws the same picture twice")
for s in all_settings then
  if (s.page == "Appearance" or s.page == "Scene View" or s.page == "Script Editor") and not s.own and not contains(ELSEWHERE, s.key) then
    expect(seen_change(s), "the editor looks different with " + s.key)
    editor_seen = editor_seen + 1
  end
end
print(editor_seen, "editor settings seen in the picture")

# ---- new objects, small steps and the other new shortcuts ----
fn with(key, value) then
  editor_usual()
  setting_named(key).now = value
  apply_all()
end
fn made(key, value, what) then
  with(key, value)
  do_action("add " + what)
  return thing_by_id(sel)
end
expect(near(made("new_color", "0.1,0.2,0.3", "box").g, 0.2), "new_color")
expect(made("new_look", "brick", "ball").look == "brick", "new_look")
expect(near(made("new_size", "3", "box").sx, 3) and near(thing_by_id(sel).y, 1.5), "new_size")
expect(part_of(made("new_collider", "false", "box"), "box_collider") == null, "new_collider")
expect(part_of(made("new_body", "true", "box"), "physics_body") != null, "new_body")
expect(near(made("new_light", "0.1,0.2,1", "light").b, 1), "new_light")
var usual_light = made("new_light_power", "1", "light")
expect(near(made("new_light_power", "3", "light").sx, usual_light.sx * 3), "new_light_power")
expect(near(made("new_light_reach", "3", "light").sy, usual_light.sy * 3), "new_light_reach")
var close = made("new_far", "3", "box")
var far_one = made("new_far", "40", "box")
expect(abs(far_one.z - cam.z) + abs(far_one.x - cam.x) > abs(close.z - cam.z) + abs(close.x - cam.x) + 20, "new_far")
with("place_turn", "90")
var turned = 0.0
for i in range(0, 5) then
  put_asset("prefab", "Cube", [i, 0, 0])
  turned = turned + abs(thing_by_id(sel).ry)
end
expect(turned > 1, "place_turn")
with("place_vary", "0.5")
var varied = 0.0
for i in range(0, 5) then
  put_asset("prefab", "Cube", [i, 0, 0])
  varied = varied + abs(thing_by_id(sel).sx - 1)
end
expect(varied > 0.05, "place_vary")
with("snap_fine", "0.25")
expect(SNAP_FINE == 0.25, "snap_fine")
with("nudge", "0.5")
cam.ry = 0.0
write_text(PROJECT + "/scripts/half.arc", "fn update(self, me, dt) thenclass Half\n")
expect(build_project(ROOT, PROJECT, "main") == "" and len_of(left_out) == 1, "a half finished script does not stop the game")
system("rm \"$ENGINE_PROJECT/scripts/half.arc\"")
var n = made("nudge", "0.5", "box")
var at = [n.x, n.y, n.z]
snap_on = 0
do_action("nudge right")
do_action("nudge ahead")
do_action("nudge up")
expect(near(n.x - at[0], 0.5) and near(n.z - at[2], -0.5) and near(n.y - at[1], 0.5), "nudging")
cam.ry = 90.0
at = [n.x, n.y, n.z]
do_action("nudge ahead")
var eye = axes(0, 90, 0)
expect(near(n.x - at[0], 0 - eye[2][0] * 0.5) and near(n.z - at[2], 0 - eye[2][2] * 0.5), "away is where the view looks")
do_action("turn left")
expect(near(n.ry, 90), "turn left")
do_action("turn right")
expect(near(n.ry, 0), "turn right")
n.rx = 33.0
do_action("no turn")
expect(n.rx == 0, "stand straight")
n.sx = 4.0
do_action("usual size")
expect(n.sx == 1, "size back to 1")
do_action("add child")
do_action("pick parent")
expect(sel == n.id, "select the parent")
do_action("pick kids")
expect(thing_by_id(sel).parent == n.id, "select the children")
sel = n.id
also = []
do_action("pick others")
expect(not is_picked(n.id) and len_of(also) > 3, "invert the selection")
do_action("pick alike")
expect(sel != 0, "select alike")
for v in ["back", "left", "below"] then
  var turn_was = [cam.rx, cam.ry]
  do_action("from " + v)
  for i in range(0, 60) then
    frame()
  end
  expect(turn_was[0] != cam.rx or turn_was[1] != cam.ry, "view from " + v)
end
wireframe = 0
tap_key("z")
expect(wireframe, "a shortcut reaches its action")
do_action("wire")
do_action("large")
frame()
expect(maximized >= 0, "a panel fills the window")
do_action("large")
expect(maximized < 0, "and goes back")
set_page = "Filters"
show_tab("Settings")
use_look("Comic")
picture("filters")
use_look("None")
do_action("window Script")
expect(is_shown("Script"), "show a window")
with("new_script", "nothing")
naming = ""

# ---- the script editor's habits ----
fn type_in(words) then
  show_tab("Script")
  active_tab = "Script"
  focus = ""
  frame()
  typed = words
  frame()
end
lines = ["one", ""]
set_cursor(1, 0, false)
var code = docks[tab_dock("Script")]
click(code.x + code.w - 60, code.y + code.h - 60, 1)
lines = ["one", ""]
set_cursor(1, 0, false)
with("code_pairs", "true")
type_in("(")
expect(lines[1] == "()" and cur_c == 1, "code_pairs closes a bracket")
type_in(")")
expect(lines[1] == "()" and cur_c == 2, "and steps over it")
lines = ["class Long  ", "    ", "end"]
with("code_trim", "true")
code_dirty = true
save_code()
expect(lines[0] == "class Long" and lines[1] == "", "code_trim")
with("error_beep", "true")
complain("Beep")
editor_usual()
apply_all()
setting_named("saturation").now = "1.0"
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors at the end")

if bad == 0 then
  print("Settings and files: all checks passed")
end
