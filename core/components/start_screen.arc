# Start Screen
# @group Game
# @icon text
# Shows a title and waits for Enter before the game begins.
class PartStartScreen
  var title = "My Game"             # Big letters.
  var words = "Press {enter} to play" # Small letters.
  var waiting = true

  fn start(self, me) then
    time_scale = 0.0
  end
  fn update(self, me, dt) then
    if self.waiting then
      show(self.title, 50, 40, 14)
      show(self.words, 50, 54, 5)
      time_scale = 0.0
      if key_hit("enter") or mouse_hit() then
        self.waiting = false
        time_scale = 1.0
        sound("power")
      end
    end
  end
end
