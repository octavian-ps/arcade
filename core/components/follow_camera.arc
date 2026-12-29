# Follow Camera
# @group Camera
# @icon camera
# Flies softly behind an object and does not go through walls. Put it on the camera.
class PartFollowCamera
  var target = "Player"             # (object)
  var distance_back = 6.5           # Metres behind the target.
  var height = 3.0                  # Metres above it.
  var look_down = 18.0              # Degrees.
  var softness = 0.12               # 0 is stiff, 1 is lazy. (0 to 1)
  var turn_along = true             # Turns with the target. Off always looks the same way.
  var avoid_walls = true            # Comes closer when a wall is in between.

  fn late(self, me, dt) then
    var t = find(self.target)
    if t == null then
      return 0
    end
    var k = clamp(dt / (self.softness + 0.001), 0, 1)
    if self.turn_along then
      var way = t.ry - me.ry
      way = way - floor((way + 180) / 360.0) * 360
      me.ry = me.ry + way * k
    end
    var a = me.ry * PI / 180
    var gx = t.x + sin(a) * self.distance_back * CAM_BACK
    var gy = t.y + self.height * CAM_BACK
    var gz = t.z + cos(a) * self.distance_back * CAM_BACK
    if self.avoid_walls then
      var hit = ray(t.x, t.y + 0.5, t.z, gx - t.x, gy - t.y - 0.5, gz - t.z, self.distance_back * CAM_BACK + 0.5, t)
      if hit != null then
        if hit.thing.rig == null then
          var part = clamp((hit.far - 0.4) / (((gx - t.x) ^ 2 + (gy - t.y - 0.5) ^ 2 + (gz - t.z) ^ 2) ^ 0.5), 0.1, 1)
          gx = t.x + (gx - t.x) * part
          gy = t.y + 0.5 + (gy - t.y - 0.5) * part
          gz = t.z + (gz - t.z) * part
        end
      end
    end
    me.x = me.x + (gx - me.x) * k
    me.y = me.y + (gy - me.y) * k
    me.z = me.z + (gz - me.z) * k
    me.rx = 0 - self.look_down
  end
end
