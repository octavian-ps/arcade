# Stats
# @group Fight
# @icon level
# Level, strength, armor and team of somebody with Health. What the player wears and what lies on it counts as well.
class PartStats
  var team = ""                     # Teams fight each other. Empty: players for the Player, enemies for others. neutral fights nobody.
  var level = 1
  var strength = 0.0                # Added to the damage of its abilities.
  var armor = 0.0                   # 100 halves what hurts it, 300 leaves a quarter.
  var resists = ""                  # In percent by kind: fire +50, ice -25. 100 feels nothing of it.
  var growth = "health +10, strength +2"     # What every level adds.
  var gives = 0.0                   # Experience for the player when it is defeated.
  var next_level = 100.0            # Experience for level 2. Level 3 needs twice as much, and so on. 0 never rises.
  var experience = 0.0              # (hidden)
  var added = 0.0                   # (hidden)
  var clock = 0.0                   # (hidden)
  var hurt_by = null

  fn start(self, me) then
    join_fighters(me)
    self.clock = 0.0
  end
  fn fit(self, me) then             # levels and clothes may change how much health there can be
    var h = part(me, "health")
    if h != null then
      var s = stat_sum(me, "health")
      var now = s[0] + (h.full - self.added) * (s[1] - 1)
      if abs(now - self.added) > 0.001 then
        h.full = h.full + now - self.added
        h.points = clamp(h.points + clamp(now - self.added, 0, 1000000), 0, h.full)
        self.added = now
      end
    end
  end
  fn update(self, me, dt) then
    self.clock = self.clock - dt
    if self.clock <= 0 then
      self.clock = 0.4
      self.fit(self, me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "points" then
      give_points(me, value)
    elif name == "affect" then
      affect(me, value)
    elif name == "cure" then
      cure(me, value)
    end
  end
end
