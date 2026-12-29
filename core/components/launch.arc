# Launch
# @group Physics
# @icon arrow
# @needs physics_body
# Starts with a push, like a thrown ball.
class PartLaunch
  var speed = [0.0, 5.0, -10.0]     # Metres per second to the right, up and back.
  var spin = [0.0, 0.0, 0.0]        # Degrees per second around each axis.
  var own_direction = true          # Measured in the direction the object faces.

  fn start(self, me) then
    var v = self.speed
    if self.own_direction then
      var m = axes(me.rx, me.ry, me.rz)
      v = [m[0][0] * v[0] + m[1][0] * v[1] + m[2][0] * v[2], m[0][1] * v[0] + m[1][1] * v[1] + m[2][1] * v[2], m[0][2] * v[0] + m[1][2] * v[1] + m[2][2] * v[2]]
    end
    me.speed_x = v[0]
    me.speed_y = v[1]
    me.speed_z = v[2]
    spin(me, self.spin[0], self.spin[1], self.spin[2])
  end
end
