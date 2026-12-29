# Top Camera
# @group Camera
# @icon camera
# Looks down at an object from a fixed direction. Put it on the camera.
class PartTopCamera
  var target = "Player"             # (object)
  var gap = [0.0, 12.0, 7.0]        # Where the camera stays, seen from the target.
  var softness = 0.15               # 0 is stiff, 1 is lazy. (0 to 1)

  fn late(self, me, dt) then
    var t = find(self.target)
    if t != null then
      var k = clamp(dt / (self.softness + 0.001), 0, 1)
      me.x = me.x + (t.x + self.gap[0] - me.x) * k
      me.y = me.y + (t.y + self.gap[1] - me.y) * k
      me.z = me.z + (t.z + self.gap[2] - me.z) * k
      me.ry = atan2(self.gap[0], self.gap[2]) * 180 / PI
      me.rx = 0 - atan2(self.gap[1], (self.gap[0] ^ 2 + self.gap[2] ^ 2) ^ 0.5) * 180 / PI
    end
  end
end
