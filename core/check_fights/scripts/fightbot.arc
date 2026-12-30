# Tests how a fight looks: blows with a movement and a warning of their own, hits, falling down, and a figure that turns where it walks. Used by check.sh.
var FIGHT_KEY = alloc(64)
fn press_ahead(up) then          # W, held until it is let go
  call(libc, "memset", [P, P, I, I], [FIGHT_KEY, 0, 64])
  call(libc, "memset", [P, P, I, I], [FIGHT_KEY, up, 1])
  call(libc, "memset", [P, P, I, I], [offset(FIGHT_KEY, 1), 3, 1])
  call(libc, "memset", [P, P, I, I], [offset(FIGHT_KEY, 20), 119, 1])
  call(sdl, "SDL_PushEvent", [I, P], [FIGHT_KEY])
end
class Fightbot
  var step = 0
  var clock = 0.0
  var failed = 0
  var saw = ""
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn next(self) then
    self.step = self.step + 1
    self.clock = 0.0
  end
  fn plays(self, t) then
    if t.moves == null then
      return ""
    end
    return t.moves[0]
  end
  fn update(self, me, dt) then
    self.clock = self.clock + dt
    var p = find("Player")
    var b = find("Brute")
    if self.step == 0 then
      for m in b.model.moves then            # the model of the other test has no such movements, so two of them get the names
        if m[0] == "shoot" then
          m[0] = "die"
        elif m[0] == "wave" then
          m[0] = "hit"
        end
      end
      camera.ry = 90.0
      press_ahead(0)
      self.next(self)
    elif self.step == 1 then                 # the camera looks to -x, "ahead" is there too
      if self.clock > 0.6 then
        press_ahead(1)
        self.need(self, p.x < -1.5 and abs(p.z) < 0.3, "it walks where the camera looks: " + to_string(p.x) + " " + to_string(p.z))
        self.need(self, abs(sin((p.ry - 90) * PI / 180)) < 0.05 and cos((p.ry - 90) * PI / 180) > 0, "and turned that way: " + to_string(p.ry))
        p.x = 0.0
        p.z = -10.0
        self.next(self)
      end
    elif self.step == 2 then                 # the brute comes and swings: its own movement, and 0.8 seconds to step aside
      if part(b, "mind").strike > 0 then
        self.need(self, self.plays(self, b) == "duck", "the blow begins with its movement: " + self.plays(self, b))
        self.next(self)
      elif self.clock > 6 then
        self.need(self, false, "the brute never swings: " + mind_state(b))
        self.next(self)
      end
    elif self.step == 3 then
      if part(p, "health").points < 8 then
        self.need(self, self.clock > 0.7, "the warning of the ability counts: " + to_string(self.clock))
        self.next(self)
      elif self.clock > 3 then
        self.need(self, false, "it never hits")
        self.next(self)
      end
    elif self.step == 4 then
      part(b, "mind").strike = 0.0
      hurt(b, 5, "", p)
      if self.failed == 0 and body_can(b, ["hit"]) != "" then
        self.need(self, self.plays(self, b) == "hit", "it flinches: " + self.plays(self, b))
      end
      hurt(p, 50, "", b)
      self.need(self, lies_down(p) and not is_there(p), "the player falls")
      save_game("lying")
      self.need(self, save_wish == null, "nobody saves while lying on the ground")
      self.next(self)
    elif self.step == 5 then
      if self.clock > 0.5 and self.clock < 0.9 then
        self.need(self, lies_down(p), "and lies there")
      elif self.clock > 1.2 then
        self.need(self, not lies_down(p) and part(p, "health").points > 0 and abs(p.z) < 0.5, "then it stands at the beginning again")
        hurt(p, 1, "", null)
        self.need(self, part(p, "health").points < part(p, "health").full, "and can be hurt again")
        hurt(b, 500, "", p)
        self.next(self)
      end
    elif self.step == 6 then
      if self.clock > 0.4 and self.clock < 0.8 then
        self.need(self, b != null, "the brute lies there")
        if b != null then
          self.need(self, self.plays(self, b) == "die" or body_can(b, ["die"]) == "", "it plays its last movement: " + self.plays(self, b))
          self.need(self, not hostile(p, b) or not is_there(b), "nobody fights it")
        end
      elif self.clock > 1.3 then
        self.need(self, b == null, "and is gone after a second")
        print("fights done, problems:", self.failed)
        quit_game()
      end
    end
  end
end
