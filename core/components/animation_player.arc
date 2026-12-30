# Animation Player
# @group Look
# @icon person
# Plays a movement of an animated model from Blender. The signal play with a name changes it.
class PartAnimationPlayer
  var movement = "walk"             # The name of the movement in Blender.
  var speed = 1.0                   # 1 is as made, 2 is twice as fast.
  var with_steps = 0.0              # Metres one round covers. Plays as fast as the object moves. 0 ignores that.
  var carries = false               # A movement of a model with bones moves the object, as far as it walks in Blender.
  var last = null

  fn signal(self, me, name, value) then
    if name == "play" then
      self.movement = value
    end
  end
  fn late(self, me, dt) then
    var v = self.speed
    if self.with_steps > 0 and self.last != null and dt > 0 and me.model != null then
      var way = ((me.x - self.last[0]) ^ 2 + (me.z - self.last[1]) ^ 2) ^ 0.5 / dt
      for m in me.model.moves then
        if m[0] == self.movement then
          v = way / self.with_steps * m[2] / m[3]
        end
      end
    end
    self.last = [me.x, me.z]
    animate_along(me, self.carries, null)
    animate(me, self.movement, v)
  end
end
