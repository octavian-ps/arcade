# World Area
# @group Game
# @icon scene
# A piece of a large world. It is a scene of its own that is loaded while the game runs, when the player comes near, and goes again when the player is far away.
class PartWorldArea
  var scene = ""                    # Its things come here, with the middle of that scene at this object. (scene)
  var width = 100.0                 # Metres. How large the area is, with this object in the middle.
  var depth = 100.0                 # Metres.
  var distance = 80.0               # Metres. It is loaded when the player is nearer to its edge than this.
  var remembers = true              # What was moved, opened, switched or taken there is still like that when the player comes back.
end
