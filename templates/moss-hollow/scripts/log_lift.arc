# A log that floats to and fro and takes Pip along.
class LogLift
  var way_x = 5.0          # Metres to the other end.
  var way_y = 0.0
  var secs = 3.5           # For one way.
  var begin = 0.0          # Part of the way at the start. (0 to 1)
  var home = []

  fn start(self, me) then
    self.home = [me.x, me.y]
  end
  fn update(self, me, dt) then
    var k = 0.5 - 0.5 * cos((game_time / self.secs + self.begin) * 3.14159)
    me.x = self.home[0] + self.way_x * k
    me.y = self.home[1] + self.way_y * k
  end
end
