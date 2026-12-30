# Light Blocker
# @group 2D
# @icon eye
# Throws shadows in the light of 2D lamps. On a tilemap all solid tiles do.
class PartLightBlocker
  var shape = "auto"              # Auto: the solid tiles, the Collider 2D, or a box around the sprite. (one of: auto, box, circle, outline)

  fn start(self, me) then
    flat_add(me, self, "wall")
  end
end
