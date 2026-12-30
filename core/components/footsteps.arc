# Footsteps
# @group Sound
# @icon sound
# Makes step sounds while the object walks on the ground.
class PartFootsteps
  var step_length = 1.9             # Metres between two steps.
  var sound_name = "step"           # (sound)
  var group = "auto"                # Its group in the Mixer. (group)
  var way = 0.0
  var last = null

  fn late(self, me, dt) then
    if self.last != null and me.on_ground then
      self.way = self.way + ((me.x - self.last[0]) ^ 2 + (me.z - self.last[1]) ^ 2) ^ 0.5
      if self.way > self.step_length then
        self.way = 0.0
        sound_in(self.group, self.sound_name)
      end
    end
    self.last = [me.x, me.z]
  end
end
