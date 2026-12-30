# Orbit Camera
# @group Camera
# @icon camera
# Turns around an object while the right mouse button is held. The wheel zooms. Put it on the camera.
class PartOrbitCamera
  var target = ""                   # Empty means the middle of the world. (object)
  var far = 12.0                    # Distance.
  var speed = 0.3                   # Degrees per step of the mouse.
  var turn_by_itself = 0.0          # Degrees per second.

  fn late(self, me, dt) then
    var p = [0.0, 0.0, 0.0]
    var t = find(self.target)
    if t != null then
      p = [t.x, t.y, t.z]
    end
    if key("mouse3") then
      me.ry = me.ry - look_x * self.speed
      me.rx = clamp(me.rx - look_y * self.speed, -89, 89)
    end
    me.ry = me.ry + self.turn_by_itself * dt
    self.far = clamp(self.far * (1 - wheel * 0.1), 1, 300)
    var m = axes(me.rx, me.ry, 0)
    me.x = p[0] + m[2][0] * self.far
    me.y = p[1] + m[2][1] * self.far
    me.z = p[2] + m[2][2] * self.far
  end
end
