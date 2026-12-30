# Roots that close the way. The signals close and open move them.
class Gate
  var high = 5.0
  var shut = false
  var home = 0.0
  fn start(self, me) then
    self.home = me.y
    if not self.shut then
      me.y = self.home + self.high
    end
  end
  fn signal(self, me, name, value) then
    if (name == "close" and not self.shut) or (name == "open" and self.shut) then
      self.shut = name == "close"
      sound_at("gate.wav", me.x, self.home, 0, 1, 40)
    end
  end
  fn update(self, me, dt) then
    me.y = towards(me.y, self.home + [self.high, 0][self.shut], dt * 11)
  end
end
