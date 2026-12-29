# Shoots every car forward that drives over it.
class BoostPad
  var push = 11.0                   # Extra speed.

  fn touch(self, me, other) then
    if part(other, "car") != null then
      var d = ahead(me)
      other.speed_x = other.speed_x + d[0] * self.push
      other.speed_z = other.speed_z + d[2] * self.push
      if other.name == "Player" then
        part(other, "driver").boost = clamp(part(other, "driver").boost + 0.25, 0, 1)
        sound("power")
        shake = 0.3
      end
    end
  end
end
