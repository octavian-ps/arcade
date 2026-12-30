# A mushroom that throws Pip high up.
class Bouncer
  var speed = 22.5
  fn update(self, me, dt) then
    var p = find("Player")
    if abs(p.x - me.x) < 1.2 and p.speed_y < -0.5 and p.y < me.y + 1.35 and p.y > me.y + 0.4 then
      part(p, "hero").leap(part(p, "hero"), p, self.speed)
      play_sprite(me, "stand")
      play_sprite(me, "bounce")
      sound("boing.wav")
      puff(me.x, me.y + 1.2, 6)
    end
  end
end
