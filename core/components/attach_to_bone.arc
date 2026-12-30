# Attach to Bone
# @group Animation
# @icon move
# Hangs on a bone of a model: a sword in a hand, a hat on a head. Goes along with every movement.
class PartAttachToBone
  var bone = "hand.R"               # Which bone. The list shows those of the model. (bone)
  var figure = ""                   # Whose bone. Empty finds the model it belongs to. (object)
  var place = "where it is"         # Where it is: keeps its place beside the bone as you built it. (one of: where it is, on the bone)
  var shift = [0.0, 0.0, 0.0]       # Metres away from there. Y goes along the bone.
  var turn = [0.0, 0.0, 0.0]        # Turned by so many degrees.
  var works = true                  # The signals on and off change it. Off: it stays where it is.
  var who = null
  var rests = null
  var away = null

  fn start(self, me) then
    hold_start(self, me)
    limb_add("hold", me, self)
  end
  fn signal(self, me, name, value) then
    limb_signal(self, name)
  end
end
