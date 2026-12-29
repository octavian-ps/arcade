# Mouse Drag
# @group Movement
# @icon hand
# @needs physics_body
# The player can pick it up with the mouse and throw it.
class PartMouseDrag
  var strength = 12.0               # How fast it follows the mouse.
  var held = false
  var far = 0.0

  fn update(self, me, dt) then
    if mouse_hit() then
      var hit = mouse_ray_hit(100)
      if hit != null then
        if same(hit.thing, me) then
          self.held = true
          self.far = hit.far
        end
      end
    end
    if self.held then
      if not button[1] then
        self.held = false
        return 0
      end
      self.far = clamp(self.far + wheel * 0.5, 1, 100)
      var m = axes(camera.rx, camera.ry, camera.rz)
      var k = HALF_TAN * camera.sx / (ui_h / 2.0)
      var a = (mouse_x - ui_w / 2.0) * k
      var b = (ui_h / 2.0 - mouse_y) * k
      wake_rig(me.rig)
      me.speed_x = (camera.x + (m[0][0] * a + m[1][0] * b - m[2][0]) * self.far - me.x) * self.strength
      me.speed_y = (camera.y + (m[0][1] * a + m[1][1] * b - m[2][1]) * self.far - me.y) * self.strength
      me.speed_z = (camera.z + (m[0][2] * a + m[1][2] * b - m[2][2]) * self.far - me.z) * self.strength
    end
  end
end
