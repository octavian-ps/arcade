# Parallax
# @group 2D
# @icon wind
# @needs sprite
# A background that follows the camera a little and seems to be far away. When the camera is right in front of it, it stands where you put it.
class PartParallax
  var move_x = 0.5                # 0 stands like the level, 1 goes completely along with the camera, like the sky. Under 0 lies in front. (-1 to 1)
  var move_y = 0.5                # The same for up and down. (-1 to 1)
  var endless_x = true            # The picture repeats to the left and right for ever.
  var endless_y = false           # And upwards and downwards.
  var drift_x = 0.0               # Moves by itself, metres per second. For clouds.
  var drift_y = 0.0
end
