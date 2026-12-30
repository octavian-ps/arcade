# Tests decals that scripts and guns leave, and a volume the camera walks out of. Used by check.sh.
class Postbot
  var failed = 0
  var turn = 0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn update(self, me, dt) then
    self.turn = self.turn + 1
    if self.turn == 2 then
      self.need(self, len_of(decal_things) == 1 and len_of(post_things) == 1, "the components are found")
      var d = stamp_decal("arrow", 1, 1.5, 0.1, 0, 0, 1, 0.8, 1)
      self.need(self, abs(d.rx) + abs(d.ry) + abs(d.rz) < 0.01, "an arrow on a wall stands upright")
      d.color = [1, 0, 0]
      d = stamp_decal("arrow", 1, 0, 3, 0, 5, 0, 0.8, 0)
      self.need(self, abs(d.rx + 90) < 0.1 and abs(d.ry) + abs(d.rz) < 0.1, "on the floor it lies flat " + words_of([d.rx, d.ry, d.rz]))
      stamp_decal("no such picture.png", 1, 1, 0, 0, 0, 1, 1, 0)
      stamp_decal("blood", 2, 1, 0.1, 0, 0, 0, 1, 0)
      self.need(self, len_of(stamps) == 4, "four stamps")
    elif self.turn == 5 then
      self.need(self, post_mix(camera)[11] == 0, "inside the box everything is grey")
      self.need(self, abs(post_mix(camera)[6] - 6) < 0.001, "the focus follows the wall")
      camera.x = 2.0
      self.need(self, abs(post_mix(camera)[11] - 0.5) < 0.001, "half way out it is half grey")
      camera.x = 3.5
      self.need(self, post_mix(camera) == null, "outside nothing is left")
      camera.x = 0.0
      part(find("Look"), "post_volume").strength = 0.25
      self.need(self, abs(post_mix(camera)[11] - 0.75) < 0.001, "scripts can change it")
    elif self.turn > 10 and self.turn < 20 then
      button[1] = true
      held[501] = true
    elif self.turn == 20 then
      button[1] = false
      held[501] = false
      self.need(self, len_of(stamps) > 6, "the gun leaves holes")
      self.need(self, stamps[len_of(stamps) - 1].what == "bullet" and abs(stamps[len_of(stamps) - 1].z - 0.1) < 0.01, "where it hit the wall")
      change_setting("decals_max", 5)
      stamp_decal("dirt", 0, 0, 3, 0, 1, 0, 1, 0)
      self.need(self, len_of(stamps) == 5, "no more than the settings allow")
      change_setting("decals_max", 200)
      stamps[0].secs = 0.01
    elif self.turn == 25 then
      self.need(self, len_of(stamps) == 4, "a stamp disappears after its time")
      for i in range(0, 150) then
        stamp_decal(["crack", "blood", "bullet"][i - to_int(i / 3) * 3], i * 0.1 - 7, 0.2 + i * 0.017, 0.1, 0, 0, 1, 0.5, 0)
      end
    elif self.turn == 40 then
      if self.failed == 0 then
        print("POST done")
      end
    end
  end
end
