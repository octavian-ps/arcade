# Save Point
# @group Game
# @icon save
# Saves the game when the player touches it, or presses a key next to it.
class PartSavePoint
  var slot = "checkpoint"           # The name of the saved game. The next Save Point with the same name writes over it.
  var use_key = ""                  # Empty saves by touching. It needs a collider with Trigger for that. (key)
  var reach = 2.0                   # How near one has to be to press the key.
  var words = "E  Save"             # Shown then.
  var heals = false                 # Fills up the Health of the player.
  var once = false                  # Works only one time.
  var used = false

  fn save(self, me, who) then
    if self.once and self.used then
      return 0
    end
    self.used = true
    if self.heals then
      send(who, "heal", 1000000)
    end
    burst(me.x, me.y + 0.5, me.z, 16, 3, 0.5, 0.8, 1)
    sound("power")
    save_game(self.slot)
  end
  fn touch(self, me, other) then
    if self.use_key == "" and other.name == "Player" and scene_clock > 1 then
      self.save(self, me, other)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" then
      self.save(self, me, find("Player"))
    end
  end
  fn update(self, me, dt) then
    if self.use_key != "" and dt > 0 and not (self.once and self.used) then
      if usable(me, self.reach) then
        show(tr(self.words), 50, 62, 3.6)
        if key_hit(self.use_key) then
          self.save(self, me, find("Player"))
        end
      end
    end
  end
end
