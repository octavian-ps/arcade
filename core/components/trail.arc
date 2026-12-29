# Trail
# @group Look
# @icon burst
# Leaves a glowing trail behind.
class PartTrail
  var seconds = 0.6                 # How long it stays.
  var size = 0.35                   # Width.
  var trail_color = [0.4, 0.8, 1.0]     # Colour.
  var last = null

  fn late(self, me, dt) then
    if self.last == null then
      self.last = [me.x, me.y, me.z]
    end
    var p = self.last
    var far = ((me.x - p[0]) ^ 2 + (me.y - p[1]) ^ 2 + (me.z - p[2]) ^ 2) ^ 0.5
    var gap = self.size * 0.35
    if far > 8 then
      self.last = [me.x, me.y, me.z]
    elif far > gap then
      var n = clamp(to_int(far / gap), 1, 8)
      var c = self.trail_color
      for i in range(1, n + 1) then
        var k = i / (n + 0.0)
        bit(p[0] + (me.x - p[0]) * k, p[1] + (me.y - p[1]) * k, p[2] + (me.z - p[2]) * k, 0, 0, 0, self.seconds, self.size, c[0], c[1], c[2], 0, 1)
      end
      self.last = [me.x, me.y, me.z]
    end
  end
end
