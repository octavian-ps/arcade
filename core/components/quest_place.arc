# Quest Place
# @group Story
# @icon flag
# A goal of the kind "reach" is done when the player is here. Can also start a quest.
class PartQuestPlace
  var place = ""                    # The name the goal asks for. Empty takes the name of the object.
  var radius = 3.0                  # How near the player has to be, in metres.
  var starts = ""                   # A quest that begins here. (quest)
  var clock = 0.0

  fn update(self, me, dt) then
    self.clock = self.clock - dt
    if self.clock < 0 then
      self.clock = 0.2
      var p = find("Player")
      if p != null then
        if (p.x - me.x) ^ 2 + (p.z - me.z) ^ 2 < self.radius ^ 2 and abs(p.y - me.y) < self.radius + 2 then
          if self.starts != "" then
            start_quest(self.starts)
          end
          if self.place == "" then
            quest_event("reach", me.name, 1)
          else
            quest_event("reach", self.place, 1)
          end
        end
      end
    end
  end
end
