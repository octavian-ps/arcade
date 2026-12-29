# Floater
# @group Movement
# @icon move
# Hovers gently up and down.
class PartFloater
  var height = 0.2                  # How far up and down.
  var speed = 2.5                   # How fast.
  var home = 0.0

  fn start(self, me) then
    self.home = me.y
  end
  fn update(self, me, dt) then
    me.y = self.home + sin(game_time * self.speed + me.x + me.z) * self.height
  end
end
