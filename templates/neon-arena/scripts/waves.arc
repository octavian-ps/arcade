# Sends the enemies, counts the score and offers upgrades.
class Waves
  var first_wave = 4                # Enemies in the first wave.
  var wave = 0
  var state = "title"               # title, fight, choose, over
  var to_come = 0
  var clock = 0.0
  var score = 0
  var combo = 0
  var combo_time = 0.0
  var best = 0
  var banner = 0.0
  var calm = 0.0

  fn start(self, me) then
    self.best = load_number("best", 0)
    time_scale = 1.0
  end

  fn next_wave(self) then
    self.wave = self.wave + 1
    self.to_come = self.first_wave + self.wave * 2
    self.clock = 1.5
    self.banner = 2.2
    self.state = "fight"
    sound("power")
  end

  fn update(self, me, dt) then
    var player = find("Player")
    self.banner = self.banner - dt
    self.combo_time = self.combo_time - dt
    if self.combo_time < 0 then
      self.combo = 0
    end
    # slow motion fades out by itself
    if self.state != "over" and time_scale < 1 then
      self.calm = self.calm - dt / time_scale
      if self.calm < 0 then
        time_scale = 1.0
      end
    end
    if self.state == "title" then
      show("NEON ARENA", 50, 36, 15)
      show("WASD move   Space jump   Shift run   Left mouse shoot", 50, 48, 4)
      show("Press Enter", 50, 57, 5.5)
      if self.best > 0 then
        show("Best score " + num(self.best), 50, 65, 4)
      end
      if key_hit("enter") or mouse_hit() then
        self.next_wave(self)
      end
      return 0
    end
    if self.state == "over" then
      show("SYSTEM DOWN", 50, 38, 14)
      show("Score " + num(self.score) + "   Wave " + num(self.wave) + "   Best " + num(self.best), 50, 50, 5)
      show("Press Enter to try again", 50, 59, 5)
      time_scale = 0.15
      if key_hit("enter") then
        load_scene("main")
      end
      return 0
    end
    show_left("Wave " + num(self.wave), 3, 7, 5)
    show("Score " + num(self.score), 90, 7, 5)
    if self.combo > 1 then
      show_color(1, 0.6, 0.2)
      show("Combo x" + num(self.combo), 50, 14, 5 + clamp(self.combo_time - 2.5, 0, 1) * 3)
      show_color(1, 1, 1)
    end
    if part(player, "health").points <= 0 then
      self.state = "over"
      sound("lose")
      if self.score > self.best then
        self.best = self.score
        save_number("best", self.best)
      end
      return 0
    end
    if self.state == "choose" then
      self.choose(self, player)
      return 0
    end
    if self.banner > 0 then
      show("WAVE " + num(self.wave), 50, 36, 13)
    end
    # enemies arrive one after another through the gates
    self.clock = self.clock - dt
    if self.to_come > 0 and self.clock < 0 and len_of(find_all("Enemy")) < 9 then
      self.clock = clamp(1.3 - self.wave * 0.08, 0.35, 2)
      self.to_come = self.to_come - 1
      var gates = find_all("Gate")
      var gate = gates[to_int(random(0, 3.99))]
      if distance(gate, player) < 9 then              # not right behind the player
        gate = gates[to_int(random(0, 3.99))]
      end
      var kind = "Runner"
      var luck = random(0, 1)
      if self.wave > 1 and luck < 0.28 then
        kind = "Shooter"
      elif self.wave > 2 and luck > 0.82 then
        kind = "Brute"
      end
      var e = spawn(kind, gate.x * 0.93, 1.1, gate.z * 0.93)
      burst(gate.x, 1.6, gate.z, 16, 5, 1, 0.5, 0.1)
      sound("door")
    end
    if self.to_come == 0 and len_of(find_all("Enemy")) == 0 then
      self.state = "choose"
      sound("win")
    end
  end

  fn choose(self, player) then
    show("Wave cleared! Choose one:", 50, 30, 6)
    show("1  Faster fire", 50, 42, 5)
    show("2  More damage", 50, 50, 5)
    show("3  Repair 60 health", 50, 58, 5)
    var gun = part(player, "gun")
    if key_hit("1") then
      gun.every = clamp(gun.every * 0.8, 0.06, 1)
    elif key_hit("2") then
      gun.damage = gun.damage * 1.3
    elif key_hit("3") then
      send(player, "heal", 60)
    else
      return 0
    end
    self.next_wave(self)
  end

  # every enemy sends "kill" when it falls
  fn signal(self, me, name, value) then
    if name == "kill" then
      self.combo = self.combo + 1
      self.combo_time = 3.5
      self.score = self.score + 10 * self.combo
      tone(300 + self.combo * 60, 700 + self.combo * 60, 0.12, 0.35)
      if random(0, 1) < 0.22 then
        spawn("RepairKit", random(-12, 12), 0.6, random(-12, 12))
      end
      if self.to_come == 0 and len_of(find_all("Enemy")) <= 1 then     # the last one falls in slow motion
        time_scale = 0.25
        self.calm = 0.9
      end
    end
  end
end
