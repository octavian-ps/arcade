# Teleporter
# @group Game
# @icon ring
# Whoever touches it appears at another object.
class PartTeleporter
  var to = ""                       # (object)
  var only = ""                     # Only this object. Empty means everything. (object)

  fn touch(self, me, other) then
    var t = find(self.to)
    if t != null and (self.only == "" or other.name == self.only) then
      burst(other.x, other.y, other.z, 14, 4, me.r, me.g, me.b)
      var d = ahead(t)
      other.x = t.x + d[0] * 1.5
      other.y = t.y + abs(other.sy) * 0.5
      other.z = t.z + d[2] * 1.5
      sound("power")
      burst(other.x, other.y, other.z, 14, 4, me.r, me.g, me.b)
    end
  end
end
