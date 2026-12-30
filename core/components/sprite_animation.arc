# Sprite Animation
# @group 2D
# @icon film
# @needs sprite
# Plays the movements of a cut picture, made in the Sprites panel. In scripts: play_sprite(me, "run").
class PartSpriteAnimation
  var play = ""                   # The movement at the beginning. Empty takes the first one.
  var speed = 1.0                 # 2 is twice as fast.
  var any_start = false           # Begins somewhere in the middle, so that many together do not move alike.
  var name = ""
  var move = null
  var clock = 0.0
  var place = -1
  var done = false
  var look = null

  fn begin(self, me, name) then
    if self.look == null then
      self.look = part(me, "sprite")
    end
    var m = move_named(flat_pic(self.look.picture), name)
    if m == null then
      print("Movement not found: " + name + " (on " + me.name + ")")
    end
    self.name = name
    self.move = m
    self.clock = 0.0
    self.place = -1
    self.done = false
  end
  fn start(self, me) then
    self.look = part(me, "sprite")
    if self.look == null or self.name != "" then
      return 0
    end
    if self.play == "" then
      var all = flat_pic(self.look.picture).moves
      if len_of(all) > 0 then
        self.play = all[0].name
      end
    end
    if self.play != "" then
      self.begin(self, me, self.play)
      if self.any_start then
        self.clock = random(0, 3)
      end
    end
  end
  fn update(self, me, dt) then
    var m = self.move
    if m != null then
      var n = len_of(m.frames)
      if n > 0 then
        self.clock = self.clock + dt * self.speed
        var at = move_place(m, self.clock)
        if at != self.place then             # shortcut: a slow computer may leave pictures out, and their signals; send those too when a game counts them
          self.place = at
          self.look.part = m.frames[at]
          for e in m.events then
            if e[0] == at then
              send(me, e[1], self.name)
            end
          end
        end
        self.done = m.loop == "once" and self.clock * m.speed >= n
      end
    end
  end
  fn signal(self, me, name, value) then
    if name == "play" and typeof(value) == "string" then
      self.begin(self, me, value)
    end
  end
end
