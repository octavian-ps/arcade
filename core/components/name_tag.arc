# Name Tag
# @group Look
# @icon text
# Writes a text above the object.
class PartNameTag
  var words = ""                    # Empty shows the name of the object.
  var height = 0.5                  # How far above.
  var size = 3.0                    # Letter height in percent.

  fn late(self, me, dt) then
    var p = on_view(me.x, me.y + abs(me.sy) / 2 + self.height, me.z)
    if p != null then
      var s = self.words
      if s == "" then
        s = me.name
      end
      show(s, p[0], p[1], self.size)
    end
  end
end
