# The camera of one scene of the show. It glides along its way, and Space goes on to the next scene.
var show_text = true          # stays the same from scene to scene

class LightShow
  var title = "Scene"          # Shown at the start.
  var words = ""               # What there is to see.
  var number = 1               # Which scene this is.
  var count = 1                # How many there are.
  var next = "main"            # Space goes there. (scene)
  var before = "main"          # Backspace goes there. (scene)
  var way = ""                 # Three places for the camera, with / between them: x y z rx ry
  var seconds = 24.0           # From one end of the way to the other. (5 to 90)
  var look = ""                # Project settings only this scene uses: name:value name:value
  var places = []
  var usual = []
  var new_light = true
  var time = 0.0
  var leaving = false

  fn start(self, me) then
    self.places = []
    for p in split_string(self.way, "/") then
      var v = []
      for w in split_string(p, " ") then
        append_list(v, to_float(w))
      end
      append_list(self.places, v)
    end
    self.use_look(self)
    fade(0, 0, 0, 1, 0.01)
    self.glide(self, me)
  end

  # Settings of the project first, then those of this scene. All at once, because each change costs a moment.
  fn use_look(self) then
    load_settings(PROJECT + "/project.txt", 1)
    if self.look != "" then
      for p in split_string(self.look, " ") then
        var v = split_string(p, ":")
        setting_named(v[0]).now = v[1]
      end
    end
    if not self.new_light then
      for p in [["shading", "classic"], ["shadow_kind", "plain"], ["sun_parts", "1"], ["lamp_pictures", "1"], ["max_lights", "8"], ["ao_strong", "0"], ["air_light", "0"], ["gi_mode", "off"]] then
        setting_named(p[0]).now = p[1]
      end
    end
    apply_project()
  end

  # A soft curve through the three places, there and back again.
  fn glide(self, me) then
    var u = 0.5 - 0.5 * cos(self.time / self.seconds * PI)
    var k = [(1 - u) * (1 - u), 2 * u * (1 - u), u * u]
    var v = [0.0, 0.0, 0.0, 0.0, 0.0]
    for i in [0, 1, 2] then
      for j in range(0, 5) then
        v[j] = v[j] + k[i] * self.places[i][j]
      end
    end
    me.x = v[0]
    me.y = v[1]
    me.z = v[2]
    me.rx = v[3]
    me.ry = v[4]
  end

  fn go(self, name) then
    if not self.leaving then
      self.leaving = true
      fade_to_scene(name, 0.6)
    end
  end

  fn update(self, me, dt) then
    var was = self.time
    self.time = self.time + dt
    if was == 0 then
      fade(0, 0, 0, 0, 1.2)
    end
    self.glide(self, me)
    if key_hit("space") or key_hit("right") or mouse_hit() then
      self.go(self, self.next)
    elif key_hit("backspace") or key_hit("left") then
      self.go(self, self.before)
    end
    if key_hit("l") then
      self.new_light = not self.new_light
      self.use_look(self)
    end
    if key_hit("h") then
      show_text = not show_text
    end
    if show_text then
      show_color(1, 1, 1)
      if self.time < 7 then
        show(self.title, 50, 76, 8)
        show(self.words, 50, 83, 3.2)
      end
      show_left(num(self.number) + " / " + num(self.count), 3, 95, 3)
      show("Space next     Backspace back     L light " + ["simple", "new"][self.new_light] + "     H hide text", 50, 95, 2.6)
    end
  end
end
