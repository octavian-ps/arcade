# 2D Platformer
# @group Player
# @icon person
# @needs physics_body collider_2d
# Runs and jumps in a 2D level, the way good platform games feel: slopes, walls, dashes, platforms that move. Keys: A D, Space, Shift. A gamepad works too.
class PartPlatformer2d
  var speed = 6.5                 # Metres per second.
  var start_fast = 60.0           # How quickly it gets to that speed on the ground.
  var stop_fast = 70.0            # And how quickly it stands still again.
  var air_control = 0.7           # Part of both in the air. (0 to 1)
  var jump_height = 3.2           # Metres, when the key is held.
  var jump_low = 0.45             # Letting go early leaves this part of the speed. 1 always jumps high. (0 to 1)
  var jumps = 1                   # 2 can jump again in the air.
  var late_jump = 0.1             # Seconds after an edge in which one can still jump. (0 to 0.4)
  var early_jump = 0.12           # A jump pressed so many seconds too early still counts. (0 to 0.4)
  var fall_times = 1.6            # Falls so many times faster than it rises.
  var fall_most = 18.0            # Fastest fall, metres per second.
  var wall_slide = 2.5            # Slides down walls this fast. 0 cannot hold on to walls.
  var wall_jump = [7.5, 1.0, 0.0] # Speed away from the wall, and part of a jump. Z does nothing.
  var dash = 0.0                  # Metres per second of a dash with Shift. 0 cannot dash.
  var dash_secs = 0.16
  var steep = 50.0                # Slopes up to so many degrees can be walked on. (10 to 80)
  var jump_sound = "jump"         # (sound)
  var dash_sound = "power"        # (sound)
  var works = true                # A script can take the controls away. (hidden)
  var face = 1                    # What the figure looks like now, for scripts: 1 right, -1 left
  var state = "stand"             # stand, run, jump, fall, wall, dash
  var vx = 0.0
  var ground = 0.0
  var asked = 10.0
  var left = 0
  var dashing = 0.0
  var dash_left = 1
  var wall = 0
  var stiff = 0.0
  var rises = false
  var body = null

  fn start(self, me) then
    self.body = walker_2d(me)
  end
  fn update(self, me, dt) then
    var b = self.body
    if b == null or dt <= 0 then
      return 0
    end
    walker_feel(b, me, dt, self.steep)
    var a = 0.0
    var jump_now = false
    var held_now = false
    var down = false
    var dash_now = false
    if self.works then
      a = clamp(axis("move_x") + key("right") - key("left"), -1, 1)
      jump_now = key_hit("space") or key_hit("up")
      held_now = key("space") or key("up")
      down = key("s") or key("down")
      dash_now = key_hit("shift")
    end
    var g = world.gravity * clamp(b.pull, 0.01, 100)
    self.asked = self.asked + dt
    self.stiff = clamp(self.stiff - dt, 0, 1)
    if jump_now then
      self.asked = 0.0
    end
    if b.ground then
      self.ground = 0.0
      self.left = self.jumps - 1 + EXTRA_JUMPS
      self.dash_left = 1
    else
      self.ground = self.ground + dt
    end
    if a != 0 and self.stiff <= 0 and self.dashing <= 0 then
      self.face = [-1, 1][a > 0]
    end
    # the way along the ground
    var fast = [self.stop_fast, self.start_fast][a != 0]
    if not b.ground then
      fast = fast * self.air_control
    end
    if self.stiff <= 0 then
      self.vx = towards(self.vx, a * self.speed * pace_of(me), fast * dt)
    end
    if b.side != 0 and self.vx * b.side > 0 then
      self.vx = 0.0
    end
    # walls
    self.wall = 0
    if self.wall_slide > 0 and not b.ground and b.side != 0 and a * b.side > 0.1 and me.speed_y < 0.5 then
      self.wall = b.side
    end
    # jumps
    var up = me.speed_y
    if b.ground then
      up = 0.0
    end
    if self.asked < self.early_jump then
      if b.ground and down and b.way then      # down through a platform
        me.rig.drops = scene_time + 0.25
        me.rig.way_step = -10
        self.asked = 10.0
        self.ground = 10.0
        b.ground = false
        up = -1.5
      elif self.ground <= self.late_jump then
        up = self.leap(self, me, g, 1.0)
      elif b.side != 0 and self.wall_slide > 0 then
        self.vx = 0 - b.side * self.wall_jump[0]
        self.face = 0 - b.side
        self.stiff = 0.14
        self.wall = 0
        up = self.leap(self, me, g, self.wall_jump[1])
      elif self.left > 0 then
        self.left = self.left - 1
        up = self.leap(self, me, g, 1.0)
        send(me, "air jump", 0)
      end
    end
    if self.rises then
      if up <= 0 then
        self.rises = false
      elif not held_now then
        self.rises = false
        up = up * self.jump_low
      end
    end
    # a dash flies straight
    if dash_now and self.dash > 0 and self.dash_left > 0 and self.dashing <= 0 then
      self.dash_left = 0
      self.dashing = self.dash_secs
      if a == 0 and self.wall != 0 then
        self.face = 0 - self.wall
      end
      sound(self.dash_sound)
      send(me, "dash", 0)
    end
    if self.dashing > 0 then
      self.dashing = self.dashing - dt
      self.vx = self.face * self.dash
      up = 0.0
      self.rises = false
      if self.dashing <= 0 then
        self.vx = self.face * self.speed
      end
      walker_go(b, me, self.vx, 0.0, 0.0)
      self.state = "dash"
      return 0
    end
    if b.ground and up <= 0.01 and self.ground == 0 then
      walker_go(b, me, self.vx, 0.0, 0.0)
      self.state = ["stand", "run"][abs(self.vx) > 0.4 and a != 0]
      return 0
    end
    var pull = g
    if up < 0 then
      pull = g * self.fall_times
    end
    if self.wall != 0 and up < 0 - self.wall_slide then
      up = 0 - self.wall_slide
      pull = 0.0
    end
    up = clamp(up, 0 - self.fall_most, 100)
    walker_go(b, me, self.vx, up, pull)
    self.state = ["fall", "jump"][up > 0]
    if self.wall != 0 then
      self.state = "wall"
    end
  end
  fn late(self, me, dt) then       # the physics only counts what it touches, a small step down is still walking
    if self.body != null then
      me.on_ground = me.on_ground or self.body.ground
    end
  end
  fn leap(self, me, g, part) then
    self.asked = 10.0
    self.ground = 10.0
    self.rises = true
    self.body.ground = false
    self.body.off = 0.08
    sound(self.jump_sound)
    send(me, "jump", 0)
    return (2 * g * self.jump_height) ^ 0.5 * part * [1.0, PLAYER_JUMP][me.name == "Player"] + clamp(self.body.lift_y, 0, 8)
  end
end
