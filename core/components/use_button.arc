# Use Button
# @group Game
# @icon switch
# The player presses E next to it and it sends a signal.
class PartUseButton
  var who = "Player"                # (object)
  var reach = 2.5                   # How near the player has to be.
  var use_key = "e"                 # (key)
  var words = "Press {e}"           # Shown when it can be used.
  var tell = ""                     # (object)
  var send_signal = "toggle"        # The signal.

  fn update(self, me, dt) then
    var p = find(self.who)
    if p != null then
      if distance(p, me) < self.reach then
        show(self.words, 50, 80, 4.5)
        if key_hit(self.use_key) then
          sound("click")
          send_to(self.tell, self.send_signal, 0)
        end
      end
    end
  end
end
