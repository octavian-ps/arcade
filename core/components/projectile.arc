# Projectile
# @group Game
# @icon arrow
# Flies straight on and hurts what it hits. Make a prefab of it for Gun and Turret.
class PartProjectile
  var speed = 20.0                  # Metres per second.
  var damage = 20.0                 # Health points taken.
  var seconds = 4.0                 # Disappears after this time.
  var push = 3.0                    # How hard it pushes.

  fn update(self, me, dt) then
    var d = ahead(me)
    var step = self.speed * dt
    var hit = ray(me.x, me.y, me.z, d[0], d[1], d[2], step + 0.05, me)
    if hit != null then
      send(hit.thing, "hurt", self.damage)
      shove(hit.thing, d[0] * self.push, d[1] * self.push, d[2] * self.push)
      burst(hit.x, hit.y, hit.z, 10, 4, me.r, me.g, me.b)
      remove(me)
      return 0
    end
    me.x = me.x + d[0] * step
    me.y = me.y + d[1] * step
    me.z = me.z + d[2] * step
    self.seconds = self.seconds - dt
    if self.seconds < 0 then
      remove(me)
    end
  end
end
