# Water
# @group Physics
# @icon drop
# Bodies float inside the box of this object. Use it with a flat box and no solid collider.
class PartWater
  var lift = 1.6                    # Above 1 things float, below 1 they sink slowly.
  var thickness = 2.0               # How much the water slows things down.
  var waves = 0.05                  # Height of the waves.
  var home = 0.0

  fn start(self, me) then
    self.home = me.y
  end
  fn update(self, me, dt) then
    me.y = self.home + sin(game_time * 1.3) * self.waves
    var top = me.y + abs(me.sy) / 2
    for g in rigs then
      var t = g.t
      if abs(t.x - me.x) < abs(me.sx) / 2 and abs(t.z - me.z) < abs(me.sz) / 2 and t.y - g.size < top and t.y > me.y - abs(me.sy) / 2 then
        wake_rig(g)
        var under = clamp((top - t.y + g.size) / (g.size * 2), 0, 1)
        t.speed_y = t.speed_y + world.gravity * self.lift * under * dt
        var slow = 1 - clamp(self.thickness * under * dt, 0, 1)
        t.speed_x = t.speed_x * slow
        t.speed_y = t.speed_y * slow
        t.speed_z = t.speed_z * slow
        g.wx = g.wx * slow
        g.wy = g.wy * slow
        g.wz = g.wz * slow
      end
    end
  end
end
