# The lever of the main breaker, next to the lift.
class Breaker
  var pulled = false
  fn update(self, me, dt) then
    if self.pulled then
      me.rz = towards(me.rz, 50, 260 * dt)
      return 0
    end
    if dt > 0 then
      if can_use(me, 2.3) then
        var d = find("Director").brain
        var in_place = find_all("Fuse in the breaker")
        for i in range(0, len_of(in_place)) then
          if i < d.fuses and not in_place[i].visible then
            in_place[i].visible = 1
            sound("fuse.wav")
          end
        end
        var missing = d.needed - d.fuses
        if missing > 1 then
          show("The breaker needs " + to_string(missing) + " more fuses", 50, 62, 3.6)
        elif missing == 1 then
          show("The breaker needs one more fuse", 50, 62, 3.6)
        else
          show("E  Pull the lever", 50, 62, 3.6)
          if key_hit("e") then
            self.pulled = true
            send_to("Director", "power", 1)
          end
        end
      end
    end
  end
end
