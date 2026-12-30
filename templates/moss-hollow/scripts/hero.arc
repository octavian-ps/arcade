# Pip: hearts, getting hurt, and the way back to the last lantern. Walking and jumping is done by the 2D Platformer.
class Hero
  var hearts = 3
  var most = 3
  var safe = 0.0          # seconds in which nothing hurts
  var stun = 0.0
  var gone = false
  var lantern = []        # where Pip wakes up
  var firm = []           # the last safe ground
  var stood = 0.0
  var dust = false

  fn start(self, me) then
    self.lantern = [me.x, me.y]
    self.firm = [me.x, me.y]
    share("seeds", 0)
    share("won", 0)
    share("seeds all", len_of(find_with("seed")))
  end
  fn update(self, me, dt) then
    var walk_ = part(me, "platformer_2d")
    var look = part(me, "sprite")
    self.safe = self.safe - dt
    if self.stun > 0 then
      self.stun = self.stun - dt
      if self.stun <= 0 and not self.gone then
        walk_.works = true
      end
    end
    look.flash = clamp(look.flash - dt * 5, 0, 1)
    look.alpha = [1.0, 0.45][self.safe > 0 and not self.gone and sin(game_time * 38) > 0]
    # remember firm ground, not its very edge
    self.stood = [0.0, self.stood + dt][me.on_ground != 0]
    if self.stood > 0.15 and not self.gone then
      if self.solid(self, me, -0.7) and self.solid(self, me, 0.7) then
        self.firm = [me.x, me.y]
      end
    end
    if me.on_ground and self.dust and me.speed_y > -1 then
      puff(me.x, me.y, 5)
      sound("step1.wav")
    end
    if walk_.state != "dash" then
      part(me, "trail_2d").on = false
    end
    self.dust = not me.on_ground and me.speed_y < -7
    for i in range(0, self.most) then
      show_sprite("small.frames", ["no heart", "heart"][i < self.hearts], 3.5 + i * 3.6, 6, 7)
    end
    show_sprite("small.frames", "seed", 88, 6, 8)
    show_color(1, 0.9, 0.6)
    show_left(to_string(shared("seeds", 0)) + "/" + to_string(shared("seeds all", 0)), 90, 7.6, 4.5)
    show_color(1, 1, 1)
  end
  fn solid(self, me, x) then
    var h = ray(me.x + x, me.y + 0.5, 0, 0, -1, 0, 0.8, me)
    if h == null then
      return false
    end
    return h.thing.name == "Ground"
  end
  fn signal(self, me, name, value) then
    if name == "step" then
      sound(random_of(["step1.wav", "step2.wav"]))
    elif name == "wake" then
      me.x = value[0]
      me.y = value[1] + 0.05
      me.speed_x = 0.0
      me.speed_y = 0.0
      if self.hearts <= 0 then
        self.hearts = self.most
        send_to("Main Camera", "jump there", 0)
      end
      self.gone = false
      self.safe = 1.2
      part(me, "platformer_2d").works = true
      fade(0.02, 0.07, 0.08, 0, 0.3)
    elif name == "dash" then
      self.safe = clamp(self.safe, 0.18, 10)
      puff(me.x, me.y + 0.5, 6)
      part(me, "trail_2d").on = true
    end
  end
  fn ouch(self, me, from_x) then            # something hurts Pip and throws him back
    if self.safe > 0 or self.gone then
      return false
    end
    self.hearts = self.hearts - 1
    self.safe = 1.4
    sound("ouch.wav")
    shake = 0.25
    part(me, "sprite").flash = 1.0
    play_sprite(me, "hurt")
    part(me, "sprite_states").busy = 0.35
    if self.hearts <= 0 then
      self.sleep(self, me)
    else
      self.stun = 0.25
      part(me, "platformer_2d").works = false
      self.leap(self, me, 7)
      part(me, "platformer_2d").vx = [-6.0, 6.0][me.x > from_x]
      part(me, "platformer_2d").stiff = 0.25
    end
    return true
  end
  fn pricked(self, me) then                 # thorns: back to firm ground
    if self.gone then
      return 0
    end
    self.safe = 0.0
    self.ouch(self, me, me.x)
    if not self.gone then
      self.gone = true
      self.back(self, me, self.firm, 0.25)
    end
  end
  fn sleep(self, me) then
    self.hearts = 0
    self.gone = true
    share("fell", shared("fell", 0) + 1)
    send_to("Old Bramble", "again", 0)
    self.back(self, me, self.lantern, 0.6)
  end
  fn back(self, me, place, secs) then
    self.stun = 0.0
    part(me, "platformer_2d").works = false
    fade(0.02, 0.07, 0.08, 1, secs)
    after(secs + 0.1, me.name, "wake", place)
  end
  fn leap(self, me, speed) then             # thrown into the air by somebody else
    var w = part(me, "platformer_2d")
    w.rises = false
    w.ground = 10.0
    w.dash_left = 1
    w.dashing = 0.0
    w.body.ground = false
    w.body.off = 0.1
    me.speed_y = speed + 0.0
  end
  fn late(self, me, dt) then
    if self.gone and part(me, "platformer_2d").works == false then
      me.speed_x = 0.0
      part(me, "platformer_2d").vx = 0.0
    end
  end
end
