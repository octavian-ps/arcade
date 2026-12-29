# Light Switch
# @group Look
# @icon switch
# Lets signals switch a light or a glowing object, smoothly if you like.
class PartLightSwitch
  var lit = true                    # Shines at the start.
  var seconds = 0.1                 # Time to get bright or dark.
  var usual = 1.0
  var now = 1.0

  fn start(self, me) then
    self.usual = me.glow
    if is_marker(me) then
      self.usual = me.sx
    end
    self.now = 0.0 + self.lit
  end
  fn signal(self, me, name, value) then
    self.lit = switched(self.lit, name)
  end
  fn update(self, me, dt) then
    self.now = towards(self.now, 0.0 + self.lit, dt / clamp(self.seconds, 0.001, 1000))
    if is_marker(me) then
      me.sx = self.usual * self.now
    else
      me.glow = self.usual * self.now
    end
  end
end
