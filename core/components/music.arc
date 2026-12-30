# Music
# @group Sound
# @icon sound
# Plays a .wav file everywhere and can fade in and out. The signals on and off work it.
class PartMusic
  var sound_name = "music.wav"      # A .wav file from Sounds. (sound)
  var loud = 0.6                    # (0 to 1.5)
  var fade_seconds = 3.0            # To get louder and quieter.
  var playing = true                # Plays from the start.
  var group = "auto"                # Its group in the Mixer. (group)
  var voice = null
  var now = 0.0

  fn signal(self, me, name, value) then
    self.playing = switched(self.playing, name)
  end
  fn update(self, me, dt) then
    var goal = 0.0
    if self.playing then
      goal = self.loud
      if self.voice == null then
        var path = part_sound(self.sound_name, me)
        if path != "" then
          next_group = self.group
          self.voice = wav_flat(path, 0.0, 1)
        end
      end
    end
    self.now = towards(self.now, goal, dt * self.loud / clamp(self.fade_seconds, 0.01, 1000))
    voice_volume(self.voice, self.now)
    if self.now == 0 and not self.playing and self.voice != null then
      voice_stop(self.voice)
      self.voice = null
    end
  end
end
