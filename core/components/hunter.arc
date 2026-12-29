# Hunter
# @group Enemies
# @icon eye
# Runs towards its target and keeps a distance if you like.
class PartHunter
  var target = "Player"             # (object)
  var speed = 3.0                   # Metres per second.
  var stop_at = 0.0                 # Distance it keeps.
  var gives_up = 60.0               # Forgets targets that are further away.
  var jumps = true                  # Jumps when something is in the way.
  var stuck = 0.0
  var side = 1

  fn update(self, me, dt) then
    var t = find(self.target)
    if t == null then
      return 0
    end
    var far = ((me.x - t.x) ^ 2 + (me.z - t.z) ^ 2) ^ 0.5
    if far > self.gives_up * OTHER_SIGHT then
      return 0
    end
    turn_to(me, t.x, t.z)
    if far > self.stop_at + 0.1 then
      var x = me.x
      var z = me.z
      var aside = 0.0
      if self.stuck > 0.25 then           # walk around the thing in the way
        aside = self.side * self.speed * dt
      end
      walk(me, self.speed * dt, aside)
      var went = ((me.x - x) ^ 2 + (me.z - z) ^ 2) ^ 0.5
      if went < self.speed * pace_of(me) * dt * 0.5 then
        self.stuck = clamp(self.stuck + dt, 0, 1.2)
        if self.stuck > 0.3 and self.jumps and me.on_ground and me.rig != null then
          jump(me, 7)
        end
        if self.stuck > 1.1 then
          self.side = 0 - self.side
          self.stuck = 0.3
        end
      else
        self.stuck = clamp(self.stuck - dt * 0.7, 0, 2)
      end
    end
  end
end
