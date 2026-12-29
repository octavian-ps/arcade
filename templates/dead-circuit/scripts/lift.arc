# The way out. The signal open brings it, stepping in ends the game.
class Lift
  var open = 0.0                    # 0 closed, 1 open
  var goal = 0.0
  var doors = null
  var home = null

  fn start(self, me) then
    self.doors = [find("Lift door left"), find("Lift door right")]
    self.home = [self.doors[0].x, self.doors[1].x]
  end
  fn signal(self, me, name, value) then
    if name == "open" then
      self.goal = 1.0
      find("Lift lamp").sx = 0.22
      find("Lift cabin").glow = 0.9
      sound_at("ding.wav", me.x, 2.4, me.z + 1, 1, 40)
      sound_at("door.wav", me.x, 1, me.z + 1, 1, 30)
      send_to("Director", "arrived", 1)
    elif name == "close" then
      self.goal = 0.0
      sound_at("door.wav", me.x, 1, me.z + 1, 1, 30)
    end
  end
  fn update(self, me, dt) then
    if self.open != self.goal then
      self.open = towards(self.open, self.goal, dt / 2.0)
      self.doors[0].x = self.home[0] - 0.74 * self.open
      self.doors[1].x = self.home[1] + 0.74 * self.open
      var barrier = find("Lift barrier")
      if self.open > 0.7 and self.goal == 1 and barrier != null then
        remove(barrier)
      end
    end
  end
  fn touch(self, me, other) then
    if other.name == "Player" and self.goal == 1 then
      send_to("Director", "inside", 1)
    end
  end
end
