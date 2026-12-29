# Jump Pad
# @group Physics
# @icon arrow
# Throws up whatever lands on it.
class PartJumpPad
  var power = 14.0                  # Speed upwards.
  var forward = 0.0                 # Speed in the direction the pad faces.
  var sound_name = "jump"           # (sound)

  fn touch(self, me, other) then
    if other.rig != null then
      wake_rig(other.rig)
      var d = ahead(me)
      other.speed_y = self.power
      other.speed_x = other.speed_x + d[0] * self.forward
      other.speed_z = other.speed_z + d[2] * self.forward
      other.on_ground = 0
      sound(self.sound_name)
      burst(me.x, me.y + abs(me.sy) / 2, me.z, 8, 4, me.r, me.g, me.b)
    end
  end
end
