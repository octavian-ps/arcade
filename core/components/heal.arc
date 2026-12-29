# Heal
# @group Game
# @icon heart
# Gives back health when touched, then disappears.
class PartHeal
  var amount = 50.0                 # Health points given.
  var comes_back = 0.0              # Seconds until it is there again. 0 never.
  var away = 0.0

  fn touch(self, me, other) then
    if part(other, "health") != null and self.away <= 0 then
      send(other, "heal", self.amount)
      sound("power")
      burst(me.x, me.y, me.z, 12, 4, 0.3, 1, 0.4)
      if self.comes_back > 0 then
        self.away = self.comes_back
        me.visible = 0
      else
        remove(me)
      end
    end
  end
  fn update(self, me, dt) then
    if self.away > 0 then
      self.away = self.away - dt
      if self.away <= 0 then
        me.visible = 1
      end
    end
  end
end
