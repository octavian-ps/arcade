# Particles
# @group Look
# @icon burst
# Sends out small shining dots: fire, smoke, magic, sparks.
class PartParticles
  var style = "fire"                # (one of: fire, smoke, sparks, magic, fountain, own)
  var per_second = 30.0             # How many.
  var spread = 0.3                  # How far from the middle they begin.
  var own_color = [1.0, 0.6, 0.2]       # For the style own.
  var own_speed = [0.0, 2.0, 0.0]       # For the style own.
  var own_size = 0.2                # For the style own.
  var own_seconds = 1.0             # For the style own.
  var running = true                # Switch it with the signals on, off and toggle.
  var due = 0.0

  fn update(self, me, dt) then
    if not self.running then
      return 0
    end
    self.due = self.due + self.per_second * dt
    while self.due > 1 then
      self.due = self.due - 1
      var x = me.x + random(-1, 1) * self.spread
      var y = me.y
      var z = me.z + random(-1, 1) * self.spread
      if self.style == "fire" then
        bit(x, y, z, random(-0.3, 0.3), random(1.2, 2.6), random(-0.3, 0.3), random(0.4, 0.9), random(0.25, 0.5), 1, random(0.25, 0.6), 0.08, 0, 1)
      elif self.style == "smoke" then
        bit(x, y, z, random(-0.3, 0.3), random(0.6, 1.2), random(-0.3, 0.3), random(1.5, 2.5), random(0.5, 1.0), 0.45, 0.45, 0.48, 0, 0)
      elif self.style == "sparks" then
        bit(x, y, z, random(-3, 3), random(2, 5), random(-3, 3), random(0.3, 0.8), 0.09, 1, 0.8, 0.35, 0.5, 1)
      elif self.style == "magic" then
        bit(x, y, z, random(-0.6, 0.6), random(0.2, 1), random(-0.6, 0.6), random(0.6, 1.4), random(0.08, 0.2), random(0.4, 0.8), 0.35, 1, 0, 1)
      elif self.style == "fountain" then
        bit(x, y, z, random(-1, 1), random(6, 8), random(-1, 1), random(0.8, 1.2), 0.16, 0.45, 0.75, 1, 0.8, 0)
      else
        var c = self.own_color
        var v = self.own_speed
        bit(x, y, z, v[0] + random(-0.2, 0.2), v[1], v[2] + random(-0.2, 0.2), self.own_seconds * random(0.7, 1.2), self.own_size, c[0], c[1], c[2], 0, 1)
      end
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
