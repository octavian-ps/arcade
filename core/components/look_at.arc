# Look At
# @group Movement
# @icon eye
# Always faces another object.
class PartLookAt
  var target = "Player"             # (object)
  var tilt = true                   # Also looks up and down.

  fn late(self, me, dt) then
    var t = find(self.target)
    if t != null then
      turn_to(me, t.x, t.z)
      if self.tilt then
        me.rx = atan2(t.y - me.y, ((t.x - me.x) ^ 2 + (t.z - me.z) ^ 2) ^ 0.5) * 180 / PI
      end
    end
  end
end
