# Look with Head
# @group Animation
# @icon eye
# A model with bones turns its head and back to something, whatever else it does.
class PartLookWithHead
  var target = "Player"             # (object)
  var higher = 0.0                  # Looks so many metres above its middle.
  var strength = 1.0                # (0 to 1)
  var back = 0.3                    # How much of it the back does. The rest is neck and head. (0 to 1)
  var most = 80.0                   # Degrees to the side. What is further behind it, it does not look at. (10 to 120)
  var softness = 0.15               # Seconds until it has turned. (0 to 1)
  var works = true                  # The signals on and off change it.
  var figure = ""                   # Whose head. Empty finds the model it belongs to. (object)
  var who = null
  var now = null

  fn start(self, me) then
    limb_add("look", me, self)
  end
  fn signal(self, me, name, value) then
    limb_signal(self, name)
  end
end
