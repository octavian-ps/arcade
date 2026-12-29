# Ground Collider
# @group Colliders
# @icon grid
# An endless floor at the height of the object. Nothing falls below it.
class PartGroundCollider
  var center = [0.0, 0.0, 0.0]    # Moves the floor up or down.
  var trigger = false             # Things pass through, but scripts notice it.
  var grip = 0.6                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
end
