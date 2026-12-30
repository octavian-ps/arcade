# Decal
# @group Look
# @icon brush
# Lays a picture or a pattern onto everything inside its box: cracks, stains, signs on a wall, stripes on the floor.
class PartDecal
  var pattern = "crack"             # Used when there is no Picture. (one of: crack, blood, bullet, dirt, scorch, arrow, stripes, ring, puddle)
  var picture = ""                  # A picture of the project. Its see-through parts stay free. (texture)
  var points = "down"               # Down onto the floor, or forward onto a wall. (one of: down, forward)
  var width = 1.5                   # Metres.
  var height = 1.5                  # Metres.
  var depth = 1.0                   # How far it reaches, half before and half behind the middle.
  var paint_color = [1.0, 1.0, 1.0]       # Times its own color.
  var strength = 1.0                # (0 to 1)
  var glow = 0.0                    # Shines by itself. (0 to 3)
  var shine = 0.1                   # Wet or polished. (0 to 1)
  var steepest = 75.0               # Surfaces turned away by more degrees stay free. (5 to 90)
  var variant = 0.0                 # Another number, another crack or stain.
  var on_moving = false             # Also on figures and other things that move.
end
