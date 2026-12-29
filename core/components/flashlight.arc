# Flashlight
# @group Player
# @icon light
# Turns a Spot Light into a torch: it follows the eyes a little late, can be switched and can run out.
class PartFlashlight
  var switch_key = "f"              # (key)
  var lit = true                    # Shines at the start.
  var minutes = 0.0                 # How long the battery lasts. 0 lasts for ever.
  var dust = 0.035                  # How well the beam shows in the air. (0 to 0.3)
  var right = 0.22                  # Where the hand is, seen from the eyes.
  var down = 0.24
  var lag = 11.0                    # How quickly it follows. 0 sticks to the view.
  var battery = 1.0
  var usual = 2.0
  var fails = 0.0

  fn start(self, me) then
    self.usual = me.sx
    beam = self.dust
    me.rx = camera.rx
    me.ry = camera.ry
  end
  fn signal(self, me, name, value) then
    self.lit = switched(self.lit, name)
    if name == "charge" then
      self.battery = clamp(self.battery + value, 0, 1)
    elif name == "fail" then
      self.fails = value
    end
  end
  fn late(self, me, dt) then
    if self.switch_key != "" and dt > 0 then
      if key_hit(self.switch_key) then
        self.lit = not self.lit
        sound("click")
      end
    end
    var k = 1.0
    if self.lag > 0 then
      k = clamp(dt * self.lag, 0, 1)
    end
    me.rx = me.rx + (camera.rx - me.rx) * k
    me.ry = turn_towards(me.ry, camera.ry, abs(turn_towards(me.ry, camera.ry, 360) - me.ry) * k)
    me.rz = 0.0
    var m = axes(camera.rx, camera.ry, 0)
    me.x = camera.x + m[0][0] * self.right - m[1][0] * self.down
    me.y = camera.y + m[0][1] * self.right - m[1][1] * self.down
    me.z = camera.z + m[0][2] * self.right - m[1][2] * self.down
    if self.minutes > 0 and self.lit then
      self.battery = clamp(self.battery - dt / (self.minutes * 60), 0, 1)
      if self.battery < 0.15 and randint(120) == 0 and dt > 0 then
        self.fails = random(0.05, 0.4)
      end
    end
    self.fails = self.fails - dt
    me.sx = 0.0
    if self.lit and self.battery > 0 and self.fails <= 0 then
      me.sx = self.usual * (0.45 + 0.55 * clamp(self.battery * 4, 0, 1))
    end
  end
end
