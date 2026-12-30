# The voice of an enemy.
class FoeSounds
  var hurt = "hiss.wav"             # (sound)
  var dies = "melt.wav"             # (sound)

  fn signal(self, me, name, value) then
    if name == "hurt" then
      sound_near("cut.wav", me, 1, 25)
      sound_near(self.hurt, me, 0.7, 25)
    elif name == "died" then
      sound_near(self.dies, me, 1, 30)
    end
  end
end
