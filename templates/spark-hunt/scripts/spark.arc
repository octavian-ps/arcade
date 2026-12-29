# A spark floats and can be collected.
class Spark
  var home = 0.0

  fn start(self, me) then
    self.home = me.y
  end

  fn update(self, me, dt) then
    me.ry = me.ry + 120 * dt
    me.y = self.home + 0.15 * sin(game_time * 3 + me.x)
  end

  fn touch(self, me, other) then
    if other.name == "Player" then
      other.brain.sparks = other.brain.sparks + 1
      tone(600 + other.brain.sparks * 80, 1300, 0.25, 0.5)
      remove(me)
    end
  end
end
