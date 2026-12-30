# Tests the Profiler panel with a running game. Used by check.sh, on a copy of a template.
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
fn play_for(ms) then
  var from = perf_counter()
  while (perf_counter() - from) * 1000 < ms then
    if running and not is_alive() then
      running = false
    end
    frame()
    sleep(3)
  end
end
write_text(PROJECT + "/scripts/slow_one.arc", "class SlowOne\n  var n = 0\n  fn update(self, me, dt) then\n    self.n = self.n + 1\n    var i = 0\n    while i < 60000 + (self.n == 60) * 4000000 then\n      i = i + 1\n    end\n  end\nend\n")
refresh_files()
var t = new_thing("Turtle", "box")
t.y = 30.0
give_component(t, "slow_one")
do_action("save")
do_action("window Profiler")
frame()
expect(len_of(prof_list) == 0, "nothing before a game runs")
do_action("play")
var waited = 0
while running and len_of(prof_list) < 90 and waited < 200 then
  play_for(50)
  waited = waited + 1
end
expect(len_of(prof_list) >= 90, "pictures are recorded: " + to_string(len_of(prof_list)))
var holes = 0
var spikes = 0
var off = 0
for i in range(1, len_of(prof_list)) then
  var n = prof_list[i].n
  holes = holes + n[0] - prof_list[i - 1].n[0] - 1
  spikes = spikes + prof_list[i].spike
  off = off + (n[2] + n[3] + n[4] + n[5] > n[1] + 50 or n[2] < 0 or n[4] <= 0)
end
expect(holes < 10, "hardly a picture is missing: " + to_string(holes))
expect(off == 0, "the parts are not more than the whole: " + to_string(off))
expect(spikes >= 1, "the picture that took too long is marked")
var f = prof_list[len_of(prof_list) - 1]
expect(f.n[6] > 20000 and f.n[7] > 0 and f.n[13] > 3, "memory, drawn and objects")
expect(find_in(f.costs[0], "slow_one|1|") >= 0 and find_in(f.costs[1], "Turtle|slow_one|") >= 0, "the slow component is named: " + f.costs[0])
expect(prof_scale(37.0) == 40 and prof_many(1234567) == "1.2 M", "round numbers")
mouse_x = 230                                # a click on the curves picks a picture and stops recording
mouse_y = 700
clicked[1] = 1
begin_2d()
profiler_panel(0, 600, 1200, 300, 0.016)
expect(prof_pick == prof_list[clamp(len_of(prof_list) - 379, 0, 9999) + 29].n[0] and not prof_recording, "a click picks a picture: " + to_string(prof_pick))
frame()
var many = len_of(prof_list)
play_for(300)
expect(len_of(prof_list) == many, "nothing is added while it does not record")
if getenv("SHOT") != "" then
  screenshot(getenv("SHOT"))
end
var last = share_get(32) + 70                # it measures up to 60 more pictures: wait for pictures, a busy computer needs longer for them
waited = 0
while share_get(32) < last and waited < 200 then
  play_for(50)
  waited = waited + 1
end
var told = share_get(260)
play_for(300)
expect(share_get(260) == told, "and the game stops measuring")
prof_recording = true
play_for(300)
expect(len_of(prof_list) > many, "it goes on")
prof_clear()
expect(len_of(prof_list) == 0, "it can be cleared")
stop_run()
play_for(100)
if bad == 0 then
  print("Profiler: all checks passed")
end
