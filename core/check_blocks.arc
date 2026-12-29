# Checks Visual Scripting and the Project panel with a fake mouse and keyboard. ./check.sh runs it.
import "./editor.arc"

var bad = 0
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
open_editor()
fn same_thing(a, b) then
  if a == null then
    return 0
  end
  return a.id == b.id
end
var shot = getenv("SHOTS")
fn nothing() then
  read_events()
  events = 1
end
fn frame() then
  editor_frame(0.016)
  show_frame()
end
fn picture(name) then
  if shot != "" then
    nothing()
    frame()
    nothing()
    editor_frame(0.016)
    screenshot(shot + "/" + name + ".ppm")
    show_frame()
  end
end
fn let_go() then
  nothing()
  for i in [1, 2, 3] then
    released[i] = button[i]
    button[i] = 0
  end
  frame()
end
fn press_at(x, y, which, times) then
  nothing()
  mouse_x = x
  mouse_y = y
  clicks = times
  clicked[which] = 1
  button[which] = 1
  frame()
end
fn click(x, y) then
  press_at(x, y, 1, 1)
  let_go()
end
fn drag(x0, y0, x1, y1) then
  press_at(x0, y0, 1, 1)
  for i in [1, 2, 3, 4] then
    nothing()
    look_x = (x1 - x0) / 4.0
    look_y = (y1 - y0) / 4.0
    mouse_x = x0 + (x1 - x0) * i / 4
    mouse_y = y0 + (y1 - y0) * i / 4
    frame()
  end
  let_go()
end
fn key(k, ctrl) then
  nothing()
  held[352] = ctrl
  hits = [k]
  fresh = [k]
  frame()
  held[352] = 0
  let_go()
end

standard_layout()
fn spot(id, side, i) then        # where a port is on the screen
  var n = vnode(viz, id)
  var p = viz_port(n, shape_of(viz, n), side, i)
  return [viz_box[0] + viz_shift[0] + p[0] * viz_k, viz_box[1] + viz_shift[1] + p[1] * viz_k]
end
fn type_in(words) then
  focus_text = words
  focus_at = len_of(words)
  focus_from = focus_at
  frame()
  frame()
end
fn enter() then
  key(key_number("enter"), false)
  frame()
end

# ---- blocks, lines, fields and variables with the mouse and the keyboard ----
create_visual("jumper", "")
frame()
frame()
expect(len_of(viz.nodes) == 2, "two blocks at the beginning")
click(viz_box[0] + 40, viz_box[1] + viz_box[3] - 40)
key(key_number("space"), false)
expect(viz_find != null, "space opens the window")
frame()
type_in("jump")
enter()
expect(viz_find == null and len_of(viz.nodes) == 3, "enter puts the block in")
expect(viz.nodes[2].type == "jump", "the best one: " + viz.nodes[2].type)
viz_action("delete")
expect(len_of(viz.nodes) == 2, "delete removes it")
# draw a line from the event into the empty page
var a = spot(1, "way", 0)
drag(a[0], a[1], a[0] + 60, a[1] + 40)
expect(viz_find != null, "a line into nothing opens the window")
frame()
type_in("repeat")
enter()
expect(len_of(viz.flows) == 1, "and connects")
var c = spot(viz.nodes[2].id, "in", 0)
click(c[0] + (VIZ_LEFT + 30) * viz_k, c[1])
expect(viz_field != null and focus == "viz field", "a click types into the field")
type_in("7")
enter()
expect(viz.nodes[2].vals[0] == "7", "the number is in")
viz_action("newvar number")
frame()
type_in("points")
enter()
expect(viz.vars[0][0] == "points", "variable named")
viz_shift[0] = viz_shift[0] - 200
frame()
a = spot(viz.nodes[2].id, "way", 0)
drag(a[0], a[1], a[0] + 60, a[1])
type_in("change points")
enter()
sel = 0
viz_check()
expect(len_of(viz_bad) == 0, "nothing is wrong with them")
var before = len_of(viz.nodes)
viz_action("double")
viz_action("all")
viz_action("copy")
viz_action("paste")
frame()
checkpoint()
expect(len_of(viz.nodes) == before * 2 + 2, "copied, pasted and doubled: " + to_string(len_of(viz.nodes)))
do_action("undo")

# ---- mistakes ----
fn read_the_log() then
  log_size = -1
  read_log()
end
create_visual("broken", "")
frame()
frame()
var n = viz_add("arc", 300, 0, ["var = 5 5"])
var points = viz_add("shared_change", 200, 0, ["score", "1"])     # shared values have to work in a game inside the editor too
viz_connect([1, "way", 0], [points.id, "before", 0])
viz_connect([points.id, "way", 0], [n.id, "before", 0])
frame()
keep_visual()
expect(len_of(viz_bad) == 1, "wrong Arc in a field is noticed")
viz_set(n, 0, "print(nothing_there + 1)")
keep_visual()
expect(len_of(viz_bad) == 0, "and right Arc is not")
give_component(thing_by_id(things[1].id), "broken")
do_action("save")
keep_visual()
do_action("play")
var until = 0
while until < 400 and running and len_of(viz_bad) == 0 then
  nothing()
  frame()
  until = until + 1
  read_log()
  call(sdl, "SDL_Delay", [V, I], [30])
end
expect(len_of(viz_bad) == 1, "an error in the game marks its block")
if len_of(viz_bad) == 1 then
  expect(viz_bad[0][0] == n.id, "and it is the right one")
end
if running then
  do_action("play")
end
frame()

# ---- folders and files ----
fn where(kind, name) then
  for a in all_assets then
    if a[0] == kind and a[1] == name then
      return a[3]
    end
  end
  return "nowhere"
end
refresh_files()
frame()
expect(len_of(project_folders) == 2, "only the folders of the project")
create_file("folder", "Enemies")
expect(contains(project_folders, "Enemies"), "a folder with an own name")
go_folder("Enemies")
create_file("folder", "Bats and Rats")
create_visual("hunt", "")
expect(where("visual", "hunt") == "Enemies", "new files land in the open folder")
create_file("prefab", "Bat")
expect(where("prefab", "Bat") == "Enemies", "prefabs too: " + where("prefab", "Bat"))
back_to_scene()
create_file("scene", "cave")
expect(where("scene", "cave") == "Enemies", "scenes too")
open_scene_file("main")
move_assets([["visual", "hunt", "hunt"], ["prefab", "Bat", "Bat"]], "Enemies/Bats and Rats")
expect(where("visual", "hunt") == "Enemies/Bats and Rats", "moved")
expect(entry_of("hunt") != null, "and still a component")
# renaming a folder, and a file that others name
rename_folder("Enemies", "Bad Guys")
expect(where("prefab", "Bat") == "Bad Guys/Bats and Rats" and folder == "Bad Guys", "a renamed folder: " + folder)
open_visual("hunt")
viz_add("spawn", 300, 0, ["Bat"])
keep_visual()
rename_asset(["prefab", "Bat", "Bat"], "Vampire")
open_visual("hunt")
expect(viz.nodes[len_of(viz.nodes) - 1].vals[0] == "Vampire", "blocks follow a new name")
rename_asset(["visual", "hunt", "hunt"], "chase")
expect(where("visual", "chase") == "Bad Guys/Bats and Rats", "a visual script gets a new name")
move_assets([["scene", "main", "main"]], "Bad Guys")
expect(where("scene", "main") == "", "main stays at the top")
move_assets([["folder", "Bad Guys", "Bad Guys"]], "Bad Guys/Bats and Rats")
expect(contains(project_folders, "Bad Guys"), "no folder into itself")
move_assets([["folder", "Bad Guys/Bats and Rats", "Bats and Rats"]], "")
expect(where("prefab", "Vampire") == "Bats and Rats", "a folder moves up with its files")
trash_asset(["folder", "Bad Guys", "Bad Guys"])
expect(not contains(project_folders, "Bad Guys"), "a folder in the trash")
# with the mouse: pull a file from its picture onto a folder of the tree
go_folder("")
create_visual("mover", "")
show_tab("Project")
frame()
var p = docks[3]
var left = clamp(floor(p.w * 0.24), 110, 260)
var shown = folders_in("")
for a in assets_in("") then
  append_list(shown, a)
end
var at = 0
for i in range(0, len_of(shown)) then
  if shown[i][1] == "mover" then
    at = i
  end
end
var rows = tree_lines("", 1, [["", "", 0, false]])
drag(p.x + left + 40 + 94 * at, p.y + TAB_H + 80, p.x + 60, p.y + TAB_H + 42 + 19)
expect(where("visual", "mover") == rows[1][0], "a file pulled onto a folder: " + where("visual", "mover"))
# every ready one can be used as it is
for r in ready_visuals() then
  write_text(PROJECT + "/" + r[0] + ".visual", read_text(READY_FOLDER + "/" + r[0] + ".visual"))
end
refresh_files()
expect(len_of(ready_visuals()) == 14, "14 ready visual scripts")
for r in ready_visuals() then
  open_visual(r[0])
  viz_check()
  expect(len_of(viz_bad) == 0, "ready: " + r[0])
  frame()
end
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")
if bad == 0 then
  print("Visual Scripting and files: all checks passed")
end
