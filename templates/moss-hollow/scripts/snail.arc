# Walks to and fro. Jump on it.
class Snail
  var reach = 3.0          # So many metres to both sides.
  var speed = 1.1
  var way = 1
  var home = 0.0
  var flat = 0.0

  fn start(self, me) then
    self.home = me.x
  end
  fn update(self, me, dt) then
    if self.flat > 0 then
      self.flat = self.flat - dt
      part(me, "sprite").alpha = clamp(self.flat * 3, 0, 1)
      if self.flat <= 0 then
        remove(me)
      end
      return 0
    end
    if (me.x - self.home) * self.way > self.reach then
      self.way = 0 - self.way
    end
    me.x = me.x + self.way * self.speed * dt
    face_to(me, self.way)
    var met = meets(me, 0.55, 0.95)
    if met == "stomp" then
      self.flat = 0.9
      play_sprite(me, "flat")
      sound("squash.wav")
      puff(me.x, me.y, 8)
    elif met == "hit" then
      hurt_pip(me.x)
    end
  end
end
