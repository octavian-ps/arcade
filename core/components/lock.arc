# Lock
# @group Game
# @icon door
# Needs something from the bag before it sends its signal, for example to a Door.
class PartLock
  var item_name = "Key"             # What it needs.
  var count = 1                     # How many of it.
  var use_up = true                 # Takes them out of the bag.
  var reach = 2.2
  var use_key = "e"                 # (key)
  var words = "E  Unlock"
  var missing = "It is locked."     # Said when something is missing.
  var tell = ""                     # (object)
  var send_signal = "on"            # The signal.
  var done = false

  fn update(self, me, dt) then
    if not self.done and dt > 0 then
      if can_use(me, self.reach) then
        show(self.words, 50, 62, 3.6)
        if key_hit(self.use_key) then
          if has(self.item_name) >= self.count then
            if self.use_up then
              take(self.item_name, self.count)
            end
            self.done = true
            sound("click")
            send_to(self.tell, self.send_signal, 1)
          else
            sound("hurt")
            say(self.missing, 3)
          end
        end
      end
    end
  end
end
