# Wanderer
# @group Enemies
# @icon eye
# Strolls around its starting place, like an animal.
class PartWanderer
  var reach = 6.0                   # How far it goes away.
  var speed = 1.5                   # Metres per second.
  var rest = 1.5                    # Seconds it stands still in between.
  var home = null
  var goal = null
  var wait = 0.0

  fn start(self, me) then
    self.home = [me.x, me.z]
    self.wait = random(0, 2)
  end
  fn update(self, me, dt) then
    self.wait = self.wait - dt
    if self.wait > 0 then
      return 0
    end
    if self.goal == null then
      self.goal = [self.home[0] + random(-1, 1) * self.reach, self.home[1] + random(-1, 1) * self.reach]
      self.wait = 0 - self.reach * 2 / clamp(self.speed, 0.01, 100000)
    end
    turn_to(me, self.goal[0], self.goal[1])
    walk(me, self.speed * dt, 0)
    if ((me.x - self.goal[0]) ^ 2 + (me.z - self.goal[1]) ^ 2) ^ 0.5 < 0.4 or self.wait < 0 - self.reach * 4 / clamp(self.speed, 0.01, 100000) then
      self.goal = null
      self.wait = random(0.3, 1) * self.rest
    end
  end
end
