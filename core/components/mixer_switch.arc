# Mixer Switch
# @group Sound
# @icon sound
# Blends to a snapshot of the Mixer: when it is touched, on the signal on, or at the start. The signal off goes back to Normal.
class PartMixerSwitch
  var snapshot = "Underwater"       # Made in the Mixer panel. (snapshot)
  var when = "touched"              # (one of: touched, signal on, start)
  var seconds = 1.0                 # How long the blend takes. (0 to 10)
  var back_after = 0.0              # Seconds until Normal comes back by itself. 0 is never.
  var left = 0.0

  fn go(self) then
    mixer_snapshot(self.snapshot, self.seconds)
    self.left = self.back_after
  end
  fn start(self, me) then
    if self.when == "start" then
      self.go(self)
    end
  end
  fn touch(self, me, other) then
    if self.when == "touched" then
      self.go(self)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" and self.when == "signal on" then
      self.go(self)
    elif name == "off" then
      mixer_snapshot("Normal", self.seconds)
    end
  end
  fn update(self, me, dt) then
    if self.left > 0 then
      self.left = self.left - dt
      if self.left <= 0 then
        mixer_snapshot("Normal", self.seconds)
      end
    end
  end
end
