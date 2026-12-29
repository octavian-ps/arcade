# Sign
# @group Game
# @icon text
# Shows a text when the player is near.
class PartSign
  var words = "Hello!"              # The text.
  var who = "Player"                # (object)
  var reach = 3.5                   # How near.
  var size = 4.5                    # Letter height in percent.

  fn update(self, me, dt) then
    var p = find(self.who)
    if p != null then
      if distance(p, me) < self.reach then
        show(self.words, 50, 86, self.size)
      end
    end
  end
end
