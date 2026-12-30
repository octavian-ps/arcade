# Post Processing Volume
# @group Camera
# @icon film
# Changes the finished picture for a camera inside its box, or everywhere: focus, color, bloom and more. What is not switched on stays as the project settings say.
class PartPostVolume
  var ready_look = "none"           # A finished look. What you switch on below goes over it. (one of: none, cinema, horror, dream, old film, noir, warm evening, cold night, neon)
  var everywhere = true             # Off: only for a camera inside the box.
  var width = 10.0                  # Size of the box in metres, with this object in the middle.
  var height = 5.0                  # Metres.
  var depth = 10.0                  # Metres.
  var blend_distance = 2.0          # Metres around the box in which it fades in.
  var strength = 1.0                # How much of it is seen. (0 to 1)
  var priority = 0.0                # Where several overlap, the highest number has the last word.
  var use_bloom = false             # Bright things shine over their edge.
  var bloom = 0.6                   # (0 to 3)
  var bloom_from = 0.8              # How bright something has to be. (0.1 to 1)
  var use_vignette = false          # Dark corners.
  var vignette = 0.5                # (0 to 1.5)
  var use_grain = false             # Film grain.
  var grain = 0.08                  # (0 to 0.4)
  var use_fringe = false            # Red and blue edges, like a cheap lens.
  var fringe = 0.5                  # (0 to 2)
  var use_focus = false             # Depth of field: only one distance is sharp.
  var focus_distance = 5.0          # Metres from the camera.
  var focus_on = ""                 # Keeps this object sharp instead. (object)
  var focus_range = 2.0             # So many metres are sharp all together.
  var focus_blur = 1.0              # How soft the rest gets. (0 to 3)
  var use_motion_blur = false       # The picture smears when the camera turns fast.
  var motion_blur = 0.5             # (0 to 1)
  var use_color = false             # Everything below.
  var exposure = 0.0                # 1 is twice as bright, -1 half. (-3 to 3)
  var contrast = 1.0                # (0.5 to 2)
  var saturation = 1.0              # 0 is black and white. (0 to 2)
  var temperature = 0.0             # Below 0 cold, above 0 warm. (-1 to 1)
  var green_magenta = 0.0           # Below 0 green, above 0 magenta. (-1 to 1)
  var lift = 0.0                    # Brightness of the dark parts. (-0.3 to 0.3)
  var gamma = 1.0                   # Brightness of the middle. (0.3 to 3)
  var gain = 1.0                    # Brightness of the bright parts. (0 to 3)
  var shadows_color = [1.0, 1.0, 1.0]       # White changes nothing.
  var highlights_color = [1.0, 1.0, 1.0]    # White changes nothing.
end
