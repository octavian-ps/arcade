# Door
# @group Game
# @icon door
# Slides open on a signal, or once enough things were collected.
class PartDoor
  var way = [0.0, 3.2, 0.0]         # How far it moves when it opens.
  var seconds = 1.0                 # Time to open.
  var needs = 0                     # Opens after this many add signals. 0 waits for on.
  var open = false                  # Open at the start.
  var closes_after = 0.0            # Closes by itself. 0 stays open.
  var part_open = 0.0
  var got = 0
  var home = null
  var clock = 0.0

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
  end
  fn signal(self, me, name, value) then
    var before = self.open
    self.open = switched(self.open, name)
    if name == "add" then
      self.got = self.got + value
      if self.needs > 0 and self.got >= self.needs then
        self.open = true
      end
    end
    if self.open != before then
      sound("door")
      self.clock = 0.0
    end
  end
  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.open and self.closes_after > 0 and self.clock > self.closes_after then
      self.open = false
    end
    var goal = 0.0
    if self.open then
      goal = 1.0
    end
    self.part_open = self.part_open + clamp(goal - self.part_open, 0 - dt / clamp(self.seconds, 0.01, 100000), dt / clamp(self.seconds, 0.01, 100000))
    me.x = self.home[0] + self.way[0] * self.part_open
    me.y = self.home[1] + self.way[1] * self.part_open
    me.z = self.home[2] + self.way[2] * self.part_open
  end
end
