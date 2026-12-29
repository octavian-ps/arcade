# Plays the template Block Quest to its end, to prove that a game made only of blocks works. Used by check.sh.
var FAKE_KEY = alloc(64)
fn tap_key(letter) then          # a real key event, so that every component sees it in the next picture
  for up in [0, 1] then
    call(libc, "memset", [P, P, I, I], [FAKE_KEY, 0, 64])
    call(libc, "memset", [P, P, I, I], [FAKE_KEY, up, 1])
    call(libc, "memset", [P, P, I, I], [offset(FAKE_KEY, 1), 3, 1])
    call(libc, "memset", [P, P, I, I], [offset(FAKE_KEY, 20), letter, 1])
    call(sdl, "SDL_PushEvent", [I, P], [FAKE_KEY])
  end
end
fn place(p, x, y, z) then
  p.x = x
  p.y = y
  p.z = z
end
class CheckQuest
  var step = 0
  var wait = 1.0
  var coin = 0
  fn next(self, secs) then
    self.step = self.step + 1
    self.wait = secs
  end
  fn update(self, me, dt) then
    var p = find("Player")
    if game_time > 80 or p == null then
      print("STUCK at step", self.step, shared("score", 0), has("Key"))
      quit_game()
      return 0
    end
    part(p, "health").points = 100.0
    self.wait = self.wait - dt
    if self.wait > 0 then
      return 0
    end
    var giant = find("Giant")
    if self.step == 0 then
      place(p, -4, 1.0, 9.6)
      turn_to(p, -4, 8)
      self.next(self, 0.3)
    elif self.step == 1 then
      tap_key(101)
      self.next(self, 10)
    elif self.step == 2 then     # the coins
      if not shared("talked", false) then
        print("FAILED: the old man did not finish")
      end
      var c = find("Coin")
      if c == null or shared("score", 0) >= 6 then
        self.next(self, 0.1)
      else
        place(p, c.x, c.y + 0.4, c.z)
        self.wait = 0.2
      end
    elif self.step == 3 then
      place(p, 7, 1.0, 9)
      turn_to(p, 7, 7)
      self.next(self, 0.3)
    elif self.step == 4 then
      tap_key(101)
      self.next(self, 0.5)
    elif self.step == 5 then
      if has("Key") != 1 then
        print("FAILED: no key was sold, points:", shared("score", 0))
      end
      place(p, 0, 1.0, -7)
      turn_to(p, 0, -9)
      self.next(self, 0.3)
    elif self.step == 6 then
      tap_key(101)
      self.next(self, 1.5)
    elif self.step == 7 then
      if find("Tower Door").y < 4 then
        print("FAILED: the door did not open", find("Tower Door").y)
      end
      place(p, 0, 1.0, -11)
      self.next(self, 3)
    elif giant != null then      # balls until the giant falls
      turn_to(p, giant.x, giant.z)
      spawn_ahead("Ball", p, 1.1, 20)
      self.wait = 0.35
    elif self.step == 8 then
      self.next(self, 0.5)
    else
      print("QUEST done after", to_int(game_time), "seconds:", part(find("Rules"), "quest").task)
      quit_game()
    end
  end
end
