# Wind Zone
# @group Physics
# @icon arrow
# Blows bodies away inside a ball-shaped area.
class PartWindZone
  var force = [0.0, 15.0, 0.0]      # Direction and strength.
  var reach = 4.0                   # Radius of the area.
  var show_wind = true              # Little particles show where it blows.

  fn update(self, me, dt) then
    for g in rigs then
      if distance(me, g.t) < self.reach then
        shove(g.t, self.force[0] * dt, self.force[1] * dt, self.force[2] * dt)
      end
    end
    if self.show_wind and random(0, 1) < dt * 20 then
      var r = self.reach * 0.7
      bit(me.x + random(-r, r), me.y + random(-r, r), me.z + random(-r, r), self.force[0] * 0.3, self.force[1] * 0.3, self.force[2] * 0.3, 0.8, 0.09, 0.8, 0.9, 1, 0, 0)
    end
  end
end
