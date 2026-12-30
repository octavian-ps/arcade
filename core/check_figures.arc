# Tests models with bones in the editor: the file, the Inspector, the Viewer, the Animator. Used by check.sh. The moving itself is tried in check_figures/.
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
fn near2(a, b) then
  return abs(a - b) < 0.001
end
do_action("window Scene")
var m = model_of("bot.mesh")
expect(m.kit != null and len_of(m.kit.bones) == 105 and len_of(m.kit.coats) == 4, "the new file is read")
expect(m.kit.shade > 0 and m.kit.coats[1][7] == 0.5, "a cut-out picture throws a shadow with holes")
expect(asset_of("models/bot_net.webp") == null and asset_of("models/bot.mesh") != null, "its pictures are not shown one by one")
# damaged files say so and stop nothing
var good = load_bytes(PROJECT + "/models/bot.mesh")
expect(typeof(kit_load("cut.mesh", PROJECT + "/models/cut.mesh", good[0], 60000)) == "string", "a file that is cut off")
var words = string_at(call(libc, "strdup", [P, P], [good[0]]))
for wrong in [["part\tnet\t1404\t6", "part\tnet\t9404\t6"], ["bone\tspine\t0", "bone\tspine\t9"], ["move\trun\t12\t20", "move\trun\t12\t9000"], ["verts\t", "verts\t1"], ["size\t", "sise\t"], ["mid\t", "mid\tx,"], ["keys\t", "keys\t9"]] then
  var parts = split_string(words, wrong[0])
  expect(len_of(parts) == 2, "the test finds " + wrong[0])
  var other = join(parts, wrong[1])
  var bytes = load_bytes(PROJECT + "/models/bot.mesh")
  var room = to_int(split_string(split_string(words, "\n")[0], "|")[1])
  for i in range(0, clamp(len_of(other) + 4, 0, room)) then
    call(libc, "memset", [P, P, I, I], [offset(bytes[0], i), 0, 1])
  end
  call(libc, "memcpy", [P, P, S, I], [bytes[0], other, len_of(other)])
  var got = kit_load("wrong.mesh", PROJECT + "/models/wrong.mesh", bytes[0], bytes[1])
  expect(typeof(got) == "string", "a damaged line is noticed: " + wrong[1])
end
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")
# into the scene
put_asset("model", "bot.mesh", [0, 0, 2])
var bot = thing_by_id(sel)
expect(bot.parts[0].kind == "animation_player" and part_of(bot, "capsule_collider") != null, "it arrives with an Animation Player and a collider")
expect(to_float(value_of(part_of(bot, "capsule_collider"), "radius", "0.5")) < 0.3, "that is as slim as its body")
expect(bot.sy > 1.8 and bot.sy < 2, "in its real size")
expect(len_of(bone_words()) == 107 and find_in(bone_words()[106][1], "      ") == 0, "all bones can be chosen, as a tree")
give_component(bot, "attach_to_bone")
give_component(bot, "ragdoll")
frame()
expect(len_of(doll_seen[1]) == 11 and bot.fig == null, "the pieces of a ragdoll are shown, and it still stands as it was built")
picture("fig_scene")
# coarser models keep their materials
var coarse = lod_models(m)
expect(len_of(coarse) == 3 and coarse[0].tris < m.tris and coarse[2].tris < coarse[0].tris and len_of(coarse[1].kit.bones) == 105, "simpler models for far away")
expect(len_of(mesh_triangles("bot.mesh")) == m.tris, "a Mesh Collider gets its triangles")
# the Viewer and the Inspector of the file
var a = ["model", "bot.mesh", "bot", "models"]
open_viewer(a)
view_move = "run"
view_play = false
view_at = 0.25
view_bones = true
picture("fig_viewer")
expect(studio[0].fig != null and near2(studio[0].fig.plays[0].at, 0.25), "the Viewer shows the movement")
var before = bone_now(studio[0].fig, bone_named(m.kit, "foot.L"))[1][2]
view_at = 0.75
frame()
expect(abs(bone_now(studio[0].fig, bone_named(m.kit, "foot.L"))[1][2] - before) > 0.05, "and moves on")
set_mark(a, "signals walk", "step 0.5", "")
expect(move_signals("step 0.25, x, clap 0.5")[1][1] == "clap" and len_of(move_signals("a b, , 3")) == 0, "signals of a movement are read")
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors in the Viewer")
# the Animator mixes movements
show_tab("Scene")
var mover = find_thing("Mover")
sel = mover.id
show_tab("Animator")
frame()
plan_sel = ["state", 0]
picture("fig_animator")
expect(plan != null and mix_of(plan.states[0]) != null and mix_of(plan.states[1]) == null, "a state that mixes")
var text1 = states_text(plan)
expect(text1 == states_text(states_from("legs", text1)) and find_in(text1, "mix\tspeed\t\tstand:0:0\twalk:1.5:0") > 0, "is written and read")
expect(len_of(move_options()) == 6, "the movements to mix")
plan_sel = ["state", 1]
new_mix(plan.states[1])
frame()
expect(len_of(mix_of(plan.states[1])[2]) == 1, "another one is made")
set_mix(plan.states[1], null)
frame()
var s = mix_shares([["a", 0.0, 0.0], ["b", 2.0, 0.0], ["c", 6.0, 0.0]], 3.0, 0.0)
expect(near2(s[1], 0) and near2(s[3], 0.75) and near2(s[5], 0.25), "neighbours share")
s = mix_shares([["a", 0.0, 0.0], ["b", 1.0, 0.0], ["c", 0.0, 1.0], ["d", -1.0, 0.0]], 0.0, 1.0)
expect(near2(s[5], 1), "also in two directions")
# a file from somewhere else, and one that moves to another folder
system("mkdir -p \"$ENGINE_PROJECT/../away\"; cp \"$ENGINE_PROJECT\"/models/bot* \"$ENGINE_PROJECT/../away/\"; mv \"$ENGINE_PROJECT/../away/bot.mesh\" \"$ENGINE_PROJECT/../away/robot.mesh\"; mkdir \"$ENGINE_PROJECT/people\"")
new_folder = "people/"
dropped = [cut(PROJECT, 0, len_of(PROJECT) - len_of(last_name(PROJECT))) + "away/robot.mesh"]
import_files()
expect(exists(PROJECT + "/people/robot.mesh") and exists(PROJECT + "/people/bot_cloth_n.webp") and exists(PROJECT + "/people/bot_net.webp"), "a dropped model brings its pictures along")
for e in ["attach_to_bone", "look_with_head", "feet_on_ground", "reach", "movement_layer"] then
  expect(entry_of(e).group == "Animation", e + " is among the components")
end
if bad == 0 then
  print("Figures: all checks passed")
end
