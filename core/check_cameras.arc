# Tests virtual cameras in the editor: the menu, their picture and lines. Used by check.sh, the game side is tried in check_cameras/.
import "./editor.arc"
var bad = 0
fn expect(ok, words) then
  if not ok then
    bad = bad + 1
    print("FAILED: " + words)
  end
end
fn words_of(list) then
  var out = []
  for v in list then
    append_list(out, num(v))
  end
  return join(out, ", ")
end
LAYOUT_FILE = PROJECT + "/.layout"
open_editor()
fn frame() then
  read_events()
  events = 1
  editor_frame(0.016)
  show_frame()
end
fn picture(name) then
  frame()
  if getenv("TEST_PICTURES") != "" then
    editor_frame(0.016)
    screenshot(getenv("TEST_PICTURES") + "/" + name + ".ppm")
  end
end
fn choose(name) then
  sel = find_thing(name).id
  picture(lower(join(split_string(name, " "), "_")))
  return camera_seen_by(find_thing(name))
end
var many = len_of(things)
var e = choose("Back")
expect(abs(e.x) < 0.01 and abs(e.y - 2.5) < 0.01 and abs(e.z - 6) < 0.01, "the picture from behind: " + words_of([e.x, e.y, e.z]))
expect(find_thing("Back").z == 9.0, "looking changes nothing in the scene")
e = choose("Fixed")
expect(e.x == 10 and abs(e.ry - 45) < 0.1 and e.sx < 0.9, "a fixed one looks at the player")
e = choose("Rail Camera")
expect(abs(e.z + 6) < 0.01 and abs(e.x) < 0.01, "a camera on its rail: " + words_of([e.x, e.y, e.z]))
choose("Zone")
e = choose("Orbit Camera")
expect(abs(e.z - 4.83) < 0.05, "around the player: " + words_of([e.x, e.y, e.z]))
e = choose("Camera")
expect(e.id == sel, "a real camera sees for itself")
expect(camera_seen_by(find_thing("Wall")) == null, "a wall sees nothing")
for what in ["vcam", "orbitcam", "railcam", "camzone"] then
  do_action("kit " + what)
  frame()
end
expect(len_of(things) == many + 8, "the menu makes cameras: " + to_string(len_of(things) - many))
expect(value_of(part_of(thing_by_id(sel), "camera_trigger"), "camera_name", "") == "Rail Camera (2)" or find_thing(value_of(part_of(thing_by_id(sel), "camera_trigger"), "camera_name", "")) != null, "the zone knows a camera")
picture("made")
do_action("undo")
expect(len_of(things) == many + 7, "and undo takes them back")
if bad == 0 then
  print("Cameras: all checks passed")
end
