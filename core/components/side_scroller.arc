# Side Scroller
# @group Player
# @icon person
# @needs physics_body capsule_collider
# Runs left and right and jumps, like a classic 2D game.
class PartSideScroller
  var speed = 6.0                   # Metres per second.
  var jump_power = 10.0             # Speed upwards.
  var jumps = 2                     # 2 can jump again in the air.
  var left = 0
  var lane = 0.0

  fn start(self, me) then
    self.lane = me.z
    part_upright(me)
  end
  fn update(self, me, dt) then
    var a = clamp(key("d") + key("right"), 0, 1) - clamp(key("a") + key("left"), 0, 1)
    if pad_axis[0] != 0 then       # a stick can also walk slowly
      a = pad_axis[0]
    end
    move(me, a * self.speed * pace_of(me) * dt, 0, 0)
    me.z = self.lane
    if a != 0 then
      me.ry = -90.0 * [-1, 1][a > 0]
    end
    if me.on_ground then
      self.left = self.jumps + EXTRA_JUMPS
    end
    if (key_hit("space") or (key_hit("w") and not key("stick_up")) or key_hit("up")) and self.left > 0 then
      self.left = self.left - 1
      jump(me, self.jump_power)
      sound("jump")
    end
  end
end
