# Checks the Animation and the Animator panel with a fake mouse and keyboard. ./check.sh runs it.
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
do_action("add empty")
sel = 0
for t in things then
  t.active = t.shape == "light" or t.shape == "camera"
end
do_action("add box")
frame()
var box = thing_by_id(sel)
box.name = "Lid"
box.x = 1.0
box.y = 0.5
box.z = 0.0
box.ry = 0.0
look_at_thing(box)
do_action("window Animation")
picture("empty")

# ---- a clip, made with the button's window ----
do_action("new clip")
expect(naming == "clip", "a window asks for the name")
create_file("clip", "lid_open")
naming = ""
focus = ""
frame()
box = find_thing("Lid")
expect(exists(PROJECT + "/animations/lid_open.anim") and part_of(box, "animation") != null, "a new clip gives the object an Animation")
expect(value_of(part_of(box, "animation"), "clip", "") == "lid_open" and anim != null, "and that plays the clip")
expect(contains(clips, "lid_open.anim"), "the clip is in the project")

# ---- recording ----
active_tab = "Animation"
key(114, 0)
expect(anim_rec and anim_on, "R records")
anim_at = 1.0
frame()
var built = scene_text()
nothing()
# as if the scene view or the inspector moved it in the middle of a picture
pose_on()
box.x = box.x + 2
box.ry = 90.0
pose_off()
expect(near(box.x, 1) and near(box.ry, 0), "the object itself stays where it was built")
expect(len_of(anim.tracks) == 2, "two values are recorded: " + to_string(len_of(anim.tracks)))
var tx = track_named("", "x")
expect(tx >= 0, "one of them is x")
expect(len_of(anim.tracks[tx].keys) == 2 and near(value_at(anim.tracks[tx], 1.0), 2) and near(value_at(anim.tracks[tx], 0.0), 0), "a key at the start and one at this moment")
frame()
expect(scene_text() == built and near(box.x, 1), "a scene is never saved in a pose")
# the same with a real drag on the red arrow
anim_at = 0.5
frame()
var hs = null
nothing()
pose_on()
hs = handles(axes(cam.rx, cam.ry, 0), box)
pose_off()
tool = "move"
var was = value_at(anim.tracks[tx], 0.5)
for h in hs then
  if h[0] == "y" or h[0] == 1 then
    drag(h[2][0], h[2][1], h[2][0] + (h[2][0] - h[3][0]) * 0.6, h[2][1] + (h[2][1] - h[3][1]) * 0.6)
  end
end
expect(track_named("", "y") >= 0 or value_at(anim.tracks[tx], 0.5) != was, "dragging an arrow in the scene records too")
expect(scene_text() == built, "and leaves the object alone")
picture("recorded")
active_tab = "Animation"
key(114, 0)
expect(not anim_rec, "R stops recording")

# ---- the time line with the mouse ----
var n_undo = len_of(undo)
click(tl_x(0.5), tl_box[1] + 8)
expect(near(anim_at, 0.5) and anim_on, "a click on the ruler goes there: " + num(anim_at))
var line_y = 0
var rows = anim_list()
for i in range(0, len_of(rows)) then
  if rows[i][0] == "track" and rows[i][1] == tx then
    line_y = tl_box[1] + TL_HEAD + i * ROW_H + 9
  end
end
drag(tl_x(1.0), line_y, tl_x(0.8), line_y)
var last = anim.tracks[tx].keys[len_of(anim.tracks[tx].keys) - 1]
expect(near(last[0], 0.8) and last[5], "a key is dragged to another moment: " + num(last[0]))
expect(find_in(read_text(PROJECT + "/animations/lid_open.anim"), "0.8") >= 0, "and is written at once")
do_action("undo")
expect(near(anim.tracks[tx].keys[len_of(anim.tracks[tx].keys) - 1][0], 1), "undo takes it back")
expect(find_in(read_text(PROJECT + "/animations/lid_open.anim"), "0.8") < 0, "in the file as well")
do_action("redo")
expect(near(anim.tracks[tx].keys[len_of(anim.tracks[tx].keys) - 1][0], 0.8), "redo brings it back")
# choose, copy, paste, delete
click(tl_x(0.8), line_y)
expect(len_of(picked_keys()) == 1, "a click chooses one key")
do_action("anim copy")
anim_at = 0.3
var before = len_of(anim.tracks[tx].keys)
do_action("anim paste")
expect(len_of(anim.tracks[tx].keys) == before + 1 and near(value_at(anim.tracks[tx], 0.3), last[1]), "a copied key is pasted here")
active_tab = "Animation"
key(127, 0)
expect(len_of(anim.tracks[tx].keys) == before, "Delete removes it")
expect(find_thing("Lid") != null, "and not the object")
box = find_thing("Lid")
drag(tl_box[0] + 4, tl_box[1] + TL_HEAD + 2, tl_x(anim.long) + 14, tl_box[1] + tl_box[3] - 4)
expect(len_of(picked_keys()) >= 4, "a box chooses all it touches: " + to_string(len_of(picked_keys())))
do_action("anim ease bounce")
expect(anim.tracks[tx].keys[0][2] == "bounce", "the way to the next key can be chosen")
# curves
anim_track = tx
do_action("anim ease free")
active_tab = "Animation"
key(99, 0)
expect(anim_curves, "C shows curves")
picture("curves")
pick_none()
anim.tracks[tx].keys[0][5] = 1
frame()
var grip = slope_grips(anim.tracks[tx], 0)
expect(len_of(grip) == 1, "a key on a free curve has a handle")
if len_of(grip) == 1 then
  drag(grip[0][1], grip[0][2], grip[0][1] + 5, grip[0][2] - 60)
  expect(abs(anim.tracks[tx].keys[0][4]) > 0.5, "that bends the curve")
end
frame()
var k0 = anim.tracks[tx].keys[0]
var kv = k0[1]
drag(tl_x(k0[0]), curve_y(k0[1]), tl_x(k0[0]), curve_y(k0[1]) - 30)
expect(anim.tracks[tx].keys[0][1] > kv + 0.1, "a key is dragged up to a higher value")
anim_curves = false
anim_track = -1

# ---- ready moves, rows, signals ----
anim_at = 0.2
do_action("anim signal")
expect(len_of(anim.events) == 1, "a signal is added")
do_action("anim ready 6")
expect(track_named("", "sy") >= 0 and anim_play, "a ready move brings its rows and plays")
do_action("anim add r,g,b")
do_action("anim add active")
for i in range(0, 5) then
  nothing()
  frame()
end
picture("full")
anim_play = false
var words = clip_text(anim)
expect(clip_text(clip_from("lid_open", words)) == words, "the clip survives saving")
# without recording, nothing sticks
anim_at = 0.5
nothing()
pose_on()
box.x = 77.0
box.name = "Lid"
pose_off()
expect(near(box.x, 1) and clip_text(anim) == words, "without the red button a move of an animated object is not kept")

# ---- children, two of them with the same name ----
sel = box.id
for i in [1, 2] then
  var k = new_thing("Hand", "box")
  k.x = 1.0 + i
  k.y = 0.5
  k.parent = box.id
end
var hand = things[len_of(things) - 1]
var finger = new_thing("Finger", "box")
finger.x = 4.0
finger.parent = hand.id
link_things()
follow_parents()
expect(path_of(box, finger) == "Hand%#2|Finger" and same_thing(path_thing(box, "Hand%#2|Finger"), finger), "a grandchild has its own way: " + path_of(box, finger))
sel = finger.id
anim_at = 1.0
frame()
expect(anim_root == box.id, "a child is animated by the clip of its parent")
anim_rec = true
nothing()
pose_on()
finger.rz = finger.rz + 45
pose_off()
var place = track_named("Hand%#2|Finger", "rz")
expect(place >= 0, "recording works for children")
if place >= 0 then
  expect(near(value_at(anim.tracks[place], 1.0), 45), "with the angle their parent sees")
end
expect(near(finger.x, 4) and near(finger.rz, 0), "children go back to their place too")
anim_rec = false
picture("child")

# ---- a component's value ----
var light = null
do_action("add light")
light = thing_by_id(sel)
light.name = "Lamp"
give_component(light, "flicker")
do_action("new clip")
create_file("clip", "lamp_blink")
naming = ""
focus = ""
frame()
var menu_rows = prop_menu()
var part_row = ""
for m in menu_rows then
  if find_in(m[0], "part:flicker") >= 0 and part_row == "" then
    part_row = m[0]
  end
end
expect(part_row != "", "values of components can be animated")
do_action(part_row)
expect(len_of(anim.tracks) == 1, "one row for it")
var old = parts_text(light)
anim_at = 0.5
put_key(anim.tracks[0], 1.0, 9.0)
nothing()
pose_on()
expect(parts_text(light) != old, "the Inspector shows the animated value")
pose_off()
expect(parts_text(light) == old, "and afterwards the own value again")

# ---- the Animator ----
sel = box.id
frame()
do_action("new animator")
create_file("animator", "lid_states")
naming = ""
focus = ""
frame()
box = find_thing("Lid")
expect(part_of(box, "animator") != null and part_of(box, "animation") == null, "an Animator takes the place of the Animation")
expect(plan != null, "it is open")
expect(len_of(plan.states) == 1 and plan.first != "", "the clip it had is the first state")
sel = 0
do_action("plan new lamp_blink")
sel = box.id
frame()
expect(len_of(plan.states) == 2, "a second state")
plan.states[1][3] = 300.0
plan.states[1][4] = 200.0
frame()
var a = box_at(plan.states[0][0])
var b = box_at(plan.states[1][0])
press_at(a[0], a[1], 3, 1)
expect(menu != null, "right click opens a menu")
menu = null
let_go()
do_action("plan link")
click(b[0], b[1])
expect(len_of(plan.ways) == 1 and plan_sel[0] == "way", "a transition is drawn to the state that is clicked")
do_action("plan param number")
do_action("plan param signal")
append_list(plan.ways[0][4], [plan.params[0][0], ">", 0.5])
frame()
drag(b[0], b[1], b[0] + 60, b[1] + 24)
expect(plan.states[1][3] > 340, "states are dragged around")
var plan_words = states_text(plan)
expect(read_text(PROJECT + "/animations/lid_states.states") == plan_words, "all of it is in the file")
expect(states_text(states_from("lid_states", plan_words)) == plan_words, "and survives loading")
var arrow = way_line(plan.ways[0])
click((arrow[0] + arrow[2]) / 2, (arrow[1] + arrow[3]) / 2)
expect(plan_sel != null and plan_sel[0] == "way", "a click on the arrow chooses it")
picture("animator")
rename_state(plan.states[1][0], "Blinking")
expect(plan.ways[0][1] == "Blinking", "arrows follow a new name")
plan_sel = ["state", 1]
picture("state")
active_tab = "Animator"
key(127, 0)
expect(len_of(plan.states) == 1 and len_of(plan.ways) == 0, "deleting a state takes its arrows along")
do_action("undo")
expect(len_of(plan.states) == 2 and len_of(plan.ways) == 1, "undo brings both back")

# ---- files ----
folder = "Animations"
do_action("window Project")
picture("files")
rename_asset(["clip", "lamp_blink", "lamp_blink"], "lamp_flash")
expect(exists(PROJECT + "/animations/lamp_flash.anim") and not exists(PROJECT + "/animations/lamp_blink.anim"), "clips can be renamed")
expect(find_in(read_text(PROJECT + "/animations/lid_states.states"), "lamp_flash") >= 0, "Animators follow the new name")
expect(value_of(part_of(find_thing("Lamp"), "animation"), "clip", "") == "lamp_flash", "objects too")
save_all()
open_scene_file("main")
frame()
expect(anim_on == 0, "another scene starts without a preview")
sel = find_thing("Lid").id
do_action("window Animation")
choose_clip("lid_open")
do_action("delete")
do_action("anim ready 6")
do_action("anim add x,y,z")
frame()
expect(find_thing("Lid") == null, "an open clip survives the end of its object")
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")
if bad == 0 then
  print("Animation panels: all checks passed")
end
