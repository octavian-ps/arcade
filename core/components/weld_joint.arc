# Weld Joint
# @group Joints
# @icon joint
# @needs physics_body
# Glues the object to another body.
class PartWeldJoint
  var other = ""                    # What it is glued to. Empty means the world. (object)

  fn start(self, me) then
    var b = rig_of(self.other)
    for k in [[0.4, 0.0, 0.0], [-0.4, 0.0, 0.0], [0.0, 0.4, 0.4]] then
      var q = own_point(me, k)
      add_joint("pin", me.rig, b, q, q, 0)
    end
  end
end
