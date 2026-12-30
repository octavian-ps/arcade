# Collectible
# @group Game
# @icon star
# Can be picked up. Counts on a Score Board or opens a Door.
class PartCollectible
  var by = "Player"                 # Who may take it. (object)
  var value = 1                     # How much it counts.
  var tell = "Score"                # Who gets the signal: the object with the Score Board or Door. (object)
  var send_signal = "add"           # The signal.
  var sound_name = "coin"           # (sound)
  var sound_group = "auto"          # Its group in the Mixer. (group)

  fn touch(self, me, other) then
    if other.name == self.by then
      send_to(self.tell, self.send_signal, self.value)
      sound_in(self.sound_group, self.sound_name)
      burst(me.x, me.y, me.z, 14, 4, me.r, me.g, me.b)
      remove(me)
    end
  end
end
