# Crystal Hunt
# @icon star
# The rules of this game: find all crystals, then the portal opens.
class CrystalHunt
  var goal = 8                      # Crystals to find.
  var found = 0
  var open = false
  var won = false

  fn start(self, me) then
    ui_set("goal", self.goal)
    fade(0, 0, 0, 0, 1)
    say("Find the crystals. They shine from far away.", 5)
  end
  fn update(self, me, dt) then
    if has("Crystal") > self.found then             # a component Item put one into the bag
      self.found = has("Crystal")
      play_effect("magic", me.x, me.y, me.z)
      if self.found < self.goal then
        say(to_string(self.goal - self.found) + " to go", 2)
      end
    end
    var portal = find("Portal")
    if self.found >= self.goal and not self.open then
      self.open = true
      send(portal, "on", 1)
      say("A portal has opened, on the hill with the light.", 6)
      sound("power")
    end
    if self.open and not self.won then
      if distance(me, portal) < 2.5 then
        self.won = true
        ui_set("won time", time_words(scene_clock))
        play_effect("explosion", portal.x, portal.y + 1, portal.z)
        show_screen("you_did_it")
      end
    end
  end
end
