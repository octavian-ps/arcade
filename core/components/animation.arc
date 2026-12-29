# Animation
# @group Animation
# @icon film
# Plays a clip made in the Animation panel. The signals on and off play it forwards and backwards, like a door.
class PartAnimation
  var clip = ""                     # Made in the Animation panel. (clip)
  var by_itself = true              # Starts at once. Off waits for the signal on or toggle.
  var speed = 1.0                   # 1 is as made, 2 is twice as fast.
  var start_at = 0.0                # Seconds into the clip where it begins. Lets copies move out of step.
  var tell = ""                     # Told when a clip that plays once has ended. (object)
  var send_signal = "on"            # The signal.
  var forward = false
  var told = true

  fn start(self, me) then
    self.forward = self.by_itself == true
    if self.clip != "" then
      var m = motion_for(me)
      if not start_clip(m, self.clip, 0.0) then
        print("Animation not found: " + self.clip + " (on " + me.name + ")")
        return 0
      end
      m.speed = self.speed
      m.at = self.start_at + 0.0
      m.on = self.forward
      self.told = not self.forward
    end
  end
  fn signal(self, me, name, value) then
    var m = motion_for(me)
    if name == "play" then
      self.told = false
      self.forward = true
      m.speed = self.speed
      if value == 1 or value == "" then
        start_clip(m, self.clip, 0.1)
      elif not start_clip(m, value, 0.15) then
        print("Animation not found: " + value)
      end
    elif name == "stop" then
      m.on = false
    elif name == "on" or name == "off" or name == "toggle" then
      self.forward = switched(self.forward, name)
      if m.clip != null then
        if m.clip.mode == "once" then
          m.speed = self.speed * (self.forward * 2 - 1)
          m.on = true
          m.done = false
          self.told = false
        else
          m.on = self.forward
        end
      end
    end
  end
  fn late(self, me, dt) then
    if not self.told then
      var m = motion_for(me)
      if m.done then
        self.told = true
        if self.forward then
          send_to(self.tell, self.send_signal, 1)
        end
      end
    end
  end
end
