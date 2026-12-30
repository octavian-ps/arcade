# Camera Brain
# @group Camera
# @icon camera
# Says how the real camera flies from one Virtual Camera to the next. Put it on the camera. Without it the flight is soft and takes one second.
class PartCameraBrain
  var blend_time = 1.0              # Seconds.
  var curve = "soft"                # Soft begins and ends slowly, cut jumps. (one of: soft, even, cut)

  fn start(self, me) then
    if me.shape == "camera" then
      camera = me
      vcam_eye = me.id
    end
    vcam_secs = self.blend_time
    vcam_curve = self.curve
  end
end
