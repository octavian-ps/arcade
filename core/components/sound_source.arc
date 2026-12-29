# Sound Source
# @group Sound
# @icon sound
# A sound that comes from this object: louder when near, left or right, quieter behind walls.
class PartSoundSource
  var sound_name = "hum.wav"        # A .wav file from Sounds. (sound)
  var loud = 1.0                    # (0 to 2)
  var reach = 15.0                  # Metres. Further away it is silent.
  var pitch = 1.0                   # 2 is an octave higher. (0.2 to 3)
  var repeat = true                 # Starts again when it ends.
  var from_start = true             # Off waits for the signal on.
  var walls_dampen = true           # Checks a few times per second whether something is in between.
  var voice = null
  var clock = 0.0

  fn play(self, me) then
    if ends_with(self.sound_name, ".wav") then
      self.voice = wav_at(sound_path(self.sound_name), me.x, me.y, me.z, self.loud, self.reach, self.repeat)
      voice_pitch(self.voice, self.pitch)
    else
      print("A Sound Source needs a .wav file, not " + self.sound_name + " (on " + me.name + ")")
    end
  end
  fn start(self, me) then
    self.clock = random(0, 0.2)
    if self.from_start then
      self.play(self, me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" and self.voice == null then
      self.play(self, me)
    elif name == "off" and self.voice != null then
      voice_stop(self.voice)
      self.voice = null
    end
  end
  fn update(self, me, dt) then
    if self.voice != null then
      voice_place(self.voice, me.x, me.y, me.z)
      self.clock = self.clock - dt
      if self.walls_dampen and self.clock < 0 then
        self.clock = 0.2
        if distance(me, camera) < self.reach then
          voice_wall(self.voice, 0.35 + 0.65 * can_see(camera, 0, me, 0))
        end
      end
    end
  end
end
