# The view of the title sways a little, as if one sat in a boat.
class TitleView
  var home = null
  fn update(self, me, dt) then
    if self.home == null then
      self.home = [me.x, me.y, me.ry]
    end
    me.x = self.home[0] + sin(game_time * 0.11) * 1.6
    me.y = self.home[1] + sin(game_time * 0.23) * 0.12
    me.ry = self.home[2] + sin(game_time * 0.09) * 3
  end
end
