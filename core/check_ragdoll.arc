# Tests ragdolls and Character Joints in the editor. Used by check.sh, which puts lineman.mesh into models. The falling itself is tried in check_ragdoll/.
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
  read_log()
  events = 1
  editor_frame(0.016)
  show_frame()
end
fn picture(name) then
  frame()
  frame()
  if getenv("CHECK_PICTURES") != "" then
    editor_frame(0.016)
    screenshot(getenv("CHECK_PICTURES") + "/" + name + ".ppm")
  end
end
fn look_at_thing(t, far) then
  sel = t.id
  cam.x = t.x + 1
  cam.y = 1.6
  cam.z = far
  cam.rx = -6
  cam.ry = 0
end
do_action("window Scene")
# the cut of a model
var man = find_thing("Man")
look_at_thing(man, 4)
picture("rag_man")
expect(doll_seen[1] != null and len_of(doll_seen[1]) == 11, "the regions of a selected model are shown")
var seen = 0
var high = 0.0
for o in doll_seen[1] then
  if o != null then
    seen = seen + 1
    high = clamp(o.c[1], high, 100)
  end
end
expect(seen == 11 and high > 1.9 and high < 2.5, "all 11 of them, the head on top")
var d = doll_model("lineman.mesh", 0.0, 0.0, 0.0, "")
expect(d.models[HEAD].tris > 100 and d.models[4].tris > 100 and d.models[6].tris > 100 and d.models[8].tris > 100 and d.models[10].tris > 100, "every piece has its triangles")
expect(len_of(doll_models) == 1 and doll_model("lineman.mesh", 0.0, 0.0, 0.0, "").key == d.key and len_of(doll_models) == 1, "it is only cut once")
set_val(part_of(man, "ragdoll"), "neck", "0.7")
frame()
expect(len_of(doll_models) == 2, "another height for the neck cuts it again")
# figures made of objects
var doll = find_thing("Doll")
look_at_thing(doll, 4)
picture("rag_doll")
var tree = children_plan(doll_shown(doll))
expect(len_of(tree) == 7 and tree[0][0].name == "Body", "the biggest object is the body")
for e in tree then
  if e[0].name == "Eye" then
    expect(e[1].name == "Head" and e[3], "the eye sticks to the head")
  elif e[1] != null then
    expect(e[1].name == "Body" and not e[3], e[0].name + " hangs on the body")
  end
end
look_at_thing(find_thing("Lower"), 2.5)
cam.y = 3.2
cam.rx = 0
picture("rag_joint")
# the menu
cam.x = 0
cam.y = 2
cam.z = 6
do_action("kit ragdoll")
var made = thing_by_id(sel)
expect(made.name == "Ragdoll" and part_of(made, "ragdoll") != null, "the ready figure")
frame()
expect(len_of(doll_shown(made)) == 6, "has six parts")
do_action("undo")
frame()
expect(find_thing("Ragdoll") == null, "one undo removes all of it")
do_action("redo")
frame()
expect(find_thing("Ragdoll") != null, "and redo brings it back")
for e in [["ragdoll", "Physics"], ["character_joint", "Joints"]] then
  expect(entry_of(e[0]).group == e[1], e[0] + " is among the components")
end
picture("rag_kit")
if bad == 0 then
  print("Ragdoll: all checks passed")
end
