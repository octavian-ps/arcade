# Tests the shapes of Build a Level: the geometry, and the tools with a fake mouse and keyboard. Used by check.sh.
import "./editor.arc"
var bad = 0
fn expect(ok, words) then
  if not ok then
    bad = bad + 1
    print("FAILED: " + words)
  end
end
fn near(a, b) then
  return abs(a - b) < 0.005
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
  released[1] = button[1]
  button[1] = 0
  frame()
end
fn press_at(x, y) then
  nothing()
  mouse_x = x
  mouse_y = y
  clicks = 1
  clicked[1] = 1
  button[1] = 1
  frame()
end
fn move_to(x, y) then
  nothing()
  mouse_x = x
  mouse_y = y
  frame()
end
fn click(p) then
  move_to(p[0], p[1])
  press_at(p[0], p[1])
  let_go()
end
fn drag(a, b) then
  move_to(a[0], a[1])
  press_at(a[0], a[1])
  for i in [1, 2, 3, 4] then
    move_to(a[0] + (b[0] - a[0]) * i / 4, a[1] + (b[1] - a[1]) * i / 4)
  end
  let_go()
end
fn key(name, ctrl) then
  nothing()
  held[352] = ctrl
  hits = [key_number(name)]
  fresh = [key_number(name)]
  frame()
  held[352] = 0
  nothing()
  frame()
end
fn spot(x, y, z) then            # a place of the scene on the screen
  return on_screen(axes(cam.rx, cam.ry, 0), x, y, z)
end

# ---- the geometry: is every shape closed, and has it the volume it should have? ----
fn volume(s) then
  var v = 0.0
  for f in s.faces then
    for t in cut_face(s, f[1]) then
      v = v + dot(s.points[t[0]], cross_of(s.points[t[1]], s.points[t[2]])) / 6
    end
  end
  return v
end
fn open_edges(s) then
  read_edges(s)
  var n = 0
  for a in range(0, len_of(edge_of)) then
    for e in edge_of[a] then
      n = n + (face_beside(e[0], a) < 0)
    end
  end
  return n
end
fn solid(name, s, much) then
  tidy(s)
  expect(open_edges(s) == 0, name + " has no gaps")
  expect(near(volume(s), much), name + " has the volume " + num(much) + ": " + num(volume(s)))
end
var much = [["box", 8], ["room", 40.875], ["open room", 30.5625], ["wall", 3], ["door", 2.475], ["window", 2.7], ["arch", 2.658], ["stairs", 8.8], ["prism", 4], ["cylinder", 2.318], ["pipe", 4.056]]
for k in much then
  var f = shape_facts(k[0])
  solid(k[0], start_shape(k[0], f[1], f[2], f[3]), k[1])
end
fn cube() then
  return start_shape("box", 2, 2, 2)
end
var s = cube()
extrude_faces(s, [4], 1.0)
solid("an extruded face", s, 12)
s = cube()
extrude_faces(s, [4, 0], 1.0)
solid("two extruded faces around a corner", s, 18)
s = cube()
inset_faces(s, [4], 0.5)
extrude_faces(s, [4], -1.0)
solid("inset and pushed in", s, 7)
s = cube()
bevel_edges(s, [[0, 1]], 0.5)
solid("one beveled edge", s, 7.75)
s = cube()
bevel_edges(s, all_edges(s), 0.2)
expect(open_edges(s) == 0 and volume(s) < 7.8 and volume(s) > 7.5, "all edges beveled: " + num(volume(s)))
s = cube()
expect(len_of(cut_loop(s, 0, 1, 0.5)) == 4, "a cut goes around")
solid("a cut box", s, 8)
s = cube()
split_faces(s, [4, 0])
solid("a subdivided box", s, 8)
s = cube()
s.faces = without_at(s.faces, 4)
expect(fill_hole(s, s.faces[0][1][2], s.faces[0][1][3]) == 5, "an opening is filled")
solid("a filled box", s, 8)
s = cube()
mirror_shape(s, 0, true)
solid("a mirrored box with both halves", s, 16)
s = cube()
merge_points(s, [0, 1])
solid("a box with two merged corners", s, 6)
s = start_shape("room", 8, 3, 6)
expect(cut_out(s, box_cutter([-0.5, 0.25, 2], [0.5, 2.3, 5])), "a door is cut into a room")
solid("a room with a door", s, 40.3625)
expect(cut_out(s, box_cutter([-0.5, 0.25, -5], [0.5, 2.3, 5])), "and one through the back")
solid("a room with two doors", s, 39.85)
expect(not cut_out(s, box_cutter([-0.4, 0.5, -1], [0.4, 1, 1])), "in the empty middle there is nothing to cut")
s = start_shape("stairs", 2, 2, 4)
cut_out(s, box_cutter([-0.5, 0.3, -5], [0.5, 1, 5]))
expect(open_edges(s) == 0, "stairs can be cut too")
var again = Shape()
again.name = "again.shape"
expect(read_shape(again, shape_text(s)) != null, "the file can be read again")
expect(near(volume(again), volume(s)), "and holds the same shape")

fn gl_error(what) then
  expect(call(gl, "glGetError", [I], []) == 0, "no graphics error: " + what)
end

# ---- with the mouse ----
standard_layout()
do_action("select all")
do_action("delete")
sel = 0
work_light = false
nothing()
frame()
cam.x = 0.0
cam.y = 7.0
cam.z = 9.0
cam.rx = -35.0
cam.ry = 0.0
snap_size = 0.5
do_action("draw box")
expect(block_kind == "box", "a box is in the hand")
var a = spot(-1, 0, 1)
var b = spot(1, 0, -1)
move_to(a[0], a[1])
press_at(a[0], a[1])
move_to(b[0], b[1])
let_go()
expect(block_at != null, "the floor is drawn")
move_to(b[0], b[1] - 60)
picture("draw")
var high = block_at[5]
expect(high >= 0.5 and near(high * 2, round_to(high * 2, 1)), "it grows in steps of the snap size: " + num(high))
click([b[0], b[1] - 60])
var t = thing_by_id(sel)
s = own_shape(t)
expect(s != null and block_kind == "", "a click makes it")
expect(near(t.sx, 2) and near(t.sz, 2) and near(t.sy, high) and near(t.y, high / 2) and near(t.x, 0), "with the size that was drawn")
expect(part_of(t, "mesh_collider") != null and exists(PROJECT + "/box.shape"), "it is solid and has its own file")
var steps = len_of(undo)
# its top face, pulled up with the arrow
key("6", 0)
expect(lvl_mode == "face", "6 chooses faces")
click(spot(0.6, high, -0.4))
expect(len_of(lvl_picks) == 1, "a click takes a face")
var top = spot(0, high, 0)
var arrow = handles(axes(cam.rx, cam.ry, 0), lvl_grip)[1]
var part = [arrow[3][0] + (arrow[2][0] - arrow[3][0]) * 0.8, arrow[3][1] + (arrow[2][1] - arrow[3][1]) * 0.8]
drag(part, [part[0], part[1] - 50])
expect(t.sy > high + 0.3 and near(t.y - t.sy / 2, 0), "pulling it makes the box higher, the floor stays: " + num(t.sy))
expect(len_of(s.points) == 8, "without new points")
var tall = t.sy
picture("faces")
# with Shift new walls grow
arrow = handles(axes(cam.rx, cam.ry, 0), lvl_grip)[1]
part = [arrow[3][0] + (arrow[2][0] - arrow[3][0]) * 0.8, arrow[3][1] + (arrow[2][1] - arrow[3][1]) * 0.8]
held[353] = 1
drag(part, [part[0], part[1] - 40])
held[353] = 0
expect(len_of(s.points) == 12 and t.sy > tall + 0.2, "with Shift new walls grow out of the face")
drag(part, part)
var count = len_of(s.points)
undo_scene(undo, redo)
t = thing_by_id(sel)
s = own_shape(t)
expect(len_of(s.points) == 8 and near(t.sy, tall), "undo takes back the shape and the size")
undo_scene(redo, undo)
t = thing_by_id(sel)
expect(len_of(own_shape(t).points) == count, "redo brings it again")
undo_scene(undo, redo)
t = thing_by_id(sel)
s = own_shape(t)
expect(lands_unsaved(), "it waits to be saved")
save_all()
expect(not lands_unsaved() and find_in(read_text(PROJECT + "/box.shape"), "arcade-shape 1") == 0, "and is saved")
# keys
set_mode("face")
click(spot(0.6, tall, -0.4))
expect(len_of(lvl_picks) == 1, "a face again")
lvl_wide = 0.3
key("i", 0)
expect(len_of(s.faces) == 10, "I makes an inset")
key("u", 0)
expect(len_of(s.faces) == 14 and near(t.sy, tall + 0.3), "U extrudes")
key("esc", 0)
expect(len_of(lvl_picks) == 0 and lvl_mode == "face", "Esc lets go of the faces")
key("a", 1)
expect(len_of(lvl_picks) == len_of(s.faces), "Ctrl+A takes all")
key("delete", 0)
expect(thing_by_id(t.id) != null and len_of(s.faces) == 14, "Delete never takes the last face, nor the object")
key("5", 0)
click(spot(0, 0, 1))
expect(len_of(lvl_picks) == 1, "an edge is taken")
picture("edges")
key("b", 0)
expect(len_of(s.faces) == 15, "B bevels it")
key("4", 0)
click(spot(1, tall, 1))
expect(len_of(lvl_picks) == 1, "a point is taken")
held[353] = 1
click(spot(-1, tall, 1))
held[353] = 0
expect(len_of(lvl_picks) == 2, "Shift adds a second one")
picture("points")
var before = len_of(s.points)
key("m", 0)
expect(len_of(s.points) == before - 1, "M merges them")
key("esc", 0)
key("esc", 0)
expect(lvl_mode == "" and sel == t.id, "Esc goes back to the whole object")
gl_error("tools")

# ---- a room, a door, materials ----
do_action("select all")
do_action("delete")
var room = add_shape("room", 8, 3, 6, 0, 0, 0, 0)
frame()
cam.x = 0.0
cam.y = 1.6
cam.z = 12.0
cam.rx = 0.0
hole_kind = "door"
click(spot(1, 1.5, 3))
s = own_shape(room)
expect(hole_kind == "" and len_of(s.faces) > 12, "a click cuts a door")
expect(shape_ray(s, [1.0, -0.5, 10.0], [0.0, 0.0, -1.0])[0] > 12, "one can look through it")
expect(near(shape_floor(room, room), 0.25), "the room has a floor")
hole_kind = "window"
move_to(spot(-2, 1.5, 3)[0], spot(-2, 1.5, 3)[1])
expect(hole_at != null, "the window shows where it will be")
picture("hole")
click(spot(-2, 1.5, 3))
expect(open_edges(s) == 0, "the room is still without gaps")
var helper = add_thing("box")
helper.x = 4.0
helper.y = 1.5
helper.z = 0.0
helper.ry = 20.0
sel = room.id
also = [helper.id]
before = len_of(s.faces)
cut_with_other(room)
expect(len_of(s.faces) > before and open_edges(s) == 0, "a turned cube cuts its form out")
also = []
delete_thing(helper)
set_mode("face")
lvl_picks = [0, 1]
give_skin(s, lvl_picks, ["brick", 0.8, 0.4, 0.3, 0.0, 1.0])
lvl_picks = [1]
give_skin(s, lvl_picks, ["paint.png", 1.0, 1.0, 1.0, 0.0, 2.0])
system("cp \"$ENGINE_ROOT/core/ready_tiles.png\" \"$ENGINE_PROJECT/paint.png\"")
refresh_files()
pictures = []
level_done(s)
expect(len_of(s.skins) == 2 and model_of(room.shape).skins != null, "faces have their own materials")
picture("materials")
gl_error("materials")
expect(find_in(shape_text(s), "2 paint.png") > 0, "they are in the file")
var key_was = scene_key()
s.faces[3][0] = 1
level_done(s)
expect(scene_key() != key_was, "baked light notices the change")
own_copy(room)
expect(room.shape == "room_2.shape" and len_of(own_shape(room).faces) == len_of(s.faces), "an own copy")
rename_asset(["model", "room_2.shape", "room_2"], "house")
expect(exists(PROJECT + "/house.shape"), "the file can be renamed")
room = find_thing("Room")
expect(room.shape == "house.shape", "and the room follows")
rename_asset(["picture", "paint.png", "paint"], "colors")
expect(find_in(shape_text(own_shape(find_thing("Room"))), " colors.png") > 0, "a picture with a new name stays on the faces")

# ---- solid, walkable, and never in the way ----
var list = nav_scene_hulls()
expect(len_of(list) == 1 and len_of(list[0].tris) > 50, "the Mesh Collider has its triangles")
do_action("bake nav")
var n = 0
while nav_bake != null and n < 3000 then
  nothing()
  frame()
  n = n + 1
end
expect(nav != null and nav_note == "", "there is a NavMesh: " + nav_note)
var way = find_way(0, 0.3, 0, 1.0, 0.3, 2)
expect(len_of(way) > 0, "one can walk inside the room")
write_text(PROJECT + "/broken.shape", "arcade-shape 1\np 1 2\nf 0 1 2 99\np x y z\nf")
write_text(PROJECT + "/half.shape", join(split_string(shape_text(cube()), "p 1 0 1"), "p 1"))
write_text(PROJECT + "/odd.shape", "\t|;=")
refresh_files()
for name in ["broken.shape", "half.shape", "odd.shape", "missing.shape"] then
  var o = new_thing(name, name)
  o.y = 5.0
  add_part(o, "mesh_collider")
  sel = o.id
  nothing()
  frame()
  expect(model_of(name).tris > 3, name + " shows as something")
end
save_all()
gl_error("the end")
if bad == 0 then
  print("Level: all checks passed")
end
