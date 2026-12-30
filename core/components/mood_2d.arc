# 2D Mood
# @group 2D
# @icon moon
# The light that is everywhere, for sprites and 2D layers. Make it dark, and lamps begin to matter. One per scene is enough.
class PartMood2d
  var color = [0.45, 0.5, 0.75]
  var strength = 0.6              # (0 to 2)

  fn start(self, me) then
    flat_add(me, self, "mood")
  end
end
