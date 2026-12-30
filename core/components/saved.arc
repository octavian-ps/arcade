# Saved
# @group Game
# @icon save
# Says what belongs into a saved game. Without any Saved in a scene the whole scene is saved.
class PartSaved
  var what = "this object"          # (one of: this object, with its children, the whole scene)
  var remember = true               # Who leaves the scene and comes back finds it as it was.
  var goes_along = false            # The values of its components, such as Health and Stats, go along into the next scene.
end
