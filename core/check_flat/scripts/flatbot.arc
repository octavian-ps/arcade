# Tests 2D games: walking, slopes, jumps, walls, platforms, bodies, movements of sprites, layers and the camera. Used by check.sh.
class Flatbot
  var at = 0
  var wait = 0.0
  var failed = 0
  var top = 0.0
  var low = 0.0
  var steps = 0
  var air = 0
  var plan = null
  var clock = 0.0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn press(self, list) then
    for k in ["a", "d", "s", "w", "space", "shift"] then
      held[key_number(k)] = contains(list, k)
    end
  end
  fn put(self, x, y) then
    var p = find("Player")
    p.x = x
    p.y = y
    p.speed_x = 0.0
    p.speed_y = 0.0
    part(p, "platformer_2d").vx = 0.0
    self.top = -100.0
    self.low = 100.0
    self.air = 0
  end
  fn hit(self, k) then
    append_list(fresh, key_number(k))
  end
  fn update(self, me, dt) then
    var p = find("Player")
    var w = part(p, "platformer_2d")
    self.top = clamp(p.y, self.top, 1000)
    self.low = clamp(p.y, -1000, self.low)
    self.air = self.air + (p.on_ground == 0)
    if self.at >= 16 and self.at <= 17 then    # the lift goes to the right, then up
      var l = find("Lift")
      if self.at == 16 then
        l.x = l.x + 2 * dt
      else
        l.y = l.y + 2 * dt
      end
    end
    self.wait = self.wait - dt
    if self.wait > 0 then
      return 0
    end
    self.wait = 1.0
    self.at = self.at + 1
    var n = self.at
    if n == 1 then
      self.wait = 0.6
    elif n == 2 then
      self.need(self, p.on_ground and abs(p.y) < 0.03 and w.state == "stand", "stands on the ground: " + to_string(p.y) + " " + w.state)
      self.press(self, ["d"])
      self.wait = 0.5
    elif n == 3 then
      self.need(self, abs(p.speed_x - 6.5) < 0.1 and w.state == "run", "runs as fast as it says: " + to_string(p.speed_x))
      self.press(self, ["space"])
      self.put(self, 2, 0)
      self.hit(self, "space")
      self.wait = 1.4
    elif n == 4 then
      self.need(self, abs(self.top - 3.2) < 0.2, "a long jump is as high as it says: " + to_string(self.top))
      self.put(self, 2, 0)
      self.press(self, ["space"])
      self.hit(self, "space")
      self.wait = 0.08
    elif n == 5 then
      self.press(self, [])
    elif n == 6 then
      self.need(self, self.top > 0.6 and self.top < 2.3, "a short one is lower: " + to_string(self.top))
      self.put(self, 9, 0)
      self.press(self, ["d"])
      self.wait = 1.9
    elif n == 7 then
      self.need(self, self.top > 2.95 and self.top < 3.15 and self.air < 4 and p.x > 18, "over the hill without leaving the ground: " + words_of([p.x, p.y, self.top, self.air]))
      self.put(self, 12, 1.6)
      self.press(self, [])
    elif n == 8 then
      self.top = p.x
      self.wait = 0.5
    elif n == 9 then
      self.need(self, p.on_ground and abs(p.x - self.top) < 0.01, "stands still on a slope: " + to_string(p.x - self.top))
      self.put(self, 25, 0)
      self.press(self, ["space"])
      self.hit(self, "space")
    elif n == 10 then
      self.need(self, p.on_ground and abs(p.y - 2) < 0.03, "jumps onto a platform from below: " + to_string(p.y))
      self.press(self, ["s"])
      self.hit(self, "space")
    elif n == 11 then
      self.need(self, p.on_ground and abs(p.y) < 0.03, "and down through it: " + to_string(p.y))
      self.put(self, 30, 6)
      self.press(self, ["d"])
      self.wait = 0.7
    elif n == 12 then
      self.need(self, w.state == "wall" and abs(p.speed_y + 2.5) < 0.2, "slides down a wall: " + w.state + " " + to_string(p.speed_y))
      self.press(self, ["d", "space"])
      self.hit(self, "space")
      self.wait = 0.12
    elif n == 13 then
      self.need(self, p.speed_x < -5 and p.speed_y > 5, "jumps away from it: " + words_of([p.speed_x, p.speed_y]))
      self.press(self, ["a"])
      self.put(self, 23.65, 2)
      self.wait = 0.18
    elif n == 14 then
      self.need(self, p.on_ground == 0, "walked off the platform")
      self.press(self, [])
      w.ground = 0.06
      self.hit(self, "space")
      self.wait = 0.05
    elif n == 15 then
      self.need(self, p.speed_y > 4, "still jumps a moment after the edge: " + to_string(p.speed_y))
      self.put(self, 40, 0.5)
      self.wait = 0.4
    elif n == 16 then
      self.clock = p.x - find("Lift").x
    elif n == 17 then
      self.need(self, abs(p.x - find("Lift").x - self.clock) < 0.1 and p.on_ground, "a platform takes it along: " + words_of([p.x, find("Lift").x, p.y, p.on_ground]))
    elif n == 18 then
      self.need(self, abs(p.y - find("Lift").y - 0.25) < 0.08 and p.on_ground, "and lifts it: " + words_of([p.y, find("Lift").y, p.on_ground]))
      self.put(self, 43.5, 0)
      self.press(self, ["d"])
      self.hit(self, "shift")
      self.wait = 0.1
    elif n == 19 then
      self.need(self, p.speed_x > 15 and w.state == "dash", "dashes: " + to_string(p.speed_x))
      self.wait = 0.4
    elif n == 20 then
      self.press(self, [])
      self.need(self, part(find("Zone"), "flatbell").rang > 0, "a trigger notices it")
      var c = find("Corner")
      self.need(self, len_of(c.hulls) == 2 and c.on_ground, "the outline of a corner is two boxes that have landed: " + to_string(len_of(c.hulls)))
      c = find("Crate")
      self.need(self, abs(c.z) < 0.001 and abs(c.rx) + abs(c.ry) < 0.01 and abs(c.rz) < 1 and abs(c.y - 0.5) < 0.02, "a crate lies flat: " + words_of([c.x, c.y, c.rx, c.ry, c.rz]))
      c = find("Ball")
      self.need(self, abs(c.y - 0.5) < 0.02, "a ball has landed: " + to_string(c.y))
      self.sprites(self, p)
    elif n == 21 then
      self.need(self, self.steps >= 2 and self.steps <= 5, "a movement sends its signals: " + to_string(self.steps))
      play_sprite(p, "hit")
      self.wait = 0.3
    elif n == 22 then
      self.need(self, sprite_done(p) and part(p, "sprite").part == 3, "a movement that plays once stays at its end")
      self.put(self, -20, 0)
      self.wait = 1.2
    elif n == 23 then
      var side = 5.0 * ui_w / ui_h
      self.need(self, abs(camera.x - (-12 + side)) < 0.05 and abs(camera.y) < 0.05, "the camera stays inside the level: " + words_of([camera.x, camera.y]))
      var b = part(find("Back"), "parallax")
      var at = flat_wander(flat_of(find("Back")), camera, 5, 8)
      self.need(self, abs(at[0] - camera.x * 0.5) < 0.001 and at[1] == 0, "a background goes half the way of the camera")
      var v = on_view(camera.x + side / 2, camera.y + 2.5, 0)
      self.need(self, abs(v[0] - 75) < 0.1 and abs(v[1] - 25) < 0.1, "places on the screen: " + words_of(v))
      mouse_x = ui_w * 0.5
      mouse_y = ui_h * 0.55
      var h = mouse_ray_hit(100)
      self.need(self, h != null, "the mouse finds the ground")
      if h != null then
        self.need(self, h.thing.name == "Ground", "the mouse finds the ground")
      end
      send(find("Guard"), "go", 0)
      self.wait = 0.05
    elif n == 24 then
      self.need(self, part(find("Guard"), "sprite_animation").name == "hit", "an Animator plays movements of a sprite: " + part(find("Guard"), "sprite_animation").name)
      self.press(self, ["d", "w"])
      find("Rover").x = 199.0
      find("Rover").y = 40.0
      self.wait = 0.5
    elif n == 25 then
      self.press(self, [])
      self.need(self, part(find("Guard"), "sprite_animation").name == "swing", "and goes back at its end")
      var r = find("Rover")
      self.need(self, abs(r.speed_x - r.speed_y) < 0.05 and abs(r.speed_x - 3.535) < 0.1 and part(r, "top_down_2d").state == "walk", "walks in all directions, not faster aslant: " + words_of([r.speed_x, r.speed_y]))
      self.wait = 0.4
    elif n == 26 then
      var r = find("Rover")
      self.need(self, abs(r.speed_x) + abs(r.speed_y) < 0.01 and r.y > 40.5 and r.x < 201.3, "stops, does not fall, and a wall holds it: " + words_of([r.x, r.y]))
      self.put(self, 70, 25)      # so high that it reaches its fastest fall
      self.wait = 2.2
    elif n == 27 then
      self.need(self, p.on_ground and abs(p.y) < 0.03, "a long fall ends on the ground: " + to_string(p.y))
      print("FLAT done, " + to_string(self.failed) + " failed")
      quit = true
    end
  end
  fn sprites(self, p) then
    var m = move_named(flat_pic("four.frames"), "swing")
    var seen = ""
    for i in range(0, 6) then
      seen = seen + to_string(move_place(m, i / 10.0))
    end
    self.need(self, seen == "012101", "there and back: " + seen)
    self.need(self, cell_named(flat_pic("four.frames"), "last") == 3, "parts have names")
    var a = add_sprite("white.png", 50, 5, "Front")
    var b = add_sprite("white.png", 50, 5, "Main")
    var c = add_sprite("white.png", 50, 5, "Front")
    part(c, "sprite").order = -1
    flat_refresh(camera, 5, 8)
    var order = ""
    for f in flat_items then
      if f.t.id == a.id then
        order = order + "a"
      elif f.t.id == b.id then
        order = order + "b"
      elif f.t.id == c.id then
        order = order + "c"
      end
    end
    self.need(self, order == "bca", "layers and numbers put sprites in order: " + order)
    remove(a)
    remove(b)
    remove(c)
    play_sprite(p, "run")
    self.steps = 0
    append_list(p.parts, p.parts[0])          # nothing breaks when a component is there twice
    pop_list(p.parts)
    part(p, "sprite_animation").begin(part(p, "sprite_animation"), p, "run")
  end
  fn signal(self, me, name, value) then
    if name == "step" then
      self.steps = self.steps + 1
    end
  end
end
