# Animator
# @group Animation
# @icon states
# Switches between animations by itself: stand, walk, jump. Draw the states and their arrows in the Animator panel.
class PartAnimator
  var states = ""                   # Made in the Animator panel. (animator)
  var speed = 1.0                   # How fast everything plays.
  var carries = false               # A movement of a model with bones moves the object, as far as it walks in Blender.
  var puppet = null

  fn start(self, me) then
    self.puppet = new_puppet(me, self.states)
    if self.puppet == null and self.states != "" then
      print("Animator not found: " + self.states + " (on " + me.name + ")")
    end
  end
  fn late(self, me, dt) then
    if self.puppet != null then
      if self.puppet.model != null then
        animate_along(self.puppet.model, self.carries, me)
      end
    end
  end
  fn signal(self, me, name, value) then
    if self.puppet != null then
      var p = param_named(self.puppet.plan, name)
      if p != null then
        if p[1] == "signal" then       # many senders have no value to give, like a button
          p[2] = 1.0
        elif p[1] == "switch" then
          p[2] = 1.0 - (p[2] != 0)
        else
          p[2] = to_float(to_string(value))
        end
      end
    end
  end
  fn update(self, me, dt) then
    if self.puppet != null then
      step_puppet(self.puppet, dt * self.speed)
      if self.puppet.state != null then
        motion_for(me).speed = self.puppet.state[2] * self.speed
      end
    end
  end
end
