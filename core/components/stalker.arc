# Stalker
# @group Enemies
# @icon eye
# Wanders around, finds its way around walls, sees and hears its target, chases it and gives up again.
class PartStalker
  var target = "Player"             # (object)
  var wander_speed = 1.6            # Metres per second. 0 waits in one place.
  var chase_speed = 4.0
  var sees = 14.0                   # How far it can see, when nothing is in the way.
  var view_angle = 120.0            # How wide it sees, in degrees. (10 to 360)
  var hears = 1.0                   # How well it hears noises. 0 is deaf. (0 to 3)
  var gives_up = 6.0                # Seconds until it forgets a target it cannot see.
  var catches_at = 1.1              # Distance at which it has its target.
  var tell = ""                     # Told when it catches the target. (object)
  var send_signal = "hurt"          # The signal.
  var mode = "wander"               # wander, check, chase
  var path = []
  var goal = null
  var lost = 0.0
  var think = 0.0

  fn go_to(self, me, x, y, z) then
    self.goal = [x, z]
    self.path = way_to(me, x, y, z)
  end
  fn signal(self, me, name, value) then
    if name == "noise" and self.mode != "chase" and self.hears > 0 then
      if ((value[0] - me.x) ^ 2 + (value[2] - me.z) ^ 2) ^ 0.5 < 25 * self.hears then
        self.mode = "check"
        self.go_to(self, me, value[0], value[1], value[2])
      end
    end
  end
  fn spots(self, me, t) then
    var far = distance(me, t)
    if far > self.sees * OTHER_SIGHT then
      return false
    end
    var d = ahead(me)
    var towards_it = (d[0] * (t.x - me.x) + d[2] * (t.z - me.z)) / (far + 0.001)
    if towards_it < cos(self.view_angle / 2 * PI / 180) and far > 1.5 then
      return false
    end
    return can_see(me, me.sy * 0.4, t, t.sy * 0.3) == 1
  end
  fn update(self, me, dt) then
    var t = find(self.target)
    if t == null or dt == 0 then
      return 0
    end
    self.think = self.think - dt
    if self.think < 0 then
      self.think = 0.25
      if self.spots(self, me, t) then
        self.mode = "chase"
        self.lost = 0.0
      end
      if self.mode == "chase" and self.lost < 1 then
        self.go_to(self, me, t.x, t.y, t.z)
      elif self.mode == "wander" and len_of(self.path) == 0 and self.wander_speed > 0 then
        if nav != null then
          var p = nav_random(me.x, me.y, me.z, 18)
          self.go_to(self, me, p[0], p[2], p[1])
        else
          var p = far_place(me.x, me.z, 18)
          self.go_to(self, me, p[0], me.y, p[1])
        end
      end
    end
    var speed = self.wander_speed
    if self.mode == "chase" then
      speed = self.chase_speed
      self.lost = self.lost + dt
      if self.lost > self.gives_up then
        self.mode = "wander"
        self.path = []
      end
      if distance(me, t) < self.catches_at + abs(me.y - t.y) then
        send_to(self.tell, self.send_signal, 1)
      end
    elif self.mode == "check" then
      speed = (self.wander_speed + self.chase_speed) / 2
      if len_of(self.path) == 0 then
        self.mode = "wander"
      end
    end
    if len_of(self.path) > 0 and speed > 0 then
      var p = self.path[0]
      var dx = p[0] - me.x
      var dz = p[1] - me.z
      var far = (dx * dx + dz * dz) ^ 0.5
      if far < 0.3 then
        var rest = []
        for i in range(1, len_of(self.path)) then
          append_list(rest, self.path[i])
        end
        self.path = rest
      else
        me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 360 * dt)
        if len_of(p) > 2 then
          nav_step(me, p, speed * pace_of(me), 0, nav_foot(me), dt)
        else
          var step = clamp(speed * pace_of(me) * dt, 0, far)
          move(me, dx / far * step, 0, dz / far * step)
        end
      end
    end
  end
end
