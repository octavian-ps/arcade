# Steers a car along the track.
class Rival
  var lane = 0.0                    # Metres beside the middle of the road.
  var stuck = 0.0

  fn update(self, me, dt) then
    var race = find("Race").brain
    var car = part(me, "car")
    if race.state == "ready" then
      return 0
    end
    var n = len_of(race.points)
    var at = 0
    for c in race.cars then
      if same(c[0], me) then
        at = c[1]
      end
    end
    # look a few points ahead, further when fast
    var look = at
    for i in range(0, 2 + to_int(clamp(car.speed / 11, 0, 2))) then
      look = next_point(look, n)
    end
    var p = race.points[look]
    var q = race.points[next_point(look, n)]
    var long = ((q[0] - p[0]) ^ 2 + (q[1] - p[1]) ^ 2) ^ 0.5
    var gx = p[0] - (q[1] - p[1]) / long * self.lane
    var gz = p[1] + (q[0] - p[0]) / long * self.lane
    var d = ahead(me)
    var wx = gx - me.x
    var wz = gz - me.z
    long = (wx * wx + wz * wz) ^ 0.5 + 0.001
    var side = (d[2] * wx - d[0] * wz) / long
    var front = (d[0] * wx + d[2] * wz) / long
    if front < 0 then
      side = side / (abs(side) + 0.01)
    end
    car.turn = clamp(side * 2.6, -1, 1)
    car.gas = 1.0
    if abs(side) > 0.55 and car.speed > 13 then
      car.gas = -0.4
    end
    # back off after a crash
    if abs(car.speed) < 2 then
      self.stuck = self.stuck + dt
    else
      self.stuck = clamp(self.stuck - dt, 0, 9)
    end
    if self.stuck > 3 then
      self.stuck = 0.0
      me.x = race.points[at][0]
      me.z = race.points[at][1]
      me.y = 0.6
      turn_to(me, gx, gz)
    end
  end
end
