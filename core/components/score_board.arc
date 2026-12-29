# Score Board
# @group Game
# @icon list
# Counts points and shows them. Collectibles, Health and Breakable send it the signal add.
class PartScoreBoard
  var words = "Score"               # Written before the number.
  var goal = 0                      # Points needed to win. 0 has no goal.
  var x = 50.0                      # Place on the screen in percent.
  var y = 8.0
  var size = 5.0                    # Letter height in percent.
  var tell = ""                     # Objects that get the signal below at the goal. (object)
  var send_signal = "on"            # The signal.
  var points = 0
  var done = false

  fn signal(self, me, name, value) then
    if name == "add" then
      self.points = self.points + value * SCORE_TIMES
      if self.goal > 0 and self.points >= self.goal and not self.done then
        self.done = true
        send_to(self.tell, self.send_signal, self.points)
      end
    elif name == "reset" then
      self.points = 0
      self.done = false
    end
  end
  fn update(self, me, dt) then
    var s = self.words + " " + num(self.points)
    if self.goal > 0 then
      s = s + " / " + num(self.goal)
    end
    show(s, self.x, self.y, self.size)
  end
end
