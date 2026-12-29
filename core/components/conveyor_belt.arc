# Conveyor Belt
# @group Physics
# @icon arrow
# Carries everything that lies on it. Needs a collider.
class PartConveyorBelt
  var speed = 3.0                   # Metres per second in the direction the object faces.
  var running = true                # Switch it with the signals on, off and toggle.

  fn update(self, me, dt) then
    if me.hulls != null then
      var d = ahead(me)
      for h in me.hulls then
        h.belt_x = d[0] * self.speed * self.running
        h.belt_z = d[2] * self.speed * self.running
      end
      if self.running then
        for g in rigs then
          if g.asleep then
            if abs(g.t.x - me.x) < abs(me.sx) + abs(me.sz) and abs(g.t.y - me.y) < 3 and abs(g.t.z - me.z) < abs(me.sx) + abs(me.sz) then
              g.asleep = 0
              g.calm = 0.0
            end
          end
        end
      end
    end
  end
  fn signal(self, me, name, value) then
    self.running = switched(self.running, name)
  end
end
