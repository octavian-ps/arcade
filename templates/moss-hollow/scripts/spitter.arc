# A plant that spits burrs in a high arc when Pip is near.
class Spitter
  var see = 9.0            # Metres.
  var pause = 2.2          # Seconds between two burrs.
  var wait = 0.8
  var aims = false
  var flat = 0.0

  fn update(self, me, dt) then
    if self.flat > 0 then
      self.flat = self.flat - dt
      part(me, "sprite").alpha = clamp(self.flat * 3, 0, 1)
      if self.flat <= 0 then
        remove(me)
      end
      return 0
    end
    var p = find("Player")
    self.wait = self.wait - dt
    var near = abs(p.x - me.x) < self.see and abs(p.y - me.y) < 6
    if not self.aims then
      face_to(me, p.x - me.x)
      if near and self.wait <= 0 then
        self.aims = true
        self.wait = 0.45
        play_sprite(me, "aim")
      elif sprite_done(me) then
        play_sprite(me, "stand")
      end
    elif self.wait <= 0 then
      self.aims = false
      self.wait = self.pause
      play_sprite(me, "spit")
      sound_at("spit.wav", me.x, me.y, 0, 1, 25)
      var side = [-1, 1][p.x > me.x]
      throw_burr(me.x + side * 0.5, me.y + 1.1, p.x, 1.0)
    end
    var met = meets(me, 0.4, 1.35)
    if met == "stomp" then
      self.flat = 0.9
      play_sprite(me, "flat")
      sound("squash.wav")
      sparkle(me.x, me.y + 0.6, 10, 1, 0.5, 0.6)
    elif met == "hit" then
      hurt_pip(me.x)
    end
  end
end
fn throw_burr(x, y, goal_x, secs) then     # it lands there after so many seconds
  var b = spawn("Burr", x, y, 0)
  part(b, "burr").vx = clamp((goal_x - x) / secs, -9, 9)
  part(b, "burr").vy = 12.0 * secs / 2
end
