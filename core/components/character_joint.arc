# Character Joint
# @group Joints
# @icon joint
# @needs physics_body
# A shoulder, a hip or a neck: turns in all directions, but only so far.
class PartCharacterJoint
  var other = ""                    # What it hangs on. Empty means the world. (object)
  var point = [0.0, 0.5, 0.0]       # Where the joint sits, measured in the size of the object.
  var swing = 45.0                  # Degrees it may bend away from how it is placed. (0 to 175)
  var twist = 20.0                  # Degrees it may turn around itself. (0 to 175)
  var stiff = 1.0                   # How much it brakes. (0 to 20)

  fn start(self, me) then
    var p = own_point(me, self.point)
    var way = [me.x - p[0], me.y - p[1], me.z - p[2]]
    if dot(way, way) < 0.0001 then
      way = axes(me.rx, me.ry, me.rz)[1]
    end
    add_ball(me.rig, rig_of(self.other), p, way, way, deg(self.swing), deg(self.twist), self.stiff)
  end
end
