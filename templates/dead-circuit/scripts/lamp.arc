# A ceiling lamp. The thing itself is the light, its child is the model with the tubes.
class Lamp
  var state = "on"                  # on, flicker or dead
  var usual = 0.1
  var clock = 0.0
  var black = 0.0                   # seconds without current
  var alarm = false
  var now = -1.0
  var tubes = null

  fn start(self, me) then
    self.usual = me.sx
    self.clock = random(0, 0.2)
    self.tubes = me.kids[0]
  end
  fn signal(self, me, name, value) then
    if name == "dark" then
      self.black = value + random(0, 0.4)
    elif name == "kill" and self.state != "dead" then
      self.state = "dead"
      if distance(me, camera) < 14 then
        burst(me.x, me.y, me.z, 14, 2.5, 1, 0.7, 0.3)
        sound_at("sparks.wav", me.x, me.y, me.z, 0.6, 14)
      end
    elif name == "power" then       # the emergency light
      self.alarm = true
      me.r = 1.0
      me.g = 0.09
      me.b = 0.04
      self.tubes.r = 1.0
      self.tubes.g = 0.12
      self.tubes.b = 0.06
    end
  end
  fn update(self, me, dt) then
    self.clock = self.clock - dt
    self.black = self.black - dt
    if self.clock > 0 then
      return 0
    end
    self.clock = 0.06
    var level = 1.0
    if self.alarm then
      level = 0.45 + 0.55 * sin(game_time * 4.2 + me.x * 0.1)
    elif self.state == "dead" then
      level = 0.0
      self.clock = 0.3
    elif self.state == "flicker" then
      self.clock = random(0.03, 0.22)
      if randint(100) < 40 then
        level = random(0.0, 0.7)
      end
    end
    var man = find("Lineman")
    if man.brain.mode != "away" and not self.alarm and level > 0 then
      if (man.x - me.x) ^ 2 + (man.z - me.z) ^ 2 < 42 then      # his current gets into every lamp
        level = level * random(0.0, 1.0)
      end
    end
    if self.black > 0 then
      level = 0.0
    end
    if level != self.now then
      self.now = level
      me.sx = self.usual * level
      self.tubes.glow = 0.9 * level
    end
  end
end
