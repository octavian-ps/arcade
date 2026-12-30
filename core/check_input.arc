# Tests the keys and gamepad buttons of actions in the settings. Used by check.sh, playing with them is tried in check_input/.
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
fn press(codes) then
  read_events()
  fresh = codes
  clicked[1] = 0 + contains(codes, 501)
  events = 1
  editor_frame(0.016)
  clicked[1] = 0
  frame()
end
fn picture(name) then
  if getenv("TEST_PICTURES") != "" then
    editor_frame(0.016)
    screenshot(getenv("TEST_PICTURES") + "/" + name + ".ppm")
  end
end
expect(not PAD_ON and len_of(pads) == 0, "the editor leaves gamepads alone")
put_setting("actions", "jump=space;fire=mouse1 pad_rt;look_around=c stick_left look_left pad_lb f1 pad_down")
open_settings("Input")
frame()
set_top = 9999.0
frame()
frame()
picture("input")
expect(setting("actions") == "jump=space;fire=mouse1 pad_rt;look_around=c stick_left look_left pad_lb f1 pad_down", "drawing the actions keeps them")
catching = "action 0 0"
frame()
expect(PAD_ON, "gamepads are listened to while a key is waited for")
press([106])
expect(cut(setting("actions"), 0, 7) == "jump=j;" and catching == "", "a key pressed: " + setting("actions"))
catching = "action 0 1"
press([512, 32])
expect(cut(setting("actions"), 0, 13) == "jump=j pad_a;", "a gamepad button more: " + setting("actions"))
catching = "action 0 0"
press([27])
expect(cut(setting("actions"), 0, 13) == "jump=j pad_a;" and catching == "", "Esc keeps it")
catching = "action 0 0"
press([8])
expect(cut(setting("actions"), 0, 11) == "jump=pad_a;", "Backspace removes it: " + setting("actions"))
catching = "action 0 0"
press([8])
expect(cut(setting("actions"), 0, 11) == "jump=pad_a;", "but not the last one")
catching = "action 1 0"
mouse_x = 5.0
press([501])
expect(catching == "" and find_in(setting("actions"), "fire=mouse1 pad_rt") > 0, "a click elsewhere keeps it")
expect(not PAD_ON, "then nobody listens to gamepads any more")
# a real button of a made up gamepad
call(sdl, "SDL_JoystickAttachVirtual", [I, I, I, I, I], [1, 6, 15, 0])
catching = "action 0 1"
frame()
var began = perf_counter()
while len_of(pads) == 0 and perf_counter() - began < 10 then
  frame()
end
expect(len_of(pads) == 1, "a gamepad is found")
call(sdl, "SDL_JoystickSetVirtualButton", [I, P, I, I], [call(sdl, "SDL_GameControllerGetJoystick", [P, P], [pads[0][0]]), 3, 1])
frame()
frame()
picture("input2")
expect(cut(setting("actions"), 0, 17) == "jump=pad_a pad_y;", "its button is taken: " + setting("actions"))
read_actions(setting("actions"))
expect(len_of(ACTIONS) == 3 and len_of(ACTIONS[0][2]) == 2 and ACTIONS[0][1] == 512 and key_number("fire") == 501, "read by the game")
read_actions("jump=space;bad=nokey;two=nokey x")
expect(len_of(ACTIONS) == 2 and key_number("two") == 120, "wrong keys are left out")
expect(key_word(246) == "" and bind_word(246) == "key246" and key_number("key246") == 246 and is_key("key") == 0 and is_key("keys") == 0 and pretty_key(246) == "Ö", "keys without a name have their number")
var offered = []
for o in words_for("key") then
  append_list(offered, o[0])
end
expect(contains(offered, "pad_a") and contains(offered, "jump"), "components can choose a gamepad button")
# ---- the game inside the editor hears its gamepad only while it has the keyboard ----
do_action("window Game")
if exists(PROJECT + "/scripts/padbot.arc") then
  put_setting("actions", "jump=space pad_a;fire=mouse1 pad_rt")
  do_action("play")
  began = perf_counter()
  while running and perf_counter() - began < 40 then
    frame()
    sleep(5)
    if perf_counter() - began < 0.2 then
      expect(share_get(56) == 1 and tap, "the running game has the gamepad")
    end
  end
  var said = read_text(PROJECT + "/.log")
  expect(find_in(said, "INPUT done") >= 0, "the robot with the gamepad plays inside the editor: " + said)
end
if bad == 0 then
  print("Input: all checks passed")
end
