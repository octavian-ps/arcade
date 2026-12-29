# Gravity Zone
# @group Physics
# @icon arrow
# Changes gravity for bodies near this object: moon, space or upside down.
class PartGravityZone
  var gravity = 0.15                # 1 is normal, 0 is weightless, -1 is upside down.
  var reach = 6.0                   # How far it works.

  fn update(self, me, dt) then
    for g in rigs then
      if distance(me, g.t) < self.reach then
        wake_rig(g)
        g.t.speed_y = g.t.speed_y + world.gravity * (g.pull - self.gravity) * dt
      end
    end
  end
end
