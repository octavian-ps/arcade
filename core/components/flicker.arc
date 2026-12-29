# Flicker
# @group Look
# @icon light
# Makes a light or a glowing object flicker like fire or a broken lamp.
class PartFlicker
  var strength = 0.35               # How much. (0 to 1)
  var broken = false                # Goes out completely now and then.
  var usual = 1.0
  var clock = 0.0
  var now = 1.0

  fn start(self, me) then
    self.usual = me.sx
    if not is_marker(me) then
      self.usual = me.glow
    end
  end
  fn update(self, me, dt) then
    self.clock = self.clock - dt
    if self.clock < 0 then
      self.clock = random(0.03, 0.12)
      self.now = 1 - random(0, self.strength)
      if self.broken and random(0, 1) < 0.12 then
        self.now = 0.05
        self.clock = random(0.05, 0.3)
      end
    end
    if is_marker(me) then
      me.sx = me.sx + (self.usual * self.now - me.sx) * clamp(dt * 25, 0, 1)
    else
      me.glow = self.usual * self.now
    end
  end
end
