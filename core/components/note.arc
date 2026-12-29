# Note
# @group Game
# @icon book
# A letter, sign or diary that can be read. The game waits meanwhile.
class PartNote
  var title = "Note"
  var words = "Write what it says here."     # A | begins a new line.
  var reach = 2.0
  var use_key = "e"                 # (key)
  var tell = ""                     # Told after reading. (object)
  var send_signal = "on"            # The signal.
  var open = false

  fn update(self, me, dt) then
    if self.open then
      show_shade(0.02, 0.02, 0.02, 0.86)
      show_color(0.95, 0.9, 0.78)
      show(self.title, 50, 24, 5.5)
      show_color(0.82, 0.8, 0.74)
      var y = 36.0
      for line in split_string(self.words, "|") then
        show(trim(line), 50, y, 3.4)
        y = y + 5
      end
      show_color(0.6, 0.6, 0.58)
      show("E  Put it back", 50, clamp(y + 5, 60, 82), 3)       # above the place where speech appears
      show_color(1, 1, 1)
      if key_hit(self.use_key) then
        self.open = false
        time_scale = 1.0
        send_to(self.tell, self.send_signal, 1)
      end
    elif dt > 0 then
      if can_use(me, self.reach) then
        show("E  Read", 50, 62, 3.6)
        if key_hit(self.use_key) then
          self.open = true
          time_scale = 0.0
          sound("click")
        end
      end
    end
  end
end
