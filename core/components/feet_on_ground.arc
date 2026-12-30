# Feet on Ground
# @group Animation
# @icon down
# The feet of a model with bones stand on stairs, slopes and stones, instead of in them or above them.
class PartFeetOnGround
  var step = 0.45                   # The highest step in metres, up and down. (0.05 to 1)
  var strength = 1.0                # (0 to 1)
  var softness = 0.07               # Seconds until a foot has found its place. (0 to 0.5)
  var works = true                  # The signals on and off change it.
  var figure = ""                   # Whose feet. Empty finds the model it belongs to. (object)
  var who = null
  var now = null
  var rests = null

  fn start(self, me) then
    limb_add("feet", me, self)
  end
  fn signal(self, me, name, value) then
    limb_signal(self, name)
  end
end
