# Orbiter
# @group Movement
# @icon rotate
# Circles around another object or the place where it starts.
class PartOrbiter
  var center = ""                   # Empty means the starting place. (object)
  var radius = 4.0                  # Size of the circle.
  var speed = 60.0                  # Degrees per second.
  var tilt = 0.0                    # Tilts the circle, in degrees.
  var angle = 0.0
  var home = null

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
  end
  fn update(self, me, dt) then
    var p = self.home
    var c = find(self.center)
    if c != null then
      p = [c.x, c.y, c.z]
    end
    self.angle = self.angle + self.speed * dt
    var a = self.angle * PI / 180
    me.x = p[0] + cos(a) * self.radius
    me.y = p[1] + sin(a) * self.radius * sin(self.tilt * PI / 180)
    me.z = p[2] + sin(a) * self.radius * cos(self.tilt * PI / 180)
  end
end
