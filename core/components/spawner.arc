# Spawner
# @group Game
# @icon plus
# Creates prefabs again and again.
class PartSpawner
  var prefab = ""                   # (prefab)
  var every = 2.0                   # Seconds between two.
  var most = 10                     # So many at the same time.
  var in_all = 0                    # So many altogether. 0 never stops.
  var spread = 0.0                  # Random distance from the middle.
  var running = true                # Switch it with the signals on, off and toggle.
  var clock = 0.0
  var made = []
  var count = 0

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.running and self.prefab != "" and self.clock * SPAWN_RATE > self.every and (self.in_all == 0 or self.count < self.in_all) then
      self.clock = 0.0
      var alive = []
      for t in self.made then
        if not t.gone then
          append_list(alive, t)
        end
      end
      if len_of(alive) < self.most * SPAWN_MOST then
        append_list(alive, spawn(self.prefab, me.x + random(-1, 1) * self.spread, me.y, me.z + random(-1, 1) * self.spread))
        self.count = self.count + 1
      end
      self.made = alive
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
    if name == "spawn" and self.prefab != "" then
      spawn(self.prefab, me.x, me.y, me.z)
    end
  end
end
