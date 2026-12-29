# Screen Text
# @group Screen
# @icon text
# Writes a text on the screen.
class PartScreenText
  var words = "Hello"               # The text.
  var x = 50.0                      # Place in percent: 0 is left, 100 is right. (0 to 100)
  var y = 90.0                      # 0 is the top, 100 is the bottom. (0 to 100)
  var size = 5.0                    # Letter height in percent.
  var text_color = [1.0, 1.0, 1.0]      # Colour.
  var seconds = 0.0                 # Disappears after this time. 0 stays.

  fn update(self, me, dt) then
    if self.seconds == 0 or game_time < self.seconds then
      show_color(self.text_color[0], self.text_color[1], self.text_color[2])
      show(self.words, self.x, self.y, self.size)
      show_color(1, 1, 1)
    end
  end
end
