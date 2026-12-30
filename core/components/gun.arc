# Gun
# @group Game
# @icon gun
# Shoots from the camera or from the object with the left mouse button.
class PartGun
  var damage = 34.0                 # Health points taken per hit.
  var every = 0.18                  # Seconds between two shots.
  var reach = 100.0                 # How far it shoots.
  var kick = 5.0                    # How hard hits push.
  var bullet = ""                   # Empty hits at once. A prefab with Projectile flies. (prefab)
  var from_camera = true            # Off shoots where the object faces.
  var beam_color = [1.0, 0.75, 0.3]     # Colour of the shot.
  var sound_name = "shot"           # (sound)
  var bullet_holes = false          # Leaves a hole in what it hits. Things that move stay clean.
  var hole_size = 0.16              # Metres.
  var sound_group = "auto"          # Its group in the Mixer. (group)
  var clock = 1.0
  var beam = null

  fn start(self, me) then
    if self.bullet_holes then
      ready_decals()
    end
  end
  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if key("mouse1") and self.clock * GUN_RATE > self.every then
      self.clock = 0.0
      sound_in(self.sound_group, self.sound_name)
      var c = self.beam_color
      var from = me
      if self.from_camera then
        from = camera
      end
      var d = ahead(from)
      var m = axes(from.rx, from.ry, from.rz)
      var muzzle = [from.x + d[0] * 0.8 + m[0][0] * 0.22 - m[1][0] * 0.18, from.y + d[1] * 0.8 + m[0][1] * 0.22 - m[1][1] * 0.18, from.z + d[2] * 0.8 + m[0][2] * 0.22 - m[1][2] * 0.18]
      if self.bullet != "" then
        var b = spawn(self.bullet, muzzle[0], muzzle[1], muzzle[2])
        b.rx = from.rx
        b.ry = from.ry
        return 0
      end
      var hit = ray(from.x, from.y, from.z, d[0], d[1], d[2], self.reach, me)
      var end_at = [from.x + d[0] * self.reach, from.y + d[1] * self.reach, from.z + d[2] * self.reach]
      if hit != null then
        end_at = [hit.x, hit.y, hit.z]
        send(hit.thing, "hurt", self.damage)
        shove(hit.thing, d[0] * self.kick, d[1] * self.kick, d[2] * self.kick)
        burst(hit.x + hit.nx * 0.1, hit.y + hit.ny * 0.1, hit.z + hit.nz * 0.1, 7, 4, c[0], c[1], c[2])
        if self.bullet_holes then
          stamp_decal("bullet", hit.x, hit.y, hit.z, hit.nx, hit.ny, hit.nz, self.hole_size, 0)
        end
      end
      self.beam = [muzzle, end_at, 0.05]
      shake = clamp(shake + 0.06, 0, 0.3)
    end
    if self.beam != null then
      var c = self.beam_color
      var a = self.beam[0]
      var b = self.beam[1]
      show_line(a[0], a[1], a[2], b[0], b[1], b[2], c[0], c[1], c[2])
      self.beam[2] = self.beam[2] - dt
      if self.beam[2] < 0 then
        self.beam = null
      end
    end
  end
end
