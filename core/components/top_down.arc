# Top Down
# @group Player
# @icon person
# @needs physics_body capsule_collider
# WASD moves along the screen, the object faces the mouse. For games seen from above.
class PartTopDown
  var speed = 6.0                   # Metres per second.
  var face_mouse = true             # Otherwise it faces the way it walks.

  fn start(self, me) then
    part_upright(me)
  end
  fn update(self, me, dt) then
    var a = 0 - axis("move_y")
    var b = axis("move_x")
    var v = self.speed * pace_of(me) * dt
    if abs(a) + abs(b) > 1.5 then       # two keys at once. A stick never leaves its circle
      v = v * 0.707
    end
    var k = camera.ry * PI / 180
    move(me, (b * cos(k) + a * sin(k)) * v, 0, (a * cos(k) - b * sin(k)) * v)
    if pad_last and (axis("look_x") != 0 or axis("look_y") != 0) then      # the right stick aims
      turn_to(me, me.x + axis("look_x") * cos(k) - axis("look_y") * sin(k), me.z - axis("look_y") * cos(k) - axis("look_x") * sin(k))
    elif self.face_mouse and not pad_last then
      var hit = mouse_ray_hit(100)
      if hit != null then
        turn_to(me, hit.x, hit.z)
      end
    elif a != 0 or b != 0 then
      turn_to(me, me.x + b * cos(k) + a * sin(k), me.z + a * cos(k) - b * sin(k))
    end
  end
end
