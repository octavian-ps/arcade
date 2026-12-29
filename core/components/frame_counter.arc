# Frame Counter
# @group Screen
# @icon clock
# Shows how many pictures per second the game makes.
class PartFrameCounter
  var x = 94.0                      # Place in percent. (0 to 100)
  var y = 4.0                       # (0 to 100)
  var mean = 0.016

  fn update(self, me, dt) then
    if dt > 0 then
      self.mean = self.mean + (dt / time_scale - self.mean) * 0.05
    end
    show(to_string(to_int(1 / self.mean + 0.5)) + " fps", self.x, self.y, 3)
  end
end
