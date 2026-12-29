# Rain
# @group Weather
# @icon drop
# Rain that follows the camera. One per scene is enough.
class WeatherRain
  var drops = 160.0                 # Drops per second. (10 to 600)
  var wind = [1.0, 0.0, 0.0]        # Direction and strength.
  var running = true                # Switch it with the signals on, off and toggle.
  var due = 0.0

  fn update(self, me, dt) then
    self.due = self.due + self.drops * dt * self.running
    while self.due > 1 then
      self.due = self.due - 1
      var x = camera.x + random(-9, 9)
      var z = camera.z + random(-9, 9)
      bit(x, camera.y + random(3, 7), z, self.wind[0], -16, self.wind[2], 0.6, 0.07, 0.6, 0.75, 0.95, 0, 0)
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
