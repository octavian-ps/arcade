# Constant Force
# @group Physics
# @icon arrow
# @needs physics_body
# Pushes the object all the time, like a rocket engine.
class PartConstantForce
  var force = [0.0, 12.0, 0.0]      # Direction and strength.
  var running = true                # Switch it with the signals on, off and toggle.

  fn update(self, me, dt) then
    if self.running then
      shove(me, self.force[0] * dt, self.force[1] * dt, self.force[2] * dt)
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
