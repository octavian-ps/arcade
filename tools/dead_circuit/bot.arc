# Plays Dead Circuit by itself, to prove it can be won. test.sh puts it into a copy of the template.
class Bot
  var way = []
  var at = null
  var clock = 0.0
  var log = 0.0
  var stuck = 0.0
  var was = [0.0, 0.0, 0.0]        # where it stood, and since when
  var shots = 0
  var slow = 0.0
  var last = 0.0

  fn press(self, k) then
    append_list(fresh, key_number(k))
  end
  fn update(self, me, dt) then
    var d = find("Director").brain
    var p = find("Player")
    var man = find("Lineman")
    self.clock = self.clock + dt
    if self.last > 0 and self.clock > 2 then
      self.slow = clamp(perf_counter() - self.last, self.slow, 9)
    end
    self.last = perf_counter()
    var her = find("Weeper")
    man.brain.catches = getenv("BOT") == "die"
    her.brain.catches = getenv("BOT") == "weep" or getenv("BOT") == "hide"
    for k in ["w", "a", "d", "shift"] then
      held[key_number(k)] = 0
    end
    if d.state == "title" then
      if self.clock > 1 then
        self.press(self, "enter")
      end
      return 0
    end
    if d.state == "won" or d.state == "dead" then
      if d.clock > 5 or (d.state == "dead" and d.clock > 0.6 and getenv("BOT_SHOT") != "") then
        print(d.state, "after", to_int(self.clock), "seconds with", d.fuses, "fuses, slowest picture", to_int(self.slow * 1000), "ms")
        if getenv("BOT_SHOT") != "" then
          draw_game()
          screenshot(getenv("BOT_SHOT"))
        end
        quit = true
      end
      return 0
    end
    if self.clock > 240 then
      print("STUCK", p.x, p.z, self.at)
      quit = true
      return 0
    end
    if getenv("BOT") == "hide" and her.brain.mode != "weep" and her.brain.mode != "away" then     # light off and run
      var torch = part(find("Torch"), "flashlight")
      if torch.lit then
        torch.lit = false
        self.way = far_place(p.x, p.z, 14)
        self.way = find_path(p.x, p.z, self.way[0], self.way[1])
        self.at = "ran"
      end
      while len_of(self.way) > 1 and ((self.way[0][0] - p.x) ^ 2 + (self.way[0][1] - p.z) ^ 2) ^ 0.5 < 0.5 then
        var rest = []
        for i in range(1, len_of(self.way)) then
          append_list(rest, self.way[i])
        end
        self.way = rest
      end
      turn_to(p, self.way[0][0], self.way[0][1])
      held[key_number("w")] = 1
      held[key_number("shift")] = 1
      return 0
    elif getenv("BOT") == "hide" and self.at == "ran" then
      print("escaped after", to_int(self.clock), "seconds")
      quit = true
      return 0
    end
    if (getenv("BOT") == "weep" or getenv("BOT") == "hide") and her.brain.mode != "away" then     # walks up to her and shines the light on her
      var to_her = ((her.x - p.x) ^ 2 + (her.z - p.z) ^ 2) ^ 0.5
      if self.clock > self.log then
        self.log = self.clock + 3
        print(to_int(self.clock), "weeper", her.brain.mode, to_int(to_her), "anger", her.brain.anger, "torch", find("Torch").sx > 0)
      end
      if self.clock > self.stuck then
        self.stuck = self.clock + 1
        self.way = find_path(p.x, p.z, her.x, her.z)
      end
      if to_her < 6 and can_see(p, 0.7, her, 1.0) == 1 then
        turn_to(p, her.x, her.z)
      elif len_of(self.way) > 0 then
        if ((self.way[0][0] - p.x) ^ 2 + (self.way[0][1] - p.z) ^ 2) ^ 0.5 < 0.5 then
          self.stuck = 0.0
        end
        turn_to(p, self.way[0][0], self.way[0][1])
        held[key_number("w")] = 1
      end
      return 0
    end
    # where to
    var goal = null
    var near = 999.0
    if d.fuses < d.needed then
      for f in find_all("Fuse") then
        var far = distance(f, p)
        if self.at != null and same(f, self.at) then      # stays with its choice: two can be equally far away
          far = far - 5
        end
        if far < near then
          near = far
          goal = f
        end
      end
    elif d.state == "play" then
      goal = find("Lever")
    else
      goal = find("Lift")
    end
    if goal == null then
      print("NO GOAL")
      quit = true
      return 0
    end
    near = ((goal.x - p.x) ^ 2 + (goal.z - p.z) ^ 2) ^ 0.5
    if self.clock > self.log then
      self.log = self.clock + 15
      
      print(to_int(self.clock), d.state, "fuses", d.fuses, "at", to_int(p.x), to_int(p.z), "lineman", man.brain.mode, to_int(man.brain.near), to_int(man.x), to_int(man.z))
    end
    if getenv("BOT") == "die" and d.fuses > 0 then
      return 0
    end
    if self.at == null then
      self.at = goal
    end
    if not same(self.at, goal) or self.clock > self.stuck then
      self.at = goal
      self.stuck = self.clock + 1.5
      self.way = find_path(p.x, p.z, goal.x, goal.z)
      if goal.name == "Lift" then
        self.way = find_path(p.x, p.z, 21, 21.3)
      end
    end
    var walk_part = part(p, "first_person")
    if near < 1.6 and goal.name != "Lift" then
      turn_to(p, goal.x, goal.z)
      walk_part.look_up = atan2(goal.y - camera.y, near) * 180 / PI
      self.press(self, "e")
      return 0
    end
    walk_part.look_up = 0.0
    if goal.name == "Lift" then
      if find("Lift").brain.open < 0.9 and near < 5.5 then
        return 0
      elif near < 6 then
        self.way = [[21, 16.8]]
      end
    end
    while len_of(self.way) > 1 then
      if ((self.way[0][0] - p.x) ^ 2 + (self.way[0][1] - p.z) ^ 2) ^ 0.5 > 0.5 then
        break
      end
      var rest = []
      for i in range(1, len_of(self.way)) then
        append_list(rest, self.way[i])
      end
      self.way = rest
    end
    if len_of(self.way) > 0 then
      turn_to(p, self.way[0][0], self.way[0][1])
      held[key_number("w")] = 1
      held[key_number("shift")] = 1
    end
    # caught on a corner: one step aside
    if ((p.x - self.was[0]) ^ 2 + (p.z - self.was[1]) ^ 2) ^ 0.5 > 0.4 then
      self.was = [p.x, p.z, self.clock]
    elif self.clock - self.was[2] > 3 then
      self.was[2] = self.clock
    elif self.clock - self.was[2] > 2 then
      held[key_number(["a", "d"][to_int(self.clock / 3) == 2 * to_int(self.clock / 6)])] = 1
    end
  end
end
