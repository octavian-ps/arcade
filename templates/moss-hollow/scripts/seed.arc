# A light seed to collect.
class Seed
  var got = 0.0
  var home = 0.0

  fn start(self, me) then
    self.home = me.y
  end
  fn update(self, me, dt) then
    me.y = self.home + sin(game_time * 2.5 + me.x) * 0.08
    var p = find("Player")
    if abs(p.x - me.x) < 0.65 and me.y > p.y - 0.3 and me.y < p.y + 1.6 then
      share("seeds", shared("seeds", 0) + 1)
      sound("seed.wav")
      sparkle(me.x, me.y, 9, 1, 0.85, 0.4)
      remove(me)
    end
  end
end
