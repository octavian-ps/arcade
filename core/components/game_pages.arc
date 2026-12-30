# Game Pages
# @group Screen
# @icon screen
# The ready pages of a big game and their keys: bag, quests, saved games. Also shows the goals of the quest on the screen.
class PartGamePages
  var bag_key = "i"                 # Empty leaves a page out. (key)
  var quest_key = "j"               # (key)
  var saves_key = "f6"              # Save and load. (key)
  var quick_save = "f5"             # Saves at once. (key)
  var quick_load = "f9"             # Loads the newest saved game. (key)
  var show_goals = true             # The goals of the quest, at the right edge.
  var show_marks = true             # Shows where they are, also behind the edge of the screen.
  var show_status = true            # Health, level and effects of the player, at the top left.

  fn start(self, me) then
    page_keys = [[self.bag_key, "inventory"], [self.quest_key, "journal"], [self.saves_key, "saves"]]
    page_shows = [self.show_goals, self.show_marks, self.show_status]
  end
  fn update(self, me, dt) then
    if self.quick_save != "" then
      if key_hit(self.quick_save) then
        save_game("quick save")
      end
    end
    if self.quick_load != "" then
      if key_hit(self.quick_load) then
        load_last()
      end
    end
  end
end
