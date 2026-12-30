# Play Sound
# @group Sound
# @icon sound
# Plays a sound: at the start, when touched, on a signal, or again and again.
class PartPlaySound
  var sound_name = "coin"           # A file from Sounds, or a built-in one. (sound)
  var when = "start"                # (one of: start, touched, signal on, every few seconds)
  var group = "auto"                # Its group in the Mixer. (group)
  var every = 2.0                   # For every few seconds.
  var clock = 0.0

  fn start(self, me) then
    if self.when == "start" then
      sound_in(self.group, self.sound_name)
    end
  end
  fn touch(self, me, other) then
    if self.when == "touched" then
      sound_in(self.group, self.sound_name)
    end
  end
  fn signal(self, me, name, value) then
    if self.when == "signal on" and name == "on" then
      sound_in(self.group, self.sound_name)
    end
  end
  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.when == "every few seconds" and self.clock > self.every then
      self.clock = 0.0
      sound_in(self.group, self.sound_name)
    end
  end
end
