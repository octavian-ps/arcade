# Sprite
# @group 2D
# @icon picture
# Shows a picture, or a part of one that was cut in the Sprites panel. Sprites lie in layers, and Scale makes them larger.
class PartSprite
  var picture = ""                # A picture, or a file from the Sprites panel. (sprite)
  var part = "0"                  # The number or the name of a part, when the picture is cut.
  var pixels = 32.0               # Pixels of the picture for one metre. A cut picture brings its own number.
  var pivot = "middle"            # The place of the picture that lies on the object. Bottom is good for figures. (one of: middle, bottom, top, left, right, lower left)
  var flip_x = false              # Mirrored left and right.
  var flip_y = false              # Upside down.
  var color = [1.0, 1.0, 1.0]     # Colours the picture. White changes nothing.
  var alpha = 1.0                 # 0 is invisible. (0 to 1)
  var layer = "Main"              # The layers stand under File > Project Settings > 2D. (layer)
  var order = 0                   # Within its layer: higher numbers cover lower ones.
  var light = "all"               # All: lamps and mood. Mood only is good for what lies far away. None always looks as it was painted. (one of: all, mood only, none)
  var glow = 0.0                  # Shines by itself. 1 is as bright as painted, also in the dark. (0 to 3)
  var normal_map = ""             # A second picture that says how the surface is bent, for lamps. (texture)
  var repeat_x = 1.0              # So many copies side by side.
  var repeat_y = 1.0              # And on top of each other.
  var flash = 0.0                 # 1 is completely white, for a hit. Scripts change it. (hidden)

  fn start(self, me) then
    flat_add(me, self, "sprite")
  end
end
