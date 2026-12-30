# Third Person
# @group Player
# @icon person
# @needs physics_body capsule_collider
# Walk with WASD, turn with the mouse, jump with Space. Goes well with a Follow Camera.
class PartThirdPerson
  var speed = 5.0                   # Metres per second.
  var run_speed = 7.5               # With Shift held.
  var jump_power = 8.5              # Speed upwards.
  var jumps = 1                     # 2 can jump again in the air.
  var mouse_speed = 0.15            # Degrees per step of the mouse.
  var left = 0
  var air = 0.0

  fn start(self, me) then
    grab_mouse(true)
    part_upright(me)
  end
  fn update(self, me, dt) then
    me.ry = me.ry - look_x * self.mouse_speed
    var v = self.speed
    if key("shift") then
      v = self.run_speed
    end
    var a = axis("move_y")
    var b = axis("move_x")
    if abs(a) + abs(b) > 1.5 then       # two keys at once. A stick never leaves its circle
      v = v * 0.707
    end
    walk(me, a * v * dt, b * v * dt)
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
