# Plays the template Crystal Hills: the menu, eight crystals, the bag, the portal. Used by check.sh.
class CheckHills
  var at = 0
  var bad = 0

  fn want(self, ok, what) then
    if not ok then
      self.bad = self.bad + 1
      print("FAILED:", what)
    end
  end
  fn tap(self, screen, name) then      # a click on an element
    var s = screen_named(screen)
    s.age = 1.0
    var k = ui_scale(ui_w, ui_h)
    ui_layout(s, ui_w / k, ui_h / k)
    for t in s.items then
      if t.name == name then
        mouse_x = (t.x + t.w / 2) * k
        mouse_y = (t.y + t.h / 2) * k
      end
    end
    clicked[1] = 1
    button[1] = 1
    ui_step(0.0)
    button[1] = 0
    released[1] = 1
    ui_step(0.0)
    released[1] = 0
  end
  fn update(self, me, dt) then
    self.at = self.at + 1
    if scene_name == "main" then
      if self.at == 5 and ui_get("played") != null then
        print("HILLS done")
        quit = true
      elif self.at == 5 then
        self.tap(self, "main_menu", "Settings")
        self.want(self, screen_open("settings"), "the menu opens the settings")
        self.tap(self, "settings", "Back")
        self.tap(self, "main_menu", "Play")
        self.want(self, next_scene == "hills", "Play begins the game: " + next_scene)
      end
      return 0
    end
    var p = find("Player")
    var list = find_all("Crystal")
    if self.at == 5 then
      self.want(self, len_of(list) == 8 and len_of(fx_runs) > 10, "eight crystals and the weather are there")
    elif self.at == 10 then
      ui_keys_press("i")
      self.want(self, screen_open("bag") and grab_off, "I opens the bag")
      ui_keys_press("i")
      self.want(self, not screen_open("bag") and not grab_off, "and closes it")
      ui_keys_press("esc")
      self.want(self, screen_open("pause") and ui_step(0.0), "Esc rests the game")
      ui_keys_press("esc")
    elif self.at > 20 and len_of(list) > 0 then
      p.x = list[0].x                  # stand on it
      p.y = list[0].y
      p.z = list[0].z
      p.speed_y = 0.0
    elif self.at > 20 and not screen_open("you_did_it") then
      self.want(self, has("Crystal") == 8, "all are in the bag: " + to_string(has("Crystal")))
      var portal = find("Portal")
      p.x = portal.x
      p.y = portal.y + 0.5
      p.z = portal.z
    end
    if self.at == 5 or screen_open("you_did_it") then
      if screen_open("you_did_it") then
        self.want(self, find_in(ui_filled("{won time}"), ":") > 0, "the time is shown")
        ui_set("played", 1)
        self.tap(self, "you_did_it", "Quit")
        self.want(self, next_scene == "main", "back to the menu")
      end
    end
  end
end
fn ui_keys_press(name) then
  fresh = [key_number(name)]
  ui_step(0.0)
  fresh = []
end
