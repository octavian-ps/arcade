# Camera Effects
# @group Camera
# @icon camera
# Changes the finished picture: dark corners, film grain, colour and contrast.
class PartCameraEffects
  var corners = 0.6                 # Darkness in the corners. (0 to 1.5)
  var grain = 0.05                  # Film grain. (0 to 0.4)
  var fringe = 0.2                  # Red and blue edges. (0 to 2)
  var colour = 0.9                  # 0 is black and white. (0 to 2)
  var contrast = 1.05               # (0.5 to 2)
  var tint_color = [1.0, 1.0, 1.0]  # Laid over the whole picture.

  fn start(self, me) then
    self.apply(self)
  end
  fn apply(self) then
    var e = screen_effects()
    e.corners = self.corners
    e.grain = self.grain
    e.fringe = self.fringe
    e.colour = self.colour
    e.contrast = self.contrast
    e.tint = self.tint_color
  end
  fn update(self, me, dt) then
    self.apply(self)
  end
end
