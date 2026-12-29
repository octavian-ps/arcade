# Walks through the template Motion Workshop, to prove its animations do what they should. Used by check.sh.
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
class CheckWorkshop
  var step = 0
  var wait = 0.0
  var seen = []

  fn update(self, me, dt) then
    var p = find("Player")
    var state = anim_state(p)
    if not contains(self.seen, state) then
      append_list(self.seen, state)
    end
    held[key_number("w")] = 0
    if game_time > 60 then
      print("STUCK at step", self.step, p.x, p.y, p.z, state)
      quit_game()
      return 0
    end
    self.wait = self.wait - dt
    if game_time < 6.6 or self.wait > 0 then            # the opening film
      return 0
    end
    var way = [[0, 5.5], [0, 0], [0, -3.4], [3, -8], [3, -14], [5, -14], [9, -14], [-1.6, -20], [-1.6, -21]]
    if self.step == len_of(way) then
      if find("Treasure").y < 1.5 then
        print("FAILED: the treasure did not rise")
      end
      for s in ["Stand", "Walk", "Jump", "Wave"] then
        if not contains(self.seen, s) then
          print("FAILED: never seen in state", s)
        end
      end
      print("WORKSHOP done after", to_int(game_time), "seconds", self.seen)
      quit_game()
      return 0
    end
    if self.step == 1 and find("Door Left").x > -3.5 then
      return 0                                        # waits for the doors
    elif self.step == 5 and find("Lift").y > 0.15 then
      return 0
    elif self.step == 6 and find("Lift").y < 2.38 then
      return 0
    end
    var goal = way[self.step]
    turn_to(p, goal[0], goal[1])
    held[key_number("w")] = 1
    if ((p.x - goal[0]) ^ 2 + (p.z - goal[1]) ^ 2) ^ 0.5 < 0.35 then
      if self.step == 2 then
        tap_key(101)
      elif self.step == 3 then
        tap_key(32)
      elif self.step == 7 then
        tap_key(101)
        self.wait = 2.5
      end
      if self.step == 6 and p.y < 3 then
        print("FAILED: the lift did not carry the player", p.y)
      end
      held[key_number("w")] = 0
      self.step = self.step + 1
    end
  end
end
