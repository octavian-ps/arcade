# Spring Joint
# @group Joints
# @icon joint
# @needs physics_body
# Pulls the object back to a place or to another object, like a rubber band.
class PartSpringJoint
  var other = ""                    # Empty means the place where the object starts. (object)
  var strength = 30.0               # How hard it pulls.
  var damping = 2.0                 # How fast it calms down.
  var show_spring = false           # Draw it.
  var home = null

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
  end
  fn update(self, me, dt) then
    var p = self.home
    var b = find(self.other)
    if b != null then
      p = [b.x, b.y, b.z]
    end
    wake_rig(me.rig)
    var slow = 1 - clamp(self.damping * dt, 0, 1)
    me.speed_x = (me.speed_x + (p[0] - me.x) * self.strength * dt) * slow
    me.speed_y = (me.speed_y + (p[1] - me.y) * self.strength * dt) * slow
    me.speed_z = (me.speed_z + (p[2] - me.z) * self.strength * dt) * slow
    if self.show_spring then
      show_line(me.x, me.y, me.z, p[0], p[1], p[2], 0.9, 0.9, 0.9)
    end
  end
end
