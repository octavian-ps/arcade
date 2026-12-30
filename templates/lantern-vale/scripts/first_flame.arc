# The bowl of the First Flame. It can be lit again when the Snuffer is gone.
class FirstFlame
  var lit = false                   # (hidden)
  var glow = 0.0                    # (hidden)

  fn start(self, me) then
    if shared("bright", 0) == 1 then
      self.lit = true
      self.glow = 1.0
      send(find("Great Flame"), "on", 1)
    end
  end
  fn update(self, me, dt) then
    self.glow = towards(self.glow, 0 + self.lit, dt * 0.5)
    var light = find("Flame Light")
    light.sx = self.glow * 1.5 * (1 + 0.08 * sin(game_time * 8) + 0.05 * sin(game_time * 21))
    if not self.lit and dt > 0 and find("The Snuffer") == null then
      if usable(me, 3.2) then
        vale_line("E  Light the First Flame")
        if key_hit("e") then
          self.lit = true
          share("bright", 1)
          send(find("Player"), "light", 1)
          send(find("Great Flame"), "on", 1)
          sound("flame.wav")
          camera_shake(me.x, me.y, me.z, 0.4, 0.8)
          quest_event("signal", "first flame", 1)
          say("Far away, one after the other, the lanterns of the vale begin to shine.", 5)
        end
      end
    end
  end
end
