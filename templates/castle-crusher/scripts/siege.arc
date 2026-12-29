# The cannon and the rules: aim with the mouse, hold the button to charge, let go to fire.
class Siege
  var title = "Level"               # Name of the castle.
  var balls = 5                     # Shots for this castle.
  var bombs = 1                     # How many of them may explode.
  var next_level = ""               # (scene)
  var charge = 0.0
  var charging = false
  var turn = 0.0
  var lift = 12.0
  var bomb = false
  var wait = 0.0
  var state = "aim"                 # aim, won, lost
  var slow = 0.0
  var last_shot = null
  var kick = 0.0

  fn start(self, me) then
    grab_mouse(true)
  end

  fn update(self, me, dt) then
    var gun = find("Cannon")
    var left = len_of(find_all("Goblin"))
    self.wait = self.wait + dt
    if self.slow > 0 then
      self.slow = self.slow - dt / time_scale
      if self.slow <= 0 then
        time_scale = 1.0
      end
    end
    show(self.title, 50, 7, 6)
    show_left("Goblins " + to_string(left), 3, 7, 5)
    show("Shots " + to_string(self.balls) + "   Bombs " + to_string(self.bombs), 84, 7, 5)
    if self.state == "aim" then
      self.aim(self, gun, dt)
      if left == 0 then
        self.state = "won"
        self.wait = 0.0
        sound("win")
      elif self.balls == 0 and self.wait > 7 then
        self.state = "lost"
        sound("lose")
      end
    elif self.state == "won" then
      show("CASTLE CRUSHED", 50, 42, 13)
      if self.next_level == "" then
        show("All castles are down. Press Enter to start over.", 50, 54, 5)
      else
        show("Press Enter for the next castle", 50, 54, 5)
      end
      if random(0, 1) < dt * 3 then
        burst(random(-9, 9), random(5, 10), -9, 30, 8, random(0.4, 1), random(0.4, 1), random(0.4, 1))
      end
      if key_hit("enter") then
        if self.next_level == "" then
          load_scene("main")
        else
          load_scene(self.next_level)
        end
      end
    else
      show("Out of shots", 50, 42, 13)
      show("Press Enter to try again", 50, 54, 5)
    end
    if (self.state == "lost" and key_hit("enter")) or key_hit("r") then
      load_scene(scene_name)
    end
  end

  fn aim(self, gun, dt) then
    self.turn = clamp(self.turn - look_x * 0.05, -35, 35)
    self.lift = clamp(self.lift - look_y * 0.05, 0, 60)
    self.kick = self.kick * clamp(1 - dt * 6, 0, 1)
    gun.ry = self.turn
    gun.rx = self.lift
    gun.z = 14 + self.kick
    var d = ahead(gun)
    if key_hit("b") or key_hit("e") then
      self.bomb = not self.bomb and self.bombs > 0
      sound("click")
    end
    if self.balls > 0 then
      var load = "Cannonball"
      if self.bomb then
        load = "BOMB"
      end
      show(load + "   (B to change)", 50, 95, 4)
      if button[1] and self.wait > 0.6 then
        self.charging = true
        self.charge = clamp(self.charge + dt * 0.75, 0, 1)
        show_color(1, 1 - self.charge * 0.8, 0.2)
        show_bar(35, 88, 30, 2.6, self.charge)
        show_color(1, 1, 1)
        # the path of the shot, as far as it can be known
        var v = 12 + 24 * self.charge
        for i in range(1, 16) then
          var t = i * 0.07
          bit(gun.x + d[0] * (2 + v * t), gun.y + d[1] * (2 + v * t) - world.gravity * t * t / 2, gun.z + d[2] * (2 + v * t), 0, 0, 0, 0.03, 0.22, 1, 0.95, 0.6, 0, 1)
        end
      elif self.charging then
        self.fire(self, gun, d)
      elif self.wait > 1 then
        show("Hold the left mouse button to charge", 50, 88, 4.5)
      end
    end
    # the camera leans after the shot
    camera.ry = camera.ry + (self.turn * 0.35 - camera.ry) * clamp(dt * 4, 0, 1)
    camera.rx = camera.rx + (-7 + self.lift * 0.1 - camera.rx) * clamp(dt * 4, 0, 1)
  end

  fn fire(self, gun, d) then
    var kind = "Cannonball"
    if self.bomb then
      kind = "Bomb"
      self.bombs = self.bombs - 1
      self.bomb = false
    end
    var v = 12 + 24 * self.charge
    var b = spawn(kind, gun.x + d[0] * 2, gun.y + d[1] * 2, gun.z + d[2] * 2)
    b.speed_x = d[0] * v
    b.speed_y = d[1] * v
    b.speed_z = d[2] * v
    self.last_shot = b
    self.balls = self.balls - 1
    self.charge = 0.0
    self.charging = false
    self.wait = 0.0
    self.kick = 0.8
    sound("boom")
    shake = 0.7
    for i in range(0, 14) then
      bit(b.x, b.y, b.z, d[0] * random(1, 7) + random(-1, 1), d[1] * 4 + random(-1, 1), d[2] * random(1, 7) + random(-1, 1), random(0.4, 1.2), random(0.4, 0.9), 0.75, 0.72, 0.7, 0, 0)
    end
  end

  fn signal(self, me, name, value) then
    if name == "popped" then
      time_scale = 0.35
      self.slow = 0.7
    end
  end
end
