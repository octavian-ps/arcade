# 2D Trail
# @group 2D
# @icon wind
# A ribbon behind something that moves, in the layers of the sprites.
class PartTrail2d
  var color = [1.0, 1.0, 1.0]
  var alpha = 0.7                 # (0 to 1)
  var glow = 1.0                  # Shines by itself. (0 to 3)
  var width = 0.4                 # Metres.
  var end_width = 0.0             # The width at its end, 1 stays as wide. (0 to 1)
  var seconds = 0.4               # How long it is seen.
  var offset_y = 0.0              # So many metres above the middle of the object.
  var layer = "Main"              # (layer)
  var order = -1
  var at_start = true             # Off waits for the signal on.
  var on = true
  var points = []

  fn start(self, me) then
    self.on = self.at_start
    self.points = []
    flat_add(me, self, "trail")
  end
  fn signal(self, me, name, value) then
    self.on = switched(self.on, name)
  end
  fn late(self, me, dt) then
    var left = []
    for p in self.points then
      p[2] = p[2] + dt
      if p[2] < self.seconds then
        append_list(left, p)
      end
    end
    if self.on then
      var n = len_of(left)
      var far = 1.0
      if n > 1 then
        far = (left[n - 2][0] - me.x) ^ 2 + (left[n - 2][1] - me.y - self.offset_y) ^ 2
      end
      if far > 0.004 then
        append_list(left, [me.x, me.y + self.offset_y, 0.0])
      else                         # hardly moved: the last point comes along
        left[n - 1] = [me.x, me.y + self.offset_y, 0.0]
      end
    end
    self.points = left
  end
end
