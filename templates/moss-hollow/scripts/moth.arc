# Flies in circles, and swoops down when Pip comes close.
class Moth
  var see = 5.0            # From so many metres away it notices Pip.
  var home = []
  var clock = 0.0
  var swoop = 0.0
  var wait = 1.0
  var aim = []
  var falls = 0.0

  fn start(self, me) then
    self.home = [me.x, me.y]
    self.aim = [me.x, me.y]
    self.clock = random(0, 6)
  end
  fn update(self, me, dt) then
    if self.falls > 0 then
      self.falls = self.falls - dt
      me.y = me.y - (1.6 - self.falls) * 7 * dt
      me.rz = me.rz + 260 * dt
      part(me, "sprite").alpha = clamp(self.falls * 2, 0, 1)
      if self.falls <= 0 then
        remove(me)
      end
      return 0
    end
    self.clock = self.clock + dt
    self.wait = self.wait - dt
    var p = find("Player")
    if self.wait <= 0 and distance(me, p) < self.see then
      self.aim = [p.x, p.y + 0.6]
      self.swoop = 0.9
      self.wait = 2.8
    end
    self.swoop = self.swoop - dt
    var gx = self.home[0] + sin(self.clock * 1.1) * 1.6
    var gy = self.home[1] + sin(self.clock * 2.2) * 0.5
    var fast = 2.2
    if self.swoop > 0 then
      gx = self.aim[0]
      gy = self.aim[1]
      fast = 5.0
    end
    face_to(me, gx - me.x)
    me.x = me.x + clamp(gx - me.x, -1, 1) * fast * dt
    me.y = me.y + clamp(gy - me.y, -1, 1) * fast * dt
    var met = meets(me, 0.5, 0.5)
    if met == "stomp" then
      self.falls = 1.0
      play_sprite(me, "flat")
      sound("squash.wav")
      sparkle(me.x, me.y, 10, 0.8, 0.6, 1)
    elif met == "hit" then
      hurt_pip(me.x)
    end
  end
end
