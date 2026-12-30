# Health
# @group Game
# @icon heart
# Has health points and loses them through Damage, Projectile and Explosive.
class PartHealth
  var points = 100.0                # Health at the start.
  var safe_seconds = 0.0            # Cannot be hurt again for this long.
  var at_zero = "remove"            # What happens then. (one of: remove, respawn, restart scene, load last save, nothing)
  var falls_for = 0.0               # Seconds it lies there before that and plays its movement "die". 0 does not wait.
  var show = "nothing"              # (one of: nothing, bar above, bar on screen, number on screen)
  var tell = ""                     # Objects that get the signal below at zero. (object)
  var send_signal = "add"           # The signal, for example add for a Score Board.
  var full = 100.0
  var safe = 0.0
  var home = null
  var dead = false
  var falling = 0.0                 # (hidden)

  fn start(self, me) then
    self.full = self.points
    self.home = [me.x, me.y, me.z]
  end
  fn signal(self, me, name, value) then
    if name == "heal" then
      self.points = clamp(self.points + value, 0, self.full)
    elif name == "checkpoint" then
      self.home = value
    elif name == "hurt" and self.safe <= 0 and not self.dead then
      self.points = self.points - value
      self.safe = self.safe_seconds
      sound("hurt")
      burst(me.x, me.y, me.z, 6, 3, 1, 0.3, 0.2)
      if self.points <= 0 then
        self.points = 0.0
        self.die(self, me)
      end
    end
  end
  fn die(self, me) then
    send_to(self.tell, self.send_signal, 1)
    send(me, "died", 0)
    if self.falls_for > 0 then
      self.dead = true
      self.falling = self.falls_for + 0.0
      fall_down(me)
    else
      self.ends(self, me)
    end
  end
  fn ends(self, me) then
    self.dead = false
    if self.at_zero == "remove" then
      self.dead = true
      if self.falls_for <= 0 then
        burst(me.x, me.y, me.z, 20, 6, me.r, me.g, me.b)
      end
      remove(me)
    elif self.at_zero == "respawn" then
      self.points = self.full
      send(me, "stands_up", 1)
      me.x = self.home[0]
      me.y = self.home[1]
      me.z = self.home[2]
      me.speed_x = 0.0
      me.speed_y = 0.0
      me.speed_z = 0.0
    elif self.at_zero == "restart scene" then
      self.dead = true
      load_scene(scene_name)
    elif self.at_zero == "load last save" then
      self.dead = true
      if not load_last() then
        load_scene(scene_name)
      end
    else
      self.dead = true
    end
  end
  fn update(self, me, dt) then
    self.safe = self.safe - dt
    if self.falling > 0 then
      self.falling = self.falling - dt
      if self.falling <= 0 then
        self.falling = 0.0
        self.ends(self, me)
      end
      return 0
    end
    var part = self.points / clamp(self.full, 0.0001, 1000000000)
    if self.show == "bar above" and part < 1 then
      var p = on_view(me.x, me.y + abs(me.sy) / 2 + 0.35, me.z)
      if p != null then
        show_color(1 - part * 0.7, 0.25 + part * 0.6, 0.25)
        show_bar(p[0] - 3, p[1], 6, 0.9, part)
      end
    elif self.show == "bar on screen" then
      show_color(1 - part * 0.7, 0.25 + part * 0.6, 0.25)
      show_bar(3, 93, 24, 2.6, part)
    elif self.show == "number on screen" then
      show_left("Health " + to_string(to_int(self.points + 0.5)), 3, 95, 4.5)
    end
    show_color(1, 1, 1)
  end
end
