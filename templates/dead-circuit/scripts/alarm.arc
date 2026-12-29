# Starts to flash when the power is back.
class Alarm
  var on = false
  fn start(self, me) then
    me.glow = 0.0
  end
  fn signal(self, me, name, value) then
    if name == "power" then
      self.on = true
    end
  end
  fn update(self, me, dt) then
    if self.on then
      me.glow = 0.5 + 0.5 * sin(game_time * 8.4 + me.x)
    end
  end
end
