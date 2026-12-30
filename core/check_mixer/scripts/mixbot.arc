# Tests the Mixer while a game runs: the numbers OpenAL has got. Used by check.sh.
class Mixbot
  var frame = 0
  var failed = 0
  var box = null
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn got(self, src, what) then      # reads a number back, times 1000
    call(al, "alGetSourcef", [V, I, I, P], [src, what, self.box])
    var bits = int_at(self.box)     # a float, by hand
    var power = to_int(bits / 8388608)
    if bits <= 0 then
      return 0.0
    end
    return (1 + (bits - power * 8388608) / 8388608.0) * 2.0 ^ (power - 127)
  end
  fn near(self, a, b, words) then
    self.need(self, abs(a - b) < 0.012, words + ": " + to_string(a) + " and not " + to_string(b))
  end
  fn start(self, me) then
    self.box = alloc(16)
  end
  fn late(self, me, dt) then
    self.frame = self.frame + 1
    var f = self.frame
    var tune = part(find("Tune"), "music").voice
    var bird = part(find("Bird"), "sound_source").voice
    if f == 10 then
      self.need(self, sound_on, "there is sound")
      self.need(self, tune != null and bird != null, "both play")
      self.near(self, self.got(self, tune.src, 4106), 0.5 * 0.501, "the music is 6 dB quieter")
      self.near(self, self.got(self, bird.src, 4106), 0.501, "an own group")
      self.near(self, self.got(self, bird.src, 4099), 1.5, "the pitch of a group")
      self.near(self, bird.bus.open, 0.125, "a muffled group")
      self.need(self, mix_group("Lost").under == "Master", "a lost group is put under Master")
      self.need(self, mix_busy and mix_ducks, "it watches the voices")
      mixer_volume("Master", 0.5, 0)
    elif f == 11 then
      self.near(self, self.got(self, tune.src, 4106), 0.125, "the master volume from a script")
      mixer_volume("Master", 1, 0.2)
    elif f == 16 then
      self.need(self, mix_group("Master").own > 0.55 and mix_group("Master").own < 0.95, "it glides")
    elif f == 40 then
      self.near(self, self.got(self, tune.src, 4106), 0.25, "and arrives")
      sound_in("Voices", "note.wav")
    elif f == 55 then
      self.near(self, self.got(self, tune.src, 4106), 0.025, "the music makes way for a voice")
      sleep(700)                    # the voice ends in real time
    elif f == 100 then
      self.near(self, self.got(self, tune.src, 4106), 0.25, "and comes back")
      self.need(self, echo_slot == 0, "no echo without a zone")
      mixer_mute("Ambience", true)
    elif f == 101 then
      self.near(self, self.got(self, bird.src, 4106), 0, "muted with the group above")
      mixer_mute("Ambience", false)
      camera.x = 20
    elif f == 104 then
      self.need(self, echo_slot != 0 and len_of(zone_sent) == 6, "a zone makes an echo")
      self.near(self, zone_sent[0], 0.5, "the strength of a church")
      self.near(self, zone_sent[1], 6.5, "its length")
      self.need(self, mix_mood == "Underwater", "the zone switches the snapshot")
    elif f == 140 then
      self.near(self, self.got(self, tune.src, 4106), 0.125, "the snapshot is quieter")
      self.near(self, self.got(self, tune.src, 4099), 0.5, "and lower")
      camera.x = 27
    elif f == 143 then
      self.near(self, zone_sent[0], 0.25, "half way out it is half as strong")
      camera.x = -20
    elif f == 146 then
      self.near(self, zone_sent[1], 1, "own values in a ball")
      camera.x = 0
    elif f == 149 then
      self.need(self, len_of(zone_sent) == 0, "outside there is nothing left")
      echo(0.4, 2)
      camera.x = 27
    elif f == 151 then
      self.near(self, zone_sent[0], 0.45, "a zone blends with the echo of the scene")
      mix_meters = true
      mix_busy = true
    elif f == 153 then
      self.need(self, mix_group("Music").level > 0.02 and mix_group("Master").level >= mix_group("Music").level, "the meters move: " + to_string(mix_group("Music").level))
      self.need(self, mix_group("Voices").level == 0, "and rest where nothing plays")
      self.need(self, call(al, "alGetError", [I], []) == 0, "OpenAL has no complaint")
      mixer_snapshot("Normal", 0)
      mixer_volume("Birds", 3, 0)
    elif f == 154 then
      self.near(self, self.got(self, bird.src, 4106), 1.503, "louder than 1 is allowed")
      if self.failed == 0 then
        print("MIXER done")
      end
      quit = true
    end
  end
end
