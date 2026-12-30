# Old Bramble. He leaps at Pip, and sometimes spits burrs. Three jumps on his head send him to sleep.
class Toad
  var lives = 3
  var state = "asleep"     # asleep, stand, crouch, leap, spit, hurt, over
  var wait = 0.0
  var leaps = 0
  var home = []
  var from = 0.0
  var goal = 0.0
  var shots = 0

  fn start(self, me) then
    self.home = [me.x, me.y]
  end
  fn go(self, me, state, secs) then
    self.state = state
    self.wait = secs
    play_sprite(me, [state, "sleep"][state == "asleep" or state == "over"])
  end
  fn signal(self, me, name, value) then
    if name == "again" and self.state != "over" and self.state != "asleep" then       # Pip fell asleep: from the beginning
      self.lives = 3
      self.leaps = 0
      self.go(self, me, "asleep", 0.0)
      after(0.65, me.name, "home", 0)
      send_to("Gate In", "open", 0)
      send_to("Song", "on", 0)
      send_to("Bramble Song", "off", 0)
    elif name == "home" then
      me.x = self.home[0]
      me.y = self.home[1]
    end
  end
  fn update(self, me, dt) then
    var p = find("Player")
    var fast = 1.0 - (3 - self.lives) * 0.17
    self.wait = self.wait - dt
    part(me, "sprite").flash = clamp(part(me, "sprite").flash - dt * 4, 0, 1)
    if self.state == "over" then
      return 0
    elif self.state == "asleep" then
      if p.x > me.x - 9.5 and p.on_ground and not part(p, "hero").gone then
        self.go(self, me, "stand", 1.3)
        sound("croak.wav")
        shake = 0.4
        send_to("Gate In", "close", 0)
        send_to("Song", "off", 0)
        send_to("Bramble Song", "on", 0)
      end
      return 0
    elif self.state == "stand" and self.wait <= 0 then
      if self.leaps >= 2 then
        self.leaps = 0
        self.shots = 3
        self.go(self, me, "spit", 0.5)
        sound("croak.wav")
      else
        self.go(self, me, "crouch", 0.45 * fast)
      end
    elif self.state == "crouch" and self.wait <= 0 then
      self.from = me.x
      self.goal = clamp(p.x, self.home[0] - 8, self.home[0] + 5.5)
      self.leaps = self.leaps + 1
      self.go(self, me, "leap", 0.95 * fast)
      sound("boing.wav")
      puff(me.x, me.y, 14)
    elif self.state == "leap" then
      var k = clamp(1 - self.wait / (0.95 * fast), 0, 1)
      me.x = self.from + (self.goal - self.from) * k
      me.y = self.home[1] + 4 * 4.2 * k * (1 - k)
      if self.wait <= 0 then
        me.y = self.home[1]
        self.go(self, me, "stand", 1.15 * fast)
        sound("thud.wav")
        camera_shake(me.x, me.y, 0, 0.7, 0.35)
        puff(me.x - 1.4, me.y, 12)
        puff(me.x + 1.4, me.y, 12)
        if p.on_ground and abs(p.x - me.x) < 2.4 and p.y < me.y + 0.5 then
          hurt_pip(me.x)
        end
      end
    elif self.state == "spit" and self.wait <= 0 then
      if self.shots > 0 then
        self.shots = self.shots - 1
        self.wait = 0.32
        sound("spit.wav")
        throw_burr(me.x, me.y + 1.6, p.x + (self.shots - 1) * 2.2, 1.15)
      else
        self.go(self, me, "stand", 1.0 * fast)
      end
    elif self.state == "hurt" and self.wait <= 0 then
      self.go(self, me, "crouch", 0.3)
    end
    if self.state == "hurt" then
      return 0
    end
    var met = meets(me, 1.15, 2.1)
    if met == "stomp" then
      self.lives = self.lives - 1
      part(me, "sprite").flash = 1.0
      part(p, "hero").safe = 0.7
      sound("squash.wav")
      sound("croak.wav")
      shake = 0.5
      sparkle(me.x, me.y + 2, 22, 0.7, 1, 0.5)
      me.y = self.home[1]
      self.go(self, me, "hurt", 0.9)
      if self.lives <= 0 then
        self.go(self, me, "over", 0.0)
        send_to("Gate Out", "open", 0)
        send_to("Bramble Song", "off", 0)
        send_to("Song", "on", 0)
        say("Old Bramble yawns, and falls asleep.", 4)
      end
    elif met == "hit" then
      hurt_pip(me.x)
    end
  end
end
