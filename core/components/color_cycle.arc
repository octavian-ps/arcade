# Color Cycle
# @group Look
# @icon ball
# Fades between two colours.
class PartColorCycle
  var first_color = [1.0, 0.2, 0.4]     # First colour.
  var second_color = [0.2, 0.5, 1.0]    # Second colour.
  var seconds = 2.0                 # Time from one to the other.

  fn update(self, me, dt) then
    var k = 0.5 - 0.5 * cos(game_time * PI / clamp(self.seconds, 0.01, 100000))
    me.r = self.first_color[0] + (self.second_color[0] - self.first_color[0]) * k
    me.g = self.first_color[1] + (self.second_color[1] - self.first_color[1]) * k
    me.b = self.first_color[2] + (self.second_color[2] - self.first_color[2]) * k
  end
end
