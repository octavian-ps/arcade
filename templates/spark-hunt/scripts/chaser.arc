# The camera flies softly behind the player.
class Chaser
  var target = null
  var distance_back = 6.5
  var height = 3.2

  fn start(self, me) then
    self.target = find("Player")
  end

  fn update(self, me, dt) then
    var p = self.target
    var turn = p.ry * PI / 180
    var soft = clamp(dt * 8, 0, 1)
    me.x = me.x + (p.x + sin(turn) * self.distance_back - me.x) * soft
    me.y = me.y + (p.y + self.height - me.y) * soft
    me.z = me.z + (p.z + cos(turn) * self.distance_back - me.z) * soft
    turn_to(me, p.x, p.z)
    me.rx = -18
  end
end
