# Particle Effect
# @group Look
# @icon burst
# Plays an effect made in the Particles panel: fire, rain, an explosion, magic. The signals play and stop control it.
class PartParticleEffect
  var effect = "fire"               # Made in the Particles panel. (effect)
  var by_itself = true              # Starts at once. Off waits for the signal on, toggle or play.
  var size = 1.0                    # 2 is twice as large.
  var speed = 1.0                   # 2 is twice as fast.
  var tint_color = [1.0, 1.0, 1.0]  # Colours all of it.
  var remove_after = false          # The object vanishes when the effect has ended.
  var run = null

  fn begin(self, me) then
    if self.run != null then
      stop_effect(self.run)
      self.run.of = null
    end
    self.run = play_effect(self.effect, me.x, me.y, me.z)
    if self.run != null then
      self.run.of = me
    end
  end
  fn start(self, me) then
    if self.by_itself then
      self.begin(self, me)
    end
  end
  fn update(self, me, dt) then
    if self.run != null then
      self.run.size = self.size
      self.run.speed = self.speed
      self.run.tint = self.tint_color
      if self.run.done then
        self.run = null
        if self.remove_after then
          remove(me)
        end
      end
    end
  end
  fn signal(self, me, name, value) then
    if name == "play" then
      self.begin(self, me)
    elif name == "stop" then
      stop_effect(self.run)
    elif name == "on" or name == "off" or name == "toggle" then
      var on = self.run != null
      if on then
        on = self.run.stop > 999999
      end
      if switched(on, name) then
        if not on then
          self.begin(self, me)
        end
      else
        stop_effect(self.run)
      end
    end
  end
end
