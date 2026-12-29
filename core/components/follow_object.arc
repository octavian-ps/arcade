# Follow Object
# @group Movement
# @icon move
# Goes after another object, softly or like glued.
class PartFollowObject
  var target = "Player"             # (object)
  var gap = [0.0, 2.0, 0.0]         # Where it stays, seen from the target.
  var softness = 0.2                # 0 sticks at once, 1 is very lazy. (0 to 1)

  fn late(self, me, dt) then
    var t = find(self.target)
    if t != null then
      var k = clamp(dt / (self.softness + 0.001), 0, 1)
      me.x = me.x + (t.x + self.gap[0] - me.x) * k
      me.y = me.y + (t.y + self.gap[1] - me.y) * k
      me.z = me.z + (t.z + self.gap[2] - me.z) * k
    end
  end
end
