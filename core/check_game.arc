# Tries the commands for scripts in a small level: a wall with a way around it. Used by check.sh.
class CheckGame
  var step = 0
  var heard = []
  var failed = 0
  var from = 0.0

  fn need(self, ok, words) then
    if not ok then
      print("FAILED:", words)
      self.failed = self.failed + 1
    end
  end
  fn signal(self, me, name, value) then
    append_list(self.heard, name)
  end
  fn start(self, me) then
    self.need(self, read_number("abc") == 0 and read_number("2.5") == 2.5 and read_number("7") == 7, "a value that is no number counts as 0")
    self.need(self, key("") == 0 and key_hit("") == 0, "an empty key field is no key")
    self.need(self, part_sound("nope.wav", me) == "", "a missing sound file of a component is only a note")
    # the way around the wall
    var way = find_path(0, -6, 0, 6)
    self.need(self, len_of(way) >= 2, "a way around the wall")
    var long = 0.0
    var at = [0, -6]
    for p in way then
      long = long + ((p[0] - at[0]) ^ 2 + (p[1] - at[1]) ^ 2) ^ 0.5
      self.need(self, not (abs(p[0]) < 8 and abs(p[1]) < 0.6), "no point inside the wall")
      at = p
    end
    self.need(self, long > 18 and long < 28, "the way is short: " + to_string(long))
    self.need(self, len_of(find_path(0, 6, 3, 8)) == 1, "straight where nothing is in the way")
    var far = far_place(0, 6, 9)
    self.need(self, ((far[0] - 0) ^ 2 + (far[1] - 6) ^ 2) ^ 0.5 > 8, "a far place is far")
    # eyes
    var p = find("Player")
    self.need(self, can_see(find("Hunter"), 0, p, 0) == 0, "a wall hides")
    self.need(self, can_see(camera, 0, p, 0) == 1, "nothing hides")
    self.need(self, looking_at(find("Wall"), 20) == 1 and looking_at(find("Wall"), 3) == 0, "looking at the wall")
    # the project settings, which a menu may change
    self.need(self, setting("physics_rate") == 120 and PHYSICS_RATE == 120, "settings of the project are used")
    self.need(self, key("leap") == 0 and key_number("leap") == 32, "a key with a name")
    change_setting("volume_music", 0.25)
    self.need(self, VOL_MUSIC == 0.25 and setting("volume_music") == 0.25, "a menu can change a setting")
    change_setting("volume_music", 7)
    self.need(self, VOL_MUSIC == 1, "but only as far as allowed")
    change_setting("lamp_shadows", false)
    self.need(self, LAMP_SHADOWS == 0, "switches too")
    change_setting("lamp_shadows", true)
    # the bag
    bag = []
    give("Key", 2)
    self.need(self, has("Key") == 2 and take("Key", 1) and has("Key") == 1 and not take("Key", 5), "the bag counts")
    # small helpers
    self.need(self, towards(1.0, 5, 0.5) == 1.5 and towards(1.0, 0.8, 0.5) == 0.8, "towards stops at the goal")
    self.need(self, abs(turn_towards(170, -170, 30) - 190) < 0.01, "turns the short way")
    save_text("trial", "a=b|c")
    self.need(self, load_text("trial", "") == "a=b|c", "texts are kept")
    after(0.3, "Trial", "alarm", 1)
    say("Hello", 1)
    fade(0, 0, 0, 1, 0.2)
    send_to("Door", "add", 1)
    send_to("Door", "add", 1)
    var v = sound_at("ding.wav", 3, 1, 0, 1, 20)
    voice_pitch(v, 1.5)
    voice_wall(v, 0.4)
    echo(0.4, 2)
  end
  fn update(self, me, dt) then
    if game_time > 1 and self.step == 0 then
      self.step = 1
      self.need(self, contains(self.heard, "alarm"), "after() rings")
      self.need(self, contains(self.heard, "tick"), "Timer sends")
      self.need(self, contains(self.heard, "counted"), "Counter sends")
      self.need(self, screen_effects().covered > 0.99, "fade covers the screen")
      self.need(self, screen_effects().corners > 0.1, "Camera Effects work")
      var man = find("Man")
      self.need(self, man.pose != null, "the model moves")
      self.need(self, len_of(man.model.moves) == 5, "five movements")
      var p = find("Player")
      find("Hunter").brain = null
      make_noise(p.x, p.y, p.z, 40)
      fade(0, 0, 0, 0, 0.1)
      key_hit("f3")
      profiling = true
    elif self.step == 1 and contains(self.heard, "caught") then
      self.step = 2
    end
    var h = find("Hunter")
    if self.step == 1 and h.z > 3 then
      part(h, "stalker").sees = 30.0        # around the corner: now it may see
    end
    if self.step == 2 or game_time > 14 then
      self.need(self, self.step == 2, "the Stalker heard the noise, found its way and caught the player")
      self.need(self, len_of(cost_lines) > 3, "the profiler lists something")
      if self.failed == 0 then
        print("all commands work")
      end
      self.step = 3
      quit = true
    end
  end
end
