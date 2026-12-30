# Reach
# @group Animation
# @icon hand
# A hand of a model with bones goes to a place: a door handle, a steering wheel, the front of a rifle.
class PartReach
  var hand = "right"                # (one of: right, left)
  var target = ""                   # An empty object is a good target. (object)
  var strength = 1.0                # (0 to 1)
  var within = 0.0                  # Only when it is so close to the shoulder, in metres. 0 is always.
  var point = false                 # The fingers point where the target looks.
  var softness = 0.12               # Seconds until the hand is there. (0 to 1)
  var works = true                  # The signals on and off change it.
  var figure = ""                   # Whose hand. Empty finds the model it belongs to. (object)
  var who = null
  var now = 0.0

  fn start(self, me) then
    limb_add("reach", me, self)
  end
  fn signal(self, me, name, value) then
    limb_signal(self, name)
  end
end
