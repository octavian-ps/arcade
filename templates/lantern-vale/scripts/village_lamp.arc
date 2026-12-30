# A lantern on a post. The lamplighter lights it with E. Its children are the flame and the light.
class VillageLamp
  var village = true                # Counts for the quest, and waits until Maren has asked for it.
  var reach = 2.2
  var lit = false                   # (hidden)
  var glow = 0.0                    # (hidden)
  var strong = 0.62                 # How bright the light gets.

  fn start(self, me) then
    if scene_name == "main" or shared("bright", 0) == 1 then
      self.lit = true
      self.glow = 1.0
    end
    self.shine(self, me)
  end
  fn shine(self, me) then
    var flame = me.kids[0]
    var light = me.kids[1]
    flame.visible = self.glow > 0.02
    light.sx = self.glow * self.strong * (1 + 0.07 * sin(game_time * 9 + me.x) + 0.05 * sin(game_time * 23.7 + me.z))
  end
  fn update(self, me, dt) then
    if not self.lit and shared("bright", 0) == 1 then       # the First Flame burns again
      self.lit = true
    end
    self.glow = towards(self.glow, 0 + self.lit, dt * 0.8)
    if self.glow > 0 then
      self.shine(self, me)
    end
    if not self.lit and dt > 0 and not is_talking() then
      if not self.village or quest_state("lamps") != "" then
        if usable(me, self.reach) then
          vale_line("E  Light")
          if key_hit("e") then
            self.lit = true
            send(find("Player"), "light", 1)
            sound("lamp.wav")
            play_effect("ember", me.kids[0].x, me.kids[0].y, me.kids[0].z)
            if self.village then
              quest_event("signal", "lamp", 1)
            else
              send(find("Player"), "heal", 25)
            end
          end
        end
      end
    end
  end
end
