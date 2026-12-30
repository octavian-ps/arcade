class Burr
  var vx = 0.0
  var vy = 0.0
  var life = 4.0

  fn update(self, me, dt) then
    self.life = self.life - dt
    self.vy = self.vy - 12 * dt
    var h = ray(me.x, me.y, 0, self.vx * dt, self.vy * dt, 0, 0.2 + (self.vx ^ 2 + self.vy ^ 2) ^ 0.5 * dt, me)
    me.x = me.x + self.vx * dt
    me.y = me.y + self.vy * dt
    me.rz = me.rz - self.vx * 90 * dt
    var over = self.life <= 0
    if h != null then
      over = over or h.thing.name == "Ground"
    end
    var p = find("Player")
    if abs(p.x - me.x) < 0.45 and me.y > p.y - 0.1 and me.y < p.y + 1.3 then
      over = hurt_pip(me.x) or over
    end
    if over then
      puff(me.x, me.y, 6)
      remove(me)
    end
  end
end
