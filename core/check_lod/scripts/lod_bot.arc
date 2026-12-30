# Tests the steps of an LOD Group and the setting Skip Hidden Things in a game. Used by check.sh.
class LodBot
  var failed = 0
  var frames = 0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn late(self, me, dt) then
    self.frames = self.frames + 1
    var w = find("Wave")
    var door = find("Door")
    if self.frames == 3 then
      self.need(self, w.lod == 1 and w.model.tris < 392 * 0.46, "step 1 a few metres away: " + to_string(w.lod))
      camera.z = 16.0
    elif self.frames == 5 then
      self.need(self, w.lod == 2, "step 2 further away: " + to_string(w.lod))
      part(w, "lod_group").step_2 = 0.0        # a script may change it
    elif self.frames == 25 then
      self.need(self, w.lod == 1, "without step 2 it is step 1 again: " + to_string(w.lod))
      camera.z = 5.5
    elif self.frames == 27 then
      self.need(self, w.lod == 0, "near it is whole: " + to_string(w.lod))
      camera.z = 10.0
    elif self.frames == 90 then
      self.need(self, drawn_not >= 28, "the balls behind the door are skipped: " + to_string(drawn_not))
      door.y = 20.0
    elif self.frames == 95 then
      self.need(self, drawn_not < 3, "and drawn when it is open: " + to_string(drawn_not))
      if self.failed == 0 then
        print("LOD done")
      end
      quit = true
    end
  end
end
