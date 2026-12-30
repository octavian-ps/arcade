# Plays the template Moss Hollow to its end with the same keys a player has. Used by check.sh.
var FAKE_KEY = alloc(64)
fn press_key(code) then            # a real key event, so that everybody sees it in the next picture. The robot lets go by itself
  call(libc, "memset", [P, P, I, I], [FAKE_KEY, 0, 64])
  call(libc, "memset", [P, P, I, I], [offset(FAKE_KEY, 1), 3, 1])
  put_int(offset(FAKE_KEY, 20), [code, 1073741824 + code - 128][code > 255])
  call(sdl, "SDL_PushEvent", [I, P], [FAKE_KEY])
end
class CheckMoss
  var at = 0
  var began = false
  var clock = 0.0
  var air = 0.0
  var was = []
  var side = 1
  var died = 0
  var hearts = 3
  var stuck = 0.0
  var way = [["go", 13.2], ["jump", 16], ["go", 20.5], ["jump", 27.5], ["go", 37.8], ["jump", 41], ["go", 44.5], ["jump", 50.5], ["go", 67], ["go", 81.4], ["dash", 90.5], ["go", 95.2], ["jump", 97], ["go", 103], ["go", 110.2], ["bounce", 117.5], ["go", 121.3], ["board", "Drifting Log", 124.6, 0], ["ride", "Drifting Log", 128.9, 0], ["jump", 133.5], ["go", 136.2], ["climb", 25], ["go", 146.8], ["go", 150.5], ["jump", 153.2], ["jump", 157.4], ["go", 166.3], ["board", "Rising Log", 0, 9.4], ["ride", "Rising Log", 0, 10.4], ["board", "Rising Log 2", 0, 9.9], ["ride", "Rising Log 2", 0, 9.7], ["jump", 179], ["go", 189.5], ["fight", 0], ["go", 204.6], ["end", 0]]

  fn press(self, a, d, up) then
    held[key_number("a")] = a
    held[key_number("d")] = d
    held[key_number("space")] = up
  end
  fn head(self, p, x, up) then
    self.press(self, p.x > x + 0.12, p.x < x - 0.12, up)
  end
  fn hit(self, k) then
    press_key(key_number(k))
  end
  fn next(self) then
    self.at = self.at + 1
    self.began = false
    self.clock = 0.0
  end
  fn foe(self, p, near, far) then    # somebody to jump on, or null
    for kind in ["snail", "spitter"] then
      for t in find_with(kind) then
        if part(t, kind).flat <= 0 and t.y - p.y < 0.5 and p.y - t.y < 4 and abs(t.x - p.x) > near and abs(t.x - p.x) < far then
          return t
        end
      end
    end
    return null
  end
  fn update(self, me, dt) then
    var p = find("Player")
    if p == null then                # the title: a click on Play
      if game_time > 0.5 and not self.began then
        self.began = true
        load_scene("hollow")
      end
      return 0
    end
    var h = part(p, "hero")
    if len_of(self.was) == 0 then
      for w in self.way then
        append_list(self.was, null)
      end
    end
    if h.gone then                   # goes on from the place that is nearest to where Pip wakes up
      if self.clock >= 0 then
        self.died = self.died + 1
        print("back from step", self.at, words_of([round_to(p.x, 0.1), round_to(p.y, 0.1)]), h.hearts)
      end
      self.clock = -1.0
      self.press(self, false, false, false)
      return 0
    elif self.clock < 0 then
      var best = 1000000.0
      for i in range(0, self.at + 1) then
        if self.was[i] != null then
          var far = abs(self.was[i][0] - p.x) + abs(self.was[i][1] - p.y)
          if far <= best then
            best = far
            self.at = i
          end
        end
      end
      self.clock = 0.0
      self.began = false
    end
    if game_time > 200 or self.died > 25 then
      print("STUCK at step", self.at, words_of([p.x, p.y]))
      quit_game()
      return 0
    end
    if self.was[self.at] == null then
      self.was[self.at] = [p.x, p.y]
    end
    self.clock = self.clock + dt
    self.air = [self.air + dt, 0.0][p.on_ground != 0]
    var step = self.way[self.at]
    var what = step[0]
    if what == "go" then
      self.head(self, p, step[1], self.air > 0)
      var foe = self.foe(self, p, [0, 1.7][p.on_ground != 0], 3.4)
      if foe != null then
        self.head(self, p, foe.x, true)
        if p.on_ground then
          self.hit(self, "space")
        end
      end
      if p.on_ground and abs(p.speed_x) < 0.1 and self.clock > 0.5 then      # a step in the way
        self.hit(self, "space")
      end
      if abs(p.x - step[1]) < 0.25 and p.on_ground then
        self.next(self)
      end
    elif what == "jump" or what == "dash" or what == "bounce" then
      if not self.began then
        self.head(self, p, step[1], true)
        self.hit(self, "space")
        self.began = true
      else
        self.head(self, p, step[1], p.speed_y > 0)
        if what == "bounce" and p.x > 112 and p.y < 14.8 then
          self.head(self, p, 112, false)
        end
        if what == "dash" and self.clock > 0.45 and self.clock < 0.6 then
          self.hit(self, "shift")
        end
        if p.on_ground and self.clock > 0.3 then
          if abs(p.x - step[1]) < 0.3 then
            self.next(self)
          elif self.clock > 1.5 then       # it stands somewhere else: on foot from here
            while self.way[self.at][0] != "go" then
              self.next(self)
            end
          end
        end
      end
    elif what == "board" then        # waits for a log and jumps onto it
      var l = find(step[1])
      if not self.began then
        self.press(self, false, false, false)
        if (step[2] > 0 and l.x < step[2]) or (step[3] > 0 and l.y < step[3]) then
          self.began = true
          self.clock = 0.0
          self.hit(self, "space")
        end
      else
        self.head(self, p, l.x, p.speed_y > 0)
        if p.on_ground and self.clock > 0.3 then
          self.next(self)
        end
      end
    elif what == "ride" then
      var l = find(step[1])
      self.head(self, p, l.x, false)
      if abs(p.x - l.x) < 0.3 and ((step[2] > 0 and l.x > step[2]) or (step[3] > 0 and l.y > step[3])) then
        self.next(self)
      end
    elif what == "climb" then
      if p.on_ground and p.y > step[1] - 0.2 then
        self.next(self)
      elif p.on_ground then
        self.side = 1
        self.press(self, false, true, true)
        self.hit(self, "space")
      else
        self.press(self, self.side < 0, self.side > 0, true)
        if part(p, "platformer_2d").state == "wall" and p.y < step[1] - 0.3 then
          self.side = 0 - part(p, "platformer_2d").wall
          self.hit(self, "space")
        end
        if p.y > step[1] + 0.1 then
          self.side = 1
        end
      end
    elif what == "fight" then
      self.fight(self, p, find("Old Bramble"))
    elif what == "end" then
      self.press(self, false, false, false)
      if screen_open("the_end") then
        print("MOSS done after", round_to(game_time, 1), "seconds,", shared("seeds", 0), "seeds,", self.died, "times back")
        quit_game()
      end
    end
  end
  fn fight(self, p, t) then
    var s = part(t, "toad")
    if s.state == "over" then
      self.next(self)
      return 0
    end
    var far = t.x - p.x
    var out = [-1, 1][far < 0]               # the way that leads away from him
    var room = [p.x - 187.5, 201.8 - p.x][out > 0]
    if s.state == "stand" or s.state == "spit" then
      if not p.on_ground then
        self.head(self, p, t.x, p.speed_y > 0)
      elif abs(far) > 3.5 and abs(far) < 4.8 then
        self.head(self, p, t.x, true)
        self.hit(self, "space")
      elif abs(far) >= 4.8 then
        self.head(self, p, t.x, false)
      else
        self.head(self, p, p.x + out * 3, false)
        if room < 0.6 then                   # no room for a run: straight up and onto him
          self.head(self, p, t.x, true)
          self.hit(self, "space")
        end
      end
    elif s.state == "leap" then              # out from under him
      if room < 4 then
        out = 0 - out
      end
      if self.clock > 0.9 then               # once per leap
        self.side = out
        self.clock = 0.0
      end
      self.head(self, p, p.x + self.side * 3, false)
    else
      self.clock = 1.0
      self.head(self, p, p.x + [out, 0][room < 1] * [3, 0][abs(far) > 6], self.air > 0)
    end
  end
end
