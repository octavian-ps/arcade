# 2D Layer
# @group 2D
# @icon layers
# Puts a standing tilemap or a Particle Effect into the layers of the sprites, and into the light of 2D lamps.
class PartFlatLayer
  var layer = "Main"              # The layers stand under File > Project Settings > 2D. (layer)
  var order = -10                 # Within its layer: higher numbers cover lower ones.
  var light = "all"               # For tilemaps. All: lamps and mood. (one of: all, mood only, none)
  var normal_map = ""             # For tilemaps: a second picture of the tiles that says how the surface is bent, for lamps. (texture)

  fn start(self, me) then
    flat_add(me, self, "map")
  end
end
