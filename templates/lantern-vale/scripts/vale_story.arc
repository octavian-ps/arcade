# The valley: the first words, the menu, and the end.
class ValeStory
  var told = false
  var ending = 0.0

  fn start(self, me) then
    ready_prefab("Wickling")
  end
  fn signal(self, me, name, value) then
    if name == "the end" then
      self.ending = 1.2
    end
  end
  fn update(self, me, dt) then
    pause_menu_key()
    if not self.told and scene_clock > 1.5 then
      self.told = true
      if shared("bright", 0) == 0 then
        say("The sun goes down over the vale, and not one lantern is burning.", 5)
      end
    end
    if self.ending > 0 then
      self.ending = self.ending - dt
      if self.ending <= 0 then
        show_screen("the_end")
      end
    end
  end
end
