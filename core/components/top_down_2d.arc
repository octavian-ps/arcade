# 2D Top Down
# @group Player
# @icon person
# @needs physics_body collider_2d
# Walks in all directions in a 2D level seen from above. Nothing falls: up on the screen is Y. Keys: W A S D or a gamepad, Shift dashes.
class PartTopDown2d
  var speed = 5.0                 # Metres per second.
  var start_fast = 50.0           # How quickly it gets to that speed.
  var stop_fast = 60.0            # And how quickly it stands still again.
  var dash = 0.0                  # Metres per second of a dash with Shift. 0 cannot dash.
  var dash_secs = 0.15
  var dash_wait = 0.5             # Seconds until the next dash.
  var works = true                # A script can take the controls away. (hidden)
  var face_x = 0.0                # Where it looks, for scripts
  var face_y = -1.0
  var state = "stand"             # stand, walk, dash
  var dashing = 0.0
  var wait = 0.0
  var body = null

  fn start(self, me) then
    self.body = walker_2d(me)
  end
  fn update(self, me, dt) then
    if self.body == null or dt <= 0 then
      return 0
    end
    var a = 0.0
    var b = 0.0
    var dash_now = false
    if self.works then
      a = clamp(axis("move_x") + key("right") - key("left"), -1, 1)
      b = clamp(axis("move_y") + key("up") - key("down"), -1, 1)
      dash_now = key_hit("shift")
    end
    var long = (a * a + b * b) ^ 0.5
    if long > 1 then
      a = a / long
      b = b / long
    end
    if long > 0.1 and self.dashing <= 0 then
      self.face_x = a / clamp(long, 0.01, 1)
      self.face_y = b / clamp(long, 0.01, 1)
    end
    self.wait = self.wait - dt
    if dash_now and self.dash > 0 and self.wait <= 0 then
      self.dashing = self.dash_secs
      self.wait = self.dash_wait
      send(me, "dash", 0)
    end
    var step = [self.stop_fast, self.start_fast][long > 0.1] * dt
    var x = towards(me.speed_x, a * self.speed * pace_of(me), step)
    var y = towards(me.speed_y, b * self.speed * pace_of(me), step)
    self.state = ["stand", "walk"][long > 0.1]
    if self.dashing > 0 then
      self.dashing = self.dashing - dt
      x = self.face_x * self.dash
      y = self.face_y * self.dash
      self.state = "dash"
    end
    walker_go(self.body, me, x, y, 0.0)
  end
end
