# Mover
# @group Movement
# @icon move
# Goes back and forth: lifts, platforms, crushers. Carries whoever stands on it.
class PartMover
  var way = [0.0, 3.0, 0.0]         # How far it goes from where it starts.
  var seconds = 3.0                 # Time for one way.
  var pause = 0.5                   # Rest at both ends.
  var smooth = true                 # Starts and stops softly.
  var running = true                # Switch it with the signals on, off and toggle.
  var clock = 0.0
  var home = null

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
  end
  fn update(self, me, dt) then
    if self.running then
      self.clock = self.clock + dt
    end
    var one = self.seconds + self.pause
    var c = self.clock - to_int(self.clock / (one * 2)) * one * 2
    var part = clamp(c / self.seconds, 0, 1)
    if c > one then
      part = 1 - clamp((c - one) / self.seconds, 0, 1)
    end
    if self.smooth then
      part = part * part * (3 - 2 * part)
    end
    me.x = self.home[0] + self.way[0] * part
    me.y = self.home[1] + self.way[1] * part
    me.z = self.home[2] + self.way[2] * part
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
