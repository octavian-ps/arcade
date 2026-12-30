# A gate into another scene.
class WayIn
  var to = "abbey"                  # (scene)
  var quest = ""                    # Shut until this quest has begun. (quest)
  var reach = 3.4
  var gone = false

  fn update(self, me, dt) then
    if dt > 0 and not self.gone and usable(me, self.reach) then
      if self.quest != "" and quest_state(self.quest) == "" then
        vale_line("It is dark in there, and very cold.")
      else
        vale_line("E  Go through")
        if key_hit("e") then
          self.gone = true
          sound("open.wav")
          fade_to_scene(self.to, 0.8)
        end
      end
    end
  end
end
