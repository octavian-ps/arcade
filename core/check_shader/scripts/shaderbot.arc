# Looks at materials made of blocks in a running game: colours, values of one object, pictures, holes and their shadows, corners that move. Used by check.sh.
class Shaderbot
  var frames = 0
  var failed = 0
  var pixel = null
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  # The colour at a place of the world, as the camera sees it.
  fn color_at(self, x, y, z) then
    var m = axes(camera.rx, camera.ry, 0)
    var p = [x - camera.x, y - camera.y, z - camera.z]
    var k = win_h / 2 / (HALF_TAN * camera.sx) / (0 - dot(p, m[2]))
    draw_scene(camera, 0, 0, win_w, win_h)
    call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [to_int(win_w / 2 + dot(p, m[0]) * k), to_int(win_h / 2 + dot(p, m[1]) * k), 1, 1, 6408, 5121, self.pixel])
    var n = int_at(self.pixel)
    if n < 0 then
      n = n + 4294967296
    end
    var out = []
    for i in [0, 1, 2] then
      append_list(out, n - floor(n / 256) * 256)
      n = floor(n / 256)
    end
    return out
  end
  fn is(self, c, r, g, b, words) then
    self.need(self, (c[0] > 120) == r and (c[1] > 120) == g and (c[2] > 120) == b, words + ", not " + to_string(c[0]) + " " + to_string(c[1]) + " " + to_string(c[2]))
  end
  fn start(self, me) then
    self.pixel = alloc(16)
  end
  fn update(self, me, dt) then
    self.frames = self.frames + 1
    if self.frames < 5 then
      return 0
    end
    var red = find("Red")
    self.is(self, self.color_at(self, 0, 0.75, 0.75), true, false, false, "the red box is red")
    self.is(self, self.color_at(self, -3, 0.75, 0.75), false, false, true, "the other one has a colour of its own")
    self.is(self, self.color_at(self, 3, 0.75, 0.75), true, false, true, "a picture of the project")
    self.is(self, self.color_at(self, 5, 0.75, 0.75), false, true, false, "another picture for this object only")
    set_material(red, "tint", [0, 1, 0])
    self.is(self, self.color_at(self, 0, 0.75, 0.75), false, true, false, "a script paints it green")
    self.is(self, self.color_at(self, -3, 0.75, 0.75), false, false, true, "and only this one")
    self.need(self, material_value(red, "tint")[1] == 1 and material_value(find("Blue"), "seen") == 1, "values can be asked for")
    # where its shadow lies, once with and once without the box
    var sun = axes(-60, 40, 0)[2]
    var k = 1.2 / sun[1]
    var spot = [0 - sun[0] * k, 0.0, 0 - sun[2] * k]
    var dark = self.color_at(self, spot[0], 0.01, spot[2])
    set_material(red, "seen", 0)
    var light = self.color_at(self, spot[0], 0.01, spot[2])
    self.need(self, light[0] > dark[0] + 25, "the shadow has holes too: " + to_string(dark[0]) + " and " + to_string(light[0]))
    var through = self.color_at(self, 0, 0.75, 0.75)
    self.need(self, abs(through[0] - through[1]) < 60, "one sees through the hole: " + to_string(through[0]) + " " + to_string(through[1]))
    set_material(red, "seen", 1)
    set_material(red, "up", 3)
    self.is(self, self.color_at(self, 0, 3.75, 0.75), false, true, false, "Move lifts the box")
    light = self.color_at(self, spot[0], 0.01, spot[2])
    self.need(self, light[0] > dark[0] + 25, "and its shadow moves along")
    set_material(red, "up", 0)
    var thin = self.color_at(self, -5.5, 0.75, 0.75)
    self.need(self, thin[2] > thin[0] + 30 and thin[0] > 30, "half see-through: " + to_string(thin[0]) + " " + to_string(thin[2]))
    self.need(self, find("Broken").mat == null and find("Missing").mat == null, "a wrong or missing material is a plain look")
    self.need(self, graph_note == "", "the shaders are right: " + graph_note)
    self.need(self, call(gl, "glGetError", [I], []) == 0, "no complaint of the graphics card")
    if self.failed == 0 then
      print("SHADER done")
    end
    quit = true
  end
end
