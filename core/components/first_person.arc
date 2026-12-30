# First Person
# @group Player
# @icon person
# @needs physics_body capsule_collider
# Walk with WASD and look with the mouse, through the eyes of the object.
class PartFirstPerson
  var speed = 5.0                   # Metres per second.
  var run_speed = 8.0               # With Shift held.
  var jump_power = 7.0              # 0 cannot jump.
  var eye_height = 0.6              # Eyes above the middle of the object.
  var mouse_speed = 0.13            # Degrees per step of the mouse.
  var bobbing = 0.04                # The view swings a little while walking.
  var crouch_key = "ctrl"           # Held to duck. Empty cannot duck. (key)
  var crouch_speed = 1.6            # Metres per second while ducked.
  var stamina = 0.0                 # Seconds one can run without a break. 0 never tires.
  var loud_steps = false            # Steps make a noise that a Stalker can hear.
  var look_up = 0.0
  var ducked = 0.0                  # 0 standing, 1 ducked
  var breath = 1.0
  var tired = false
  var next_noise = 0.0
  var walked = 0.0

  fn start(self, me) then
    grab_mouse(true)
    me.visible = 0
    part_upright(me)
  end
  fn update(self, me, dt) then
    me.ry = me.ry - look_x * self.mouse_speed
    self.look_up = clamp(self.look_up - look_y * self.mouse_speed, -88, 88)
    var v = self.speed
    var a = axis("move_y")
    var b = axis("move_x")
    var low = false
    if self.crouch_key != "" then
      low = key(self.crouch_key) == 1
    end
    self.ducked = towards(self.ducked, 0.0 + low, dt * 6)
    var runs = key("shift") and (a != 0 or b != 0) and not low and not self.tired
    if low then
      v = self.crouch_speed
    elif runs then
      v = self.run_speed
    end
    if self.stamina > 0 then
      if runs then
        self.breath = self.breath - dt / self.stamina
        if self.breath <= 0 then
          self.tired = true
        end
      else
        self.breath = clamp(self.breath + dt / self.stamina * 0.6, 0, 1)
        if self.breath > 0.3 then
          self.tired = false
        end
      end
    end
    if abs(a) + abs(b) > 1.5 then       # two keys at once. A stick never leaves its circle
      v = v * 0.707
    end
    walk(me, a * v * dt, b * v * dt)
    if (a != 0 or b != 0) and me.on_ground then
      self.walked = self.walked + v * dt
      if self.loud_steps and self.walked > self.next_noise then
        self.next_noise = self.walked + 1.2
        if not low then
          make_noise(me.x, me.y, me.z, 5 + 10 * runs)
        end
      end
    end
    if key("space") and me.on_ground and self.jump_power > 0 then
      jump(me, self.jump_power)
    end
  end
  fn late(self, me, dt) then
    camera.x = me.x
    camera.y = me.y + self.eye_height * (1 - self.ducked) + sin(self.walked * 2.4) * self.bobbing * VIEW_SWING
    camera.z = me.z
    camera.rx = self.look_up
    camera.ry = me.ry
  end
end
