# Reverb Zone
# @group Sound
# @icon sound
# Inside this box or ball every sound echoes like in a real room. At the edge it blends into what is outside.
class PartReverbZone
  var room = "Hall"                 # Own uses the values below. (one of: Bathroom, Living Room, Corridor, Hall, Church, Cave, Tunnel, Forest, Street, Underwater, Own)
  var shape = "box"                 # A ball is as wide as Width. (one of: box, ball)
  var width = 10.0                  # Metres, with this object in the middle.
  var height = 5.0                  # Metres.
  var depth = 10.0                  # Metres.
  var edge = 2.0                    # Metres outside of it in which it fades away. (0 to 20)
  var amount = 1.0                  # Times the strength of the room. (0 to 2)
  var own_strength = 0.4            # For Own. (0 to 1)
  var own_seconds = 2.5             # For Own: how long it rings. (0.1 to 20)
  var own_bright = 0.8              # For Own: how much of the high tones comes back. (0 to 1)
  var snapshot = ""                 # A snapshot of the Mixer while the ears are inside. (snapshot)
  var values = null
  var inside = false

  fn start(self, me) then
    var r = room_named(self.room)
    if r == null then
      r = [self.own_strength, self.own_seconds, self.own_bright, 0.83, 0.05, 1.26]
    end
    self.values = copy_list(r)
    self.values[0] = clamp(r[0] * self.amount, 0, 1)
  end
  fn how_deep(self, me) then        # 1 inside, 0 further away than the edge
    var ears = who_hears()
    var d = [ears.x - me.x, ears.y - me.y, ears.z - me.z]
    var out = 0.0
    if self.shape == "ball" then
      out = dot(d, d) ^ 0.5 - self.width / 2
    else
      var m = axes(me.rx, me.ry, me.rz)
      var half = [self.width / 2, self.height / 2, self.depth / 2]
      for i in [0, 1, 2] then
        out = out + clamp(abs(dot(d, m[i])) - half[i], 0, 100000) ^ 2
      end
      out = out ^ 0.5
    end
    return clamp(1 - out / clamp(self.edge, 0.001, 1000), 0, 1)
  end
  fn late(self, me, dt) then
    var k = self.how_deep(self, me)
    if k > 0 then
      in_zone(k, self.values)
    end
    if self.snapshot != "" and (k > 0.5) != self.inside then
      self.inside = k > 0.5
      mixer_snapshot(["Normal", self.snapshot][self.inside], 0.5)
    end
  end
end
