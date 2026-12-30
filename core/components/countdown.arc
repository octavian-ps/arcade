# Countdown
# @group Game
# @icon clock
# Runs down and then does something.
class PartCountdown
  var seconds = 60.0                # How long.
  var words = "Time"                # Written before the number. Empty hides it.
  var at_zero = "restart scene"     # (one of: restart scene, send signal, show game over)
  var tell = ""                     # For send signal. (object)
  var send_signal = "on"            # The signal.
  var running = true                # Switch it with the signals on, off and toggle.
  var over = false

  fn update(self, me, dt) then
    if self.running and not self.over then
      self.seconds = self.seconds - dt * COUNTDOWN_RATE
      if self.seconds <= 0 then
        self.seconds = 0.0
        self.over = true
        if self.at_zero == "restart scene" then
          load_scene(scene_name)
        elif self.at_zero == "send signal" then
          send_to(self.tell, self.send_signal, 0)
        else
          sound("lose")
        end
      end
    end
    if self.words != "" then
      show(self.words + " " + to_string(to_int(self.seconds + 0.99)), 50, 8, 5)
    end
    if self.over and self.at_zero == "show game over" then
      show("Game over", 50, 45, 13)
      show("Press {enter}", 50, 56, 5)
      if key_hit("enter") then
        load_scene(scene_name)
      end
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
    if name == "add" then
      self.seconds = self.seconds + value
    end
  end
end
