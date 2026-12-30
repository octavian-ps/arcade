# Turns around in the scene while the graphics change, as a menu of a game would do it. Used by check.sh.
class Checkpicture
  var step = 0

  fn update(self, me, dt) then
    self.step = self.step + 1
    var eye = find("Camera")
    eye.ry = eye.ry + 6
    if self.step == 5 then
      stamp_decal("blood", 0, 1, -5.8, 0, 0, 1, 2, 0)
    end
    if self.step == 1 and MODERN != "modern" then
      print("FAILED: the game does not start with modern but with", MODERN)
    end
    for way in [[60, "modern fast"], [120, "classic"], [180, "modern"]] then
      if self.step == way[0] then
        change_setting("graphics", way[1])
      elif self.step == way[0] + 2 and MODERN != way[1] then
        print("FAILED: change_setting to", way[1], "gives", MODERN)
      end
    end
    if self.step == 240 then
      var e = call(gl, "glGetError", [I], [])
      if e != 0 then
        print("FAILED: graphics error", e)
      end
      if hdr_now != null then
        print("FAILED: the picture was not finished")
      end
      print("PICTURE done")
      quit_game()
    end
  end
end
