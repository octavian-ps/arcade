# Space Ship
# @group Player
# @icon person
# @needs physics_body
# Flies freely: the mouse steers, W and S give gas, A and D roll. Switches gravity off for itself.
class PartSpaceShip
  var top_speed = 25.0              # Metres per second.
  var power = 18.0                  # How fast it speeds up.
  var mouse_speed = 0.1             # Degrees per step of the mouse.
  var speed = 0.0

  fn start(self, me) then
    grab_mouse(true)
    part_upright(me)
    if me.rig != null then
      me.rig.pull = 0.0
    end
  end
  fn update(self, me, dt) then
    if me.rig == null then           # part_upright has said what is missing
      return 0
    end
    me.ry = me.ry - look_x * self.mouse_speed
    me.rx = clamp(me.rx - look_y * self.mouse_speed, -80, 80)
    me.rz = me.rz + ((key("a") - key("d")) * 35 + clamp(look_x, -30, 30) * -0.6 - me.rz) * clamp(dt * 5, 0, 1)
    me.ry = me.ry + (key("a") - key("d")) * 45 * dt
    self.speed = clamp(self.speed + (key("w") - key("s")) * self.power * dt, 0, self.top_speed)
    var d = ahead(me)
    wake_rig(me.rig)
    me.speed_x = d[0] * self.speed
    me.speed_y = d[1] * self.speed
    me.speed_z = d[2] * self.speed
  end
end
