# Plays the example game on foot, to prove it can be won. Used by check.sh.
class CheckBot
  var way = [[-3, 3, 0], [-5, 2.6, 0], [-5, 0.5, 1], [0, 0, 0], [5.5, 5.5, 0], [0, -5, 0], [0, -7.3, 0], [0, -10.2, 1], [0.5, -10.9, 0], [1.6, -13, 1], [1.3, -13.7, 0], [0, -17, 1],
    [1, -18, 0], [6.5, -21.5, 0], [0, -24, 0], [1, -27.8, 0], [-4, -27.5, 0], [0, -29, 0], [0, -29.5, 2], [0, -31.8, 1], [0, -31.8, 3], [0, -35.5, 0], [-4, -37, 0], [4, -39, 0], [0, -41, 0], [0, -41.5, 4], [0, -46, 0]]
  var at = 0
  var air = 0

  fn update(self, me, dt) then
    var p = find("Player")
    p.brain.safe = 1.0
    for k in ["w", "space"] then
      held[key_number(k)] = 0
    end
    if p.brain.won then
      print("WON after", to_int(game_time), "seconds with", p.brain.sparks, "sparks")
      quit_game()
      return 0
    end
    if game_time > 150 then
      print("STUCK at point", self.at, p.x, p.y, p.z, "lives", p.brain.lives)
      quit_game()
      return 0
    end
    var goal = self.way[self.at]
    var lift = find("Lift")
    if goal[2] == 2 and lift.y > 0.7 then
      return 0
    end
    if goal[2] == 3 and lift.y < 4.25 then
      return 0
    end
    if goal[2] == 4 and find("Gate").y < 9 then
      return 0
    end
    turn_to(p, goal[0], goal[1])
    held[key_number("w")] = 1
    if goal[2] == 1 and self.air == 0 then
      held[key_number("space")] = 1
      self.air = 1
    end
    if ((p.x - goal[0]) ^ 2 + (p.z - goal[1]) ^ 2) ^ 0.5 < 0.35 and p.on_ground then
      self.at = self.at + 1
      self.air = 0
    end
  end
end
