# Cutscene
# @group Animation
# @icon camera
# Shows the picture of another camera while a clip plays, with black bars. The player waits until it is over.
class PartCutscene
  var view = ""                     # The camera to look through. Animate it, or hang it on something animated. (object)
  var clip = ""                     # Plays on this object. (clip)
  var at_start = true               # Off waits for the signal on.
  var bars = 11.0                   # Height of the black bars in percent. (0 to 25)
  var player = "Player"             # Stands still meanwhile. (object)
  var skip_key = "enter"            # Ends it early. (key)
  var once = true                   # Only the first time.
  var tell = ""                     # Told when it is over. (object)
  var send_signal = "on"            # The signal.
  var running = false
  var seen = false
  var clock = 0.0
  var shown = 0.0
  var was = null
  var held_still = null

  fn begin(self, me) then
    var eye = find(self.view)
    if self.running or (self.once and self.seen) then
      return 0
    end
    if eye == null or clip_of(self.clip) == null then
      print("Cutscene on " + me.name + " needs a camera and a clip.")
      return 0
    end
    self.running = true
    self.seen = true
    self.clock = 0.0
    self.was = camera
    camera = eye
    self.held_still = []
    var p = find(self.player)
    if p != null then
      for q in p.parts then           # its scripts rest, colliders and the body stay
        if q.brain != null and q.kind != "physics_body" then
          append_list(self.held_still, [q, q.hooks])
          fresh_parts = true
          q.hooks = [q.hooks[0], 0, q.hooks[2], q.hooks[3], 0, q.hooks[5]]
        end
      end
    end
    start_clip(motion_for(me), self.clip, 0.0)
  end
  fn finish(self, me) then
    self.running = false
    camera = self.was
    for h in self.held_still then
      h[0].hooks = h[1]
    end
    fresh_parts = true                # they want to be called again
    send_to(self.tell, self.send_signal, 1)
  end
  fn start(self, me) then
    if self.at_start then
      self.begin(self, me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" then
      self.begin(self, me)
    elif name == "off" and self.running then
      self.finish(self, me)
    end
  end
  fn late(self, me, dt) then
    self.shown = towards(self.shown, 0.0 + self.running, dt * 2.5)
    if self.shown > 0 and self.bars > 0 then
      show_color(0, 0, 0)
      show_bar(0, 0, 100, self.bars * self.shown, 1)
      show_bar(0, 100 - self.bars * self.shown, 100, self.bars * self.shown, 1)
      show_color(1, 1, 1)
    end
    if self.running then
      self.clock = self.clock + dt
      if self.clock > 0.3 and (self.clock >= clip_of(self.clip).long or key_hit(self.skip_key)) then
        self.finish(self, me)
      end
    end
  end
end
