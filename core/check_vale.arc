# Plays the template Lantern Vale from the title to the end, with the keys a player has. Used by check.sh.
var VALE_EVENT = alloc(64)
fn vale_tap(code) then             # a real key event, so that everybody sees it in the next picture
  call(libc, "memset", [P, P, I, I], [VALE_EVENT, 0, 64])
  call(libc, "memset", [P, P, I, I], [offset(VALE_EVENT, 1), 3, 1])
  put_int(offset(VALE_EVENT, 20), code)
  call(sdl, "SDL_PushEvent", [I, P], [VALE_EVENT])
end
fn vale_click(button) then         # 1 left, 3 right
  call(libc, "memset", [P, P, I, I], [VALE_EVENT, 0, 64])
  put_int(VALE_EVENT, 1025)
  put_int(offset(VALE_EVENT, 16), button + 256 + 65536)
  call(sdl, "SDL_PushEvent", [I, P], [VALE_EVENT])
end
class CheckVale
  var clock = 0.0
  var pause = 0.0
  var stuck = 0.0
  var around = 0.0
  var side = 1
  var answers = null
  var was = [0.0, 0.0]
  var lowest = 1000.0
  var plan = [["title"],
    ["go", 21.5, 18], ["talk", "Maren", [0]], ["lamp", 18.6, 20.8], ["lamp", 24.5, 11.6],
    ["go", 28, 8], ["talk", "Odo", [0, 0]], ["talk", "Odo", [0]], ["quest", "wicks", "active"],
    ["go", 22, 8], ["lamp", 14.3, 4.8], ["go", 14, 7], ["lamp", 7.1, 15.8], ["quest", "lamps", "ready"],
    ["go", 1.5, 12.2], ["talk", "Tam", [0]], ["go", 2, 12.2], ["go", 12, 8], ["go", 20, 16], ["talk", "Maren", [1, 0]],
    ["go", 13.5, 6], ["go", 13.6, -6], ["go", 9.5, -20], ["go", 7.5, -28], ["go", 9, -36], ["go", 20, -40], ["go", 30.5, -40], ["go", 35.6, -41.6], ["chest"],
    ["go", 20, -38], ["go", 9, -36], ["go", 3.5, -46], ["go", 1, -57.5], ["use", "abbey"],
    ["go", 0, 4], ["go", 0, -6], ["go", 0, -13], ["boss"], ["go", 0, -27.6], ["use", ""], ["quest", "flame", "ready"],
    ["go", 0, -14], ["go", 0, 4], ["go", 0, 17.6], ["use", "vale"],
    ["go", 3.5, -46], ["go", 9, -36], ["go", 7.5, -28], ["go", 9.5, -20], ["go", 13.6, -6], ["go", 13.5, 6], ["go", 15.2, 11], ["go", 17.5, 14.5], ["talk", "Maren", []], ["end"]]

  fn keys(self, w, a, s, d, run) then
    held[key_number("w")] = w
    held[key_number("a")] = a
    held[key_number("s")] = s
    held[key_number("d")] = d
    held[key_number("shift")] = run
  end
  fn next(self) then
    share("robot", shared("robot", 0) + 1)
    self.clock = 0.0
    self.stuck = 0.0
    self.answers = null
    self.keys(self, false, false, false, false, false)
  end
  # Holds the keys that lead there, seen from the camera. true when it has arrived.
  fn head(self, p, x, z, near, run) then
    var far = ((x - p.x) ^ 2 + (z - p.z) ^ 2) ^ 0.5
    if far < near then
      self.keys(self, false, false, false, false, false)
      return true
    end
    var a = atan2(p.x - x, p.z - z) - camera.ry * PI / 180
    if self.around > 0 then        # past a rock or a tree
      a = a + 1.3 * self.side
    end
    self.keys(self, cos(a) > 0.38, sin(a) > 0.38, cos(a) < -0.38, sin(a) < -0.38, run)
    return false
  end
  fn enemy(self, p) then           # the nearest one that has seen the player
    var best = null
    var most = 11.0
    for t in find_with("mind") then
      if not lies_down(t) then
        var far = ((t.x - p.x) ^ 2 + (t.z - p.z) ^ 2) ^ 0.5
        if far < most and (mind_state(t) == "chase" or mind_state(t) == "fight") then
          most = far
          best = t
        end
      end
    end
    return best
  end
  fn trade(self) then
    # the game rests while the shop or a chest is open, so all is done in the picture in which it opens
    if page_open("shop") then
      var why = buy("odo", "tonic")
      if why != "" then
        print("FAILED: not sold:", why, has("coin"))
      end
      share("bought", 1)
      close_page("shop")
    end
    if page_open("chest") then
      var things_in = part(find("Watch Chest"), "chest")
      while len_of(things_in.inside) > 0 then
        chest_to_bag(0)
      end
      wear("dawn")
      close_page("chest")
    end
  end
  fn late(self, me, dt) then
    var step = shared("robot", 0)
    var p = find("Player")
    self.clock = self.clock + dt
    self.pause = self.pause - dt
    self.around = self.around - dt
    if p != null and dt > 0 and held[key_number("shift")] then
      if abs(p.x - self.was[0]) + abs(p.z - self.was[1]) < 0.03 then
        self.stuck = self.stuck + dt
        if self.stuck > 0.4 then
          self.stuck = 0.0
          self.around = 0.6
          self.side = 0 - self.side
        end
      end
      self.was = [p.x, p.z]
    end
    if step >= len_of(self.plan) then
      return 0
    end
    var now = self.plan[step]
    if now[0] == "title" then
      if scene_name == "vale" then
        self.next(self)
      elif self.clock > 0.6 and self.pause < 0 then
        self.pause = 5.0
        new_game("vale")
      end
      return 0
    end
    if p == null then
      return 0
    end
    self.trade(self)
    var h = part(p, "health")
    if self.clock > 75 then
      print("VALE stuck at", step, now, round_to(p.x, 0.1), round_to(p.y, 0.1), round_to(p.z, 0.1), scene_name, h.points)
      for t in find_with("mind") then
        print("  ", t.name, mind_state(t), round_to(t.x, 0.1), round_to(t.y, 0.1), round_to(t.z, 0.1), part(t, "health").points)
      end
      quit = true
    end
    if h.points < self.lowest then
      self.lowest = h.points
    end
    if lies_down(p) then
      self.keys(self, false, false, false, false, false)
      if self.pause < 0 then
        print("fell at step", step)
        share("fell", shared("fell", 0) + 1)
        self.pause = 5.0
      end
      return 0
    end
    if h.points < 40 and has("tonic") > 0 then
      use_item("tonic")
    end
    if is_talking() then
      self.keys(self, false, false, false, false, false)
      if self.pause < 0 then
        self.pause = 0.12
        if talk_shown >= len_of(talk_words) and len_of(talk_answers) > 0 then
          talk_next(self.answers[0])
          self.answers = without_place(self.answers, 0)
        else
          talk_next(-1)
        end
        self.trade(self)
      end
      return 0
    end
    var foe = self.enemy(self, p)
    if foe != null and now[0] != "end" then
      var far = ((foe.x - p.x) ^ 2 + (foe.z - p.z) ^ 2) ^ 0.5
      self.clock = self.clock - dt * 0.5
      if part(foe, "mind").strike > 0 and foe.name == "The Snuffer" and far < 5.5 then
        self.head(self, p, p.x * 2 - foe.x, p.z * 2 - foe.z, 0, true)      # away from a big blow
      else
        self.head(self, p, foe.x, foe.z, 1.35, far > 4)
        if far < 2.4 and self.pause < 0 then
          self.pause = 0.2
          if ability_wait(p, "flare") <= 0 then
            vale_tap(113)
          elif ability_wait(p, "smash") <= 0 then
            vale_click(3)
          else
            vale_click(1)
          end
        end
      end
      return 0
    end
    if now[0] == "go" or now[0] == "lamp" then
      var near = 0.8
      if now[0] == "lamp" then
        near = 1.5
      end
      if self.head(self, p, now[1], now[2], near, true) then
        if now[0] == "go" then
          self.next(self)
        elif self.pause < 0 then
          self.pause = 0.3
          for t in find_with("village_lamp") then
            if abs(t.kids[0].x - now[1]) < 0.6 and abs(t.kids[0].z - now[2]) < 0.6 then
              if part(t, "village_lamp").lit then
                self.next(self)
                return 0
              end
            end
          end
          vale_tap(101)
        end
      end
    elif now[0] == "talk" then
      var t = find(now[1])
      if self.answers == null then
        if self.head(self, p, t.x, t.z, 1.7, false) and self.pause < 0 then
          self.pause = 0.4
          if self.clock > 0.5 then
            self.answers = now[2]
            vale_tap(101)
          end
        end
      elif self.pause < -0.4 then
        self.next(self)
      end
    elif now[0] == "quest" then
      if self.clock > 0.5 then
        var state = quest_state(now[1])
        if quest_ready(now[1]) then
          state = "ready"
        end
        if state != now[2] then
          print("FAILED: the quest", now[1], "is", state)
        end
        self.next(self)
      end
    elif now[0] == "chest" then
      if is_worn("dawn") then
        self.next(self)
      elif self.head(self, p, 35.6, -41.8, 0.6, false) and self.pause < 0 then
        self.pause = 1.0
        vale_tap(101)
      end
    elif now[0] == "use" then
      if scene_name == now[1] or (now[1] == "" and self.clock > 1.5) then
        self.next(self)
      elif self.pause < 0 then
        self.pause = 1.0
        vale_tap(101)
      end
    elif now[0] == "boss" then
      var b = find("The Snuffer")
      if b == null then
        self.next(self)
      else
        self.head(self, p, b.x, b.z, 1.5, true)
      end
    elif now[0] == "end" then
      if screen_open("the_end") then
        print("VALE done, level", part(p, "stats").level, "fell", shared("fell", 0), "coins", has("coin"), "bought", shared("bought", 0))
        quit = true
      end
    end
  end
end
