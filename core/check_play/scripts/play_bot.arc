# Checks in a running game what the new editors make. ./check.sh runs it.
class PlayBot
  var at = 0
  var bad = 0
  var ball = null
  var walker = null
  var tree = null

  fn want(self, ok, what) then
    if not ok then
      self.bad = self.bad + 1
      print("FAILED:", what)
    end
  end
  fn start(self, me) then
    var ground = find("Terrain")
    self.ball = find("Ball")
    self.ball.x = 30.0
    self.ball.z = 12.0
    self.ball.y = ground_height(30.0, 12.0) + 6
    self.walker = find("Walker")
    # stand two metres before the first trunk and walk against it
    for p in land_of(ground).plants then
      if plant_facts(p[0])[4] > 0 and self.tree == null and p[1] > 0.1 and p[1] < 0.9 then
        self.tree = [(p[1] - 0.5) * ground.sx, (p[2] - 0.5) * ground.sz, p[3]]
      end
    end
    self.walker.x = self.tree[0] - 2.0
    self.walker.z = self.tree[1]
    self.walker.y = ground_height(self.walker.x, self.walker.z) + 1.2
    var hit = ray(5, 60, 5, 0, -1, 0, 200, null)
    self.want(self, hit != null, "a ray from above hits the ground")
    if hit != null then
      self.want(self, abs(hit.y - ground_height(5, 5)) < 0.05 and hit.thing.name == "Terrain", "at its height")
      self.want(self, hit.ny > 0.5, "and tells which way it faces")
    end
    self.want(self, ground_height(500, 0) == 0, "beside the terrain the height is 0")
    var way = find_path(-40, -40, 40, 40)
    self.want(self, len_of(way) > 0, "there is a way over the hills")
  end
  # a click of the mouse at the middle of an element, in the time of one picture
  fn press(self, screen, name) then
    var s = screen_named(screen)
    var k = ui_scale(ui_w, ui_h)
    s.age = 1.0
    ui_layout(s, ui_w / k, ui_h / k)
    for t in s.items then
      if t.name == name then
        mouse_x = (t.x + t.w / 2) * k
        mouse_y = (t.y + t.h / 2) * k
      end
    end
    clicked[1] = 1
    button[1] = 1
    ui_step(0.0)
    button[1] = 0
    released[1] = 1
    var rest = ui_step(0.0)
    released[1] = 0
    return rest
  end
  fn screens(self, me) then
    show_screen("pause")
    self.want(self, ui_step(0.01), "the game rests while the pause menu is open")
    self.want(self, grab_off, "and the mouse is free")
    self.press(self, "pause", "Continue")
    self.want(self, not screen_open("pause") and ui_pressed("Continue"), "a click on Continue closes it")
    self.want(self, not ui_step(0.01) and not grab_off, "and the game goes on")
    ui_set("name", "Ada")
    give("coin", 3)
    self.want(self, ui_filled("{name} has {coin}, {Walker.health.points}") == "Ada has 3, 100", "values fill the words: " + ui_filled("{name} has {coin}, {Walker.health.points}"))
    self.want(self, ui_filled("{nobody.is.here}{unknown}") == "0", "and unknown ones do no harm")
    show_screen("settings")
    self.press(self, "settings", "Loud")
    self.want(self, abs(setting("volume_all") - 0.5) < 0.02, "the slider sets the volume: " + num(setting("volume_all")))
    self.press(self, "settings", "Shadows")
    self.want(self, not setting("sun_shadows"), "the tick box turns shadows off")
    self.press(self, "settings", "Shadows")
    self.press(self, "settings", "Back")
    self.want(self, len_of(ui_open) == 1, "only the health bar is left")
    show_screen("bag")
    give("key", 1)
    var slots = screen_named("bag").items[3]
    ui_step(1.0)
    var k = ui_scale(ui_w, ui_h)
    var q = ui_slot_box(slots, 0)
    mouse_x = (q[0] + 5) * k
    mouse_y = (q[1] + 5) * k
    clicked[1] = 1
    button[1] = 1
    ui_step(0.0)
    q = ui_slot_box(slots, 1)
    mouse_x = (q[0] + 5) * k
    ui_step(0.0)
    button[1] = 0
    released[1] = 1
    ui_step(0.0)
    released[1] = 0
    self.want(self, ui_bag()[0][0] == "key", "items change places in the inventory")
    held[501] = 1
    clicked[1] = 1
    ui_step(0.0)
    self.want(self, held[501] == 0 and not clicked[1], "a click on a menu does not reach the game")
    fresh = [key_number("down")]
    ui_step(0.0)
    fresh = [key_number("enter")]
    ui_step(0.0)
    self.want(self, not screen_open("bag"), "arrow keys and Enter press the button")
    ui_step(0.0)
    fresh = []
    var r = play_effect("explosion", 0, 20, 0)
    self.want(self, r != null and len_of(fx_runs) > 1, "scripts can play effects")
  end
  fn update(self, me, dt) then
    self.at = self.at + 1
    if self.at == 5 then
      self.screens(self, me)
    end
    if self.at == 300 then
      self.want(self, len_of(fx_runs) == 1, "the explosion is over, the fire burns on: " + to_string(len_of(fx_runs)))
    end
    if self.at > 30 and self.at < 220 then
      move(self.walker, 2.0 * dt, 0, 0)
    end
    if self.at == 220 then
      var far = ((self.walker.x - self.tree[0]) ^ 2 + (self.walker.z - self.tree[1]) ^ 2) ^ 0.5
      self.want(self, self.walker.x < self.tree[0] + 0.2 or far > 0.3, "a trunk is in the way: " + num(far))
      self.want(self, abs(self.walker.y - 1 - ground_height(self.walker.x, self.walker.z)) < 0.5, "the walker stands on the hill: " + num(self.walker.y - ground_height(self.walker.x, self.walker.z)))
    end
    if self.at == 400 then
      var b = self.ball
      self.want(self, b.y > ground_height(b.x, b.z) + 0.3 and b.y < ground_height(b.x, b.z) + 0.8, "the ball lies on the ground: " + num(b.y - ground_height(b.x, b.z)))
      self.want(self, distance(b, me) > 0 and abs(b.x - 30) + abs(b.z - 12) > 0.5, "and rolled down: " + num(b.x) + " " + num(b.z))
      self.want(self, small_own[0] > 0 and small_own[4] == 500, "Most Lines: the scene had its own target with 500 lines")
      self.want(self, SCREEN_FB == 0 and HOME_FB == 0 and not SCREEN_MANY, "and the interface goes to the window")
      var e = call(gl, "glGetError", [I], [])
      self.want(self, e == 0, "OpenGL is content " + to_string(e))
      if self.bad == 0 then
        print("everything plays")
      end
    end
  end
end
