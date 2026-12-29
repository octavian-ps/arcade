# Spinner
# @group Movement
# @icon rotate
# Turns round and round.
class PartSpinner
  var speed = [0.0, 90.0, 0.0]      # Degrees per second around each axis.
  var running = true                # Switch it with the signals on, off and toggle.

  fn update(self, me, dt) then
    if self.running then
      me.rx = me.rx + self.speed[0] * dt
      me.ry = me.ry + self.speed[1] * dt
      me.rz = me.rz + self.speed[2] * dt
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
