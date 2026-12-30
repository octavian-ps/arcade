# Tests the Mixer panel and its file in the editor. Used by check.sh, the sound itself is tried in check_mixer/.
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
do_action("window Mixer")
frame()
expect(mix_group("Birds") != null and mix_group("Birds").under == "Ambience", "mixer.txt is read")
picture("mixer")
# a running game sends its meters, and hears about changes
write_text(PROJECT + "/scripts/mixbot.arc", "class Mixbot\nend\n")
do_action("play")
var waited = 0
while running and mix_level(1) == 0 and waited < 600 then
  frame()
  sleep(5)
  waited = waited + 1
end
expect(running and mix_level(1) > 0 and mix_level(0) >= mix_level(1), "the meters of the running game move")
picture("mixer_live")
mix_put(mix_group("Music"), 0, MIX_QUIET)
waited = 0
while running and mix_level(1) > 0 and waited < 600 then
  frame()
  sleep(5)
  waited = waited + 1
end
expect(running and mix_level(1) == 0, "a fader works while the game runs")
do_action("play")
waited = 0
while running and waited < 200 then
  frame()
  sleep(5)
  waited = waited + 1
end
mix_put(mix_group("Music"), 0, -6)
expect(not running, "stopped")
# the file
var first = mix_text()
mix_read(first)
expect(mix_text() == first, "written and read again it is the same")
mix_action("add group", "")
expect(mix_sel == "Group" and mix_group("Group") != null, "a new group")
mix_action("rename group", "Steps	loud")
expect(mix_group("Steps loud") != null and mix_sel == "Steps loud", "it gets a name, without a tab")
mix_group("Birds").under = "Steps loud"
mix_group("Music").duck_by = "Steps loud"
mix_action("rename group", "Steps")
expect(mix_group("Birds").under == "Steps" and mix_group("Music").duck_by == "Steps", "the others follow the new name")
mix_action("rename group", "Music")
expect(mix_sel == "Steps", "no name twice")
# snapshots
mixer_snapshot("Underwater", 0)
mix_put(mix_group("Steps"), 0, -20)
expect(mix_group("Steps").vals[0] == 0 and mix_goal(mix_group("Steps"))[0] == -20, "a snapshot has own values")
expect(contains(split_string(read_text(mix_file()), "\n"), "set\tSteps\t-20\t1\t0\t1"), "they are saved at once")
picture("mixer_snapshot")
mix_same_again(mix_group("Steps"))
expect(not mix_differs(mix_group("Steps")), "and go again")
mix_put(mix_group("Steps"), 1, 2)
mix_action("remove group", "Steps")
expect(mix_group("Steps") == null and mix_group("Birds").under == "Master" and mix_group("Music").duck_by == "", "a group is removed, the others move up")
expect(find_in(read_text(mix_file()), "Steps") < 0, "nothing of it is left in the file")
mix_action("add snapshot", "")
mix_action("rename snapshot", "Storm")
expect(mix_mood == "Storm" and mix_mood_named("Storm") != null, "a new snapshot")
mix_action("remove snapshot", "")
expect(mix_mood == "Normal" and mix_mood_named("Storm") == null, "and gone")
# numbers
expect(abs(mix_gain(-6) - 0.501) < 0.001 and mix_gain(-60) == 0 and mix_gain(0) == 1, "decibels")
mix_group("Voices").solo = 1
mix_total()
expect(mix_group("Voices").out > 0 and mix_group("Master").out > 0 and mix_group("Music").out == 0, "solo")
mix_group("Voices").solo = 0
mix_total()
expect(mix_group("Music").out > 0, "and back")
mix_read("arcade mixer 1\ngroup\tA\tB\t0\t1\t0\t1\t0\t\t-12\t0.1\t1\ngroup\tB\tA\tx\t99\t0\t1\t0\t\t-12\t0.1\t1\ngroup\tshort\nset\tA\t1\t1\t1\t1\nrubbish")
expect(mix_group("Music") != null and mix_is_under(mix_group("B"), mix_group("Master")) and mix_group("B").vals[1] == 4, "a damaged file does no harm")
# everything as at the beginning gives the numbers of before
mix_action("reset", "")
for g in mix_groups then
  expect(g.out == 1 and g.tune == 1 and g.open == 1 and g.wet == 1, g.name + " changes nothing")
end
expect(not mix_busy, "and costs nothing")
expect(mix_bus("auto", 1).name == "Music" and mix_bus("auto", false).name == "Effects" and mix_bus("music", 0).name == "Music" and mix_bus("gone", 0).name == "Effects", "the groups of sound files")
expect(asset_of("mixer.txt") == null, "mixer.txt is not shown among the files")
# the lists in the Inspector, and the zone in the scene
expect(contains(words_for("group"), ["Ambience", "Ambience"]) or len_of(words_for("group")) == 7, "groups can be chosen")
sel = find_thing("Room").id
do_action("window Scene")
cam.x = 20
cam.y = 14
cam.z = 24
cam.rx = -28
cam.ry = 0
picture("zone")
sel = find_thing("Bird").id
picture("bird")
if bad == 0 then
  print("Mixer: all checks passed")
end
