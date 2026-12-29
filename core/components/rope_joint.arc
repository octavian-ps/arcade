# Rope Joint
# @group Joints
# @icon joint
# @needs physics_body
# Ties the object to another one with a rope.
class PartRopeJoint
  var other = ""                    # Where the rope is tied to. Empty means the point above the object. (object)
  var length = 3.0                  # Length of the rope.
  var show_rope = true              # Draw it.
  var anchor = null

  fn start(self, me) then
    var b = find(self.other)
    var top = [me.x, me.y + self.length, me.z]
    var g = null
    if b != null then
      top = [b.x, b.y, b.z]
      g = b.rig
    end
    self.anchor = [b, top]
    add_joint("rope", me.rig, g, [me.x, me.y, me.z], top, self.length)
  end
  fn late(self, me, dt) then
    if self.show_rope then
      var p = self.anchor[1]
      if self.anchor[0] != null then
        p = [self.anchor[0].x, self.anchor[0].y, self.anchor[0].z]
      end
      show_line(me.x, me.y, me.z, p[0], p[1], p[2], 0.75, 0.65, 0.5)
    end
  end
end
