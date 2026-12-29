# Swings a lamp of the concert. Every lamp has a number and is a little behind the one before.
class LightBeam
  var number = 0               # Its place in the row.
  var wide = 30.0              # Degrees to the left and right. (0 to 80)
  var high = 25.0              # Degrees up and down. (0 to 60)

  fn update(self, me, dt) then
    var t = game_time * 0.9
    var part = to_int(game_time / 9)
    var turn = self.number * 0.55
    if part - to_int(part / 2.0) * 2 == 1 then
      turn = 0 - turn * 2
    end
    me.ry = 180 + sin(t + turn) * self.wide
    me.rx = -48 + cos(t * 1.3 + turn) * self.high
  end
end
