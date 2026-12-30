# Movement Layer
# @group Animation
# @icon person
# Plays a movement only from one bone on, over everything else: the arms shoot while the legs run.
class PartMovementLayer
  var movement = "shoot"            # The name of the movement in Blender.
  var from_bone = "spine"           # This bone and all that hangs on it. (bone)
  var when = "signal on"            # Once: from beginning to end when the signal below comes. (one of: signal on, always, once)
  var once_signal = "shoot"         # Only for once.
  var speed = 1.0                   # 1 is as made, 2 is twice as fast.
  var figure = ""                   # Whose bones. Empty finds the model it belongs to. (object)

  fn start(self, me) then
    if self.when == "always" then
      self.signal(self, me, "on", 0)
    end
  end
  fn signal(self, me, name, value) then
    var t = limb_figure(me, self.figure)
    if t != null then
      if self.when == "once" and name == self.once_signal then
        animate_part_once(t, self.movement, self.from_bone, self.speed)
      elif name == "on" and self.when != "once" then
        animate_part(t, self.movement, self.from_bone, self.speed)
      elif name == "off" then
        animate_part_stop(t, self.from_bone)
      end
    end
  end
end
