# Drum Collider
# @group Colliders
# @icon drum
# A cylinder: barrels, pillars, coins and wheels.
class PartDrumCollider
  var center = [0.0, 0.0, 0.0]    # Moves the collider away from the middle of the object.
  var radius = 0.5                # 0.5 is as wide as the object.
  var height = 1.0                # 1 is as tall as the object.
  var trigger = false             # Things pass through, but scripts notice it.
  var grip = 0.6                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
end
