# Day And Night
# @group Look
# @icon light
# Moves the sun and changes the sky.
class PartDayNight
  var day_seconds = 60.0            # Length of a whole day.
  var hour = 9.0                    # Time at the start. (0 to 24)
  var day_color = [0.55, 0.72, 0.95]    # Sky by day.
  var night_color = [0.03, 0.04, 0.10]  # Sky by night.
  var bright = 1.0
  var soft = 0.6

  fn start(self, me) then
    self.bright = world.sun
    self.soft = world.ambient
  end
  fn update(self, me, dt) then
    self.hour = self.hour + dt * 24 / clamp(self.day_seconds, 0.1, 1000000)
    if self.hour >= 24 then
      self.hour = self.hour - 24
    end
    var up = sin((self.hour - 6) * PI / 12)
    var day = clamp(up * 3 + 0.3, 0, 1)
    world.sun_height = clamp(up * 75, 4, 80)
    world.sun_turn = self.hour * 15
    world.sun = self.bright * clamp(up * 4, 0, 1)
    world.ambient = self.soft * (0.35 + 0.65 * day)
    var red = clamp(1 - abs(up) * 4, 0, 1) * 0.35
    world.r = self.night_color[0] + (self.day_color[0] - self.night_color[0]) * day + red
    world.g = self.night_color[1] + (self.day_color[1] - self.night_color[1]) * day + red * 0.3
    world.b = self.night_color[2] + (self.day_color[2] - self.night_color[2]) * day
  end
end
