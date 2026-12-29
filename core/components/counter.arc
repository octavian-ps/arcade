# Counter
# @group Game
# @icon list
# Counts signals and sends one of its own when there are enough.
class PartCounter
  var goal = 3                      # How many it waits for.
  var counts = "add"                # The signal it counts.
  var tell = ""                     # (object)
  var send_signal = "on"            # The signal.
  var again = false                 # Begins at 0 afterwards.
  var words = ""                    # Shown at the top, for example Fuses. Empty shows nothing.
  var got = 0

  fn signal(self, me, name, value) then
    if name == self.counts and (self.again or self.got < self.goal) then
      self.got = self.got + 1
      if self.got == self.goal then
        send_to(self.tell, self.send_signal, 1)
        if self.again then
          self.got = 0
        end
      end
    end
  end
  fn update(self, me, dt) then
    if self.words != "" then
      show(self.words + "  " + to_string(self.got) + " / " + to_string(self.goal), 50, 5, 4)
    end
  end
end
