# Camera Zone
# @group Camera
# @icon eye
# While somebody is inside the box of this object, a Virtual Camera is seen, whatever its priority. Its size is the size of the object, a collider is not needed.
class PartCameraTrigger
  var camera_name = ""              # The Virtual Camera. (object)
  var who = "Player"                # (object)
  var inside = false

  fn late(self, me, dt) then
    var t = find(self.who)
    if t == null or len_of(vcams) == 0 then
      return 0
    end
    var m = axes(me.rx, me.ry, me.rz)
    var d = [t.x - me.x, t.y - me.y, t.z - me.z]
    self.inside = true
    for i in range(0, 3) then
      var far = abs(d[0] * m[i][0] + d[1] * m[i][1] + d[2] * m[i][2])
      if far > [me.sx, me.sy, me.sz][i] / 2 then
        self.inside = false
      end
    end
    if self.inside then
      append_list(vcam_zones, self.camera_name)
    end
  end
end
