# Capsule Collider
# @group Colliders
# @icon capsule
# A pill: round at both ends. The best form for characters, it glides over small edges.
class PartCapsuleCollider
  var center = [0.0, 0.0, 0.0]    # Moves the collider away from the middle of the object.
  var radius = 0.5                # 0.5 is as wide as the object.
  var height = 1.0                # Full height, 1 is as tall as the object.
  var trigger = false             # Things pass through, but scripts notice it.
  var grip = 0.6                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
end
