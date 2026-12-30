# Dark Area
# @group 2D
# @icon moon
# Takes the light of the 2D Mood away in a box as large as the Scale of the object, for caves. Lamps still shine in it.
class PartDarkArea
  var darkness = 0.8              # 1 is completely black. (0 to 1)
  var soft = 1.0                  # So many metres its edge is wide.

  fn start(self, me) then
    flat_add(me, self, "dark")
  end
end
