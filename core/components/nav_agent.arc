# NavMesh Agent
# @group Navigation
# @icon states
# Walks by itself to its target: around walls, over stairs and ramps, from floor to floor. Uses the NavMesh of the Navigation panel.
class PartNavAgent
  var target = "Player"             # Follows it. Empty waits for a script, see nav_go. (object)
  var speed = 3.5                   # Metres per second.
  var stop_at = 1.0                 # Metres before the target it stops.
  var sees = 0.0                    # Only follows a target that is nearer than this. 0 always follows.
  var wander = 0.0                  # Without a target it walks around: at most so many metres at a time. 0 stands still.
  var turning = 400.0               # Degrees per second it can turn. 0 never turns.
  var keeps_apart = 0.8             # Metres to other agents. 0 lets them walk through each other.
  var hop = 0.6                     # How high it jumps along a NavMesh Link.
  var tell = ""                     # Told when it has arrived. (object)
  var send_signal = "arrived"       # The signal.
  var path = []
  var at = 0
  var goal = null
  var think = 0.0
  var version = 0
  var foot = null
  var leap = null
  var here = false

  fn start(self, me) then
    nav_here()
    self.foot = nav_foot(me)
    self.think = random(0, 0.3)    # not all of them in the same picture
    if me.rig != null then
      me.rig.pull = 0.0                 # the NavMesh carries it
      part_upright(me)
    end
  end
  fn signal(self, me, name, value) then
    if name == "go_to" then
      self.target = ""
      self.goal = value
      self.here = false
      self.think = 0.0
    elif name == "follow" then
      self.target = value
      self.goal = null
      self.think = 0.0
    elif name == "stop" then
      self.target = ""
      self.goal = null
      self.path = []
      self.at = 0
    end
  end
  fn find_goal(self, me) then           # [x, y, z] or null
    if self.goal != null then
      return self.goal
    end
    if self.target != "" then
      var t = object_of(self.target)
      if t != null then
        if self.sees == 0 or distance(me, t) < self.sees * OTHER_SIGHT then
          return [t.x, t.y - nav_foot(t), t.z]
        end
      end
    end
    return null
  end
  fn update(self, me, dt) then
    if nav == null or dt == 0 then
      return 0
    end
    if self.leap != null then
      self.fly(self, me, dt)
      return 0
    end
    self.think = self.think - dt
    if self.think < 0 or self.version != nav.version then
      self.think = 0.35 + len_of(nav_crowd) * 0.02
      self.version = nav.version
      var g = self.find_goal(self, me)
      if g != null then
        if ((g[0] - me.x) ^ 2 + (g[2] - me.z) ^ 2) ^ 0.5 <= self.stop_at * (self.goal == null) + 0.15 and abs(g[1] - me.y + self.foot) < 1.5 then
          self.path = []
          self.goal = null
          if not self.here then
            self.here = true
            send_to(self.tell, self.send_signal, 1)
          end
        else
          var way = nav_search_for(me, self.foot, g)
          if way == null then
            self.think = 0.0            # too many are searching, in the next picture then
          else
            self.path = way
            self.at = 0
            self.here = false
            if len_of(way) == 0 and self.goal != null then       # as near as it gets
              self.goal = null
              self.here = true
              send_to(self.tell, self.send_signal, 1)
            end
          end
        end
      elif self.wander > 0 and self.at >= len_of(self.path) then
        var p = nav_random(me.x, me.y - self.foot + 0.2, me.z, self.wander)
        var way = nav_search_for(me, self.foot, [p[0], p[2], p[1]])
        if way != null then
          self.path = way
          self.at = 0
        end
      elif self.wander == 0 then
        self.path = []
      end
    end
    if self.at < len_of(self.path) then
      var p = self.path[self.at]
      if len_of(p) > 3 then
        self.leap = [me.x, me.y - self.foot, me.z, 0.0]
        return 0
      end
      if nav_step(me, p, self.speed * pace_of(me), self.turning, self.foot, dt) then
        self.at = self.at + 1
      end
    else
      nav_stand(me, self.foot, dt)
    end
    if self.keeps_apart > 0 then
      nav_apart(me, self.keeps_apart, self.foot, dt)
    end
  end
  fn fly(self, me, dt) then             # along a link: a hop from one place to the other
    var f = self.leap
    var p = self.path[self.at]
    var far = ((p[0] - f[0]) ^ 2 + (p[1] - f[2]) ^ 2 + (p[2] - f[1]) ^ 2) ^ 0.5 + 0.01
    f[3] = clamp(f[3] + self.speed * 1.3 * dt / far, 0, 1)
    if self.turning > 0 then
      me.ry = turn_towards(me.ry, atan2(f[0] - p[0], f[2] - p[1]) * 180 / PI, self.turning * dt)
    end
    nav_put_at(me, f[0] + (p[0] - f[0]) * f[3], f[1] + (p[2] - f[1]) * f[3] + self.hop * 4 * f[3] * (1 - f[3]) + self.foot, f[2] + (p[1] - f[2]) * f[3])
    if f[3] >= 1 then
      self.leap = null
      self.at = self.at + 1
    end
  end
end
