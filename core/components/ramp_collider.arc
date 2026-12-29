# Ramp Collider
# @group Colliders
# @icon ramp
# A wedge to walk, roll or drive up. Fits the Ramp shape.
class PartRampCollider
  var center = [0.0, 0.0, 0.0]    # Moves the collider away from the middle of the object.
  var size = [1.0, 1.0, 1.0]      # 1 is exactly as big as the object.
  var trigger = false             # Things pass through, but scripts notice it.
  var grip = 0.6                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
end
