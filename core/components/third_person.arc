# Third Person
# @group Player
# @icon person
# @needs physics_body capsule_collider
# Walk with WASD, turn with the mouse, jump with Space. Goes well with a Follow Camera, or with a Virtual Camera that orbits.
class PartThirdPerson
  var speed = 5.0                   # Metres per second.
  var run_speed = 7.5               # With Shift held.
  var jump_power = 8.5              # Speed upwards.
  var jumps = 1                     # 2 can jump again in the air.
  var mouse_speed = 0.15            # Degrees per step of the mouse.
  var turns = "with the mouse"      # Where it walks: the keys go by the view, and the figure turns that way. For a Virtual Camera with the body Orbit. (one of: with the mouse, where it walks)
  var left = 0
  var air = 0.0

  fn start(self, me) then
    grab_mouse(true)
    part_upright(me)
  end
  fn update(self, me, dt) then
    if lies_down(me) or is_talking() then
      return 0
    end
    var free = self.turns == "where it walks"
    if not free then
      me.ry = me.ry - look_x * self.mouse_speed
    end
    var v = self.speed
    if key("shift") then
      v = self.run_speed
    end
    var a = axis("move_y")
    var b = axis("move_x")
    if abs(a) + abs(b) > 1.5 then       # two keys at once. A stick never leaves its circle
      v = v * 0.707
    end
    if free then
      var much = clamp((a * a + b * b) ^ 0.5, 0, 1.42)
      if much > 0.05 then
        var goal = camera.ry - atan2(b, a) * 180 / PI
        var far = much * v * dt * pace_of(me)
        me.ry = turn_towards(me.ry, goal, 600 * dt)
        move(me, 0 - sin(goal * PI / 180) * far, 0, 0 - cos(goal * PI / 180) * far)
      end
    else
      walk(me, a * v * dt, b * v * dt)
    end
    self.air = self.air + dt
    if me.on_ground then
      self.air = 0.0
      self.left = self.jumps + EXTRA_JUMPS
    end
    # a jump just after the edge still counts
    if key_hit("space") and self.left > 0 and (self.air < LATE_JUMP + dt or self.left < self.jumps + EXTRA_JUMPS or self.jumps + EXTRA_JUMPS > 1) then
      self.left = self.left - 1
      self.air = 1.0
      jump(me, self.jump_power)
      sound("jump")
    end
  end
end
