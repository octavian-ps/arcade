# Click To Move
# @group Player
# @icon hand
# @needs physics_body capsule_collider
# Walks to the place that is clicked with the mouse. With a NavMesh Agent on the same object it finds its way around walls.
class PartClickToMove
  var speed = 5.0                   # Metres per second.
  var goal = null

  fn start(self, me) then
    part_upright(me)
  end
  fn update(self, me, dt) then
    if mouse_hit() then
      var hit = mouse_ray_hit(200)
      if hit != null then
        if part(me, "nav_agent") != null then
          nav_go(me, hit.x, hit.y, hit.z)       # it knows the way around walls
        else
          self.goal = [hit.x, hit.z]
        end
        burst(hit.x, hit.y + 0.1, hit.z, 6, 2, 0.4, 1, 0.6)
      end
    end
    if self.goal != null then
      turn_to(me, self.goal[0], self.goal[1])
      walk(me, self.speed * dt, 0)
      if ((me.x - self.goal[0]) ^ 2 + (me.z - self.goal[1]) ^ 2) ^ 0.5 < 0.2 then
        self.goal = null
      end
    end
  end
end
