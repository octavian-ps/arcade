# Touch the goal to win.
class Goal
  fn update(self, me, dt) then
    me.glow = 0.5 + 0.3 * sin(game_time * 4)
    me.ry = me.ry + 40 * dt
  end

  fn touch(self, me, other) then
    if other.name == "Player" and not other.brain.won then
      other.brain.won = true
      tone(400, 1200, 0.8, 0.7)
    end
  end
end
