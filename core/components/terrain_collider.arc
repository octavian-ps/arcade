# Terrain Collider
# @group Colliders
# @icon mesh
# Makes a terrain solid, with every hill, tree trunk and boulder on it.
class PartTerrainCollider
  var center = [0.0, 0.0, 0.0]
  var trigger = false
  var grip = 0.8                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
  var solid_plants = true         # Trunks and boulders stop you too.
end
