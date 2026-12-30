# Checks the engine and the editor without showing a window. Run it with ./check.sh
import "./editor.arc"
import "./components/physics_body.arc"
import "./components/box_collider.arc"
import "./components/ball_collider.arc"
import "./components/capsule_collider.arc"
import "./components/drum_collider.arc"
import "./components/ramp_collider.arc"
import "./components/ground_collider.arc"
import "./components/mesh_collider.arc"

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

# ---- saving and loading ----
var before = scene_text()
scene_from(before, null)
expect(scene_text() == before, "a scene survives saving and loading")
expect(num(1.5) == "1.5" and num(-2) == "-2" and num(100) == "100" and num(-0.0001) == "0", "numbers are written short")

# ---- physics ----
fn solid(shape, x, y, z, sx, sy, sz, loose) then
  var t = new_thing(shape, shape)
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  t.sx = sx + 0.0
  t.sy = sy + 0.0
  t.sz = sz + 0.0
  link_things()
  if loose then
    make_rig(t, PartPhysicsBody())
  end
  var c = PartBoxCollider()
  if shape == "ball" then
    c = PartBallCollider()
  elif shape == "capsule" then
    c = PartCapsuleCollider()
  elif shape == "cylinder" then
    c = PartDrumCollider()
  elif shape == "ramp" then
    c = PartRampCollider()
  end
  add_hull(t, collider_for(shape), c)
  return t
end
fn run_for(secs) then
  for i in range(0, to_int(secs * 60)) then
    step_physics(1 / 60.0, true)
  end
end
scene_from("", null)
world.gravity = 20.0
clear_physics()
solid("box", 0, -0.5, 0, 40, 1, 40, false)
var tower = []
for i in range(0, 5) then
  append_list(tower, solid("box", 0, 0.5 + i, 0, 1, 1, 1, true))
end
run_for(4)
expect(abs(tower[4].y - 4.5) < 0.06 and abs(tower[4].x) < 0.06 and abs(tower[4].z) < 0.06 and tower[4].rig.asleep, "a tower of five crates stands still and falls asleep: " + num(tower[4].y) + " " + num(tower[4].x) + " " + num(tower[4].z) + " asleep " + to_string(tower[4].rig.asleep))
var kinds = [["box", 0.5], ["ball", 0.5], ["cylinder", 0.5], ["capsule", 0.5]]
var x = 4
for k in kinds then
  var t = solid(k[0], x, 3, 5, 1, 1, 1, true)
  run_for(2)
  expect(abs(t.y - k[1]) < 0.06, "a " + k[0] + " lands on the ground: " + num(t.y))
  x = x + 2
end
var slope = solid("ramp", -8, 1, 0, 4, 2, 6, false)
var ball = solid("ball", -8, 3.2, -2, 1, 1, 1, true)
run_for(1.5)
expect(ball.z > 1.5, "a ball rolls down a ramp")
var bullet = solid("ball", 0, 2.5, 12, 1, 1, 1, true)
bullet.speed_z = -25.0
run_for(2)
expect(tower[4].y < 4, "a fast ball knocks the tower over")
clear_physics()
solid("box", 0, -0.5, 0, 40, 1, 40, false)
var wall = solid("box", 0, 1, -15, 10, 2, 0.1, false)
var man = solid("capsule", 0, 1, -12, 0.8, 1.8, 0.8, true)
man.rig.upright = 1
weigh(man.rig)
run_for(0.5)
for i in range(0, 60) then
  move(man, 0, 0, -0.2)
  step_physics(1 / 60.0, true)
end
expect(man.z > -14.7 and man.z < -14.4 and near(man.y, 0.9), "a thin wall stops a character: " + num(man.z))
var seen = ray_from(0, 1, -5, 0, 0, -1, 50, man)
expect(seen != null, "a ray hits something")
expect(seen.thing.id == wall.id and near(seen.far, 9.95), "a ray finds the wall behind the man")
clear_physics()

# ---- real key events, letters included ----
var fake = alloc(64)
fn put_byte(at, value) then
  call(libc, "memset", [P, P, I, I], [offset(fake, at), value, 1])
end
fn push_key(down, letter) then
  call(libc, "memset", [P, P, I, I], [fake, 0, 64])
  put_byte(0, 1 - down)
  put_byte(1, 3)
  put_byte(20, letter)
  call(sdl, "SDL_PushEvent", [I, P], [fake])
end
for letter in ["w", "a", "s", "d"] then
  push_key(1, char_at(letter, 0))
  read_events()
  expect(held[key_number(letter)] and was_hit(fresh, letter), "key down " + letter)
  read_events()
  expect(held[key_number(letter)] and not was_hit(fresh, letter), "key held " + letter)
  push_key(0, char_at(letter, 0))
  read_events()
  expect(not held[key_number(letter)], "key up " + letter)
end

# ---- the code editor ----
fn nothing() then
  read_events()
  events = 1
end
fn type_in(words) then
  for c in words then
    nothing()
    if c == "\n" then
      hits = [13]
    else
      typed = c
    end
    code_keys(30)
  end
end
fn press(k, ctrl) then
  nothing()
  held[352] = ctrl
  hits = [k]
  code_keys(30)
  held[352] = 0
end
open_code(PROJECT + "/scripts/typed.arc")
type_in("class Typed\nfn start(self, me) then\nif 1 then\nprint(\"a\")\nelse\nprint(\"b\")\nend\nend\nend")
var want = "class Typed\n  fn start(self, me) then\n    if 1 then\n      print(\"a\")\n    else\n      print(\"b\")\n    end\n  end\nend"
expect(code_text() == want, "typing indents by itself")
press(97, 1)
press(99, 1)
press(8, 0)
expect(code_text() == "", "select all and delete")
press(122, 1)
expect(code_text() == want, "undo")
press(121, 1)
expect(code_text() == "", "redo")
press(118, 1)
expect(code_text() == want, "copy and paste")
save_code()
expect(read_text(code_file) == want and bad_line == -1, "a correct script is saved without complaint")
set_cursor(1, 0, false)
type_in("var x = = 3\n")
save_code()
expect(bad_line == 1, "a typing mistake is marked on its line")

# ---- families: children follow, angles survive the way through directions ----
scene_from("", null)
var mum = new_thing("mum", "box")
var kid = new_thing("kid", "box")
kid.x = 2.0
kid.parent = mum.id
link_things()
follow_parents()
mum.x = 5.0
mum.ry = 90.0
mum.sx = 2.0
follow_parents()
expect(near(kid.x, 5) and near(kid.z, -4) and near(kid.ry, 90) and near(kid.sx, 2), "a child moves, turns and grows with its parent")
var probe = Thing()
for a in [[20, 30, 40], [-70, 150, -100], [90, 20, 0]] then
  set_axes(probe, axes(a[0], a[1], a[2]))
  var m1 = axes(a[0], a[1], a[2])
  var m2 = axes(probe.rx, probe.ry, probe.rz)
  expect(near(dot(m1[0], m2[0]), 1) and near(dot(m1[2], m2[2]), 1), "angles survive " + to_string(a[0]))
end
hang_on(mum.id, kid.id)
expect(mum.parent == 0, "nobody becomes the child of its own child")
mum.active = 0
link_things()
expect(not kid.on, "switching off a parent switches off the child")

write_text(PROJECT + "/prefabs/Pair.prefab", lines_for([mum, kid]))
var pair = add_prefab("Pair", 0, 0, 0)
var gap = pair.kids[0].x - pair.x
pair.x = 9.0
follow_parents()
expect(near(pair.kids[0].x, 9 + gap), "a prefab moved right after it was made takes its children along")
call(libc, "unlink", [I, S], [PROJECT + "/prefabs/Pair.prefab"])

# ---- components ----
var found = class_vars("class A\n  var speed = 2.5  # How fast. (0 to 5)\n  var go = true\n  var word = \"hi\"  # (one of: hi, bye)\n  var at = [1.0, 2.0, 3.0]\n  var tint_color = [1.0, 0.0, 0.0]\n  var who = \"\"  # Who it is. (object)\n  var list = []\n  fn start(self, me) then\n    var no = 1\n  end\nend")
expect(len_of(found) == 6, "the inspector finds the variables of a script")
expect(found[0][1] == "slider" and found[0][3] == "How fast." and found[0][4][1] == 5, "a range makes a slider")
expect(found[1][1] == "bool" and found[2][1] == "choice" and found[2][4][1] == "bye" and found[3][1] == "vector" and found[4][1] == "color" and found[5][1] == "object", "every kind of value gets its own field")
expect(len_of(catalog) > 75, "the catalogue is complete")
for e in catalog then
  expect(e.about != "" or e.from != "", e.kind + " says what it does")
  for n in e.needs then
    expect(entry_of(n) != null, e.kind + " needs something that exists: " + n)
  end
  if e.from == "" then
    for v in e.vars then
      if v[1] == "choice" then
        expect(contains(v[4], v[2]), e.kind + "." + v[0] + " starts with one of its options")
      end
    end
  end
end
kid.parts = []
give_component(kid, "third_person")
expect(part_of(kid, "physics_body") != null and part_of(kid, "capsule_collider") != null, "a component brings what it needs")
var pp = part_of(kid, "third_person")
change_value(pp, "speed", "4.0", "5.0")
change_value(pp, "jumps", "2", "1")
change_value(pp, "speed", "5.0", "5.0")
expect(len_of(pp.vals) == 1 and value_of(pp, "jumps", "1") == "2", "only changed values are stored")
var strange = add_part(kid, "sign")
set_val(strange, "words", "a=b; 100% | x")
var line = thing_line(kid, 0)
var again = thing_from(split_string(split_string(line, "\n")[0], "\t"))
expect(value_of(part_of(again, "sign"), "words", "") == "a=b; 100% | x" and parts_text(again) == parts_text(kid), "any text survives saving")
expect(number_text(3.0, "2.5", "2.5") == "3.0" and number_text(3.0, "2", "2") == "3", "whole numbers stay whole")

# ---- add-ons ----
expect(addon_source("https://github.com/some-one/arcade-rain/")[1] == "rain" and addon_source("a/b")[0] == "https://github.com/a/b.git", "GitHub addresses are understood")
for wrong in ["", "a", "a/b/c", "a/..", "-x/y", "a/b;rm", "a/b c", "https://evil.com/a/b", "a/$(x)"] then
  expect(addon_source(wrong) == null, "refused: " + wrong)
end
fn wait_addon() then
  var n = 0
  while addon_busy != "" and n < 200 then
    sleep(50)
    watch_addon()
    n = n + 1
  end
end
var repo = getenv("TEST_REPO")
if repo != "" then
  addon_ask = addon_source(repo)
  set_env("ADDON_URL", addon_ask[0])
  addon_run("install", addon_ask[1], "test")
  addon_ask = null
  wait_addon()
  expect(len_of(addon_list) == 1 and entry_of("rain") != null, "an add-on is installed with git")
  addon_switch(addon_list[0][0])
  expect(entry_of("rain") == null, "a switched-off add-on is gone")
  addon_switch(addon_list[0][0])
  expect(entry_of("rain") != null, "and comes back")
  addon_run("update", addon_list[0][0], "test")
  wait_addon()
  expect(find_in(extra[len_of(extra) - 1][0], "up to date") >= 0, "updating works")
end
create_addon("my_thing")
expect(entry_of("my_thing_spin") != null and entry_of("my_thing_spin").group == "My Thing", "a new add-on has a component")

# ---- the editor window ----
var shot = getenv("SHOTS")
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
fn click(x, y, which) then
  nothing()
  mouse_x = x
  mouse_y = y
  clicks = 1
  clicked[which] = 1
  button[which] = 1
  frame()
end
fn let_go() then
  nothing()
  for i in [1, 2, 3] then
    released[i] = button[i]
    button[i] = 0
  end
  frame()
end
fn drag(x0, y0, x1, y1) then
  click(x0, y0, 1)
  for i in [1, 2, 3] then
    nothing()
    look_x = (x1 - x0) / 3.0
    look_y = (y1 - y0) / 3.0
    mouse_x = x0 + (x1 - x0) * i / 3
    mouse_y = y0 + (y1 - y0) * i / 3
    frame()
  end
  let_go()
end
standard_layout()
open_scene_file("main")
frame()
var n = len_of(things)
do_action("add box")
frame()
expect(len_of(things) == n + 1 and sel > 0, "the menu adds a cube")
var block = thing_by_id(sel)
var x0 = block.x
var hs = handles(axes(cam.rx, cam.ry, 0), block)
drag(hs[0][2][0], hs[0][2][1], hs[0][2][0] * 2 - hs[0][3][0], hs[0][2][1] * 2 - hs[0][3][1])
block = thing_by_id(sel)
expect(block.x > x0 + 0.5 and near(block.y, 0.5) and near(block.z, block.z), "dragging the red arrow moves along x only")
picture("move")
do_action("undo")
expect(near(thing_by_id(sel).x, x0), "undo takes the move back")
tool = "rotate"
frame()
block = thing_by_id(sel)
var points = ring(axes(cam.rx, cam.ry, 0), block, 1)
drag(points[10][0], points[10][1], points[14][0], points[14][1])
expect(abs(block.ry) > 5 and abs(block.rx) < 0.1, "the green ring turns around y")
picture("rotate")
do_action("undo")
do_action("undo")
expect(len_of(things) == n, "undo takes the new cube back")
do_action("redo")
expect(len_of(things) == n + 1, "redo brings it back")
do_action("undo")
tool = "move"
let_go()
var guard = find_thing("Guard")
look_at_thing(guard)
var hit = on_screen(axes(cam.rx, cam.ry, 0), guard.x, guard.y, guard.z)
click(hit[0], hit[1], 1)
let_go()
expect(sel == guard.id, "a click selects the object under the mouse")
picture("inspector")

# ---- prefabs, with the mouse ----
go_folder("prefabs")
frame()
picture("project")
var p = docks[3]
var left = clamp(floor(p.w * 0.24), 110, 260)
n = len_of(things)
drag(p.x + left + 40 + 94 * 3, p.y + TAB_H + 80, docks[1].x + 500, docks[1].y + 330)
expect(len_of(things) == n + 2 and thing_by_id(sel).prefab == "Tree", "a tree dragged into the scene arrives with its leaves")
var tree = thing_by_id(sel)
var leaves = tree.kids[0]
expect(near(leaves.x, tree.x) and leaves.y > tree.y + 1, "the leaves are on top of it")
picture("dropped")
tree.r = 0.9
tree.x = tree.x + 1
frame()
expect(near(leaves.x, tree.x), "moving the tree in the editor moves its leaves")
do_action("apply prefab")
var red = 0
for t in things then
  if t.prefab == "Tree" and near(t.r, 0.9) then
    red = red + 1
  end
end
expect(red == 6 and len_of(find_thing("Trees").kids) == 5, "applying changes every tree and keeps its parent")
tree = thing_by_id(sel)
tree.r = 0.1
do_action("revert prefab")
expect(near(thing_by_id(sel).r, 0.9), "revert brings the prefab back")
let_go()
do_action("delete")
expect(len_of(things) == n, "deleting takes the children along")
# hierarchy: drag the player onto the camera, then make a prefab out of the pedestal
tree_top = 0
frame()
drag(100, docks[0].y + TAB_H + 60, 100, docks[0].y + TAB_H + 79)
expect(find_thing("Player").parent == find_thing("Main Camera").id, "dragging in the hierarchy sets the parent")
do_action("undo")
expect(find_thing("Player").parent == 0, "undo takes it back")
drag(100, docks[0].y + TAB_H + 155, p.x + left + 300, p.y + 180)
expect(exists(prefab_path("Pedestal")) and find_thing("Pedestal").prefab == "Pedestal", "dragging into the project makes a prefab")

# ---- docks ----
drag(docks[3].x + 120, docks[3].y + 12, docks[2].x + 100, docks[2].y + 300)
expect(tab_dock("Console") == 2, "a tab can be moved to another dock")
picture("docked")
var wide = docks[2].w
drag(docks[2].x - 2, 400, docks[2].x - 82, 400)
expect(abs(docks[2].w - wide - 80) < 6, "the gap between docks can be dragged")
load_layout()
expect(tab_dock("Console") == 2, "the layout is remembered")
do_action("reset layout")
expect(tab_dock("Console") == 3, "the layout can be reset")
do_action("window Console")
nothing()
frame()
picture("console")
sel = find_thing("Island 1").id
click(80, 12, 1)
picture("menu")
let_go()
click(700, 400, 1)
let_go()
do_action("new script")
picture("name")
naming = ""
focus = ""

# ---- playing inside the Game tab ----
fn play_for(ms) then
  var until = perf_counter() + ms / 1000.0
  while perf_counter() < until then
    read_events()
    events = 1
    read_log()
    frame()
    sleep(4)
  end
end
write_text(PROJECT + "/scripts/typed.arc", "class Typed\nend\n")
open_code(PROJECT + "/scripts/typed.arc")
frame()
do_action("window Game")
picture("camera")
do_action("play")
var waited = 0
while running and share_get(32) < 3 and waited < 100 then
  play_for(50)
  waited = waited + 1
end
expect(share_get(32) >= 3 and tap and grabbed, "the game appears and takes the mouse")
play_for(600)
picture("play")
do_action("pause")
play_for(300)
fn check_sum() then
  var s = 0
  for i in range(0, 400) then
    s = s + int_at(offset(picture_slot(share_get(32)), i * 5000)) / 1000.0
  end
  return s
end
var a1 = check_sum()
play_for(200)
expect(check_sum() == a1, "pause stands still")
do_action("step")
play_for(200)
expect(check_sum() != a1, "step moves one picture on")
do_action("pause")
push_key(1, char_at("w", 0))
play_for(100)
expect(share_get(16) > 0, "keys are sent to the game")
push_key(0, char_at("w", 0))
play_for(50)
do_action("play")
play_for(300)
expect(not running and is_shown("Scene") and not tap, "stop ends the game and shows the scene again")

# ---- a script that breaks: the game dies, the editor shows the line ----
write_text(PROJECT + "/scripts/typed.arc", "class Typed\n  var speed = 1\n  fn update(self, me, dt) then\n    if game_time > 0.2 then\n      print(\"speed is\", self.speed)\n      var l = [1]\n      l[5] = 1\n    end\n  end\nend\n")
code_file = ""
set_val(add_part(things[2], "typed"), "speed", "7")
start_run()
waited = 0
while running and waited < 200 then
  play_for(50)
  waited = waited + 1
end
expect(not running and is_shown("Script") and ends_with(code_file, "typed.arc") and bad_line == 6, "a crash opens the script at the guilty line")
expect(find_in(read_text(PROJECT + "/.log"), "speed is 7") >= 0, "a value from the inspector reaches the script")
picture("crash")
# the remaining windows, just to look at and to catch crashes
standard_layout()
open_asset(["script", "player", "player"])
# clicking through the whole command list must leave a script that still has its form
var kept = [lines, code_file]
lines = split_string("class Demo\n  var speed = 1.0\n\n  fn update(self, me, dt) then\n    me.x = 1\n  end\nend\n", "\n")
for h in HELP then
  set_cursor(0, 0, false)
  insert_command(h[0])
end
write_text(PROJECT + "/.commands.arc", code_text())
var deep = 0
for l in lines then
  var t = trim(split_string(l, "#")[0])
  deep = deep + (cut(t, 0, 6) == "class " or ends_with(t, " then")) - (t == "end")
  expect(cut(l, 0, 2) == "  " or t == "" or t == "end" or t == "class Demo", "a command stays inside the class: " + l)
end
expect(deep == 0 and trim(lines[0]) == "class Demo", "every command brings its own end")
insert_command("fn touch(self, me, other) then")
expect(trim(lines[cur_l]) == "fn touch(self, me, other) then", "a function that exists is not added twice")
set_env("DEMO", PROJECT + "/.commands.arc")
system("\"$ENGINE_ROOT/arc/arc\" -n --skip-evaluation \"$DEMO\" > \"$DEMO.txt\" 2>&1")
expect(find_in(read_text(PROJECT + "/.commands.arc.txt"), "Error") < 0, "Arc understands the script")
lines = kept[0]
code_file = kept[1]
set_cursor(0, 0, false)
code_undo = []
code_dirty = false
do_action("window Commands")
picture("script")
do_action("window Inspector")
do_action("window Scene")
sel = find_thing("Main Camera").id
picture("camera_inset")
sel = find_thing("Player").id
var i0 = docks[2]
nothing()
frame()
click(i0.x + 200, i0.y + TAB_H + 217, 1)
let_go()
expect(color_id == "color", "a click on the colour opens the colour window")
picture("color")
color_id = ""
click(i0.x + 160, i0.y + TAB_H + 400, 1)
let_go()
# ---- a tidy window: panels behind a plus, long components folded, large groups closed ----
var layout_was = LAYOUT_FILE
LAYOUT_FILE = PROJECT + "/.layout_check"
write_text(LAYOUT_FILE, "300 Hierarchy\n0 Scene Game Script UI\n340 Inspector Commands\n250 Project Console\nknown Visual\n")
load_layout()
expect(len_of(docks[1].tabs) == 3 and tab_dock("Visual") == 1 and tab_dock("Script") < 0 and sizes[0] == 300, "an old crowded layout is tidied once, its sizes stay")
do_action("window Particles")
load_layout()
expect(tab_dock("Particles") == 1, "a panel that was opened stays open")
frame()
var tx = docks[1].x
for name in docks[1].tabs then
  tx = tx + to_int(text_width(f_ui, name)) + 22 + 17 * TAB_PICS + 16 * (name == "Particles")
end
click(tx - 12, docks[1].y + 12, 1)
let_go()
expect(tab_dock("Particles") < 0, "its cross closes it")
frame()
click(tx - to_int(text_width(f_ui, "Particles")) - 38 - 17 * TAB_PICS + 12, docks[1].y + 12, 1)
expect(menu != null, "the plus offers the other panels")
if menu != null then
  expect(len_of(menu[1]) == 9, "all eight of them, below their title: " + to_string(len_of(menu[1])))
end
menu = null
let_go()
LAYOUT_FILE = layout_was
standard_layout()
# ---- the component window, colliders and add-ons ----
sel = find_thing("Player").id
open_adder("", docks[2].x + 20, 200)
picture("adder")
click(adder[0] + 100, adder[1] + 37 + 25 + 30, 1)
let_go()
expect(adder != null and adder[2] == "Colliders", "a click opens a group")
picture("adder_group")
for c in "trampo" then
  nothing()
  typed = c
  frame()
end
nothing()
frame()
focus_text = "explosive"
picture("adder_search")
nothing()
hits = [13]
frame()
expect(part_of(find_thing("Player"), "explosive") != null and adder == null, "search and Enter add a component")
let_go()
do_action("undo")
var crate = find_thing("Crate")
sel = crate.id
look_at_thing(crate)
edit_shape = 0
all_colliders = true
nothing()
frame()
var sh = shape_handles(axes(cam.rx, cam.ry, 0), crate, crate.parts[0])
var top = null
for a in sh then
  if a[0] == 1 and a[1] == 1 then
    top = a
  end
end
expect(contains(COLLIDER_KINDS, crate.parts[0].kind) and top != null, "the crate has a collider with handles")
drag(top[2][0], top[2][1], top[2][0], top[2][1] - 60)
expect(read_numbers(value_of(crate.parts[0], "size", "1,1,1"))[1] > 1.2 and read_numbers(value_of(crate.parts[0], "center", "0,0,0"))[1] > 0.1, "pulling the top square makes the collider taller")
picture("edit_shape")
edit_shape = -1
do_action("undo")
all_colliders = false
do_action("copy")
n = len_of(things)
do_action("paste")
expect(len_of(things) == n + 1, "copy and paste")
do_action("add ramp")
do_action("add capsule")
do_action("add ring")
do_action("add spot")
picture("spot")
do_action("window Add-ons")
picture("addons")
addon_ask = ["https://github.com/some-one/arcade-rain.git", "rain"]
picture("addon_ask")
addon_ask = null
do_action("window Project")
let_go()
var t0 = perf_counter()
for i in range(0, 60) then
  nothing()
  editor_frame(0.016)
  call(gl, "glFinish", [V], [])
end
print("one editor frame:", round_to((perf_counter() - t0) * 1000 / 60, 0.01), "ms")
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")

# ---- several objects, rows, skies, search, autosave ----
open_scene_file("main")
do_action("add box")
var one = sel
do_action("add ball")
toggle_pick(one)
expect(len_of(picks()) == 2 and is_picked(one), "two objects selected")
var before = thing_by_id(also[0]).x
move_others(2, 0, 0)
expect(near(thing_by_id(also[0]).x, before + 2), "the others move along")
n = len_of(things)
do_action("double")
expect(len_of(things) == n + 2 and len_of(picks()) == 2, "duplicate both")
do_action("delete")
expect(len_of(things) == n and sel == 0 and len_of(also) == 0, "delete both")
sel = one
do_action("hide")
expect(not thing_by_id(one).visible, "hide in the editor")
do_action("show all")
expect(thing_by_id(one).visible, "show all")
repeat_thing(thing_by_id(one), "4  2 0 0")
expect(len_of(things) == n + 4 and near(things[len_of(things) - 1].x, thing_by_id(one).x + 8), "a row of four more")
use_sky("Night")
expect(near(world.sun, 0.12), "a ready sky")
open_finder()
nothing()
frame()
picture("finder")
expect(len_of(finder_rows) > 20, "the search lists commands")
expect(find_everything("select all")[0][1] == "select all", "the search finds a command")
expect(find_everything("player")[0][3] != "", "the search finds an object")
finder = false
focus = ""
scene_text_now = scene_text()
auto_clock = 99.0
autosave(0.1)
var kept = read_text(auto_path())
expect(kept == scene_text_now and kept != saved, "autosave writes beside the scene")
open_scene_file("main")
restore_autosave()
expect(scene_text() == kept, "autosave comes back")
drop_autosave()
expect(not exists(auto_path()), "autosave is cleaned up")

# ---- models and pictures from Blender ----
system("mkdir -p \"$ENGINE_PROJECT/models\" \"$ENGINE_PROJECT/textures\"; cp \"$ENGINE_ROOT\"/templates/dead-circuit/models/barrel* \"$ENGINE_ROOT\"/templates/dead-circuit/models/lineman* \"$ENGINE_PROJECT/models/\"; cp \"$ENGINE_ROOT/templates/dead-circuit/models/barrel.webp\" \"$ENGINE_PROJECT/textures/paint.webp\"")
refresh_files()
expect(contains(models, "barrel.mesh") and contains(texture_files, "paint.webp"), "models and textures are listed")
put_asset("model", "barrel.mesh", [0, 0, 0])
var barrel = thing_by_id(sel)
expect(near(barrel.sy, 0.8895) and barrel.name == "Barrel", "a model arrives in its real size")
expect(model_of("barrel.mesh").pic > 0 and model_of("barrel.mesh").tris > 1000, "with its picture")
put_asset("model", "lineman.mesh", [2, 0, 0])
expect(thing_by_id(sel).parts[0].kind == "animation_player" and len_of(model_of("lineman.mesh").moves) == 5, "an animated model gets an Animation Player")
do_action("add box")
thing_by_id(sel).look = "paint.webp"
go_folder("textures")
view_stats = true
picture("models")
do_action("from top")
expect(near(cam.rx, -89.9), "view from the top")
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors with models")

# ---- damaged files stop nothing ----
var row = "\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t"
scene_from("world\t1\t2\nthing\tA\tbox\t0\t0\t0" + row + "3\t-\t1\t-\t-\r\nthing\tbroken\nthing\tB\tbox\tnan\tinf\t1e30" + row + "1\t-\tx\t-\tdoor;y;seconds\nthing\tC\tbox\t0\t0\t0" + row + "4\t-\t0\t-\t-\n", null)
expect(len_of(things) == 3, "a broken line of a scene is left out")
var a_thing = find_thing("A")
var b_thing = find_thing("B")
expect((a_thing.parent == 0) != (b_thing.parent == 0), "two things that are each other's parent: one link is cut")
expect(find_thing("C").parent == 0 and find_thing("C").active == 0, "a thing cannot be its own parent")
expect(b_thing.x == 0 and b_thing.y == 0 and b_thing.z == 0 and b_thing.active == 1, "broken numbers in a scene count as 0")
expect(len_of(a_thing.parts) == 0 and b_thing.parts[0].on == 1 and len_of(b_thing.parts[0].vals) == 0, "line ends from Windows and half values are read")
expect(num((0 - 1) ^ 0.5) == "0" and len_of(branch(a_thing)) + len_of(branch(b_thing)) == 3, "no number and no family is endless")
var mesh_bytes = alloc(2000)
var mesh_head = ["arcade-mesh 1", "3", "1", "1", "1,1,1", "", ""]
expect(mesh_fault(mesh_head, mesh_bytes, 2000) == "" and mesh_fault(mesh_head, mesh_bytes, 500) != "" and mesh_fault(["x"], mesh_bytes, 2000) != "", "a model that is cut off is noticed")
put_int(offset(mesh_bytes, 1028), 7)
expect(mesh_fault(mesh_head, mesh_bytes, 2000) != "" and mesh_fault(["arcade-mesh 1", "3", "1", "1", "1,1,1", "", "walk:0:2:10"], mesh_bytes, 2000) != "", "a model with damaged triangles or movements is noticed")

if bad == 0 then
  print("Engine and editor: all checks passed")
end
