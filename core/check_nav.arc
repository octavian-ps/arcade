# Tests the NavMesh and its panel in the editor. Used by check.sh, the walking itself is tried in check_nav/.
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
fn frame() then
  read_events()
  events = 1
  editor_frame(0.016)
  show_frame()
end
fn wait_bake() then
  var n = 0
  while nav_bake != null and n < 3000 then
    frame()
    n = n + 1
  end
  frame()
end
do_action("window Navigation")
frame()
expect(nav == null, "no NavMesh before it is baked")
do_action("bake nav")
wait_bake()
expect(nav != null and exists(nav_path("main")), "the NavMesh is baked and saved")
var many = len_of(nav.high)
expect(many > 5000, "there is ground: " + to_string(many))
frame()
expect(len_of(find_way(0, 0, 8, 9, 3, -8)) > 2, "a way up the stairs")
var wide = 0.0
for i in range(0, 200) then
  var spot = nav_around(0, 0, 8, 3)
  wide = clamp((spot[0] ^ 2 + (spot[1] - 8) ^ 2) ^ 0.5, wide, 1000)
end
expect(wide > 1.5 and wide <= 3, "a random place is no farther away than asked: " + to_string(wide))
nav_checked = 0.0
frame()
expect(not nav_old, "it knows that nothing has changed")
nav_load("main")
expect(len_of(nav.high) == many, "read again it is the same")
var wall = find_thing("Wall")
wall.x = wall.x + 3
nav_checked = 0.0
frame()
expect(nav_old, "it notices that a wall was moved")
do_action("nav agent")
do_action("nav link")
expect(part_of(thing_by_id(sel), "nav_link") != null, "a link is added and selected")
frame()
write_text(nav_path("main"), "arcade nav 1\nnonsense")
expect(not nav_load("main") and nav_note != "", "a damaged file is only a note")
do_action("delete nav")
expect(nav == null and not exists(nav_path("main")), "it can be deleted")
if bad == 0 then
  print("Nav: all checks passed")
end
