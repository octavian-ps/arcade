# The heart of the hollow. When Pip touches it, it opens and the wood wakes up.
class Bloom
  var clock = -1.0
  fn update(self, me, dt) then
    var p = find("Player")
    if self.clock < 0 then
      if abs(p.x - me.x) < 1.3 and abs(p.y - me.y) < 2 then
        self.clock = 0.0
        play_sprite(me, "open")
        sound("bloom.wav")
        part(p, "platformer_2d").works = false
        part(p, "sprite_states").busy = 100.0
        play_sprite(p, "cheer")
        for k in me.kids then
          send(k, "on", 0)
        end
        share("won", 1)
      end
      return 0
    end
    self.clock = self.clock + dt
    var m = part(find("Mood"), "mood_2d")
    var k = clamp(self.clock / 3, 0, 1)
    m.strength = 0.62 + 0.38 * k
    m.color = [0.55 + 0.45 * k, 0.72 + 0.23 * k, 0.8 - 0.02 * k]
    if random(0, 1) < dt * 14 then
      sparkle(me.x + random(-5, 5), me.y + random(1, 6), 3, 1, 0.8, 0.9)
    end
    if self.clock > 4 and not screen_open("the_end") then
      ui_set("found", to_string(shared("seeds", 0)) + " of " + to_string(shared("seeds all", 0)))
      ui_set("naps", shared("fell", 0))
      show_screen("the_end")
      grab_mouse(false)
    end
  end
end
