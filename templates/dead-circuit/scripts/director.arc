# Runs the game: title, hints, what happens after every fuse, the way out, the end.
class Director
  var needed = 5                    # Fuses the breaker needs. (1 to 10)
  var lift_after = 22.0             # Seconds from the lever to the open lift.
  var scares = true                 # Whispers and bangs now and then.
  var fuses = 0
  var state = "title"               # title, play, power, dead, won
  var clock = 0.0                   # seconds since the state began
  var played = 0.0
  var next_scare = 20.0
  var beat = 0.0
  var hum = null
  var dread = null
  var siren = null
  var lift_voice = null
  var hum_clock = 0.0
  var glitch = 0.0
  var speeds = null
  var lines = null
  var killer = "Lineman"
  var face = 17.0

  fn start(self, me) then
    way_cell = 0.75                 # fine enough for the doors
    # As many fuses as needed stay, each time in other boxes.
    var all = find_all("Fuse")
    while len_of(all) > self.needed then
      var out = randint(len_of(all))
      remove(all[out])
      var rest = []
      for i in range(0, len_of(all)) then
        if i != out then
          append_list(rest, all[i])
        end
      end
      all = rest
    end
    for f in find_all("Fuse in the breaker") then
      f.visible = 0
    end
    self.lines = [
      "One. The label says: do not work alone.",
      "Two. There are scratches on the inside of the door.",
      "Three. It is still warm.",
      "Four. Someone wrote: he hears you run.",
      "Five. Back to the breaker. Follow the yellow arrows."]
    loop_sound("drone.wav", 0.5)
    self.dread = loop_sound("dread.wav", 0.0)
    self.hum = loop_at("hum.wav", 0, -50, 0, 0.5, 9)
    var walk_part = part(find("Player"), "first_person")
    self.speeds = [walk_part.speed, walk_part.run_speed, walk_part.crouch_speed, walk_part.mouse_speed]
    self.hold(self, true)
    screen_effects().covered = 1.0
    fade(0, 0, 0, 0, 3)
  end
  # Nobody can walk or look around during the title and the end.
  fn hold(self, still) then
    var walk_part = part(find("Player"), "first_person")
    var k = 1 - still
    walk_part.speed = self.speeds[0] * k
    walk_part.run_speed = self.speeds[1] * k
    walk_part.crouch_speed = self.speeds[2] * k
    walk_part.mouse_speed = self.speeds[3] * k
  end
  fn go(self, state) then
    self.state = state
    self.clock = 0.0
  end

  fn signal(self, me, name, value) then
    if name == "fuse" then
      self.found(self)
    elif name == "power" and self.state == "play" then
      self.go(self, "power")
      sound("lever.wav")
      sound("powerup.wav")
      shake = 0.5
      send_to("Lamp, Alarm lamp, Lineman", "power", 1)
      send_to("Weeper", "leave", 1)           # now it is his turn alone
      self.siren = loop_at("siren.wav", 21, 2.8, 24, 0.55, 45)
      self.lift_voice = loop_at("lift.wav", 21, 3, 17.5, 0.9, 16)
      say("The lift is on its way. He knows.", 5)
      after(self.lift_after, "Lift", "open", 1)
    elif name == "arrived" then
      voice_stop(self.lift_voice)
      say("The lift is here. Get in!", 4)
    elif name == "caught" then
      self.die(self, value)
    elif name == "inside" and self.state == "power" then
      self.go(self, "won")
      send_to("Lift", "close", 1)
      send_to("Lineman", "leave", 1)
      self.hold(self, true)
      voice_stop(self.siren)
      voice_volume(self.dread, 0)
      fade(0, 0, 0, 1, 4.5)
    elif name == "glitch" then
      self.glitch = value
    elif name == "say" then
      say(value, 4)
    end
  end

  fn found(self) then
    self.fuses = self.fuses + 1
    var n = self.fuses
    sound("fuse.wav")
    self.glitch = 0.5
    if n <= len_of(self.lines) and self.needed == len_of(self.lines) then
      say(self.lines[n - 1], 5)
    elif n >= self.needed then
      say("That was the last one. Back to the breaker.", 5)
    end
    var p = find("Player")
    for l in find_all("Lamp") then           # with every fuse, more of the lights die
      if randint(100) < 16 then
        send(l, "kill", 1)
      end
    end
    if n == 1 then
      self.dark(self, 2.5)
      var d = ahead(p)
      sound_at("whisper1.wav", p.x - d[0] * 1.4, 1.6, p.z - d[2] * 1.4, 1, 8)
      after(3, "Lineman", "wake", 1)
    elif n == 2 then
      after(4, "Lineman", "appear", 1)
    elif n == 3 then
      send_to("Torch", "fail", 3.0)
      sound_at("bang.wav", p.x + 5, 1, p.z + 4, 1, 30)
    elif n == 4 then
      send_to("Lineman", "noise", [p.x, 0, p.z])
      var man = find("Lineman")
      sound_at("screech.wav", man.x, 1.8, man.z, 1, 45)
    else
      self.dark(self, 4.0)
      sound_at("creak.wav", p.x, 3, p.z + 8, 1, 30)
    end
  end
  fn dark(self, secs) then
    sound("blackout.wav")
    send_to("Lamp", "dark", secs)
    shake = 0.25
  end

  fn die(self, who) then
    if self.state != "play" and self.state != "power" then
      return 0
    end
    self.go(self, "dead")
    self.killer = who
    var face = 17.0                 # where to look: he is taller than she is
    if who == "Weeper" then
      face = -5.0
      send_to("Lineman", "leave", 1)
    else
      send_to("Weeper", "leave", 1)
    end
    self.hold(self, true)
    stop_voices()
    sound(["scream.wav", "shriek.wav"][who == "Weeper"])
    self.glitch = 1.0
    shake = 1.0
    # Look into his face.
    var p = find("Player")
    var man = find(who)
    turn_to(p, man.x, man.z)
    var d = ahead(p)
    var gap = 1.25 - 0.6 * (who == "Weeper")
    man.x = p.x + d[0] * gap
    man.z = p.z + d[2] * gap
    send(man, "kill", p.ry + 180)
    self.face = face
    part(p, "first_person").look_up = face
    send_to("Torch", "fail", 99)
  end

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    var e = part(find("Camera"), "camera_effects")
    self.glitch = clamp(self.glitch - dt * 1.3, 0, 1)
    if self.state == "title" then
      self.title(self)
    elif self.state == "play" or self.state == "power" then
      self.played = self.played + dt
      self.playing(self, dt)
    elif self.state == "dead" then
      if self.clock < 1.5 then
        shake = 0.5
        part(find("Player"), "first_person").look_up = self.face + random(-1.5, 1.5)
      elif self.clock < 1.6 then
        screen_effects().covered = 1.0
      else
        screen_effects().covered = 1.0
        self.ending(self, "DEAD CIRCUIT", ["He", "She"][self.killer == "Weeper"] + " has you. You had " + to_string(self.fuses) + " of " + to_string(self.needed) + " fuses.")
      end
    elif self.clock > 4.5 then
      var secs = to_int(self.played)
      var rest = to_string(secs - to_int(secs / 60) * 60)
      if len_of(rest) < 2 then
        rest = "0" + rest
      end
      var words = "You got out after " + to_string(to_int(secs / 60)) + ":" + rest + "."
      var best = load_number("best", 0)
      if best == 0 or secs < best then
        save_number("best", secs)
      end
      self.ending(self, "LINE 4 IS QUIET", words + " Behind the door something still knocks.")
    end
    screen_effects().tear = self.glitch
    e.fringe = 0.25 + self.glitch * 1.6
  end

  fn title(self) then
    show_shade(0, 0, 0, 0.45)
    show_color(0.93, 0.88, 0.76)
    show("DEAD CIRCUIT", 50, 34, 13)
    show_color(0.62, 0.6, 0.55)
    show("Four floors down. The lift has no power, and you are not alone.", 50, 46, 3.4)
    show("W A S D  walk     Shift  run     Ctrl  duck     F  torch     E  use     P  pause", 50, 80, 2.9)
    if self.clock - to_int(self.clock) < 0.7 then
      show_color(0.93, 0.88, 0.76)
      show("Press Enter", 50, 66, 4.6)
    end
    show_color(1, 1, 1)
    if key_hit("enter") or key_hit("space") or mouse_hit() then
      self.go(self, "play")
      self.hold(self, false)
      sound("switch.wav")
      after(6, "Weeper", "wake", 1)
      say("Find " + to_string(self.needed) + " fuses. Then pull the lever next to the lift.", 6)
    end
  end
  fn ending(self, big, small) then
    show_color(0.93, 0.88, 0.76)
    show(big, 50, 40, 10)
    show_color(0.7, 0.68, 0.62)
    show(small, 50, 53, 3.6)
    if self.clock > 2.2 then
      show("Enter  Once more          Esc  Leave", 50, 74, 3.4)
      if key_hit("enter") or key_hit("space") then
        load_scene(scene_name)
      end
    end
    show_color(1, 1, 1)
  end

  fn playing(self, dt) then
    var p = find("Player")
    var man = find("Lineman").brain
    var walk_part = part(p, "first_person")
    # --- what the screen says ---
    var battery = part(find("Torch"), "flashlight").battery
    show_color(0.95, 0.85, 0.55)
    if battery < 0.2 then
      show_color(0.95, 0.25, 0.12)
    end
    show_bar(3, 94, 12, 1.0, battery)
    show_color(0.75, 0.74, 0.7)
    show_left("Torch", 3, 92, 2.6)
    if walk_part.breath < 0.99 then
      show_color(0.55, 0.75, 0.9)
      show_bar(18, 94, 12, 1.0, walk_part.breath)
      show_color(0.75, 0.74, 0.7)
      show_left("Breath", 18, 92, 2.6)
    end
    if self.state == "play" then
      show_left("Fuses  " + to_string(self.fuses) + " / " + to_string(self.needed), 3, 6, 3.4)
    else
      var left = self.lift_after - self.clock
      show_color(0.95, 0.3, 0.15)
      if left > 0 then
        show_left("Lift in  " + to_string(to_int(left) + 1), 3, 6, 3.4)
      else
        show_left("Get into the lift", 3, 6, 3.4)
      end
    end
    show_color(1, 1, 1)

    # --- fear: the nearer he is, the worse the picture and the heart ---
    var fear = 0.0
    if man.mode != "away" then
      fear = clamp(1 - (man.near - 2) / 13, 0, 1)
      if man.mode == "hunt" then
        fear = clamp(fear + 0.35, 0, 1)
      end
    end
    var she = find("Weeper").brain
    if she.mode == "hunt" or she.mode == "shriek" then
      fear = clamp(1.3 - she.near / 14, fear, 1)
    end
    voice_volume(self.dread, fear * fear * 0.7)
    screen_effects().grain = 0.06 + fear * 0.12
    self.beat = self.beat - dt
    if fear > 0.25 and self.beat < 0 then
      self.beat = 1.25 - fear * 0.75
      loud_flat("heart.wav", fear * 0.9)
    end

    # --- the next lamp that is on hums ---
    self.hum_clock = self.hum_clock - dt
    if self.hum_clock < 0 then
      self.hum_clock = 0.3
      var best = null
      var near = 12.0
      for l in find_all("Lamp") then
        if l.sx > 0.01 then
          var d = distance(l, p)
          if d < near then
            near = d
            best = l
          end
        end
      end
      voice_volume(self.hum, 0)
      if best != null then
        voice_place(self.hum, best.x, best.y, best.z)
        voice_volume(self.hum, 0.5)
      end
    end

    if self.scares and self.state == "play" then
      self.next_scare = self.next_scare - dt
      if self.next_scare < 0 then
        self.next_scare = random(16, 36)
        var a = random(0, 6.28)
        var file = ["whisper1.wav", "whisper2.wav", "bang.wav", "creak.wav", "bang.wav"][randint(5)]
        sound_at(file, p.x + cos(a) * 7, 2, p.z + sin(a) * 7, 0.7, 24)
        if file == "bang.wav" and randint(2) == 0 then
          send_to("Lamp", "dark", 0.6)
        end
      end
    end
  end
end
fn loud_flat(file, loud) then
  wav_flat(sound_path(file), loud, false)
end
