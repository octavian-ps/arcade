# Tests the 2D side of the editor: the 2D view, dropping pictures, choosing with a box, the camera, the Sprites panel, undo. Used by check.sh.
import "./editor.arc"
var bad = 0
fn expect(ok, words) then
  if not ok then
    bad = bad + 1
    print("FAILED: " + words)
  end
end
LAYOUT_FILE = PROJECT + "/.layout"
open_editor()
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
  nothing()
  frame()
  nothing()
  editor_frame(0.016)
  if shot != "" then
    screenshot(shot + "/" + name + ".ppm")
  end
  show_frame()
  var e = call(gl, "glGetError", [I], [])
  expect(e == 0, name + " leaves no graphics error (" + to_string(e) + ")")
end
fn move_to(p) then
  nothing()
  mouse_x = p[0]
  mouse_y = p[1]
  frame()
end
fn press(p) then
  move_to(p)
  nothing()
  clicks = 1
  clicked[1] = 1
  button[1] = 1
  frame()
end
fn let_go() then
  nothing()
  released[1] = button[1]
  button[1] = 0
  frame()
  nothing()
  frame()
end
fn place_of(x, y) then               # where a point of the plane is in the Scene view
  return on_screen(axes(0, 0, 0), x, y, 0)
end

# ---- a scene with a flat camera opens in 2D ----
expect(flat_view and abs(flat_size - 6) < 0.01, "a scene with a flat camera opens in the 2D view: " + to_string(flat_size))
nothing()
frame()
nothing()
frame()
var back = [cam.x, cam.y]
var n0 = len_of(things)

# ---- dropping a picture makes a sprite ----
snap_on = true
pick_up("frames", "four.frames", "four")
carry[3] = 1
button[1] = 1
move_to(place_of(back[0] + 2.1, back[1] + 1.9))
expect(carry != null, "still in the hand")
nothing()
released[1] = 1
button[1] = 0
frame()
snap_on = false
var t = thing_by_id(sel)
expect(len_of(things) == n0 + 1 and t != null, "dropping a picture makes a thing")
expect(part_of(t, "sprite") != null and part_of(t, "sprite_animation") != null, "with a sprite, and its movements")
expect(abs(t.x - round_to(back[0] + 2.1, 0.5)) < 0.001 and abs(t.y - round_to(back[1] + 1.9, 0.5)) < 0.001 and t.z == 0, "on the grid: " + vector_text([t.x, t.y, t.z]))
nothing()
frame()
picture("flat_drop")

# ---- picking and dragging it in the plane ----
sel = 0
press(place_of(t.x, t.y + 0.4))
expect(sel == t.id, "a click chooses the sprite")
var from = [t.x, t.y]
move_to(place_of(t.x + 1, t.y + 1.4))
move_to(place_of(from[0] + 2, from[1] + 1.4))
let_go()
expect(abs(t.x - from[0] - 2) < 0.08 and abs(t.y - from[1] - 1) < 0.08 and t.z == 0, "and drags it in the plane: " + vector_text([t.x - from[0], t.y - from[1], t.z]))
var arrows = handles(axes(0, 0, 0), t)
expect(len_of(arrows) == 2, "two arrows, none towards the eye")
undo_scene(undo, redo)
expect(abs(thing_by_id(t.id).x - from[0]) < 0.001, "undo takes the way back")
undo_scene(redo, undo)

# ---- a box chooses several ----
var a = add_thing("empty")
var b = add_thing("empty")
for o in [a, b] then
  set_val(add_part(o, "sprite"), "picture", "white.png")
end
a.x = back[0] - 4.0
a.y = back[1] - 3.0
b.x = back[0] - 2.5
b.y = back[1] - 3.0
sel = 0
nothing()
frame()
press(place_of(back[0] - 5.0, back[1] - 2.2))
move_to(place_of(back[0] - 3.0, back[1] - 3.5))
move_to(place_of(back[0] - 1.9, back[1] - 3.9))
let_go()
expect(len_of(picks()) == 2 and is_picked(a.id) and is_picked(b.id), "a box chooses what is in it: " + to_string(len_of(picks())))
picture("flat_box")
# the wheel keeps the place under the mouse
move_to(place_of(back[0] + 3, back[1] + 1))
var was = flat_mouse()
nothing()
wheel = 2
frame()
var now = flat_mouse()
expect(flat_size < 6 and abs(was[0] - now[0]) + abs(was[1] - now[1]) < 0.001, "the wheel zooms to the mouse")
nudge(a, "ahead")
expect(a.z == 0 and a.y > back[1] - 3.0, "the arrow keys move up, not away")

# ---- layers: what lies in front is chosen ----
b.x = a.x
b.y = a.y
set_val(b.parts[0], "layer", "Front")
nothing()
frame()
nothing()
frame()
sel = 0
press(place_of(a.x, a.y))
let_go()
expect(sel == b.id, "the sprite in front is chosen")

# ---- the card of the camera, and leaving the 2D view ----
var eye = first_camera()
sel = eye.id
picture("flat_camera")
flat_mode(false)
nothing()
frame()
expect(cam.look == "plain" and abs(VIEW_TAN - 0.6) < 0.2 and cam.z < 1000, "the 3D view comes back: " + vector_text([cam.x, cam.y, cam.z, VIEW_TAN]))
picture("flat_3d")
flat_mode(true)

# ---- the menu GameObject > 2D ----
var player = find_thing("Player")
player.name = "Old"
for what in ["flat_sprite", "flat_map", "flat_player", "flat_way", "flat_lamp", "flat_dark", "flat_water", "flat_camera"] then
  do_action("kit " + what)
  nothing()
  frame()
  var e = call(gl, "glGetError", [I], [])
  expect(e == 0, what + " leaves no graphics error (" + to_string(e) + ")")
end
player = find_thing("Player")
expect(player != null, "there is a player")
expect(len_of(flat_pic("ready_hero.frames").moves) == 8, "the ready figure knows eight movements")
expect(find_thing("2D Mood") != null and find_thing("2D Lamp") != null, "the first lamp brings a mood along")
expect(part_of(find_thing("Tilemap"), "flat_layer") != null, "a tilemap made in 2D lies in a layer")
picture("flat_kits")
expect(find_in(scene_text(), "lamp_2d;1") > 0, "all of it is in the file")

# ---- the Sprites panel ----
frames_for("corner.png")
expect(sp != null and sp_file == "corner.frames" and exists(PROJECT + "/textures/corner.frames"), "a picture gets its file")
sp.cells = cut_grid(sp, 2, 2)
expect(len_of(sp.cells) == 3, "a grid leaves out what is empty: " + to_string(len_of(sp.cells)))
open_frames("four.frames")
expect(len_of(cut_auto(sp)) == 4, "finds four drawings: " + to_string(len_of(cut_auto(sp))))
sp_sel = [3, 1]
new_movement()
sp.moves[sp_move].name = "wink"
append_list(sp.moves[sp_move].events, [1, "blink"])
sp_at = 1
picture("flat_panel")
var again = FlatPic()
frames_from(again, read_text(PROJECT + "/textures/four.frames"))
var m = move_named(again, "wink")
expect(m != null, "a new movement is in the file")
if m != null then
  expect(join([to_string(m.frames[0]), to_string(m.frames[1]), m.events[0][1]], " ") == "3 1 blink", "with its pictures and its signal")
end
nothing()
frame()
drop_cells([0])
expect(len_of(sp.cells) == 3 and sp.moves[sp_move].frames[0] == 2, "without the first part the others move up")
nothing()
frame()
nothing()
frame()
undo_scene(undo, redo)
expect(len_of(sp.cells) == 4, "undo brings it back: " + to_string(len_of(sp.cells)))

# ---- files that are damaged ----
frames_from(again, "arcade-frames 1\npicture no.png\npixels x\npart 1 2\npart a b c d e f\nmove 5 loop 0,99,x bad\nevent\nmove\n")
expect(len_of(again.cells) == 1 and len_of(again.moves[0].frames) == 1, "a broken file is read as far as it goes")
expect(cut_auto(flat_pic("not there.png")) != null, "a picture that is missing breaks nothing")

# ---- forms ----
expect(len_of(convex_parts([[0, 0], [3, 0], [3, 1], [1, 1], [1, 3], [0, 3]])) == 2, "an L is two pieces")
expect(len_of(convex_parts([[0, 0], [4, 0], [4, 4], [2, 1], [0, 4]])) >= 2, "a dent is cut")
expect(len_of(convex_parts([[0, 0], [1, 0], [1, 1], [0, 1]])) == 1, "a square stays one piece")

if bad == 0 then
  print("FLAT: all checks passed")
end
call(libc, "exit", [V, I], [0])
