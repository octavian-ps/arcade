# Timer
# @group Game
# @icon clock
# Sends a signal after a time, once or again and again.
class PartTimer
  var seconds = 5.0
  var again = false                 # Starts over every time.
  var from_start = true             # Off waits for the signal on.
  var tell = ""                     # (object)
  var send_signal = "toggle"        # The signal.
  var shown = false                 # Shows the seconds that are left.
  var left = 0.0
  var runs = false

  fn start(self, me) then
    self.left = self.seconds
    self.runs = self.from_start
  end
  fn signal(self, me, name, value) then
    if name == "on" then
      self.left = self.seconds
      self.runs = true
    elif name == "off" then
      self.runs = false
    end
  end
  fn update(self, me, dt) then
    if self.runs then
      self.left = self.left - dt
      if self.shown then
        show(to_string(to_int(self.left) + 1), 50, 8, 7)
      end
      if self.left <= 0 then
        send_to(self.tell, self.send_signal, 1)
        self.left = self.left + self.seconds
        self.runs = self.again
      end
    end
  end
end
