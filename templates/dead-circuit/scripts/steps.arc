# The player's steps: louder when running, wet in the pump room, and the Lineman hears them.
class Steps
  var way = 0.0
  var last = null
  fn late(self, me, dt) then
    if self.last != null then
      var step = ((me.x - self.last[0]) ^ 2 + (me.z - self.last[1]) ^ 2) ^ 0.5
      self.way = self.way + step
      var fast = step > 3.6 * dt
      if self.way > 0.85 + 0.5 * fast then
        self.way = 0.0
        var loud = 0.35 + 0.45 * fast
        if part(me, "first_person").ducked > 0.5 then
          loud = 0.08
        end
        var kind = "step"
        if me.z > 34.5 and me.x > 10.5 and me.x < 34.5 then
          kind = "wet"
        end
        wav_flat(sound_path(kind + to_string(randint(3) + 1) + ".wav"), loud, false)
      end
    end
    self.last = [me.x, me.z]
  end
end
