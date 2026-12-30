# Checks the terrain, the Particles panel and the UI panel with a fake mouse and keyboard. ./check.sh runs it.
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

fn gl_fine(what) then
  expect(call(gl, "glGetError", [I], []) == 0, "no graphics error: " + what)
end
fn hold_at(x, y, frames) then      # presses the left button and keeps still
  press_at(x, y, 1, 1)
  for i in range(0, frames) then
    nothing()
    frame()
  end
  let_go()
end

# ---- terrain ----
standard_layout()
work_light = false
do_action("select all")
do_action("delete")
do_action("kit terrain")
var t = thing_by_id(sel)
var l = land_of(t)
expect(l != null and exists(PROJECT + "/terrain.land"), "a terrain has its own file")
expect(part_of(t, "terrain_collider") != null, "and is solid")
expect(near(ground_height(0, 0), 0) and near(ground_height(40, -40), 0), "it begins flat at height 0")
expect(land_brush == "raise", "the first brush is in the hand")
frame()
cam.x = 0.0
cam.y = 14.0
cam.z = 20.0
cam.rx = -35.0
cam.ry = 0.0
nothing()
frame()
var mid = [view[0] + view[2] / 2, view[1] + view[3] / 2]
checkpoint()
var steps = len_of(undo)
hold_at(mid[0], mid[1], 20)
var top = [0.0, 0.0]
for i in range(-20, 21) then
  if ground_height(0, i) > top[0] then
    top = [ground_height(0, i), i]
  end
end
expect(top[0] > 1.5, "holding the button raises a hill: " + num(top[0]))
expect(near(ground_height(45, 45), 0), "and leaves the rest alone")
expect(lands_unsaved(), "it is not saved yet")
nothing()
frame()
expect(len_of(undo) == steps + 1, "one stroke is one undo step")
picture("brush")
do_action("undo")
expect(near(ground_height(0, top[1]), 0), "undo takes the hill away")
do_action("redo")
expect(near(ground_height(0, top[1]), top[0]), "redo brings it back")
nothing()
held[353] = 1
hold_at(mid[0], mid[1], 5)
held[353] = 0
expect(ground_height(0, top[1]) < top[0] - 0.2, "Shift lowers instead")
land_brush = "flat"
hold_at(mid[0], mid[1], 25)
land_brush = "smooth"
hold_at(mid[0], mid[1], 5)
land_brush = "paint"
brush_layer = 2
hold_at(mid[0], mid[1], 20)
var most = 0.0
for v in l.paint[1] then
  most = clamp(v, most, 1)
end
expect(most > 0.8, "the paint brush lays sand")
land_brush = "plant"
brush_plants = ["oak", "stone"]
hold_at(mid[0], mid[1], 25)
expect(len_of(l.plants) > 2, "the plant brush plants: " + to_string(len_of(l.plants)))
land_brush = "grass"
hold_at(mid[0], mid[1], 3)
var green = 0
for g in l.grass then
  green = green + (g > 10)
end
expect(green > 20, "the grass brush sows")
picture("plants")
land_brush = "erase"
brush_size = 12.0
hold_at(mid[0], mid[1], 3)
expect(len_of(l.plants) == 0, "the eraser clears")
brush_size = 6.0
make_landscape(t, l, "Hills")
checkpoint()
expect(len_of(l.plants) > 40, "a ready landscape has plants")
var words = land_text(l)
var copy = Land()
read_land(copy, words)
expect(land_text(copy) == words, "a terrain comes back from its file as it was")
var high = ground_height(20, 20)
resize_land(l, 64)
expect(abs(ground_height(20, 20) - high) < 0.6 and l.n == 64, "fewer squares, the same hills")
checkpoint()
do_action("undo")
expect(l.n == 128 and near(ground_height(20, 20), high), "undo of that")
var older = Land()
read_land(older, join(split_string(land_text(l), "exact\n"), ""))
expect(l.exact and not older.exact and find_in(land_text(older), "exact") < 0, "new terrains are drawn at their true height, older ones stay as they were")
l.exact = false
keep_land(l)
checkpoint()
true_height(l)
checkpoint()
do_action("undo")
expect(not l.exact, "undo of Draw at True Height")
true_height(l)
checkpoint()
do_action("save")
expect(not lands_unsaved() and read_text(PROJECT + "/terrain.land") == land_text(l), "saving writes the terrain")
var ray_far = land_ray(l, 0.0, 14.0, 0.0, 0.0, -1.0, 0.0, 100.0, t.sx, t.sy, t.sz)
expect(near(t.y + 14 - ray_far, ground_height(0, 0)), "a ray finds the ground")
land_brush = ""
sel = 0
cam.y = ground_height(0, 20) + 12
click(mid[0], mid[1])
expect(sel == t.id, "a click on the ground selects the terrain")
do_action("add ball")
var ball = thing_by_id(sel)
expect(near(ball.y, ground_height(ball.x, ball.z) + 0.5), "new objects stand on the hills")
sel = t.id
picture("terrain")
gl_fine("terrain")

# ---- particles ----
var order = "rate burst life life_vary loop time delay shape area angle follow speed speed_vary speeds gravity push drag swirl swirl_size orbit pull touch bounce picture own columns rows random_cell size size_vary sizes stretch flat turned spin colors clear shine strong strength tone_vary lit"
var found = []
for p in FX_PROPS then
  append_list(found, p[0])
end
expect(join(found, " ") == order, "the values of a layer stand in the order that effects.arc counts on")
for f in ready_effects() then
  var name = cut(f, 0, len_of(f) - 3)
  var fx = fx_from(name, read_text(fx_path(name)))
  expect(fx_text(fx_from(name, fx_text(fx))) == fx_text(fx) and len_of(fx.layers) > 0, "the effect comes back as it was: " + name)
end
do_action("new effect")
expect(naming == "effect", "a new effect asks for its name")
naming = ""
focus = ""
create_effect("boom")
show_tab("Particles")
frame()
expect(exists(PROJECT + "/boom.fx") and fxe != null, "a new effect has its file")
var layers = len_of(fxe.layers)
nothing()
frame()
checkpoint()
do_action("fx add")
expect(len_of(fxe.layers) == layers + 1, "one more layer")
checkpoint()
do_action("undo")
expect(len_of(fxe.layers) == layers, "undo takes it away")
do_action("redo")
expect(len_of(fxe.layers) == layers + 1, "redo brings it back")
do_action("fx delete")
# the curve: a click adds a point, a drag moves it, a right click removes it
var keys = [[0.0, 1.0], [1.0, 1.0]]
fn on_curve(x, y, which, down) then
  nothing()
  mouse_x = x
  mouse_y = y
  released[1] = button[1] and not down
  button[1] = 0
  button[which] = down
  clicked[which] = down and fxe_key[0] == ""
  ui_curve("test", keys, 4, 100, 100, 212, 62)
  clicked[which] = 0
end
on_curve(206, 131, 1, 1)
expect(len_of(keys) == 3, "a click on the curve adds a point")
on_curve(256, 156, 1, 1)
expect(near(keys[1][0], 0.75) and near(keys[1][1], 0), "it follows the mouse")
on_curve(256, 156, 1, 0)
on_curve(256, 156, 3, 1)
expect(len_of(keys) == 2, "a right click removes it")
button[3] = 0
put_asset("effect", "rain", [0, 0, 0])
var rain = thing_by_id(sel)
expect(part_of(rain, "particle_effect") != null and rain.y > 3, "rain begins in the sky")
expect(value_of(part_of(rain, "particle_effect"), "effect", "") == "rain", "and is the effect of the component")
show_tab("Scene")
for i in range(0, 20) then
  nothing()
  frame()
end
expect(len_of(scene_fx) == 1 and len_of(fx_runs) == 0, "it falls in the Scene view, and only there")
setting_named("live_effects").now = "false"
nothing()
frame()
events = 0
lively = false
play_scene_fx(0.016)
expect(not lively, "with Effects Move off the Scene view may rest")
setting_named("live_effects").now = "true"
play_scene_fx(0.016)
expect(lively, "with it on the rain goes on")
fx_runs = []
picture("rain")
open_fx("fire")
show_tab("Particles")
for i in range(0, 20) then
  nothing()
  frame()
end
picture("particles")
gl_fine("particles")

# ---- screens ----
for r in READY_SCREENS then
  var s = UiScreen()
  ready_screen(s, r)
  var words = ui_file_text(s)
  expect(ui_file_text(ui_from("", words)) == words and len_of(s.items) > 3, "the screen comes back as it was: " + r)
end
create_screen("menu", "Main Menu")
expect(exists(PROJECT + "/settings.ui"), "the main menu brings the settings it opens")
expect(uie.name == "menu" and uie.mouse, "a menu needs the mouse")
create_screen("hud", "Empty")
frame()
frame()
uie_scene = false
fn on_screen(x, y) then
  return [uie_box[0] + x * uie_k, uie_box[1] + y * uie_k]
end
nothing()
pick_up("ui kind", "bar", "Bar")
button[1] = 1
var to = on_screen(200, 60)
for i in [1, 2] then
  nothing()
  mouse_x = to[0]
  mouse_y = to[1] - 9 + i * 3
  look_x = 30
  frame()
end
let_go()
frame()
expect(len_of(uie.items) == 1, "a bar dragged from the list lands on the screen")
var one = uie.items[0]
expect(one.v[U_ANCHOR] == "top left", "it hangs on the corner it is near")
uie_snap = false
var x0 = one.x
var g = on_screen(one.x + one.w / 2, one.y + one.h / 2)
drag(g[0], g[1], g[0] + 100 * uie_k, g[1] + 50 * uie_k)
expect(abs(one.x - x0 - 100) < 2, "it can be dragged: " + num(one.x - x0))
g = on_screen(one.x + one.w, one.y + one.h)
var w0 = one.w
drag(g[0], g[1], g[0] + 60 * uie_k, g[1])
expect(abs(one.w - w0 - 60) < 2, "and made wider at its corner: " + num(one.w - w0))
uie_snap = true
active_tab = "UI"
g = on_screen(one.x + one.w / 2, one.y + one.h / 2)
var m = on_screen(uie_wide / 2 + 3 / uie_k, 300)
drag(g[0], g[1], m[0], m[1])
expect(near(one.x + one.w / 2, uie_wide / 2), "it snaps to the middle: " + num(one.x + one.w / 2))
x0 = one.x
key(key_number("right"), 0)
expect(near(one.x, x0 + 1), "arrow keys move it by one")
var was_y = one.y
one.v[U_ANCHOR] = "bottom right"
ui_put_box(one, x0, was_y, one.w, one.h)
ui_layout(uie, uie_wide, 720.0)
expect(abs(one.x - x0) < 1.1 and abs(one.y - was_y) < 1.1, "hanging on another corner leaves it where it is")
var panel = ui_add("panel", 900, 400)
ui_hang(one, panel.id)
ui_layout(uie, uie_wide, 720.0)
expect(one.parent == panel.id and abs(one.x - x0) < 1.1, "going into a panel too")
expect(uie.items[0].id == panel.id, "a panel stands before what lies in it")
ui_hang(panel, one.id)
expect(panel.parent == 0, "nothing goes into itself")
nothing()
frame()
checkpoint()
uie_sel = panel.id
active_tab = "UI"
key(key_number("d"), 1)
expect(len_of(uie.items) == 4, "Ctrl+D doubles the panel with what is in it: " + to_string(len_of(uie.items)))
checkpoint()
do_action("undo")
expect(len_of(uie.items) == 2, "undo: " + to_string(len_of(uie.items)))
do_action("redo")
expect(len_of(uie.items) == 4, "redo")
active_tab = "UI"
uie_sel = uie.items[2].id
var count = len_of(things)
key(key_number("delete"), 0)
expect(len_of(uie.items) == 2 and len_of(things) == count, "Delete removes the element, not an object of the scene: " + to_string(len_of(uie.items)) + " " + to_string(len_of(things) - count))
do_action("save")
expect(read_text(PROJECT + "/hud.ui") == ui_file_text(uie), "saving writes the screen")
expect(not shows_screen("hud"), "nothing shows it yet")
put_asset("screen", "hud", [0, 0, 0])
expect(shows_screen("hud"), "now an object of the scene does")
open_screen("menu")
show_tab("UI")
picture("screen")
gl_fine("screens")
picked = ["screen", "settings"]
rename_asset(["screen", "settings", "settings"], "options")
open_screen("menu")
var aim = ""
for t in uie.items then
  if t.name == "Settings" then
    aim = t.v[U_TARGET]
  end
end
expect(aim == "options", "buttons follow when a screen gets another name: " + aim)
rename_asset(["effect", "boom", "boom"], "bang")
expect(exists(PROJECT + "/bang.fx"), "effects can be renamed")

if bad == 0 then
  print("all checks passed")
end
