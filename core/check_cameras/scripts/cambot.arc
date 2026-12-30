# Tests virtual cameras: which one is seen, the flights between them, following, rails, walls, zones and shaking. Used by check.sh.
class Cambot
  var at = 0
  var wait = 0.0
  var failed = 0
  var was = null
  var home = null
  var least = 100.0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn near(self, x, y, z, far, words) then
    self.need(self, abs(camera.x - x) + abs(camera.y - y) + abs(camera.z - z) < far, words + ": " + words_of([camera.x, camera.y, camera.z, camera.rx, camera.ry]))
  end
  fn start(self, me) then
    self.home = [camera.x, camera.y, camera.z]
  end
  fn update(self, me, dt) then
    var p = find("Player")
    if self.at == 7 then
      p.x = p.x + dt * 3
    end
    if self.at == 5 then
      self.least = clamp(self.least, 0, camera.sx)
    end
    self.wait = self.wait - dt
    if self.wait > 0 then
      return 0
    end
    self.wait = 1.3
    self.at = self.at + 1
    var n = self.at
    if n == 1 then
      self.wait = 0.1
    elif n == 2 then
      self.need(self, live_camera() == "Back", "the highest priority is seen, not " + live_camera())
      self.near(self, 0, 2.5, 6, 0.1, "behind the player")
      p.ry = 90.0
    elif n == 3 then
      self.near(self, 6, 2.5, 0, 0.3, "it turns with the player")
      self.need(self, abs(short_way(camera.ry - 90)) < 2, "and looks at the player")
      use_camera("Fixed")
      self.wait = 0.5
    elif n == 4 then
      self.need(self, vcam_mix < 0.99 and vcam_mix > 0.2 and camera.x > 0.5 and camera.x < 9.5, "halfway to the next camera: " + to_string(vcam_mix))
    elif n == 5 then
      self.near(self, 10, 5, 10, 0.02, "the fixed camera")
      self.need(self, abs(short_way(camera.ry - 45)) < 1 and camera.rx < -10, "looks at the player: " + words_of([camera.rx, camera.ry]))
      self.need(self, camera.sx < 0.9, "with its own angle of view: " + to_string(camera.sx))
      use_camera("")
      send(find("Rail Camera"), "on", 0)
    elif n == 6 then
      self.need(self, live_camera() == "Rail Camera", "switched on by a signal")
      self.near(self, 0, 4, -6, 0.05, "on the rail next to the player")
    elif n == 7 then
      self.wait = 1.0
    elif n == 8 then
      self.need(self, camera.x > 1.5 and camera.x < p.x + 0.1 and abs(camera.z + 6) < 0.01, "along the rail: " + words_of([camera.x, p.x]))
      send(find("Rail Camera"), "off", 0)
      p.x = 0.0
      p.z = -20.0
      p.ry = 0.0
    elif n == 9 then
      self.need(self, live_camera() == "Side Camera", "the zone shows its camera: " + live_camera())
      self.near(self, 8, 1, -20, 0.05, "from the side")
      self.was = camera.z
      p.z = -20.5
    elif n == 10 then
      self.need(self, camera.z == self.was, "nothing moves in the dead zone")
      p.z = -23.5
    elif n == 11 then
      self.need(self, camera.z < self.was - 0.5 and camera.z > p.z + 0.5, "outside it moves, up to its edge: " + to_string(camera.z))
      p.z = 0.0
      find("Wall").z = 3.0
    elif n == 12 then
      self.need(self, live_camera() == "Back" and camera.z < 3 and camera.z > 1.5, "not through the wall: " + to_string(camera.z))
      find("Wall").z = 60.0
      send(find("Back"), "off", 0)
      send(find("Fixed"), "off", 0)
    elif n == 13 then
      self.need(self, live_camera() == "", "all are off")
      self.near(self, self.home[0], self.home[1], self.home[2], 0.001, "back to the view of the real camera")
      use_camera("Orbit Camera")
    elif n == 14 then
      self.need(self, abs(distance(camera, p) - 5) < 0.4, "around the player: " + to_string(distance(camera, p)))
      self.was = camera.ry
      vcam_by_id(vcam_live)[0].turn[1] = vcam_by_id(vcam_live)[0].turn[1] + 180
      self.wait = 0.05
    elif n == 15 then
      self.need(self, abs(abs(short_way(camera.ry - self.was)) - 180) < 1, "the mouse turns it at once")
      camera_shake(camera.x, camera.y, camera.z, 1.0, 0.5)
      self.wait = 0.1
    elif n == 16 then
      self.need(self, quake > 0.6 and quake < 1, "the view shakes: " + to_string(quake))
      camera_shake(camera.x + 1000, 0, 0, 1.0, 5.0)
      self.wait = 0.6
    elif n == 17 then
      self.need(self, quake < 0.01 and quake > 0, "not from far away: " + to_string(quake))
      send(find("Boom"), "on", 0)
      self.wait = 0.05
    elif n == 18 then
      self.need(self, len_of(quakes) == 2, "the component shakes too")
      if self.failed == 0 then
        print("CAMERAS done")
      end
      quit = true
    end
  end
end
