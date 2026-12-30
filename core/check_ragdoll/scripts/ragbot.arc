# Tests ragdolls and character joints: limits, no explosion, falling asleep, getting up, vanishing. Used by check.sh, which puts lineman.mesh into models.
class Ragbot
  var f = 0
  var failed = 0
  var apart = 0.0                   # the worst gap in a joint
  var fast = 0.0
  var deep = 0.0
  var bent = 0.0
  var bent2 = 0.0
  var man = null
  var doll = null
  var rested = 0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn late(self, me, dt) then
    self.f = self.f + 1
    var f = self.f
    var upper = find("Upper")
    var lower = find("Lower")
    if f == 5 then
      self.need(self, len_of(bands) == 1, "two joints make one band")
      send(find("Pill"), "hurt", 200)
      self.man = ragdoll_push(find("Man"), 12, 5, -12)
      self.need(self, self.man != null, "the model goes limp")
      self.need(self, len_of(self.man.pieces) == 11, "in 11 pieces")
      self.need(self, not find("Man").on and is_limp(find("Man")), "and rests itself")
      send(find("Doll"), "on", 1)
      self.doll = dolls[len_of(dolls) - 1]
      self.need(self, len_of(self.doll.pieces) == 7, "the figure made of objects too, with its eye")
      self.need(self, not find("Doll").on, "it is switched off while it lies there")
    end
    if f == 30 or f == 60 then
      shove(lower, 5, 0, 3)
    end
    if f == 30 then
      self.need(self, find("Pill") == null, "only the body of the pill is left, and nobody finds it by its name")
    end
    if f == 100 then                # things that are no figure, and things that are not there
      self.need(self, ragdoll(null) == null and ragdoll(find("Trial")) == null and find("Trial").on, "nothing falls where nothing is")
      self.need(self, not is_limp(find("Trial")), "and it is not limp")
      stand_up(null)
      after(1, "Man", "off", 1)
    end
    if f == 250 then
      self.need(self, find("Man").on and not is_limp(find("Man")), "the signal off lets it stand up")
      self.need(self, find("Man").y > 1.1 and find("Man").y < 1.5, "on its feet")
      self.man = ragdoll_push(find("Man"), 0, 2, -3)
    end
    if f > 5 then
      for j in joints then
        if j[0] == "ball" and not j[1].gone then
          var p = out_of(j[1], j[3])
          var q = out_of(j[2], j[4])
          self.apart = clamp(((p[0] - q[0]) ^ 2 + (p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) ^ 0.5, self.apart, 100)
        end
      end
      for g in rigs then
        self.fast = clamp(abs(g.t.speed_x) + abs(g.t.speed_y) + abs(g.t.speed_z), self.fast, 1000)
        self.deep = clamp(0 - g.t.y, self.deep, 1000)
      end
      var a = axes(upper.rx, upper.ry, upper.rz)[1]
      var b = axes(lower.rx, lower.ry, lower.rz)[1]
      self.bent = clamp(angle_of(a, [0, 1, 0]) * 180 / PI, self.bent, 180)
      self.bent2 = clamp(angle_of(a, b) * 180 / PI, self.bent2, 180)
    end
    if f > 290 and self.rested == 0 and self.man != null then
      var up = 0
      for t in self.man.pieces then
        up = up + (t.rig.asleep == 0)
      end
      if up == 0 then
        self.rested = f
      end
    end
    if f == 360 then
      self.need(self, find("Doll").on, "it gets up again")
      var t = find("Body")
      self.need(self, abs(t.y - 1.15) < 0.05 and abs(t.rx) + abs(t.rz) < 1, "and stands as before: " + words_of([t.x, t.y, t.z, t.rx, t.rz]))
    elif f == 480 then
      self.need(self, find("Pill") == null, "the pill has gone")
      self.need(self, len_of(dolls) == 1, "and its body has vanished: " + to_string(len_of(dolls)))
    elif f == 1300 then
      print("rested after", self.rested, "gap", round_to(self.apart, 0.001), "fastest", round_to(self.fast, 0.1), "deepest", round_to(self.deep, 0.01), "bent", round_to(self.bent, 1), round_to(self.bent2, 1))
      self.need(self, self.rested > 0, "the model comes to rest and sleeps")
      self.need(self, self.apart < 0.2, "the joints hold")
      self.need(self, self.fast < 45, "nothing explodes")
      self.need(self, self.deep < 0.15, "nothing sinks into the ground")
      self.need(self, self.bent > 25 and self.bent < 47 and self.bent2 < 38, "the swing stops at its limit")
      self.need(self, upper.rig.asleep and lower.rig.asleep, "hanging still they sleep")
      shove(lower, 6, 0, 0)
    elif f == 1310 then
      self.need(self, upper.rig.asleep == 0 and lower.rig.asleep == 0, "and wake together")
      if self.failed == 0 then
        print("RAGDOLL done")
      end
      quit = true
    end
  end
end
