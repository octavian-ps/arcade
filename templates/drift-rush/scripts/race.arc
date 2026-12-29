# Start lights, laps, positions and the screen texts.
class Race
  var laps = 5                      # Length of the race.
  var state = "ready"               # ready, race, done
  var clock = 0.0
  var lap_start = 0.0
  var best = 0.0
  var record = 0.0
  var cars = []                     # [thing, point, laps, finished as]
  var points = []
  var last_beep = 4
  var place = 1
  var finished = 0
  var rekord_text = ""

  fn start(self, me) then
    for p in find("Track").kids then
      append_list(self.points, [p.x, p.z])
    end
    var n = len_of(self.points)
    append_list(self.cars, [find("Player"), n - 3, -1, 0])
    for r in find_all("Rival") then
      append_list(self.cars, [r, n - 3, -1, 0])
    end
    self.record = load_number("record", 0)
    self.clock = -3.6
  end

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    var n = len_of(self.points)
    if self.state == "ready" then
      var left = to_int(1 - self.clock)
      if left <= 3 then
        show(to_string(left), 50, 40, 22)
        if left < self.last_beep then
          self.last_beep = left
          tone(440, 440, 0.18, 0.4)
        end
      end
      show("W gas   S brake   A D steer   Space drift   Shift boost", 50, 80, 4)
      if self.clock > 0 then
        self.state = "race"
        tone(880, 880, 0.5, 0.5)
      end
      return 0
    end
    if self.clock < 1 then
      show("GO!", 50, 40, 22)
    end
    for c in self.cars then
      self.follow(self, c, n)
    end
    # how many are ahead of the player?
    var mine = self.cars[0]
    if self.state == "race" then
      self.place = 1
      for i in range(1, len_of(self.cars)) then
        var o = self.cars[i]
        if self.way(self, o, n) > self.way(self, mine, n) then
          self.place = self.place + 1
        end
      end
    end
    show_left("Lap " + to_string(clamp(mine[2] + 1, 1, self.laps)) + "/" + to_string(self.laps), 3, 8, 6)
    show_left(["", "1st", "2nd", "3rd", "4th"][self.place], 3, 17, 9)
    show(self.time_text(self, clamp(self.clock - self.lap_start, 0, 9999)), 90, 8, 5)
    if self.best > 0 then
      show("Best " + self.time_text(self, self.best), 90, 14, 3.5)
    end
    if self.record > 0 then
      show("Record " + self.time_text(self, self.record), 90, 19, 3.5)
    end
    if self.state == "done" then
      show(["", "YOU WIN!", "2nd place", "3rd place", "4th place"][self.place], 50, 36, 14)
      show("Best lap " + self.time_text(self, self.best) + self.rekord_text, 50, 48, 5)
      show("Press Enter to race again", 50, 57, 5)
      if key_hit("enter") then
        load_scene("main")
      end
    end
  end

  fn way(self, c, n) then
    var p = self.points[c[1]]
    var q = self.points[next_point(c[1], n)]
    var gone = ((c[0].x - p[0]) ^ 2 + (c[0].z - p[1]) ^ 2) ^ 0.5
    return c[2] * n + c[1] + clamp(gone / 5, 0, 0.99)
  end

  # Moves a car on to the next point once it is closer to it.
  fn follow(self, c, n) then
    var t = c[0]
    for i in range(0, 3) then
      var j = next_point(c[1], n)
      var p = self.points[c[1]]
      var q = self.points[j]
      if (t.x - q[0]) ^ 2 + (t.z - q[1]) ^ 2 < (t.x - p[0]) ^ 2 + (t.z - p[1]) ^ 2 then
        c[1] = j
        if j == 0 then
          c[2] = c[2] + 1
          if t.name == "Player" then
            self.new_lap(self, c)
          end
        end
      end
    end
  end

  fn new_lap(self, c) then
    if c[2] > 0 and self.state == "race" then
      var secs = self.clock - self.lap_start
      if self.best == 0 or secs < self.best then
        self.best = secs
      end
      sound("power")
      if c[2] >= self.laps then
        self.state = "done"
        sound("win")
        if self.record == 0 or self.best < self.record then
          self.rekord_text = "   New record!"
          save_number("record", self.best)
        end
      end
    end
    self.lap_start = self.clock
  end

  fn time_text(self, t) then
    var m = to_int(t / 60)
    var s = to_int(t - m * 60)
    var c = to_int((t - to_int(t)) * 100)
    return to_string(m) + ":" + self.two(self, s) + "." + self.two(self, c)
  end
  fn two(self, n) then
    if n < 10 then
      return "0" + to_string(n)
    end
    return to_string(n)
  end
end
fn next_point(i, n) then
  if i + 1 >= n then
    return 0
  end
  return i + 1
end
