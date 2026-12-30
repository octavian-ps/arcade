# Camera Zoom
# @group Camera
# @icon camera
# Zooms in while the right mouse button is held. Put it on the camera.
class PartCameraZoom
  var zoom = 2.5                    # How much closer.
  var speed = 10.0                  # How quickly.
  var usual = 1.0

  fn start(self, me) then
    self.usual = me.sx
  end
  fn late(self, me, dt) then
    var goal = self.usual
    if key("mouse3") then
      goal = self.usual / self.zoom
    end
    me.sx = me.sx + (goal - me.sx) * clamp(self.speed * dt, 0, 1)
  end
end
