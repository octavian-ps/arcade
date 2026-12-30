# Words that appear while Pip stands here.
class Hint
  var words = ""
  var seen = 0.0
  fn update(self, me, dt) then
    var p = find("Player")
    self.seen = towards(self.seen, abs(p.x - me.x) < 3 and abs(p.y - me.y) < 3, dt * 4)
    var at = on_view(me.x, me.y + 2.5, 0)
    if self.seen > 0.5 and at != null then
      show_color(1, 0.95, 0.8)
      show(self.words, at[0], at[1], 3.6)
      show_color(1, 1, 1)
    end
  end
end
