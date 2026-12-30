# Lights up when Pip comes by. From then on he wakes up here, and his hearts are full again.
class Lantern
  var lit = false

  fn update(self, me, dt) then
    var p = find("Player")
    if not self.lit and abs(p.x - me.x) < 1.2 and abs(p.y - me.y) < 2 then
      self.lit = true
      part(me, "sprite").part = "lantern lit"
      for k in me.kids then
        send(k, "on", 0)
      end
      sound("lantern.wav")
      sparkle(me.x + 0.38, me.y + 1.15, 16, 1, 0.8, 0.4)
      part(p, "hero").lantern = [me.x, me.y]
      part(p, "hero").hearts = part(p, "hero").most
    end
  end
end
