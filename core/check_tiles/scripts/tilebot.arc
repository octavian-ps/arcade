# Tests tilemaps in a running game: running and falling on tiles, changing them, walking around them and through a door. Used by check.sh.
var tile_rounds = 0
class Tilebot
  var failed = 0
  var step = 0
  var clock = 0.0
  var coins = 0
  var walked = false
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn signal(self, me, name, value) then
    var w = find("Walker")
    self.need(self, abs(w.x + 10) + abs(w.z - 30) < 0.8 and abs(w.y - 0.9) < 0.2, "the walker stands behind the walls, not at " + words_of([w.x, w.y, w.z]))
    self.walked = true
  end
  fn start(self, me) then
    tile_rounds = tile_rounds + 1
    self.need(self, tile_at("Level", 26, 4) == "Stone" and tile_at("Level", 14, 3) == "", "a scene starts with the map from the file")
    if tile_rounds == 2 then
      print(["TILES failed", "TILES done"][self.failed == 0])
      quit = true
      return 0
    end
    self.need(self, tile_at("Level", 20, 4) == "Coin" and tile_at("Level", 99, 4) == "", "tile_at")
    self.need(self, tile_of_place("Floor", -15.5, 0, 55.5)[1] == 0 and tile_of_place("Floor", 0, 0, 90) == null, "tile_of_place")
    self.need(self, ray_from(3, 1, 52, 0, 0, -1, 8, null) != null, "a wall made of a shape is solid")
    self.need(self, ray_from(0, 1, 52, 0, 0, -1, 8, null) == null, "its door is open")
    self.need(self, len_of(find("Level").hulls) < 9, "few boxes, " + to_string(len_of(find("Level").hulls)))
    nav_go(find("Walker"), -10, 0, 30)
  end
  fn update(self, me, dt) then
    if tile_rounds == 2 then
      return 0
    end
    self.clock = self.clock + dt
    var r = find("Runner")
    if self.step == 0 and self.clock > 1.5 then
      self.need(self, abs(r.y - 4.8) < 0.1, "the runner stands on the grass, not at " + to_string(r.y))
      self.need(self, abs(find("Box").y - 0.4) < 0.1, "a box lies on the floor, not at " + to_string(find("Box").y))
      self.need(self, find("Ball").y < -1, "a ball falls into the gap")
      for x in [13, 14, 15, 16] then
        set_tile("Level", x, 3, "Planks")
      end
      self.step = 1
    elif self.step > 0 then
      held[key_number("d")] = 1
      var p = tile_of_place("Level", r.x, r.y, r.z)
      if p != null then
        if tile_at("Level", p[0], p[1]) == "Coin" then
          set_tile("Level", p[0], p[1], "")
          self.coins = self.coins + 1
        end
      end
      if self.step == 1 and self.clock > 6 then
        self.need(self, abs(r.x - 5.7) < 0.15 and abs(r.y - 4.8) < 0.1, "over the new bridge up to the stones, not at " + words_of([r.x, r.y]))
        self.need(self, self.coins == 4, "4 coins, not " + to_string(self.coins))
        for x in [26, 27] then
          set_tile("Level", x, 4, "")
          set_tile("Level", x, 5, "")
        end
        self.step = 2
      elif self.step == 2 and self.clock > 9 and (self.walked or self.clock > 25) then
        self.need(self, abs(r.x - 15.7) < 0.15, "where the stones were up to the crates, not at " + to_string(r.x))
        self.need(self, self.walked, "the walker arrives")
        held[key_number("d")] = 0
        self.step = 3
        open_scene("main")
      end
    end
  end
end
