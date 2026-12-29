# One of the fuses the breaker needs.
class Fuse
  fn update(self, me, dt) then
    me.glow = 0.55 + 0.2 * sin(game_time * 3 + me.x)
    if dt > 0 then
      if can_use(me, 1.9) then
        show("E  Take the fuse", 50, 62, 3.6)
        if key_hit("e") then
          send_to("Director", "fuse", 1)
          remove(me)
        end
      end
    end
  end
end
