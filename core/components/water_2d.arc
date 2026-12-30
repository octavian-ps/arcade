# 2D Water
# @group 2D
# @icon drop
# Water seen from the side, as large as the Scale of the object. What lies behind is bent and mirrored. With a Collider 2D that is a trigger, bodies make rings.
class PartWater2d
  var color = [0.25, 0.6, 0.7]
  var deep_color = [0.05, 0.2, 0.3]
  var alpha = 0.75                # 1 lets nothing through. (0 to 1)
  var waves = 0.12                # Metres.
  var wave_speed = 1.0            # (0 to 4)
  var mirror = 0.4                # How much of the picture above is seen in it. (0 to 1)
  var foam = 0.6                  # The bright line on top. (0 to 1)
  var layer = "Front"             # (layer)
  var order = 0
  var splash = "splash"           # An effect for bodies that fall in. Empty makes drops of its own. (effect)
  var rings = []

  fn start(self, me) then
    self.rings = []
    if self.splash == "splash" and not exists(asset_file("effects", "splash.fx")) then
      self.splash = ""
    end
    flat_add(me, self, "water")
  end
  fn update(self, me, dt) then
    var left = []
    for r in self.rings then
      r[1] = r[1] + dt
      if r[1] < 1.6 then
        append_list(left, r)
      end
    end
    self.rings = left
  end
  fn ring(self, me, other) then
    var hard = clamp(abs(other.speed_y) * 0.04, 0.04, 0.45)
    if len_of(self.rings) < 8 then
      append_list(self.rings, [other.x - me.x, 0.0, hard])
    end
    var y = me.y + me.sy / 2
    if abs(other.y - y) < 2 and hard > 0.08 then
      if self.splash != "" then
        play_effect(self.splash, other.x, y, me.z)
      else
        for i in range(0, 14) then
          bit(other.x + random(-0.3, 0.3), y, me.z + 0.1, random(-2, 2), random(2, 9) * hard * 2 + 1, 0, random(0.4, 0.8), random(0.06, 0.14), 0.7, 0.9, 1.0, 1, 0)
        end
      end
    end
  end
  fn touch(self, me, other) then
    self.ring(self, me, other)
  end
  fn leave(self, me, other) then
    self.ring(self, me, other)
  end
end
