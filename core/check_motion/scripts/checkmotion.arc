# Tests animations inside a running game. check.sh puts it into a small project of its own.
class CheckMotionGame
  var step = 0
  var clock = 0.0
  var heard = []
  var bad = 0
  var count = 0

  fn need(self, ok, what) then
    if not ok then
      self.bad = self.bad + 1
      print("FAILED: " + what)
    end
  end
  fn near(self, a, b, what) then
    self.need(self, abs(a - b) < 0.02, what + ": " + to_string(a) + " instead of " + to_string(b))
  end
  fn signal(self, me, name, value) then
    append_list(self.heard, name)
  end
  fn late(self, me, dt) then
    self.clock = self.clock + dt
    var gate = find("Gate")
    var arm = find("Arm")
    if self.step == 0 then
      self.step = 1
      # the way from key to key
      var t = Track()
      t.keys = [[0.0, 0.0, "line", 0.0, 0.0], [1.0, 10.0, "hold", 0.0, 0.0], [2.0, 20.0, "smooth", 0.0, 0.0], [3.0, 0.0, "smooth", 0.0, 0.0]]
      self.near(self, value_at(t, -1), 0, "before the first key")
      self.near(self, value_at(t, 0.5), 5, "straight")
      self.near(self, value_at(t, 1.9), 10, "hold")
      self.near(self, value_at(t, 2.5), 10, "smooth, half way")
      self.near(self, value_at(t, 9), 0, "after the last key")
      for e in EASES then
        self.near(self, ease(e[0], 0.0), 0, e[0] + " starts at 0")
        self.near(self, ease(e[0], 1.0), 1, e[0] + " ends at 1")
      end
      var up = Track()
      up.keys = [[0.0, 0.0, "smooth", 0.0, 0.0], [1.0, 1.0, "smooth", 0.0, 0.0], [2.0, 9.0, "smooth", 0.0, 0.0]]
      var most = 0.0
      for i in range(0, 201) then
        var v = value_at(up, i / 100.0)
        self.need(self, v >= most - 0.0001, "a smooth curve that rises never falls")
        most = v
      end
      var c = Clip()
      c.long = 2.0
      c.mode = "loop"
      self.near(self, clip_time(c, 5.0), 1, "loop")
      self.near(self, clip_time(c, -0.5), 1.5, "loop backwards")
      c.mode = "back"
      self.near(self, clip_time(c, 3.0), 1, "there and back")
      # a file and back again
      var g = clip_of("gate")
      self.need(self, clip_text(clip_from("gate", clip_text(g))) == clip_text(g), "a clip survives its file")
      var s = states_from("legs", read_text(states_path("legs")))
      self.need(self, states_text(states_from("legs", states_text(s))) == states_text(s), "states survive their file")
      # Gate is turned by 90 degrees, so its own right is the world's back
      self.near(self, gate.x, 5, "the gate waits for its signal")
      send(gate, "on", 1)
      glide(find("Glider"), "y", 4, 0.5, "bounce")
    elif self.step == 1 and self.clock > 1.3 then
      self.step = 2
      self.near(self, gate.x, 5, "the gate slides along its own side, x")
      self.near(self, gate.z, -2, "the gate slides along its own side, z")
      self.near(self, find("Knob").z, -2, "its child comes along")
      self.near(self, gate.ry, 90, "it keeps its direction")
      self.need(self, contains(self.heard, "half"), "an event in the clip sends its signal")
      self.need(self, contains(self.heard, "opened"), "the end is told")
      self.need(self, clip_done(gate), "clip_done")
      self.near(self, find("Glider").y, 4, "glide reaches its goal")
      self.near(self, gate.glow, 0.5, "glow")
      send(gate, "off", 1)
    elif self.step == 2 and self.clock > 2.7 then
      self.step = 3
      self.near(self, gate.z, 0, "off plays backwards")
      self.near(self, gate.glow, 0, "and the glow goes out")
      # a child of a child that turns, on a parent that is moved by someone else
      var body = find("Body")
      body.x = body.x + 3
      body.ry = 90.0
    elif self.step == 3 and self.clock > 3.0 then
      self.step = 4
      var body = find("Body")
      var m = body.motion
      pose_motion(m, 0.5)              # the arm is lifted by 90 degrees now
      self.near(self, body.x, 13, "a mover and an animation get along")
      self.near(self, distance(arm, body), 1, "the arm stays at the shoulder")
      self.near(self, distance(find("Hand"), arm), 0.5, "the hand stays on the arm")
      var a = axes(body.rx, body.ry, body.rz)
      var h = find("Hand")
      # it hung below the arm; lifted around the body's right it points forwards or backwards of the body
      self.near(self, abs((h.x - arm.x) * a[2][0] + (h.z - arm.z) * a[2][2]), 0.5, "turned with the body")
      self.need(self, find("Flicker").parts[0].brain.strength > 4, "the value of a component moves")
      # states
      var man = find("Man")
      self.need(self, anim_state(man) == "stand", "the first state")
    elif self.step == 4 then
      find("Man").x = find("Man").x + 3 * dt
      if self.clock > 3.6 then
        self.step = 5
        self.need(self, anim_state(find("Man")) == "walk", "walks because it moves: " + anim_state(find("Man")))
        send(find("Man"), "wave", 1)
      end
    elif self.step == 5 and self.clock > 3.75 then
      self.step = 6
      self.need(self, anim_state(find("Man")) == "wave", "a signal from anywhere")
    elif self.step == 6 and self.clock > 5.5 then
      self.step = 7
      self.need(self, anim_state(find("Man")) == "stand", "back when the clip is over: " + anim_state(find("Man")))
      set_anim(find("Man"), "wave", 1)
    elif self.step == 7 and self.clock > 5.6 then
      self.step = 8
      self.need(self, anim_state(find("Man")) == "wave", "set_anim")
      # a cutscene takes the picture and gives it back
      self.need(self, camera.name == "Camera", "the usual camera")
      send_to("Stage", "on", 1)
      self.count = find("Player").brain.count + 60
      self.need(self, camera.name == "Film Camera", "the film camera")
    elif self.step == 8 and self.clock > 6.7 then
      self.step = 9
      self.need(self, camera.name == "Camera" and contains(self.heard, "after"), "the cutscene is over")
      self.need(self, find("Player").brain.count < self.count, "the player stood still meanwhile")
      self.count = find("Player").brain.count
    elif self.step == 9 and self.clock > 7.0 then
      self.step = 10
      self.need(self, find("Player").brain.count > self.count + 10, "the player moves again")
      if self.bad == 0 then
        print("all animations work")
      end
      quit_game()
    end
  end
end
