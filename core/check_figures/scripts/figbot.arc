# Tests models with bones in a game: what the card and Arc work out must be the same, movements, feet, hands, ragdolls. Used by check.sh.
class Figbot
  var f = 0
  var failed = 0
  var steps = 0
  var from = null
  var low = 0.0
  fn need(self, ok, words) then
    if not ok then
      print("FAILED: " + words)
      self.failed = self.failed + 1
    end
  end
  fn late(self, me, dt) then
    self.f = self.f + 1
    var f = self.f
    var walker = find("Walker")
    find("Mover").x = find("Mover").x + dt
    if f == 3 then
      self.need(self, len_of(walker.model.kit.bones) == 105 and len_of(walker.model.moves) == 6, "105 bones and 6 movements")
      self.need(self, len_of(walker.model.kit.coats) == 4, "4 materials")
      var trav = find("Traveller")
      self.from = [trav.z, game_time]
    end
    if f == 40 or f == 200 then      # the picture before this one: what did the card make of it?
      for name in ["Walker", "Climber", "Shooter", "Grabber", "Legs"] then
        self.need(self, card_gap(find(name)) < 0.003, name + ": the card puts the bones elsewhere than Arc: " + to_string(card_gap(find(name))))
      end
    end
    if f == 60 then
      var sword = find("Sword")
      var hand = bone_place(walker, "hand.R")
      self.need(self, sword.y < 1.15 and abs(((sword.x - hand[0]) ^ 2 + (sword.y - hand[1]) ^ 2 + (sword.z - hand[2]) ^ 2) ^ 0.5 - 0.25) < 0.06, "the sword goes along with the hand")
      var way = turn_way(bone_now(walker.fig, bone_named(walker.model.kit, "head"))[0], [1, 0, 0])
      self.need(self, abs(way[2]) > 0.2, "the head turns to the ball")
      var left = bone_place(find("Climber"), "foot.L")
      var right = bone_place(find("Climber"), "foot.R")
      self.need(self, abs(abs(left[1] - right[1]) - 0.2) < 0.03, "one foot is on the step, the other beside it: " + to_string(left[1] - right[1]))
      var knob = find("Knob")
      hand = bone_place(find("Grabber"), "hand.R")
      self.need(self, abs(hand[0] - knob.x) + abs(hand[1] - knob.y) + abs(hand[2] - knob.z) < 0.03, "the hand is at the knob")
      var shooter = find("Shooter")
      var arm = bone_place(shooter, "hand.R")
      self.need(self, abs(arm[1] - 1.42) < 0.15 and arm[2] > 0.3, "the arms shoot while it runs")
      send(shooter, "nod", 0)
      self.need(self, len_of(shooter.fig.over) == 2, "a second layer for once")
      animate(walker, "run", 1)
      part(walker, "animation_player").movement = "run"
      animate(find("Knob"), "walk", 1)       # nothing there that could walk: must not mind
    end
    if f == 62 then
      self.need(self, len_of(walker.fig.plays) == 2, "it slides over from one movement to the next")
      self.need(self, self.steps == 0 or walker.fig.plays[0].name == "walk", "from walk")
    end
    if f == 90 then
      self.need(self, len_of(walker.fig.plays) == 1 and walker.fig.plays[0].name == "run", "and then only runs")
      var trav = find("Traveller")
      var fast = (self.from[0] - trav.z) / (game_time - self.from[1])
      self.need(self, abs(fast - 1.5) < 0.1, "a movement carries its object along: " + to_string(fast))
      var ducker = find("Ducker")
      self.low = bone_place(ducker, "head")[1]
      self.need(self, self.low < 1.35 and ducker.fig.plays[0].at == 1, "it stays down at the end of a movement that does not repeat: " + to_string(self.low) + " " + to_string(ducker.fig.plays[0].at))
      var items = find("Legs").fig.plays[0].items
      self.need(self, len_of(items) == 2 and items[0][0][0] == "stand" and items[1][0][0] == "walk", "half standing, half walking")
      self.need(self, abs(items[0][1] - 0.333) < 0.08, "by its speed: " + to_string(items[0][1]))
      set_anim(find("Mover"), "hide", 1)
      ragdoll_push(find("Faller"), 0, 1, 2)
    end
    if f == 130 then
      self.need(self, anim_state(find("Mover")) == "low" and len_of(find("Shooter").fig.over) == 1, "another state, and the second layer is over")
      self.need(self, is_limp(find("Faller")) and len_of(dolls[0].pieces) == 12, "it goes limp in one piece")
      for t in dolls[0].pieces then
        if t.fig != null then
          var head = bone_place(t, "head")
          self.need(self, head[1] < 1.0 and head[1] > -0.1, "and lies down: " + to_string(head[1]))
          self.need(self, card_gap(t) < 0.003, "its bones are where its bodies are")
        end
      end
      stand_up(find("Faller"))
    end
    if f == 220 then
      self.need(self, find("Faller").on and not is_limp(find("Faller")), "it stands up again")
      self.need(self, find("Old").pose != null and find("Old").fig == null, "older models work as before")
      animate_part_stop(find("Shooter"), "spine")
    end
    if f == 240 then
      self.need(self, len_of(find("Shooter").fig.over) == 0, "the arms run along again")
      self.need(self, self.steps == 2, "the movement walk sent two steps in a second: " + to_string(self.steps))
      if self.failed == 0 then
        print("FIGURES done")
      end
      quit_game()
    end
    if f < 60 and f > 0 then
      self.steps = shared("steps", 0)
    end
  end
end
# How far a bone is on the card from where Arc says, in metres: the middle of every bone, sent through its row of the table.
fn card_gap(t) then
  var f = t.fig
  if f == null then
    return 99
  end
  if f.row < 0 or f.stale then
    return 98
  end
  var k = f.kit
  var n = len_of(k.bones)
  var data = alloc(n * 48)
  call(gl, "glGetIntegerv", [V, I, P], [36006, size_buf])
  var fb = int_at(size_buf)
  gl_ii("glBindFramebuffer", 36160, bone_fb)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, f.row, n * 3, 1, 6408, 5126, data])
  gl_ii("glBindFramebuffer", 36160, fb)
  var rest = fig_rest(t)
  var worst = 0.0
  for i in range(0, n) then
    var r = bone_now(rest, i)[1]
    var q = bone_now(f, i)[1]
    var p = [1.0, 1.0, 1.0, 1.0]
    for a in [0, 1, 2] then
      p[a] = (r[a] - k.mid[a]) * 65534.0 / k.size[a]
    end
    for a in [0, 1, 2] then
      var v = 0.0
      for b in [0, 1, 2, 3] then
        v = v + p[b] * small_float(offset(data, i * 48 + a * 16 + b * 4))
      end
      worst = clamp(abs(v * k.size[a] / 65534.0 + k.mid[a] - q[a]), worst, 100)
    end
  end
  call(libc, "free", [V, P], [data])
  return worst
end
