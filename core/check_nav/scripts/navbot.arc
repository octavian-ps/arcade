# Tests walking on the NavMesh: around a wall, up the stairs, over a link, onto a shelf over a ramp. Used by check.sh.
class Navbot
  var got = 0
  var failed = 0
  var tried = false
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn signal(self, me, name, value) then
    self.got = self.got + 1
    var w = find("Walker")
    var goal = [[9, 3.9, -8], [-12, 3.9, 8], [-8, 2.9, -12]][self.got - 1]
    self.need(self, abs(w.x - goal[0]) + abs(w.z - goal[2]) < 0.6 and abs(w.y - goal[1]) < 0.15, "the walker arrives at place " + to_string(self.got) + ", not at " + words_of([w.x, w.y, w.z]))
    if self.got == 1 then
      nav_go(w, -12, 3, 8)
    elif self.got == 2 then
      nav_go(w, -8, 2, -12)
    else
      if self.failed == 0 then
        print("NAV done")
      end
      quit = true
    end
  end
  fn start(self, me) then
    self.need(self, nav_here(), "a scene without a baked NavMesh gets one when it starts")
    var p = find_way(0, 0, 8, 0, 0, 0)
    self.need(self, len_of(p) >= 2, "around the wall")
    self.need(self, len_of(find_way(0, 0, 8, 9, 3, -8)) >= 3 and len_of(find_way(0, 0, 8, 9, 0, -8)) < 4, "upstairs is another way than below")
    var dry = true
    for q in find_way(0, 0, 0.5, 0, 0, -6) then
      dry = dry and (q[1] > -1 or q[1] < -5 or abs(q[0]) > 3)
    end
    self.need(self, dry, "around the mud")
    self.need(self, abs(nav_high(2, 1.4, -8) - 1.5) < 0.2, "the stairs have their height")
    nav_go(find("Walker"), 9, 3, -8)
  end
  fn update(self, me, dt) then
    if not self.tried and game_time > 0.1 then
      self.tried = true
      var crate = find("Crate")
      self.need(self, nav_spot(12, 0.2, 3, 0.1) < 0, "the crate blocks its place")
      crate.x = 5.0
      crate.z = 10.0
      part(crate, "nav_obstacle").look(part(crate, "nav_obstacle"), crate)
      self.need(self, nav_spot(12, 0.2, 3, 0.1) >= 0 and nav_spot(5, 0.2, 10, 0.1) < 0, "and takes the block along")
    end
    if game_time > 25 then
      self.need(self, false, "everybody arrives in time")
      quit = true
    end
  end
end
