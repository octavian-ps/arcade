# The guard walks back and forth. Come too close and it hunts you.
class Guard
  var speed = 2.2
  var sees = 5.5
  var home = []
  var way = 1

  fn start(self, me) then
    self.home = [me.x, me.z]
  end

  fn update(self, me, dt) then
    var player = find("Player")
    var hunting = distance(me, player) < self.sees and player.brain.lives > 0 and not player.brain.won
    var tx = self.home[0] + self.way * 5
    var tz = self.home[1]
    var fast = 1.0
    me.glow = 0.0
    if hunting then
      tx = player.x
      tz = player.z
      fast = 1.7
      me.glow = 0.5 + 0.4 * sin(game_time * 20)
    elif abs(me.x - tx) < 0.3 then
      self.way = -self.way
    end
    turn_to(me, tx, tz)
    walk(me, self.speed * fast * dt, 0)
    if me.y < -12 then
      me.x = self.home[0]
      me.y = 2.0
      me.z = self.home[1]
    end
  end

  fn touch(self, me, other) then
    if other.name == "Player" then
      other.brain.hurt(other.brain, other)
    end
  end
end
