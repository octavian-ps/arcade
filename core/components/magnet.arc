# Magnet
# @group Physics
# @icon magnet
# Pulls bodies towards it, or pushes them away.
class PartMagnet
  var strength = 20.0               # Below zero it pushes away.
  var reach = 6.0                   # How far it works.
  var only = ""                     # Only objects with this name. Empty means all.

  fn update(self, me, dt) then
    for g in rigs then
      var t = g.t
      var far = distance(me, t)
      if far < self.reach and far > 0.2 and t.id != me.id and (self.only == "" or t.name == self.only) then
        var k = self.strength * dt * (1 - far / self.reach) / far / g.im
        shove(t, (me.x - t.x) * k, (me.y - t.y) * k, (me.z - t.z) * k)
      end
    end
  end
end
