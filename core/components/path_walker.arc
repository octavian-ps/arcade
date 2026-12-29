# Path Walker
# @group Movement
# @icon joint
# Travels along the children of another object, one after the other.
class PartPathWalker
  var path = ""                     # An object whose children are the points. (object)
  var speed = 3.0                   # Metres per second.
  var turn = true                   # Faces the way it goes.
  var at_the_end = "start again"    # (one of: start again, turn around, stop)
  var points = []
  var next = 0
  var way = 1

  fn start(self, me) then
    var p = find(self.path)
    if p != null then
      for k in p.kids then
        append_list(self.points, [k.x, k.y, k.z])
      end
    end
  end
  fn update(self, me, dt) then
    var count = len_of(self.points)
    if count == 0 or self.next < 0 or self.next >= count then
      return 0
    end
    var p = self.points[self.next]
    var d = [p[0] - me.x, p[1] - me.y, p[2] - me.z]
    var far = (d[0] ^ 2 + d[1] ^ 2 + d[2] ^ 2) ^ 0.5
    var step = self.speed * dt
    if far <= step then
      me.x = p[0]
      me.y = p[1]
      me.z = p[2]
      self.next = self.next + self.way
      if self.next >= count or self.next < 0 then
        if self.at_the_end == "start again" then
          self.next = 0
        elif self.at_the_end == "turn around" then
          self.way = 0 - self.way
          self.next = clamp(self.next + self.way * 2, 0, count - 1)
        end
      end
    else
      me.x = me.x + d[0] / far * step
      me.y = me.y + d[1] / far * step
      me.z = me.z + d[2] / far * step
      if self.turn and abs(d[0]) + abs(d[2]) > 0.05 then
        turn_to(me, p[0], p[2])
      end
    end
  end
end
