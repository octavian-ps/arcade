# Autosave
# @group Game
# @icon save
# Saves the game by itself, in turn into a few slots of its own.
class PartAutosave
  var minutes = 5.0                 # After so many minutes. 0 never does.
  var at_start = true               # Also when the scene begins.
  var slots = 2                     # So many are kept, the oldest is written over.
  var clock = 0.0
  var first = true

  fn save(self) then
    var last = to_int(load_number("autosave", 0)) + 1
    if last > self.slots then
      last = 1
    end
    save_number("autosave", last)
    portrait_later = true
    save_game_as("auto " + to_string(last), tr("Autosave") + ":  " + save_words())
  end
  fn update(self, me, dt) then
    if self.first and scene_clock > 0.5 then
      self.first = false
      if self.at_start and scene_clock < 1 then       # not after a game was loaded
        self.save(self)
      end
    end
    var p = part(find("Player"), "health")
    var alive = true
    if p != null then
      alive = p.points > 0
    end
    self.clock = self.clock + dt
    if self.minutes > 0 and self.clock > self.minutes * 60 and alive then
      self.clock = 0.0
      self.save(self)
    end
  end
end
