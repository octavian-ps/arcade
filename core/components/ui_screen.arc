# UI Screen
# @group Look
# @icon screen
# Shows a screen made in the UI panel: a menu, a health bar, an inventory. The signals on, off and toggle open and close it.
class PartUiScreen
  var screen = ""                   # Made in the UI panel. (screen)
  var at_start = true               # Open from the beginning.
  var key = ""                      # This key opens and closes it, for example tab, i or esc. (key)

  fn start(self, me) then
    if self.key != "" then
      append_list(ui_keys, [self.key, self.screen])
    end
    if self.at_start and self.screen != "" then
      show_screen(self.screen)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" or name == "off" or name == "toggle" then
      if switched(screen_open(self.screen), name) then
        show_screen(self.screen)
      else
        hide_screen(self.screen)
      end
    end
  end
end
