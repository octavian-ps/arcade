# Damage
# @group Game
# @icon burst
# Hurts whatever touches it and has Health: spikes, lava, enemies.
class PartDamage
  var amount = 25.0                 # Health points taken.
  var every = 0.8                   # Hurts again after this many seconds of touching. 0 only once.
  var only = ""                     # Only this object. Empty means everything. (object)
  var push = 0.0                    # Throws the victim away.
  var clock = 0.0

  fn touch(self, me, other) then
    self.bite(self, me, other)
    self.clock = 0.0
  end
  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.every > 0 and self.clock > self.every then
      self.clock = 0.0
      for o in me.touching then
        if not o.gone then
          self.bite(self, me, o)
        end
      end
    end
  end
  fn bite(self, me, other) then
    if self.only == "" or other.name == self.only then
      send(other, "hurt", self.amount)
      if self.push > 0 and other.rig != null then
        var far = distance(me, other) + 0.01
        other.speed_x = (other.x - me.x) / far * self.push
        other.speed_z = (other.z - me.z) / far * self.push
        other.speed_y = self.push * 0.5
      end
    end
  end
end
