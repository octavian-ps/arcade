# Torn wires that spark now and then.
class Sparks
  var wait = 3.0
  var going = 0.0
  fn update(self, me, dt) then
    self.wait = self.wait - dt
    self.going = self.going - dt
    if self.wait < 0 then
      self.wait = random(4, 11)
      if distance(me, camera) < 15 then
        self.going = 1.2
        sound_at("sparks.wav", me.x, me.y, me.z, 0.7, 15)
      end
    end
    if self.going > 0 and randint(9) == 0 and dt > 0 then
      burst(me.x, me.y + random(-0.4, 0.4), me.z, 9, 3.0, 1, 0.75, 0.4)
    end
  end
end
