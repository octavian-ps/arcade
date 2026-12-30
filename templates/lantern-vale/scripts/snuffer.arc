# The Snuffer: greets the player, calls wicklings when half of its strength is gone, and has its bar at the top of the screen.
class Snuffer
  var called = false
  var awake = false

  fn call_out(self, me) then
    part(me, "mind").show_only(part(me, "mind"), me, "call")
    part(me, "mind").rest = 1.8
    sound_near("roar.wav", me, 1.4, 60)
    camera_shake(me.x, me.y, me.z, 0.5, 1.2)
  end
  fn signal(self, me, name, value) then
    if name == "mood" and value == "chase" and not self.awake then
      self.awake = true
      self.call_out(self, me)
      say("The Snuffer:  Another little light ...", 3)
    elif name == "slam" then
      camera_shake(me.x, me.y, me.z, 0.8, 0.5)
    elif name == "hurt" then
      sound_near("cut.wav", me, 1, 30)
      var h = part(me, "health")
      if not self.called and h.points < h.full * 0.5 and h.points > 0 then
        self.called = true
        self.call_out(self, me)
        for side in [-1, 1] then
          var w = spawn("Wickling", me.x + side * 5, 0.55, me.z + 1)
          part(w, "mind").does = "stand"
          mind_attack(w, find("Player"))
        end
      end
    elif name == "died" then
      sound_near("roar.wav", me, 1.2, 60)
      send_to("Abbey", "boss gone", 1)
    end
  end
  fn update(self, me, dt) then
    var h = part(me, "health")
    if self.awake and h.points > 0 then
      show_color(1, 0.88, 0.72)
      show(tr("The Snuffer"), 50, 8, 3.6)
      show_color(0.45, 0.72, 1)
      show_bar(30, 10.5, 40, 1.5, h.points / h.full)
      show_color(1, 1, 1)
    end
  end
end
