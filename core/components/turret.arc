# Turret
# @group Enemies
# @icon gun
# Aims at its target and shoots prefabs at it.
class PartTurret
  var target = "Player"             # (object)
  var bullet = ""                   # Has to have a Projectile component. (prefab)
  var reach = 15.0                  # How far it sees.
  var every = 1.2                   # Seconds between two shots.
  var height = 0.0                  # Shoots from this far above its middle.
  var clock = 0.0

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    var t = find(self.target)
    if t == null then
      return 0
    end
    if distance(me, t) > self.reach then
      return 0
    end
    turn_to(me, t.x, t.z)
    if self.clock > self.every and self.bullet != "" then
      var y = me.y + self.height
      var far = distance(me, t)
      var hit = ray(me.x, y, me.z, t.x - me.x, t.y - y, t.z - me.z, far, me)
      var clear = hit == null
      if not clear then
        clear = same(hit.thing, t)
      end
      if clear then
        self.clock = 0.0
        var out = clamp(abs(me.sx), abs(me.sz), 100) * 0.5 + 0.5
        var b = spawn(self.bullet, me.x + (t.x - me.x) / far * out, y + (t.y - y) / far * out, me.z + (t.z - me.z) / far * out)
        turn_to(b, t.x, t.z)
        b.rx = atan2(t.y - b.y, ((t.x - b.x) ^ 2 + (t.z - b.z) ^ 2) ^ 0.5) * 180 / PI
        sound("laser")
      end
    end
  end
end
