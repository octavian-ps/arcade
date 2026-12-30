# Tile Collider
# @group Colliders
# @icon grid
# Makes the solid tiles of a tilemap solid. Neighbours become one large box.
class PartTileCollider
  var deep = 1.0                  # Standing maps: how thick the tiles are, in metres.
  var high = 2.0                  # Lying maps: how high the walls of solid tiles are, in metres.
  var ground = true               # Lying maps: every painted tile carries what stands on it.
  var one_way = false             # Standing maps: carries from above, one can jump through it from below.
  var trigger = false             # Things pass through, but scripts notice it.
  var grip = 0.6                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
end
