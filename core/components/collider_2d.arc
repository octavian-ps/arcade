# Collider 2D
# @group Colliders
# @icon box
# Makes an object of a 2D game solid. It is as large as its sprite. With a Physics Body it stays in the plane and only turns around Z.
class PartCollider2d
  var shape = "box"               # Outline follows the sprite. The slopes are triangles that rise to the right or fall to the right. (one of: box, circle, capsule, outline, slope up, slope down)
  var width = 0.0                 # Metres. 0 is as wide as the sprite.
  var height = 0.0                # Metres, from the bottom of the sprite. 0 is as high as the sprite.
  var center = [0.0, 0.0, 0.0]    # Moves the collider away from there.
  var one_way = false             # A platform: carries from above, one can jump through it from below.
  var trigger = false             # Things pass through, but scripts notice it.
  var grip = 0.6                  # Friction: 0 is ice, 1 is rubber. (0 to 1)
  var bounce = 0.0                # 0 lands dead, 1 bounces forever. (0 to 1)
end
