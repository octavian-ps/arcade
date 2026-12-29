# Crosshair
# @group Screen
# @icon plus
# Shows an aiming mark in the middle of the screen.
class PartCrosshair
  var size = 2.2                    # Size in percent.
  var gap = 0.7                     # Hole in the middle.
  var mark_color = [1.0, 1.0, 1.0]      # Colour.

  fn update(self, me, dt) then
    var k = ui_h / (ui_w + 0.0)
    show_color(self.mark_color[0], self.mark_color[1], self.mark_color[2])
    show_bar(50 - self.size * k, 49.85, (self.size - self.gap) * k, 0.3, 1)
    show_bar(50 + self.gap * k, 49.85, (self.size - self.gap) * k, 0.3, 1)
    show_bar(50 - 0.15 * k, 50 - self.size, 0.3 * k, self.size - self.gap, 1)
    show_bar(50 - 0.15 * k, 50 + self.gap, 0.3 * k, self.size - self.gap, 1)
    show_color(1, 1, 1)
  end
end
