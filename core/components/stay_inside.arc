# Stay Inside
# @group Movement
# @icon box
# Never leaves a box around the middle of the world.
class PartStayInside
  var low = [-10.0, -5.0, -10.0]    # The smallest x, y and z.
  var high = [10.0, 20.0, 10.0]     # The biggest x, y and z.

  fn late(self, me, dt) then
    me.x = clamp(me.x, self.low[0], self.high[0])
    me.y = clamp(me.y, self.low[1], self.high[1])
    me.z = clamp(me.z, self.low[2], self.high[2])
  end
end
