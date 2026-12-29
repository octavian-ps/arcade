# Pin Joint
# @group Joints
# @icon joint
# @needs physics_body
# Hangs the object on a point. It can swing in every direction.
class PartPinJoint
  var other = ""                    # What it hangs on. Empty means a fixed point in the world. (object)
  var point = [0.0, 0.5, 0.0]       # The point on this object, measured in its size.

  fn start(self, me) then
    var p = own_point(me, self.point)
    add_joint("pin", me.rig, rig_of(self.other), p, p, 0)
  end
end
