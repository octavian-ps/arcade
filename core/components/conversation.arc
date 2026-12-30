# Conversation
# @group Story
# @icon text
# Somebody to talk to. What is said is made in the Talk panel.
class PartConversation
  var talk = ""                     # Made in the Talk panel. (talk)
  var reach = 2.8                   # How near one has to be.
  var use_key = "e"                 # Empty waits for the signal "on". (key)
  var words = "E  Talk"             # Shown when one can talk.
  var turns = true                  # Turns towards the player.
  var running = false

  fn begin(self, me) then
    if start_talk(self.talk, me) then
      self.running = true
      set_anim(me, "talking", 1)       # for an Animator that has such a param
      if self.turns then
        face_object(me, find("Player"), 360)
      end
    end
  end
  fn signal(self, me, name, value) then
    if name == "on" or name == "talk" then
      self.begin(self, me)
    end
  end
  fn update(self, me, dt) then
    if dt > 0 and self.use_key != "" and not is_talking() then
      if usable(me, self.reach) then
        show(tr(self.words), 50, 62, 3.6)
        if key_hit(self.use_key) then
          self.begin(self, me)
        end
      end
    end
  end
end
