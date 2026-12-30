# Ability Shot
# @group Fight
# @icon arrow
# What an ability with the way "shot" sends off. Put it on a prefab of your own to give a shot another look.
class PartAbilityShot
  var speed = 16.0                  # Metres per second.
  var ability = ""                  # (hidden)
  var left = 20.0                   # (hidden)
  var owner = null

  fn update(self, me, dt) then
    var d = ahead(me)
    var step = self.speed * dt
    var hit = ray(me.x, me.y, me.z, d[0], d[1], d[2], step + 0.1, me)
    if hit != null then
      if self.owner == null then
        remove(me)
        return 0
      end
      if not same(hit.thing, self.owner) then
        var t = hit.thing
        while part(t, "health") == null and t.parent != 0 then       # the arm belongs to the figure
          t = thing_by_id(t.parent)
        end
        if part(t, "health") != null and not same(t, self.owner) then
          if hostile(self.owner, t) or team_of(t) == "" then
            ability_hits(self.ability, self.owner, t)
          end
        end
        burst(hit.x, hit.y, hit.z, 12, 4, me.r, me.g, me.b)
        remove(me)
        return 0
      end
    end
    me.x = me.x + d[0] * step
    me.y = me.y + d[1] * step
    me.z = me.z + d[2] * step
    self.left = self.left - step
    if self.left < 0 then
      remove(me)
    end
  end
end
