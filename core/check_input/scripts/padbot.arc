# Plays with a made up gamepad: SDL can pretend one is plugged in. Used by check.sh.
class Padbot
  var at = 0
  var wait = 0.0
  var stick = null
  var was = null
  var failed = 0
  var began = 0.0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn axis_is(self, i, v) then
    call(sdl, "SDL_JoystickSetVirtualAxis", [I, P, I, I], [self.stick, i, to_int(v * 32767)])
  end
  fn button_is(self, i, v) then
    call(sdl, "SDL_JoystickSetVirtualButton", [I, P, I, I], [self.stick, i, v])
  end
  fn key_is(self, k, v) then
    held[k] = v
    if v then
      append_list(fresh, k)
    end
  end
  fn start(self, me) then
    write_text(SAVES + "/.save", "")
    forget_keys()
    self.need(self, not gamepad() and axis("move_x") == 0 and not key("pad_a"), "nothing without a gamepad")
    self.need(self, key_words("Press {jump} {what} or {e}") == "Press Space {what} or E", "keys in words: " + key_words("Press {jump} {what} or {e}"))
  end
  fn update(self, me, dt) then
    self.wait = self.wait - [0.02, frame_time][time_scale > 0]      # also while the game rests
    if self.wait > 0 or (self.at == 1 and not gamepad() and perf_counter() - self.began < 20) then
      return 0
    end
    self.wait = 0.1
    self.at = self.at + 1
    var w = find("Runner")
    var n = self.at
    if n == 1 then
      call(sdl, "SDL_JoystickAttachVirtual", [I, I, I, I, I], [1, 6, 15, 0])
      self.began = perf_counter()   # new ones are looked for once a second
    elif n == 2 then
      self.need(self, gamepad(), "a gamepad plugged in later is found")
      self.stick = call(sdl, "SDL_GameControllerGetJoystick", [P, P], [pads[0][0]])
      self.axis_is(self, 0, 0.1)
      self.axis_is(self, 4, -1.0)
    elif n == 3 then
      self.need(self, axis("move_x") == 0 and axis("left_trigger") == 0, "the dead zone")
      self.was = [w.x, w.z]
      self.axis_is(self, 1, -0.6)
    elif n == 4 then
      self.wait = 0.5
    elif n == 5 then
      self.need(self, axis("move_y") > 0.45 and axis("move_y") < 0.6 and key("w") and not key("s"), "the stick walks: " + to_string(axis("move_y")))
      var way = self.was[1] - w.z
      self.need(self, way > 0.8 and way < 2.4, "half the stick is half the speed: " + to_string(way))
      for name in ["Third", "Topper", "Racer"] then
        self.need(self, find(name).z < [0, 10][name == "Racer"] - 0.2, name + " goes forwards: " + to_string(find(name).z))
      end
      self.need(self, find("Ship").z < -10.5, "the ship flies")
      self.axis_is(self, 0, -1.0)
      self.axis_is(self, 5, 1.0)
      self.axis_is(self, 1, 0)
      self.axis_is(self, 2, 1.0)
      self.was = w.ry
      self.wait = 0.5
    elif n == 6 then
      self.need(self, w.ry < self.was - 30, "the right stick looks around: " + to_string(w.ry - self.was))
      self.need(self, find("Scroller").x < -13.5 and find("Scroller").y < 1, "the side scroller runs: " + to_string(find("Scroller").x))
      self.need(self, find("Racer").ry > 5 and find("Racer").z < 9, "the car drives with the trigger and turns: " + to_string(find("Racer").ry))
      self.need(self, find("Ship").rz > 5, "the ship rolls: " + to_string(find("Ship").rz))
      self.need(self, abs(short_way(find("Topper").ry - camera.ry + 90)) < 8, "the right stick aims: " + to_string(find("Topper").ry) + " " + to_string(camera.ry))
      self.axis_is(self, 0, 0)
      self.axis_is(self, 5, -1.0)
      self.axis_is(self, 2, 0)
      self.button_is(self, 0, 1)
      self.wait = 0.0
    elif n == 7 then
      self.need(self, key_hit("pad_a") and key_hit("jump") and key_hit("space") and key("jump"), "A jumps")
      self.need(self, binding_of("jump") == "A" and binding_of("fire") == "RT" and binding_of("e") == "X", "the words for a gamepad: " + binding_of("jump") + binding_of("fire") + binding_of("e"))
      self.wait = 0.0
    elif n == 8 then
      self.need(self, not key_hit("jump") and key("jump"), "and only once")
      self.need(self, w.y > 0.92, "the player leaves the ground: " + to_string(w.y))
      self.button_is(self, 0, 0)
      self.axis_is(self, 5, 1.0)
      self.wait = 0.0
    elif n == 9 then
      self.need(self, mouse_hit() and key("fire") and key("mouse1") and axis("right_trigger") == 1, "the right trigger shoots")
      self.axis_is(self, 5, -1.0)
      # ---- other keys ----
      self.need(self, rebind("jump", "j") and rebind("w", "z") and rebind("fire", "pad_y"), "other keys are taken")
      self.need(self, not rebind("jump", "nokey"), "a wrong key is refused")
      self.need(self, binding_on("jump", false) == "J" and binding_on("jump", true) == "A" and binding_on("w", false) == "Z" and binding_on("fire", true) == "Y" and binding_on("fire", false) == "Left Mouse Button", "keys and buttons are changed one by one")
    elif n == 10 then
      self.key_is(self, 122, 1)
      self.key_is(self, 106, 1)
      self.need(self, key("w") and key("jump") and not key("space") and key_hit("jump") and axis("move_y") == 1, "the new keys work")
      self.key_is(self, 122, 0)
      self.key_is(self, 106, 0)
      self.key_is(self, 119, 1)
      self.need(self, not key("w"), "the old one does not")
      self.key_is(self, 119, 0)
      held[501] = 0
      append_list(fresh, 501)
      pad_held[501] = 1
      self.need(self, not key("fire") and not key_hit("fire"), "a button of its own replaces the usual one")
      pad_held[501] = 0
      own_keys = null               # as if the game was started again
      read_actions(setting("actions"))
      read_own_keys()
      self.need(self, binding_on("jump", false) == "J" and binding_on("w", false) == "Z", "they are kept for next time")
      self.axis_is(self, 1, -1.0)
    elif n == 11 then
      self.need(self, key("w") == 1, "the stick still walks with other keys")
      self.axis_is(self, 1, 0)
      forget_keys()
      self.need(self, binding_on("jump", false) == "Space" and binding_on("w", false) == "W", "back to the usual keys")
      send(find("Menu"), "on", 0)
    elif n == 12 then
      self.need(self, time_scale == 0 and keys_waiting, "the key menu stops the game")
      self.key_is(self, 13, 1)
      self.key_is(self, 13, 0)
    elif n == 13 then
      self.key_is(self, 107, 1)
      self.key_is(self, 107, 0)
    elif n == 14 then
      self.need(self, binding_on("w", false) == "K", "a new key from the menu: " + binding_on("w", false))
      var menu = part(find("Menu"), "key_menu")
      menu.row = 6
      self.need(self, menu.rows(menu)[6][0] == "jump" and menu.rows(menu)[6][2][0] == "space", "the action stands for the usual key")
      menu.catches = true
      self.key_is(self, 108, 1)
      self.key_is(self, 108, 0)
      rumble(1, 0.1)
    elif n == 15 then
      self.need(self, binding_on("jump", false) == "L" and binding_on("space", false) == "L" and binding_on("space", true) == "A", "both change together")
      if getenv("PAD_LOOK") == "" then
        send(find("Menu"), "off", 0)
      end
    elif n == 16 and getenv("PAD_LOOK") == "" then
      self.need(self, time_scale == 1 and not keys_waiting, "and lets it go on")
      call(sdl, "SDL_JoystickDetachVirtual", [I, I], [0])
    elif n == 17 and getenv("PAD_LOOK") == "" then
      self.need(self, not gamepad() and not key("pad_a"), "pulled out")
      if self.failed == 0 then
        print("INPUT done")
      end
      quit = true
    end
  end
end
