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
      var r = view_ray(camera, (mouse_x - ui_w / 2.0) / (ui_h / 2.0), 1 - mouse_y / (ui_h / 2.0))
      wake_rig(me.rig)
      me.speed_x = (r[0] + r[3] * self.far - me.x) * self.strength
      me.speed_y = (r[1] + r[4] * self.far - me.y) * self.strength
      me.speed_z = (r[2] + r[5] * self.far - me.z) * self.strength
    end
  end
end
