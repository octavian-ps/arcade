# Snow
# @group Weather
# @icon star
# Slow flakes that follow the camera.
class WeatherSnow
  var flakes = 70.0                 # Flakes per second. (5 to 200)
  var wind = [0.6, 0.0, 0.2]        # Direction and strength.
  var running = true                # Switch it with the signals on, off and toggle.
  var due = 0.0

  fn update(self, me, dt) then
    self.due = self.due + self.flakes * dt * self.running
    while self.due > 1 then
      self.due = self.due - 1
      bit(camera.x + random(-10, 10), camera.y + random(1, 6), camera.z + random(-10, 10), self.wind[0] + random(-0.4, 0.4), random(-1.8, -1), self.wind[2] + random(-0.4, 0.4), random(3, 5), random(0.05, 0.13), 1, 1, 1, 0, 0)
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
