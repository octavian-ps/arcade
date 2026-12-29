# Breakable
# @group Physics
# @icon burst
# Falls into pieces when it is hit hard or gets hurt.
class PartBreakable
  var strength = 6.0                # Speed of the hit that breaks it.
  var pieces = 6                    # Number of small pieces.
  var tell = ""                     # Objects that get the signal below. (object)
  var send_signal = "add"           # The signal, for example add for a Score Board.
  var broken = false

  fn touch(self, me, other) then
    var fast = ((me.speed_x - other.speed_x) ^ 2 + (me.speed_y - other.speed_y) ^ 2 + (me.speed_z - other.speed_z) ^ 2) ^ 0.5
    if fast > self.strength and game_time > 0.5 then
      self.shatter(self, me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "hurt" then
      self.shatter(self, me)
    end
  end
  fn shatter(self, me) then
    if self.broken then
      return 0
    end
    self.broken = true
    send_to(self.tell, self.send_signal, 1)
    sound("step")
    burst(me.x, me.y, me.z, 10, 4, me.r, me.g, me.b)
    for i in range(0, to_int(clamp(self.pieces, 0, 200))) then
      var p = new_thing("Piece", "box")
      p.sx = me.sx * random(0.2, 0.45)
      p.sy = me.sy * random(0.2, 0.45)
      p.sz = me.sz * random(0.2, 0.45)
      p.x = me.x + random(-0.3, 0.3) * me.sx
      p.y = me.y + random(-0.3, 0.3) * me.sy
      p.z = me.z + random(-0.3, 0.3) * me.sz
      p.r = me.r
      p.g = me.g
      p.b = me.b
      p.look = me.look
      add_part(p, "physics_body")
      add_part(p, "box_collider")
      set_val(add_part(p, "remove_after"), "seconds", num(random(1.5, 3)))
      wake_all(p)
      p.speed_x = me.speed_x * 0.5 + random(-3, 3)
      p.speed_y = me.speed_y * 0.5 + random(1, 4)
      p.speed_z = me.speed_z * 0.5 + random(-3, 3)
    end
    remove(me)
  end
end
