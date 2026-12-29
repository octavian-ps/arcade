# The Lineman. He wanders, listens, looks, hunts. Light in his face drives him off.
class Lineman
  var catches = true                # Off makes him harmless, to look around in peace.
  var wander_speed = 1.6            # Metres per second.
  var hunt_speed = 4.1              # Gets faster with every fuse.
  var sees_light = 17.0             # How far away he sees your torch.
  var sees_dark = 6.5               # How far away he sees you without it.
  var burn_seconds = 1.6            # Light in the face until he runs away.
  var mode = "away"                 # away, wander, check, search, stand, spot, hunt, flee, kill
  var near = 99.0                   # metres to the player
  var sees = false
  var blind = 0.0
  var burn = 0.0
  var lost = 0.0
  var timer = 0.0
  var looks = 0
  var path = []
  var goal = null
  var think = 0.0
  var alone = 0.0                   # seconds since he was last close
  var now_speed = 0.0
  var way = 0.0
  var breath = null
  var body = null
  var lamp = null
  var power = false
  var met = false
  var clock = 0.0

  fn start(self, me) then
    self.body = find("Lineman body")
    self.lamp = find("Lineman light")
    self.body.visible = 0
    self.lamp.sx = 0.0
    animate(self.body, "stand", 1)
  end
  fn become(self, mode, secs) then
    self.mode = mode
    self.timer = secs
  end
  fn aim(self, me, x, z) then
    self.goal = [x, z]
    self.path = find_path(me.x, me.z, x, z)
  end
  fn aim_far(self, me, far) then
    var p = far_place(me.x, me.z, far)
    self.aim(self, me, p[0], p[1])
  end
  # Somewhere near the player, but not exactly there.
  fn aim_near(self, me, p, wide) then
    self.aim(self, me, p.x + random(0 - wide, wide), p.z + random(0 - wide, wide))
    if len_of(self.path) == 0 then
      self.aim_far(self, me, 8)
    end
  end

  fn signal(self, me, name, value) then
    var p = find("Player")
    if name == "wake" and self.mode == "away" then
      var at = far_place(p.x, p.z, 26)
      me.x = at[0]
      me.z = at[1]
      self.body.visible = 1
      self.breath = loop_at("breath.wav", me.x, 1.9, me.z, 1.0, 15)
      self.become(self, "wander", 0)
      self.aim_near(self, me, p, 12)
    elif name == "appear" then
      self.appear(self, me, p)
    elif name == "power" then
      self.power = true
      if self.mode == "away" then
        self.signal(self, me, "wake", 1)
      end
      self.begin_hunt(self, me)
    elif name == "noise" then
      if self.mode == "wander" or self.mode == "check" or self.mode == "search" then
        self.become(self, "check", 0)
        self.aim(self, me, value[0], value[2])
      end
    elif name == "kill" then
      self.mode = "kill"
      me.ry = value
      self.body.visible = 1
      animate(self.body, "reach", 1.8)
      self.lamp.sx = 0.35
    elif name == "leave" then
      self.become(self, "away", 0)
      self.body.visible = 0
      voice_stop(self.breath)
    end
  end
  # He is suddenly standing at the far end of what the player looks at.
  fn appear(self, me, p) then
    if self.mode == "hunt" or self.mode == "spot" then
      return 0
    end
    var best = null
    var most = 7.0
    for i in range(0, 24) then
      var a = i * PI / 12
      var hit = ray(p.x, 1.2, p.z, sin(a), 0, cos(a), 24, p)
      if hit != null then
        var far = hit.far - 1.2
        if far > most then
          most = far
          best = [p.x + sin(a) * far, p.z + cos(a) * far]
        end
      end
    end
    if best != null then
      me.x = best[0]
      me.z = best[1]
      self.path = []
      self.become(self, "stand", 6)
      self.body.visible = 1
      sound_at("growl.wav", me.x, 2, me.z, 0.8, 30)
    end
  end
  fn begin_hunt(self, me) then
    if self.mode != "hunt" then
      self.become(self, "spot", 0.75)
      sound_at("screech.wav", me.x, 1.9, me.z, 1, 45)
      send_to("Director", "glitch", 0.8)
      if not self.met then
        self.met = true
        send_to("Director", "say", "Keep the light on his face. Or run.")
      end
    end
    self.lost = 0.0
  end

  # Goes along the way. True when there.
  fn follow(self, me, speed, dt) then
    self.now_speed = speed
    if len_of(self.path) == 0 then
      self.now_speed = 0.0
      return true
    end
    var to = self.path[0]
    var dx = to[0] - me.x
    var dz = to[1] - me.z
    var far = (dx * dx + dz * dz) ^ 0.5
    if far < 0.25 then
      var rest = []
      for i in range(1, len_of(self.path)) then
        append_list(rest, self.path[i])
      end
      self.path = rest
      return len_of(rest) == 0
    end
    me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 300 * dt)
    var step = clamp(speed * dt, 0, far)
    me.x = me.x + dx / far * step
    me.z = me.z + dz / far * step
    return false
  end

  fn look(self, me, p, torch) then
    var low = part(p, "first_person").ducked > 0.5
    var reach = self.sees_dark
    if self.power then
      reach = 20.0
    elif torch.sx > 0 then
      reach = self.sees_light
      if low then
        reach = reach * 0.7
      end
    elif low then
      reach = 2.6
    end
    self.sees = false
    if self.near < reach then
      var d = ahead(me)
      var front = (d[0] * (p.x - me.x) + d[2] * (p.z - me.z)) / (self.near + 0.01)
      if front > -0.15 or self.near < 2.5 or self.mode == "hunt" then
        self.sees = can_see(me, 2.0, p, 0.5) == 1
      end
    end
    voice_wall(self.breath, 0.4 + 0.6 * can_see(me, 1.9, p, 0.7))
  end

  fn update(self, me, dt) then
    if dt == 0 or self.mode == "away" or self.mode == "kill" then
      return 0
    end
    self.clock = self.clock + dt
    self.timer = self.timer - dt
    self.now_speed = 0.0
    var p = find("Player")
    var torch = find("Torch")
    var fuses = find("Director").brain.fuses
    var dx = p.x - me.x
    var dz = p.z - me.z
    self.near = (dx * dx + dz * dz) ^ 0.5
    self.alone = self.alone + dt
    if self.near < 9 then
      self.alone = 0.0
    end
    self.think = self.think - dt
    var thinks = self.think < 0
    if thinks then
      self.think = 0.22
      self.look(self, me, p, torch)
    end

    # --- light in his face ---
    var burning = false
    if torch.sx > 0 and self.near < 11 then
      var d = ahead(camera)
      var hx = me.x - camera.x
      var hy = 2.0 - camera.y
      var hz = me.z - camera.z
      var far = (hx * hx + hy * hy + hz * hz) ^ 0.5
      if (d[0] * hx + d[1] * hy + d[2] * hz) / (far + 0.01) > 0.955 then
        burning = can_see(me, 2.0, p, 0.7) == 1
      end
    end
    if burning then
      self.blind = clamp(self.blind + dt * 3, 0, 1)
      part(torch, "flashlight").battery = clamp(part(torch, "flashlight").battery - dt * 0.03, 0, 1)
    else
      self.blind = clamp(self.blind - dt * 1.5, 0, 1)
    end
    if burning and self.mode == "hunt" then
      if self.burn == 0 then
        sound_at("sizzle.wav", me.x, 2, me.z, 0.9, 16)
      end
      self.burn = self.burn + dt
      if randint(4) == 0 then
        burst(me.x, 2.0, me.z, 2, 1.6, 1, 0.55, 0.2)
      end
      if self.burn > self.burn_seconds + 0.3 * fuses then
        self.burn = 0.0
        self.aim_far(self, me, 20)
        self.become(self, "flee", 9 - 5.5 * self.power)
        sound_at("screech.wav", me.x, 1.8, me.z, 1, 45)
        send_to("Director", "glitch", 1.0)
      end
    else
      self.burn = clamp(self.burn - dt * 0.4, 0, 9)
    end

    if self.sees then
      if self.mode == "wander" or self.mode == "check" or self.mode == "search" then
        self.begin_hunt(self, me)
      end
    end

    if self.mode == "flee" then
      if self.follow(self, me, 5.6, dt) or self.timer < 0 then
        self.become(self, "wander", 0)
        self.aim_far(self, me, 8)
        if self.power then
          self.become(self, "hunt", 0)
          self.lost = 0.0
        end
      end
    elif self.mode == "stand" then
      # He only stands there. Until you look at him for too long or come too close.
      me.ry = atan2(0 - dx, 0 - dz) * 180 / PI
      if burning or self.near < 8 then
        self.timer = self.timer - dt * 4
      end
      if self.timer < 0 then
        send_to("Lamp", "dark", 1.6)
        send_to("Director", "glitch", 1.0)
        sound_at("bang.wav", me.x, 1, me.z, 0.9, 30)
        var at = far_place(p.x, p.z, 26)
        me.x = at[0]
        me.z = at[1]
        self.become(self, "wander", 0)
        self.aim_far(self, me, 10)
      end
    elif self.mode == "spot" then
      me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 460 * dt)
      if self.timer < 0 then
        self.become(self, "hunt", 0)
      end
    elif self.mode == "hunt" then
      self.lost = self.lost + dt
      if self.sees then
        self.lost = 0.0
      end
      if thinks and (self.lost < 1.2 or self.power) then     # he guesses right for a moment after losing sight
        self.aim(self, me, p.x, p.z)
      end
      var speed = self.hunt_speed + fuses * 0.13
      if self.power then
        speed = self.hunt_speed + 0.15
      end
      var there = self.follow(self, me, speed * (1 - 0.62 * self.blind), dt)
      if not self.sees and not self.power and (there or self.lost > 7) then
        self.looks = 3
        self.become(self, "search", 1.5)
      end
    elif self.mode == "search" then
      if self.timer > 0 then
        me.ry = me.ry + sin(self.clock * 2.2) * dt * 130          # looks left and right
        self.path = []
      else
        if len_of(self.path) == 0 then
          self.aim_near(self, me, me, 7)
        end
        if self.follow(self, me, 2.3, dt) then
          self.looks = self.looks - 1
          self.timer = 1.3
          if self.looks <= 0 then
            self.become(self, "wander", 0)
            self.aim_far(self, me, 8)
          end
        end
      end
    else
      var speed = self.wander_speed + 0.12 * fuses
      if self.mode == "check" then
        speed = 2.6
      end
      if self.follow(self, me, speed, dt) then
        if self.mode == "check" then
          self.looks = 2
          self.become(self, "search", 2)
        elif self.alone > 14 - fuses * 2 then       # left alone for too long, he comes to have a look
          self.aim_near(self, me, p, 7)
        elif randint(3) == 0 then
          self.aim_near(self, me, p, 12)
        else
          self.aim_far(self, me, 12)
        end
      end
    end

    # --- how he moves and sounds ---
    if burning and self.mode == "hunt" then
      animate(self.body, "burn", 1)
    elif self.now_speed > 3 then
      animate(self.body, "run", self.now_speed / 5.0)
    elif self.now_speed > 0 then
      animate(self.body, "walk", self.now_speed / 1.45)
    else
      animate(self.body, "stand", 1)
    end
    self.way = self.way + self.now_speed * dt
    if self.way > 0.84 + 0.6 * (self.now_speed > 3) then
      self.way = 0.0
      sound_at("him" + to_string(randint(2) + 1) + ".wav", me.x, 0, me.z, 0.5 + 0.4 * (self.now_speed > 3), 22)
    end
    voice_place(self.breath, me.x, 1.9, me.z)
    voice_pitch(self.breath, 1.0 + 0.35 * (self.mode == "hunt"))

    if self.near < 1.05 and self.catches and self.mode != "stand" then
      send_to("Director", "caught", "Lineman")
    end
  end
end
