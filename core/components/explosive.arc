# Explosive
# @group Physics
# @icon burst
# Blows up when it is hit hard, touched or gets the signal explode.
class PartExplosive
  var reach = 5.0                   # How far the blast goes.
  var power = 14.0                  # How hard it throws things.
  var damage = 50.0                 # Taken from the Health of everything near.
  var when = "hit hard"             # What sets it off. (one of: hit hard, touched, only by signal)
  var fuse = 0.0                    # Seconds before it goes off.
  var lit = -1.0

  fn touch(self, me, other) then
    var fast = abs(me.speed_x - other.speed_x) + abs(me.speed_y - other.speed_y) + abs(me.speed_z - other.speed_z)
    if self.lit < 0 and (self.when == "touched" or (self.when == "hit hard" and fast > 7)) and game_time > 0.5 then
      self.lit = self.fuse
    end
  end
  fn signal(self, me, name, value) then
    if (name == "explode" or name == "hurt") and self.lit < 0 then
      self.lit = self.fuse + 0.08
    end
  end
  fn update(self, me, dt) then
    if self.lit >= 0 then
      self.lit = self.lit - dt
      me.glow = 0.5 + 0.5 * sin(game_time * 30)
      if self.lit < 0 then
        var x = me.x
        var y = me.y
        var z = me.z
        remove(me)
        explode(x, y, z, self.reach, self.power)
        burst(x, y, z, 40, self.reach * 2, 1, 0.55, 0.15)
        burst(x, y, z, 14, self.reach, 1, 0.9, 0.5)
        sound("boom")
        shake = clamp(shake + 0.8, 0, 1.5)
        for t in things then
          if t.on and not t.gone then
            var far = distance(me, t)
            if far < self.reach and t.id != me.id then
              send(t, "hurt", self.damage * (1 - far / self.reach * 0.6))
            end
          end
        end
      end
    end
  end
end
