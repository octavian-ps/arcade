# Pops when it is hit hard, crushed or blown up.
class Goblin
  var tough = 5.5                   # Speed of a hit that is too much.
  var home = 0.0
  var hop = 0.0
  var done = false

  fn start(self, me) then
    self.home = me.y
    self.hop = random(1, 5)
  end
  fn update(self, me, dt) then
    # now and then a nervous hop
    self.hop = self.hop - dt
    if self.hop < 0 and me.on_ground then
      self.hop = random(2, 6)
      me.speed_y = 2.5
    end
    if me.y < self.home - 1.2 or abs(me.rx) > 100 then
      self.pop(self, me)
    end
  end
  fn touch(self, me, other) then
    var hit = (other.speed_x ^ 2 + other.speed_y ^ 2 + other.speed_z ^ 2) ^ 0.5
    if game_time > 1 and hit > self.tough then
      self.pop(self, me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "hurt" then
      self.pop(self, me)
    end
  end
  fn pop(self, me) then
    if not self.done then
      self.done = true
      burst(me.x, me.y, me.z, 30, 7, me.r + 0.2, me.g + 0.2, me.b)
      tone(900, 200, 0.25, 0.5)
      send_to("Game", "popped", 1)
      remove(me)
    end
  end
end
