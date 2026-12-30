# Car
# @group Player
# @icon car
# @needs physics_body box_collider
# Drive with WASD, drift with Space. Gamepad: triggers, left stick and A.
class PartCar
  var top_speed = 22.0              # Metres per second.
  var power = 14.0                  # How fast it speeds up.
  var steering = 95.0               # Degrees per second.
  var grip = 5.0                    # How firmly it keeps its line. Less drifts more.
  var drift_grip = 1.1              # The same with Space held.
  var smoke = true                  # Tyre smoke while drifting.
  var controlled = true             # Off: another script drives with gas and wheel.
  var gas = 0.0
  var turn = 0.0
  var speed = 0.0
  var slide = 0.0

  fn start(self, me) then
    part_upright(me)
  end
  fn update(self, me, dt) then
    if me.rig == null then
      return 0
    end
    if self.controlled then
      self.gas = clamp(key("w") + key("up"), 0, 1) - clamp(key("s") + key("down"), 0, 1)
      self.turn = clamp(key("a") + key("left"), 0, 1) - clamp(key("d") + key("right"), 0, 1)
      if pad_axis[0] != 0 then
        self.turn = 0 - pad_axis[0]
      end
      if pad_axis[4] + pad_axis[5] > 0 then
        self.gas = pad_axis[5] - pad_axis[4]
      end
    end
    var f = ahead(me)
    var s = [0 - f[2], 0, f[0]]
    var along = me.speed_x * f[0] + me.speed_z * f[2]
    var aside = me.speed_x * s[0] + me.speed_z * s[2]
    var hold = self.grip
    if self.controlled and key("space") then
      hold = self.drift_grip
    end
    if me.on_ground or me.rig.asleep then
      along = along + self.gas * self.power * dt
      if self.gas == 0 then
        along = along * clamp(1 - 0.6 * dt, 0, 1)
      elif self.gas * along < 0 then
        along = along * clamp(1 - 2.5 * dt, 0, 1)
      end
      along = clamp(along, 0 - self.top_speed * 0.4, self.top_speed)
      aside = aside * clamp(1 - hold * dt, 0, 1)
      if self.gas != 0 or abs(along) > 0.1 then
        wake_rig(me.rig)
        me.speed_x = f[0] * along + s[0] * aside
        me.speed_z = f[2] * along + s[2] * aside
      end
      var bite = clamp(along / 6, -1, 1)
      me.ry = me.ry + self.turn * self.steering * bite * dt
    end
    self.speed = along
    self.slide = abs(aside)
    if self.smoke and self.slide > 3 and me.on_ground then
      bit(me.x - f[0] * me.sz * 0.4 + random(-0.4, 0.4), me.y - me.sy * 0.4, me.z - f[2] * me.sz * 0.4 + random(-0.4, 0.4), random(-0.5, 0.5), 0.8, random(-0.5, 0.5), 0.7, 0.9, 0.85, 0.85, 0.85, 0, 0)
    end
  end
end
