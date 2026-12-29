# The player's extras: drifting fills the boost, grass slows down, a car that is lost comes back.
class Driver
  var boost = 0.4
  var usual = 0.0
  var drift = 0.0
  var hum = 0.0
  var lost = 0.0

  fn start(self, me) then
    self.usual = part(me, "car").top_speed
  end
  fn update(self, me, dt) then
    var car = part(me, "car")
    var race = find("Race").brain
    car.controlled = race.state == "race"
    if race.state == "ready" then
      car.gas = 0.0
      car.turn = 0.0
    elif race.state == "done" then
      car.gas = 0.0
    end
    if race.state != "ready" then
      var p = race.points[race.cars[0][1]]
      var off = ((me.x - p[0]) ^ 2 + (me.z - p[1]) ^ 2) ^ 0.5
      var top = self.usual
      if car.slide > 4 then
        self.boost = clamp(self.boost + car.slide * dt * 0.035, 0, 1)
        self.drift = self.drift + dt
      else
        self.drift = 0.0
      end
      if key("shift") and self.boost > 0 and car.gas > 0 then
        self.boost = clamp(self.boost - dt * 0.4, 0, 1)
        top = self.usual * 1.4
        car.speed = car.speed + 1
        var d = ahead(me)
        me.speed_x = me.speed_x + d[0] * 18 * dt
        me.speed_z = me.speed_z + d[2] * 18 * dt
        for side in [-0.5, 0.5] then
          bit(me.x - d[0] * 2 - d[2] * side, me.y + 0.1, me.z - d[2] * 2 + d[0] * side, d[0] * -5, 0.3, d[2] * -5, 0.25, 0.5, 0.3, 0.75, 1, 0, 1)
        end
        shake = clamp(shake + dt * 0.8, 0, 0.12)
      end
      if off > 7 then
        top = self.usual * 0.45
        self.lost = self.lost + dt * (off > 16)
        if random(0, 1) < dt * 20 and abs(car.speed) > 3 then
          bit(me.x, 0.3, me.z, random(-1, 1), random(1, 2), random(-1, 1), 0.6, 0.6, 0.55, 0.45, 0.3, 0, 0)
        end
      else
        self.lost = 0.0
      end
      car.top_speed = car.top_speed + (top - car.top_speed) * clamp(dt * 4, 0, 1)
      if key_hit("r") or self.lost > 5 or me.y < -3 then
        self.lost = 0.0
        var q = race.points[next_point(race.cars[0][1], len_of(race.points))]
        me.x = p[0]
        me.y = 0.6
        me.z = p[1]
        me.speed_x = 0.0
        me.speed_z = 0.0
        turn_to(me, q[0], q[1])
      end
      show_color(0.3, 0.8, 1)
      show_bar(36, 92, 28, 2.4, self.boost)
      show_color(1, 1, 1)
      if self.drift > 0.5 then
        show("DRIFT " + num(round_to(self.drift, 0.1)), 50, 84, 5)
      end
      show(to_string(to_int(abs(car.speed) * 8)) + " km/h", 88, 93, 6)
    end
    camera.sx = 1.1 + clamp(car.speed / 60, 0, 0.35)
    # a simple motor
    self.hum = self.hum - dt
    if self.hum < 0 then
      self.hum = 0.09
      tone(55 + abs(car.speed) * 5, 58 + abs(car.speed) * 5, 0.1, 0.10)
    end
  end
end
