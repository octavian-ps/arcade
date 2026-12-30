# Pause Menu
# @group Screen
# @icon text
# P stops the game and shows a menu: go on, start again, louder, quieter, leave.
class PartPauseMenu
  var open_key = "p"                # (key)
  var title = "Paused"
  var snapshot = ""                 # A snapshot of the Mixer while the menu is open. (snapshot)
  var open = false
  var row = 0
  var loud = 1.0

  fn start(self, me) then
    self.loud = load_number("volume", 1.0)
    master_volume(self.loud)
  end
  fn blend(self) then
    if self.snapshot != "" then
      mixer_snapshot(["Normal", self.snapshot][self.open], 0.3)
    end
  end
  fn update(self, me, dt) then
    if key_hit(self.open_key) and (self.open or time_scale > 0) then
      self.open = not self.open
      time_scale = 1.0 - self.open
      self.blend(self)
      sound("click")
    end
    if self.open then
      show_shade(0, 0, 0, 0.7)
      show(self.title, 50, 28, 9)
      var rows = ["Go on", "Start again", "Volume  " + to_string(to_int(self.loud * 100 + 0.5)) + " %", "Leave"]
      self.row = clamp(self.row + key_hit("down") + key_hit("s") - key_hit("up") - key_hit("w"), 0, 3)
      for i in range(0, 4) then
        show_color(0.6, 0.6, 0.6)
        if i == self.row then
          show_color(1, 1, 1)
        end
        show(rows[i], 50, 46 + i * 9, 5)
      end
      show_color(1, 1, 1)
      var turn = key_hit("right") + key_hit("d") - key_hit("left") - key_hit("a")
      if self.row == 2 and turn != 0 then
        self.loud = clamp(self.loud + turn * 0.1, 0, 1)
        master_volume(self.loud)
        save_number("volume", self.loud)
        sound("click")
      end
      if key_hit("enter") or key_hit("space") then
        if self.row == 0 then
          self.open = false
          time_scale = 1.0
          self.blend(self)
        elif self.row == 1 then
          load_scene(scene_name)
        elif self.row == 3 then
          quit_game()
        end
      end
    end
  end
end
