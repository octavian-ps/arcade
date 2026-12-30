# Mind
# @group Fight
# @icon eye
# An enemy, a guard or an animal that thinks: it sees, hears and remembers, goes after its foes, calls its friends, takes cover and flees.
# It fights whoever is in another team, see Stats. With the component Abilities it uses those, else it simply hits.
class PartMind
  var does = "stand"                # While nothing happens. (one of: stand, patrol, wander)
  var way = ""                      # Patrol: an object, its children are the points to walk along. (object)
  var speed = 1.8                   # Metres per second while nothing happens.
  var fast = 4.2                    # Metres per second in a fight.
  var sees = 16.0                   # How far it can see, when nothing is in the way.
  var view_angle = 130.0            # How wide it sees, in degrees. (10 to 360)
  var hears = 1.0                   # How well it hears noises. 0 is deaf. (0 to 3)
  var memory = 7.0                  # Seconds it goes on looking for somebody it lost.
  var home_range = 40.0             # Metres from home at which it gives up. 0 never does.
  var damage = 10.0                 # Without Abilities: what a blow takes.
  var reach = 1.7                   # Without Abilities: how far it hits.
  var pause = 1.2                   # Without Abilities: seconds between two blows.
  var warning = 0.35                # Seconds it swings before it hits, time to step aside. The column warning of the table abilities counts more.
  var keeps_off = 0.0               # Distance it keeps from its foe, for shooters. 0 comes close.
  var takes_cover = false           # Hides behind walls between two shots.
  var flees_below = 0.0             # Runs away when so many percent of its Health are left. (0 to 100)
  var calls = 14.0                  # Friends of its team this near come along. 0 fights alone.
  var flinches = false              # Plays its movement "hit" when it is hurt, unless it is about to strike.
  var signs = true                  # Shows ! and ? above its head.
  var tell = ""                     # Told when it notices somebody. (object)
  var send_signal = "alarm"         # The signal.
  var state = "stand"               # (hidden)
  var since = 0.0                   # (hidden)
  var think = 0.0                   # (hidden)
  var lost = 0.0                    # (hidden)
  var strike = 0.0                  # (hidden)
  var rest = 0.0                    # (hidden)
  var hidden = 0.0                  # (hidden)
  var at = 0                        # (hidden)
  var point = 0                     # (hidden)
  var tries = 0                     # (hidden)
  var next_way = ""                 # (hidden)
  var begun = ""                    # (hidden)
  var clip = ""                     # (hidden)
  var clip_left = 0.0               # (hidden)
  var aside_x = 0.0                 # (hidden)
  var aside_z = 0.0                 # (hidden)
  var foot = 0.0                    # (hidden)
  var foe = null
  var grudge = null
  var last = null
  var home = null
  var path = []
  var goal = null
  var wish = null
  var body = null
  var body_known = false

  fn start(self, me) then
    nav_here()
    self.foot = nav_foot(me)
    self.home = [me.x, me.y - self.foot, me.z]
    self.think = random(0, 0.25)            # not all of them in the same picture
    self.state = self.does
    join_fighters(me)
    if me.rig != null then
      me.rig.pull = 0.0                     # the NavMesh carries it
      part_upright(me)
    end
  end

  fn become(self, me, state) then
    if state != self.state then
      self.state = state
      self.since = 0.0
      self.strike = 0.0
      self.wish = null
      send(me, "mood", state)
    end
  end
  fn notice(self, me, foe, alone) then      # there is one!
    self.foe = foe
    self.lost = 0.0
    self.last = [foe.x, foe.y, foe.z]
    if self.state != "chase" and self.state != "fight" and self.state != "cover" and self.state != "flee" then
      self.become(self, me, "chase")
      send_to(self.tell, self.send_signal, 1)
      if self.calls > 0 and not alone then
        var mine = team_of(me)
        for f in fighters then
          if f.id != me.id and is_there(f) then
            if (f.x - me.x) ^ 2 + (f.z - me.z) ^ 2 < self.calls ^ 2 then
              var m = part(f, "mind")
              if m != null and team_of(f) == mine then
                if m.foe == null then
                  m.notice(m, f, foe, true)
                end
              end
            end
          end
        end
      end
    end
  end
  fn signal(self, me, name, value) then
    if name == "noise" then
      if self.foe == null and self.hears > 0 then
        if (value[0] - me.x) ^ 2 + (value[2] - me.z) ^ 2 < (25 * self.hears) ^ 2 then
          self.last = value
          self.become(self, me, "check")
        end
      end
    elif name == "hurt" then
      if self.flinches and self.strike <= 0 and not lies_down(me) then
        self.show_only(self, me, "hit")
      end
      var by = hurt_by
      if by == null and now_thing != null then
        by = find("Player")
      end
      if by != null then
        if by.id != me.id and is_there(by) and team_of(by) != team_of(me) then
          if not hostile(me, by) then
            self.grudge = by                # it was peaceful until now
          end
          if self.foe == null then
            self.notice(self, me, by, false)
          end
        end
      end
    elif name == "attack" and is_object(value) then
      self.grudge = value
      self.notice(self, me, value, true)
    elif name == "calm" then
      self.foe = null
      self.grudge = null
      self.become(self, me, "return")
    elif name == "go_to" then
      self.foe = null
      self.last = value
      self.become(self, me, "check")
    end
  end

  fn spots(self, me, t) then                # can it see this one?
    var dx = t.x - me.x
    var dz = t.z - me.z
    var far = (dx * dx + dz * dz) ^ 0.5
    if far > self.sees * OTHER_SIGHT then
      return false
    end
    if far > 1.8 and self.foe == null then
      var k = me.ry * PI / 180
      if 0 - sin(k) * dx - cos(k) * dz < cos(self.view_angle * PI / 360) * far then
        return false
      end
    end
    return can_see(me, abs(me.sy) * 0.35, t, abs(t.sy) * 0.3) == 1
  end
  fn look(self, me) then
    if self.foe != null then
      var good = is_there(self.foe)
      if good then
        good = hostile(me, self.foe) or same(self.foe, self.grudge)
      end
      if not good then
        self.foe = null
        self.grudge = null
        self.become(self, me, "return")
      elif self.spots(self, me, self.foe) then
        self.lost = 0.0
        self.last = [self.foe.x, self.foe.y, self.foe.z]
        return 0
      end
    end
    var best = null
    var least = (self.sees * OTHER_SIGHT) ^ 2
    for f in foes_of(team_of(me)) then
      var d = (f.x - me.x) ^ 2 + (f.z - me.z) ^ 2
      if d < least and is_there(f) then
        if self.spots(self, me, f) then
          best = f
          least = d
        end
      end
    end
    if best != null then
      self.notice(self, me, best, false)
    end
  end
  fn decide(self, me) then
    self.look(self, me)
    var health = part(me, "health")
    if self.foe != null then
      var far = distance(me, self.foe)
      if health != null and self.flees_below > 0 and self.state != "flee" then
        if health.points < health.full * self.flees_below / 100 then
          self.become(self, me, "flee")
        end
      end
      if self.home_range > 0 and (me.x - self.home[0]) ^ 2 + (me.z - self.home[2]) ^ 2 > self.home_range ^ 2 then
        self.foe = null
        self.become(self, me, "return")
      elif self.state == "flee" then
        if self.since > 8 then
          self.become(self, me, "chase")
          self.flees_below = 0.0            # once is enough, then it fights to the end
        elif self.goal == null then
          self.go_far(self, me, self.foe)
        end
      elif self.lost > 1.2 then             # it remembers the last place
        self.become(self, me, "search")
      elif self.state == "cover" then
        if self.goal == null and (self.rest <= 0 or self.since > 5) then
          self.become(self, me, "chase")
        end
      elif self.lost == 0 and far <= self.range_of(self, me) then
        self.become(self, me, "fight")
      else
        self.become(self, me, "chase")
        self.go(self, me, self.foe.x, self.foe.y - self.foe.hy, self.foe.z, 1.0)
      end
    end
    if self.state == "search" then
      if self.since > self.memory then
        self.foe = null
        self.become(self, me, "return")
      elif self.goal == null then
        if self.tries == 0 then
          self.go(self, me, self.last[0], self.last[1], self.last[2], 0.5)
        else
          self.go_near(self, me, self.last, 7)
        end
        self.tries = self.tries + 1
      end
    elif self.state == "check" then
      if self.since == 0 or self.tries == 0 then
        self.go(self, me, self.last[0], self.last[1], self.last[2], 0.5)
        self.tries = 1
      elif self.goal == null and self.since > 2 then
        self.become(self, me, "return")
      end
    elif self.state == "return" then
      if self.does == "wander" then
        self.become(self, me, "wander")
      elif (me.x - self.home[0]) ^ 2 + (me.z - self.home[2]) ^ 2 < 1 or self.does == "patrol" then
        self.become(self, me, self.does)
      elif self.goal == null then
        self.go(self, me, self.home[0], self.home[1], self.home[2], 0.5)
      end
    elif self.state == "wander" then
      if self.goal == null and self.since > 0 then
        self.go_near(self, me, self.home, 14)
        self.since = 0 - random(1, 4)
      end
    elif self.state == "patrol" and self.goal == null and self.way != "" then
      var w = find(self.way)
      if w != null then
        if len_of(w.kids) > 0 then
          if self.point >= len_of(w.kids) then
            self.point = 0
          end
          var k = w.kids[self.point]
          self.point = self.point + 1
          self.go(self, me, k.x, k.y, k.z, 0.5)
        end
      end
    end
    # not all on one spot
    self.aside_x = 0.0
    self.aside_z = 0.0
    for f in fighters then
      if f.id != me.id then
        var dx = me.x - f.x
        var dz = me.z - f.z
        if dx < 1.1 and dx > -1.1 and dz < 1.1 and dz > -1.1 then
          var d = (dx * dx + dz * dz) ^ 0.5
          if d < 1.1 and abs(f.y - me.y) < 1.5 then
            if d < 0.01 then
              dx = cos(me.id * 1.7) * 0.01
              dz = sin(me.id * 1.7) * 0.01
              d = 0.01
            end
            self.aside_x = self.aside_x + dx / d * (1.1 - d) * 2.5
            self.aside_z = self.aside_z + dz / d * (1.1 - d) * 2.5
          end
        end
      end
    end
  end

  # ---- ways ----
  fn go(self, me, x, y, z, exact) then      # exact: how far the goal may move until the way is searched again
    if self.goal != null then
      if abs(self.goal[0] - x) + abs(self.goal[2] - z) < exact + distance(me, self.foe_or(self, me)) * 0.15 then
        return 0
      end
    end
    self.wish = [x, y, z]
  end
  fn foe_or(self, me) then
    if self.foe == null then
      return me
    end
    return self.foe
  end
  fn go_near(self, me, p, far) then
    if nav == null then
      self.go(self, me, p[0] + random(0 - far, far), p[1], p[2] + random(0 - far, far), 0)
      return 0
    end
    var q = nav_around(p[0], p[1] + 0.2, p[2], far)
    self.go(self, me, q[0], q[2], q[1], 0)
  end
  fn go_far(self, me, foe) then             # of a few places the one that is farthest from the foe
    var best = [me.x, me.y, me.z]
    var most = 0.0
    for i in range(0, 3) then
      var q = [me.x + random(-12, 12), me.z + random(-12, 12), me.y - self.foot]
      if nav != null then
        q = nav_around(me.x, me.y - self.foot + 0.2, me.z, 16)
      end
      var d = (q[0] - foe.x) ^ 2 + (q[1] - foe.z) ^ 2
      if d > most then
        most = d
        best = [q[0], q[2], q[1]]
      end
    end
    self.go(self, me, best[0], best[1], best[2], 0)
  end
  fn find_cover(self, me) then              # a place near by that the foe cannot see
    if nav == null or self.foe == null then
      return false
    end
    for i in range(0, 5) then
      var q = nav_random(me.x, me.y - self.foot + 0.2, me.z, 9)
      var dx = q[0] - self.foe.x
      var dy = q[2] + self.foot - self.foe.y
      var dz = q[1] - self.foe.z
      var hit = ray_from(self.foe.x, self.foe.y, self.foe.z, dx, dy, dz, (dx * dx + dy * dy + dz * dz) ^ 0.5, self.foe)
      if hit != null then
        if part(hit.thing, "health") == null then
          self.become(self, me, "cover")
          self.go(self, me, q[0], q[2], q[1], 0)
          return true
        end
      end
    end
    return false
  end
  fn move_on(self, me, speed, dt) then      # one moment along the way
    if self.wish != null then
      var w = mind_way(me, self.foot, self.wish[0], self.wish[1], self.wish[2])
      if w != null then
        self.goal = self.wish
        self.wish = null
        self.path = w
        self.at = 0
      end
    end
    speed = speed * pace_of(me)
    if self.at < len_of(self.path) and speed > 0 then
      var p = self.path[self.at]
      var there = false
      if nav == null then
        var dx = p[0] - me.x
        var dz = p[1] - me.z
        var d = (dx * dx + dz * dz) ^ 0.5
        me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 540 * dt)
        move(me, dx / (d + 0.001) * clamp(speed * dt, 0, d) + self.aside_x * dt, 0, dz / (d + 0.001) * clamp(speed * dt, 0, d) + self.aside_z * dt)
        there = d < 0.3
      else
        there = nav_step(me, p, speed, 540, self.foot, dt)
        self.step_aside(self, me, dt)
      end
      if there then
        self.at = self.at + 1
      end
      return true
    end
    self.goal = null
    if nav != null then
      self.step_aside(self, me, dt)
    end
    return false
  end
  fn step_aside(self, me, dt) then
    if self.aside_x != 0 or self.aside_z != 0 then
      var x = me.x + self.aside_x * dt
      var z = me.z + self.aside_z * dt
      if nav_spot(x, me.y - self.foot + 0.2, z, nav.cell * 0.4) >= 0 then
        me.x = x
        me.z = z
      end
    end
  end

  # ---- fighting ----
  fn range_of(self, me) then
    if self.keeps_off > 0 then
      return self.keeps_off * 1.25
    end
    var list = ability_list(me)
    if len_of(list) == 0 then
      return self.reach * 0.9 + self.foe.hx
    end
    var best = 1000.0
    for a in list then
      if table_or("abilities", a, "way", "near") != "self" then
        best = clamp(table_or("abilities", a, "reach", 2) * 0.9, 0, best)
      end
    end
    return best + self.foe.hx
  end
  fn choose(self, me, far) then             # the first ability that is ready and reaches the foe
    var list = ability_list(me)
    if len_of(list) == 0 then
      if self.rest <= 0 and far < self.reach + self.foe.hx then
        return "blow"
      end
      return ""
    end
    for a in list then
      if ability_wait(me, a) <= 0 then
        var way = table_or("abilities", a, "way", "near")
        if way == "self" then
          var h = part(me, "health")
          if h != null then
            if h.points < h.full * 0.5 then
              return a
            end
          end
        elif far < table_or("abilities", a, "reach", 2) + self.foe.hx then
          return a
        end
      end
    end
    return ""
  end
  fn fight(self, me, dt) then
    var foe = self.foe
    var dx = foe.x - me.x
    var dz = foe.z - me.z
    var far = (dx * dx + dz * dz) ^ 0.5
    if pace_times(me) > 0 then
      me.ry = turn_towards(me.ry, atan2(0 - dx, 0 - dz) * 180 / PI, 480 * dt)
    end
    if self.strike > 0 then
      self.strike = self.strike - dt
      if self.strike <= 0 then
        if self.next_way == "blow" then
          self.rest = self.pause
          if far < self.reach + foe.hx + 0.25 then
            hurt(foe, self.damage + stat_of(me, "strength"), "", me)
          end
        else
          use_ability(me, self.next_way, foe)
          self.rest = 0.5
          if self.takes_cover then
            if self.find_cover(self, me) then
              self.rest = table_or("abilities", self.next_way, "wait", 1)
            end
          end
        end
      end
      return 0
    end
    self.next_way = self.choose(self, me, far)
    if self.next_way != "" and self.rest <= 0 then
      var swing = table_or("abilities", self.next_way, "warning", 0)
      self.strike = [swing, self.warning][swing <= 0] + 0.001
      self.begun = table_or("abilities", self.next_way, "move", "")
      self.show_once(self, me, [self.begun, "attack"][self.begun == ""])
      return 0
    end
    if self.keeps_off > 0 and far < self.keeps_off * 0.7 and self.goal == null and self.wish == null then
      self.go_far(self, me, foe)            # too close
    end
    if self.goal != null or self.wish != null then
      self.move_on(self, me, self.fast * 0.7, dt)
    end
  end

  # ---- what one sees of it ----
  fn show_once(self, me, name) then
    self.find_body(self, me)
    if self.body != null then
      var clip = body_can(self.body, [name, "attack"])
      if clip != "" then
        self.clip = ""
        var one = kit_move(self.body.model, clip)
        self.clip_left = one[2] / (one[3] + 0.0)          # as long as it takes in Blender
        animate(self.body, "", 1)                         # so that the same one begins again
        animate(self.body, clip, 1)
      end
    else
      send(me, name, 1)
    end
  end
  fn show_only(self, me, name) then         # nothing at all when the model has no such movement
    self.find_body(self, me)
    if self.body == null then
      send(me, name, 1)
    elif body_can(self.body, [name]) != "" then
      self.show_once(self, me, name)
    end
  end
  fn find_body(self, me) then
    if not self.body_known then
      self.body = body_of(me)
      self.body_known = true
    end
  end
  fn show_body(self, me, speed) then
    self.find_body(self, me)
    if self.body == null then
      set_anim(me, "speed", speed)
      return 0
    end
    var clip = "stand"
    if speed > self.speed * 1.3 then
      clip = "run"
    elif speed > 0.1 then
      clip = "walk"
    end
    if clip != self.clip and self.clip_left <= 0 then
      self.clip = clip
      var name = body_can(self.body, [[clip, "idle"][clip == "stand"], clip, "walk"])
      if name != "" then
        animate(self.body, name, 1)
      end
    end
  end

  fn update(self, me, dt) then
    if dt == 0 or lies_down(me) then
      return 0
    end
    self.think = self.think - dt
    self.since = self.since + dt
    self.rest = self.rest - dt
    self.clip_left = self.clip_left - dt
    if self.foe != null then
      self.lost = self.lost + dt
    end
    if self.think < 0 then
      self.think = 0.22
      var was = self.state
      self.decide(self, me)
      if was != self.state then
        self.tries = 0
        if self.state != "chase" then
          self.path = []
          self.goal = null
        end
      end
    end
    var pace = 0.0
    var state = self.state
    if state == "fight" and self.foe != null then
      self.fight(self, me, dt)
      if self.goal != null then
        pace = self.fast * 0.7
      end
    elif state != "stand" then
      pace = self.fast
      if state == "patrol" or state == "wander" or state == "return" then
        pace = self.speed
      elif state == "check" or state == "search" then
        pace = (self.speed + self.fast) / 2
      end
      if self.wish != null or self.goal != null then
        if not self.move_on(self, me, pace, dt) then
          pace = 0.0
        end
      else
        pace = 0.0
      end
      if pace == 0 and (state == "search" or state == "check") then
        me.ry = me.ry + sin(self.since * 2) * 90 * dt        # looks around
      end
    elif self.aside_x != 0 and nav != null then
      self.step_aside(self, me, dt)
    end
    self.show_body(self, me, pace)
    if self.signs and self.since < 1.2 then
      if state == "chase" or state == "check" or state == "search" then
        var p = on_view(me.x, me.y + abs(me.sy) / 2 + 0.6, me.z)
        if p != null then
          if state == "chase" then
            show_color(1, 0.35, 0.25)
            show("!", p[0], p[1], 7)
          else
            show_color(1, 0.85, 0.4)
            show("?", p[0], p[1], 6)
          end
          show_color(1, 1, 1)
        end
      end
    end
  end
end
