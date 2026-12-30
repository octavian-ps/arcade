# Win Zone
# @group Game
# @icon star
# Ends the level when the player gets here, or on the signal on.
class PartWinZone
  var who = "Player"                # (object)
  var words = "You made it!"        # Shown in big letters.
  var next_scene_name = ""          # Opened on Enter. Empty plays this one again. (scene)
  var won = false

  fn touch(self, me, other) then
    if other.name == self.who then
      self.win(self)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" then
      self.win(self)
    end
  end
  fn win(self) then
    if not self.won then
      self.won = true
      sound("win")
    end
  end
  fn update(self, me, dt) then
    if self.won then
      show(self.words, 50, 45, 13)
      show("Press {enter}", 50, 56, 5)
      if key_hit("enter") then
        if self.next_scene_name == "" then
          load_scene(scene_name)
        else
          load_scene(self.next_scene_name)
        end
      end
    end
  end
end
