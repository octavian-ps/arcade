# Patrol
# @group Enemies
# @icon eye
# Walks up and down, and hunts the target when it comes near.
class PartPatrol
  var way = 5.0                     # How far it walks to each side.
  var speed = 2.0                   # Metres per second.
  var target = "Player"             # Who it hunts. (object)
  var sees = 6.0                    # From how far away. 0 never hunts.
  var hunt_speed = 3.5              # Metres per second while hunting.
  var home = []
  var side = 1

  fn start(self, me) then
    self.home = [me.x, me.z]
  end
  fn update(self, me, dt) then
    var t = find(self.target)
    if t != null then
      if distance(me, t) < self.sees * OTHER_SIGHT then
        turn_to(me, t.x, t.z)
        walk(me, self.hunt_speed * dt, 0)
        return 0
      end
    end
    var goal = self.home[0] + self.side * self.way
    if abs(me.x - goal) < 0.4 then
      self.side = 0 - self.side
    end
    turn_to(me, goal, self.home[1])
    walk(me, self.speed * dt, 0)
  end
end
