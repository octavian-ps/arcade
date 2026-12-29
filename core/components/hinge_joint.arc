# Hinge Joint
# @group Joints
# @icon joint
# @needs physics_body
# Turns around one axis only: doors, wheels, seesaws.
class PartHingeJoint
  var other = ""                    # What it is fixed to. Empty means the world. (object)
  var point = [-0.5, 0.0, 0.0]      # Where the hinge sits, measured in the size of the object.
  var axis = "up"                   # The direction of the hinge. (one of: up, sideways, forward)

  fn start(self, me) then
    var p = own_point(me, self.point)
    var m = axes(me.rx, me.ry, me.rz)
    var d = m[1]
    if self.axis == "sideways" then
      d = m[0]
    elif self.axis == "forward" then
      d = m[2]
    end
    var b = rig_of(self.other)
    for k in [-0.4, 0.4] then
      var q = [p[0] + d[0] * k, p[1] + d[1] * k, p[2] + d[2] * k]
      add_joint("pin", me.rig, b, q, q, 0)
    end
  end
end
