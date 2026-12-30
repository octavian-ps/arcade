# Ragdoll
# @group Physics
# @icon person
# Goes limp and falls like a real body when it dies. Works for models of people and for figures made of several objects.
class PartRagdoll
  var when = "it dies"              # Dies: its Health is at zero, or it gets the signal die. (one of: it dies, signal on, start, only scripts)
  var push = 4.0                    # Thrown away from what hurt it, metres per second. (0 to 20)
  var get_up_after = 0.0            # Seconds until it stands up again. 0 is never. The signal off does it too. (0 to 30)
  var vanish_after = 10.0           # Seconds until the body sinks into the ground. 0 is never. (0 to 60)
  var weight = 2.0                  # Of the whole body, like the mass of a Physics Body.
  var stiff = 8.0                   # How much the joints brake. (0 to 20)
  var split = "auto"                # Figure: one model is cut into head, body, arms and legs. (one of: auto, figure, children)
  var neck = 0.0                    # Where a model is cut, from 0 at the feet to 1 at the top. 0 finds it. (0 to 1)
  var hips = 0.0                    # The same for the hips. (0 to 1)
  var knees = 0.0                   # The same for the knees. (0 to 1)
  var rest_move = ""                # A movement of the model that stands with its arms down. Empty looks for stand or idle.

  fn start(self, me) then
    link_things()
    var fig = doll_figure(doll_shown(me), self)
    if fig != null then             # cut now, so the game does not stand still later
      doll_model(fig.shape, self.neck, self.hips, self.knees, self.rest_move)
      limp_bones(fig)
    end
    if self.when == "start" then
      ragdoll(me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "off" then
      stand_up(me)
    elif (name == "on" and self.when == "signal on") or (name == "die" and self.when == "it dies") then
      ragdoll(me)
    elif name == "died" and self.when == "it dies" then
      if part(me, "health").at_zero == "nothing" then
        ragdoll(me)
      else
        leave_body(me)
      end
    end
  end
end
