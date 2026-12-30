# Teaches Pip to dash.
class WindLeaf
  var home = 0.0
  var turned = false
  fn start(self, me) then
    self.home = me.y
  end
  fn update(self, me, dt) then
    me.y = self.home + sin(game_time * 2) * 0.15
    me.rz = sin(game_time * 1.3) * 10
    var p = find("Player")
    if abs(p.x - me.x) < 0.9 and abs(p.y + 0.6 - me.y) < 1.6 then
      part(p, "platformer_2d").dash = 18.0
      sound("wind_leaf.wav")
      sparkle(me.x, me.y, 30, 0.5, 1, 0.9)
      say("The wind leaf! Press " + binding_of("shift") + " to dash, also in the air.", 5)
      play_sprite(p, "cheer")
      part(p, "sprite_states").busy = 0.9
      remove(me)
    end
  end
end
