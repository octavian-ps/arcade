# 2D Camera
# @group Camera
# @icon camera
# Follows somebody in a 2D game: softly, with room to move, looking ahead, and never past the edge of the level. Put it on the camera.
class PartCamera2d
  var target = "Player"           # (object)
  var offset = [0.0, 1.0, 0.0]    # The middle of the picture seen from the target, in metres. Z does nothing.
  var softness_x = 0.15           # Seconds it needs to catch up sideways. (0 to 2)
  var softness_y = 0.25           # And up and down. (0 to 2)
  var room = [1.5, 1.5, 0.0]      # The target can move in a box as wide and high as this before the camera does. Z does nothing.
  var look_ahead = 1.5            # So many metres it looks ahead when the target runs.
  var wait_ground = true          # Follows a jump only when the target lands, or gets near the edge.
  var limits = ""                 # An object as large as the level, the picture stays inside. For a room, give each room its own. (object)
  var room_secs = 0.7             # Seconds the way into another room takes, after the signal limits. (0 to 3)
  var x = 0.0
  var y = 0.0
  var way = 0.0
  var far = 0.0
  var began = false
  var was = 0.0
  var since = 100.0
  var old = [0.0, 0.0]

  fn late(self, me, dt) then
    var t = find(self.target)
    if t == null then
      return 0
    end
    var gx = t.x + self.offset[0]
    var gy = t.y + self.offset[1]
    if not self.began then
      self.x = gx
      self.y = gy
      self.was = t.x
      self.began = true
    end
    var pace = clamp((t.x - self.was) / (dt + 0.00001), -30, 30)
    self.was = t.x
    if abs(pace) > 0.8 then
      self.way = clamp(pace / 5.0, -1, 1)
    end
    self.far = self.far + (self.way * self.look_ahead - self.far) * ease_part(dt, 1.1, false)
    var half = view_opens(me, abs(me.z - t.z))
    var dx = gx - clamp(gx, self.x - self.room[0] / 2, self.x + self.room[0] / 2)
    if dx == 0 then
      gx = self.x
    else
      gx = self.x + dx
    end
    var high = self.room[1] / 2
    if self.wait_ground then
      high = [half * 0.45, 0.05][t.on_ground != 0]
    end
    gy = self.y + gy - clamp(gy, self.y - high, self.y + high)
    self.x = self.x + (gx - self.x) * ease_part(dt, self.softness_x, false)
    self.y = self.y + (gy - self.y) * ease_part(dt, self.softness_y, false)
    var px = self.x + self.far
    var py = self.y
    var l = null
    if self.limits != "" then
      l = find(self.limits)
    end
    if l != null then
      var wide = half * ui_w / ui_h
      px = inside_of(px, l.x, l.sx / 2 - wide)
      py = inside_of(py, l.y, l.sy / 2 - half)
    end
    self.since = self.since + dt
    if self.since < self.room_secs then
      var k = self.since / self.room_secs
      k = k * k * (3 - 2 * k)
      px = self.old[0] + (px - self.old[0]) * k
      py = self.old[1] + (py - self.old[1]) * k
    end
    me.x = px
    me.y = py
  end
  fn signal(self, me, name, value) then
    if name == "limits" then      # another room
      if self.began and value != self.limits then
        self.since = 0.0
        self.old = [me.x, me.y]
      end
      self.limits = value
    elif name == "jump there" then
      self.began = false
      self.since = 100.0
    end
  end
end
