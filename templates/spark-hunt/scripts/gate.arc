# The gate rises once all sparks are collected.
class Gate
  var home = 0.0
  var open = false

  fn start(self, me) then
    self.home = me.y
  end

  fn update(self, me, dt) then
    var p = find("Player").brain
    if p.sparks >= p.needed and not self.open then
      self.open = true
      tone(120, 480, 0.9, 0.7)
    end
    if self.open then
      me.y = clamp(me.y + 1.6 * dt, self.home, self.home + 3.4)
    end
  end
end
