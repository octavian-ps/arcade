# Camera Impulse
# @group Camera
# @icon burst
# Shakes the view when it gets a signal, for example on. Weaker from far away. A gamepad rumbles with it.
class PartCameraImpulse
  var strength = 0.6                # 1 is an explosion. (0 to 3)
  var secs = 0.6                    # How long.
  var at_start = false              # Also when it appears, for example on the prefab of an explosion.

  fn start(self, me) then
    if self.at_start then
      camera_shake(me.x, me.y, me.z, self.strength, self.secs)
    end
  end
  fn signal(self, me, name, value) then
    if name != "off" then
      camera_shake(me.x, me.y, me.z, self.strength, self.secs)
    end
  end
end
