# Pulse
# @group Look
# @icon ball
# Glows brighter and darker.
class PartPulse
  var low = 0.2                     # Weakest glow. (0 to 1)
  var high = 1.0                    # Strongest glow. (0 to 1)
  var speed = 4.0                   # How fast.

  fn update(self, me, dt) then
    me.glow = self.low + (self.high - self.low) * (0.5 + 0.5 * sin(game_time * self.speed))
  end
end
