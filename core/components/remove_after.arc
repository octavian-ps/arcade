# Remove After
# @group Game
# @icon clock
# Shrinks and disappears after some time.
class PartRemoveAfter
  var seconds = 3.0                 # Life time.
  var shrink = true                 # Gets small at the end.
  var full = null

  fn update(self, me, dt) then
    self.seconds = self.seconds - dt
    if self.seconds <= 0 then
      remove(me)
    elif self.shrink and self.seconds < 0.4 then
      if self.full == null then
        self.full = [me.sx, me.sy, me.sz]
      end
      var k = clamp(self.seconds / 0.4, 0.05, 1)
      me.sx = self.full[0] * k
      me.sy = self.full[1] * k
      me.sz = self.full[2] * k
    end
  end
end
