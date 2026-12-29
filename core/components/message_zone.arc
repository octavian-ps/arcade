# Message Zone
# @group Screen
# @icon text
# Says a line at the bottom of the screen when the player walks in.
class PartMessageZone
  var words = "Something is wrong here."
  var seconds = 4.0
  var who = "Player"                # (object)
  var once = true                   # Only the first time.
  var used = false

  fn touch(self, me, other) then
    if other.name == self.who and not (self.once and self.used) then
      self.used = true
      say(self.words, self.seconds)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" then
      say(self.words, self.seconds)
    end
  end
end
