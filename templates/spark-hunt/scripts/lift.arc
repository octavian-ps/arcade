# A platform that moves up and down.
class Lift
  var home = 0.0
  var height = 4.2
  var speed = 0.9

  fn start(self, me) then
    self.home = me.y
  end

  fn update(self, me, dt) then
    me.y = self.home + self.height / 2 * (1 - cos(game_time * self.speed))
  end
end
