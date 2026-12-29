# The Weeper. She stands in the dark with her face to the wall and cries. Light wakes her.
class Weeper
  var catches = true                # Off makes her harmless, to look around in peace.
  var speed = 4.7                   # Metres per second when she runs.
  var patience = 0.9                # Seconds of light until she wakes.
  var hears_running = 5.0           # Running nearer than this wakes her too.
  var gives_up = 2.2                # Seconds without your light until she loses you.
  var mode = "away"                 # away, weep, shriek, hunt, kill
  var near = 99.0                   # metres to the player
  var anger = 0.0                   # wakes at 1
  var lost = 0.0
  var timer = 0.0
  var think = 0.0
  var path = []
  var cry = null
  var body = null
  var lamp = null
  var last = null                   # where the player was
  var met = false
  var heard = false
  var way = 0.0
  var now_speed = 0.0
  var scream = "reach"              # the movement for shrieking

  fn start(self, me) then
    self.body = find("Weeper body")
    self.lamp = find("Weeper light")
    self.body.visible = 0
    self.lamp.sx = 0.0
    if exists(PROJECT + "/models/weeper.mesh") then     # a figure of her own, when there is one. Otherwise a pale Lineman.
      var b = self.body
      b.shape = "weeper.mesh"
      b.x = me.x - 0.0528
      b.y = 0.8719
      b.z = me.z + 0.0231
      b.sx = 0.9929
      b.sy = 1.8203
      b.sz = 1.4057
      b.r = 1.0
      b.g = 1.0
      b.b = 1.0
      self.scream = "shriek"
    end
  end
  # A new dark corner, never in front of the player's eyes. She faces the nearest wall.
  fn settle(self, me, far) then
    var p = find("Player")
    for i in range(0, 12) then
      var at = far_place(p.x, p.z, far)
      me.x = at[0]
      me.z = at[1]
      if ((me.x - 21) ^ 2 + (me.z - 21) ^ 2) ^ 0.5 > 9 and can_see(p, 0.7, me, 1.2) == 0 then
        break
      end
    end
    var best = null
    for d in [[0, 1], [0, -1], [1, 0], [-1, 0]] then
      var hit = ray(me.x, 1.2, me.z, d[0], 0, d[1], 9, null)
      if hit != null then
        if best == null then
          best = [hit.far, d]
        elif hit.far < best[0] then
          best = [hit.far, d]
        end
      end
    end
    if best != null then
      var step = clamp(best[0] - 0.5, 0, 9)
      me.x = me.x + best[1][0] * step
      me.z = me.z + best[1][1] * step
      me.ry = atan2(0 - best[1][0], 0 - best[1][1]) * 180 / PI
    end
    self.mode = "weep"
    self.anger = 0.0
    self.path = []
    self.now_speed = 0.0
    self.body.visible = 1
    animate(self.body, "stand", 1)
    voice_volume(self.cry, 1)
  end
  fn signal(self, me, name, value) then
    if name == "wake" and self.mode == "away" then
      self.cry = loop_at("weep.wav", me.x, 1.5, me.z, 1, 17)
      self.settle(self, me, 18)
    elif name == "leave" then
      if self.cry != null then
        voice_volume(self.cry, 0)
      end
      self.mode = "away"
      self.body.visible = 0
    elif name == "kill" then
      self.mode = "kill"
      me.ry = value
      self.body.visible = 1
      animate(self.body, self.scream, 1.6)
      self.lamp.sx = 0.3
    end
  end
  fn wake_up(self, me) then
    self.mode = "shriek"
    self.timer = 1.0
    self.lost = 0.0
    animate(self.body, self.scream, 1.5)
    voice_volume(self.cry, 0)
    sound_at("shriek.wav", me.x, 1.6, me.z, 1, 45)
    send_to("Director", "glitch", 0.9)
    if not self.met then
      self.met = true
      send_to("Director", "say", "Light off! Run!")
    end
  end
  fn update(self, me, dt) then
    if dt == 0 or self.mode == "away" or self.mode == "kill" then
      return 0
    end
    var p = find("Player")
    var torch = find("Torch")
    var dx = p.x - me.x
    var dz = p.z - me.z
    self.near = (dx * dx + dz * dz) ^ 0.5
    var fast = false
    if self.last != null then
      fast = ((p.x - self.last[0]) ^ 2 + (p.z - self.last[1]) ^ 2) ^ 0.5 > 3.6 * dt
    end
    self.last = [p.x, p.z]
    voice_place(self.cry, me.x, 1.5, me.z)
    self.think = self.think - dt

    if self.mode == "weep" then
      if self.think < 0 then
        self.think = 0.3
        voice_wall(self.cry, 0.4 + 0.6 * can_see(me, 0.7, p, 0.7))
      end
      if self.near < 11 and not self.heard then
        self.heard = true
        send_to("Director", "say", "Someone is crying. Do not shine a light on her.")
      end
      var lit = false
      if torch.sx > 0 and self.near < 10 then
        var d = ahead(camera)
        var hy = 1.2 - camera.y
        var far = (dx * dx + dz * dz + hy * hy) ^ 0.5
        if (d[1] * hy - d[0] * dx - d[2] * dz) / (far + 0.01) > 0.93 then
          lit = can_see(me, 1.0, p, 0.7) == 1
        end
      end
      var close = 1.3
      if part(p, "first_person").ducked > 0.5 then
        close = 0.75
      end
      if lit then
        self.anger = self.anger + dt / self.patience
      elif self.near < close or (fast and self.near < self.hears_running) then
        self.anger = self.anger + dt * 1.6
      else
        self.anger = clamp(self.anger - dt * 0.4, 0, 1)
      end
      voice_volume(self.cry, clamp(1 - self.anger * 3, 0, 1))     # she falls silent: the last warning
      if self.anger >= 1 then
        self.wake_up(self, me)
      end
    elif self.mode == "shriek" then
      self.timer = self.timer - dt
      me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 420 * dt)
      if self.timer < 0 then
        self.mode = "hunt"
        self.think = 0.0
        self.timer = 12.0
      end
    else
      # She follows the light. In the dark she only finds what is right in front of her.
      self.timer = self.timer - dt
      if self.think < 0 then
        self.think = 0.2
        var sees = can_see(me, 0.7, p, 0.7) == 1
        if sees and (torch.sx > 0 or self.near < 2.2) then
          self.lost = 0.0
          self.path = find_path(me.x, me.z, p.x, p.z)
        else
          self.lost = self.lost + 0.2
          if self.lost < 0.7 then
            self.path = find_path(me.x, me.z, p.x, p.z)
          end
        end
      end
      if self.lost > self.gives_up or self.timer < 0 then
        send_to("Lamp", "dark", 1.0)
        sound("blackout.wav")
        self.settle(self, me, 16)
        return 0
      end
      self.run(self, me, dt)
      if self.near < 1.0 and self.catches then
        send_to("Director", "caught", "Weeper")
      end
    end
  end
  fn run(self, me, dt) then
    var left = self.speed * dt
    var moved = 0.0
    while len_of(self.path) > 0 and left > 0.001 then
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
      else
        var step = clamp(left, 0, far)
        me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 420 * dt)
        me.x = me.x + dx / far * step
        me.z = me.z + dz / far * step
        moved = moved + step
        left = 0.0
      end
    end
    if moved > 0 then
      animate(self.body, "run", self.speed / 0.65)
    else
      animate(self.body, "stand", 1)
    end
    self.way = self.way + moved
    if self.way > 1.3 then
      self.way = 0.0
      sound_at("step" + to_string(randint(3) + 1) + ".wav", me.x, 0, me.z, 1, 20)
    end
  end
end
