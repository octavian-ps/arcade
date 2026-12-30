# Decals, tiles, shapes, own materials, ragdolls, cameras, NavMesh, LOD and culling in one scene: do they get along?
class Togetherbot
  var turn = 0
  var bad = 0
  var came = false

  fn need(self, ok, what) then
    if not ok then
      self.bad = self.bad + 1
      print("FAILED: " + what)
    end
  end
  fn signal(self, me, name, value) then
    self.came = true
  end
  fn update(self, me, dt) then
    self.turn = self.turn + 1
    if self.turn == 5 then
      self.need(self, graph_note == "", "the materials: " + graph_note)
      self.need(self, live_camera() == "Follow", "the smart camera is on")
      self.need(self, decal_like == scene_prog, "the decals know the program of the materials")
      self.need(self, OCCLUSION, "hidden things are left out")
    elif self.turn > 10 and self.turn < 40 then
      held[501] = true
    elif self.turn == 40 then
      held[501] = false
      self.need(self, len_of(stamps) > 2, "the gun leaves holes")
    elif self.turn == 60 then
      ragdoll(find("Pill"))
    elif self.turn == 400 then
      var pill = find("Pill")
      self.need(self, is_limp(pill), "the figure is limp")
      var body = dolls[0].pieces[0]
      self.need(self, body.y > 0.3 and body.y < 0.5 and abs(abs(body.rz) - 90) < 5, "and lies on the tiles, " + to_string(body.y))
      var h = find("Hunter")
      self.need(self, self.came and h.z > 0, "the hunter came through the door, " + to_string(h.x) + " " + to_string(h.z))
      print("TOGETHER done, problems: " + to_string(self.bad))
      quit = getenv("TEST_STAY") == ""
    end
  end
end
