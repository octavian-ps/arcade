# Touch Signal
# @group Game
# @icon switch
# Sends any signal to any object when it is touched or left.
class PartTouchSignal
  var only = "Player"               # Only this object counts. Empty means everything. (object)
  var tell = ""                     # (object)
  var on_touch = "on"               # Signal when touched.
  var on_leave = ""                 # Signal when left. Empty sends nothing.
  var once = false                  # Works only the first time.
  var used = false

  fn touch(self, me, other) then
    if (self.only == "" or other.name == self.only) and not (self.once and self.used) then
      self.used = true
      if self.on_touch != "" then
        send_to(self.tell, self.on_touch, 1)
      end
    end
  end
  fn leave(self, me, other) then
    if (self.only == "" or other.name == self.only) and self.on_leave != "" then
      send_to(self.tell, self.on_leave, 1)
    end
  end
end
