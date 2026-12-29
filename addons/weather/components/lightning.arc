# Lightning
# @group Weather
# @icon burst
# Flashes the whole sky now and then, thunder follows.
class WeatherLightning
  var every = 7.0                   # Seconds between two flashes, more or less.
  var strength = 2.5                # Brightness of the flash. (0.5 to 5)
  var wait = 2.0
  var flash = 0.0
  var thunder = -1.0
  var usual = 0.0

  fn start(self, me) then
    self.usual = world.ambient
  end
  fn update(self, me, dt) then
    self.wait = self.wait - dt
    if self.wait < 0 then
      self.wait = self.every * random(0.4, 1.6)
      self.flash = 1.0
      self.thunder = random(0.4, 1.5)
    end
    if self.flash > 0 then
      self.flash = self.flash - dt * 3
      world.ambient = self.usual + self.strength * clamp(self.flash, 0, 1) * (0.6 + 0.4 * sin(self.flash * 40))
    end
    if self.thunder > 0 then
      self.thunder = self.thunder - dt
      if self.thunder <= 0 then
        sound("boom")
      end
    end
  end
end
