# Checkpoint
# @group Game
# @icon star
# Whoever touches it comes back here after falling or dying.
class PartCheckpoint
  var who = "Player"                # (object)
  var reached = false

  fn touch(self, me, other) then
    if other.name == self.who and not self.reached then
      self.reached = true
      me.glow = 0.8
      send(other, "checkpoint", [me.x, me.y + 1, me.z])
      sound("power")
      burst(me.x, me.y + 1, me.z, 16, 4, me.r, me.g, me.b)
    end
  end
end
