# Plays through World Areas: what comes, goes, stays and is remembered. Also everything a game does with things in a big scene.
var bot_bad = 0
var bot_loads = 0                # these two are not part of the saved game
fn bot_expect(good, words) then
  if not good then
    bot_bad = bot_bad + 1
    print("FAILED: " + words)
  end
end
fn bot_at(t, x, y, z) then
  if t == null then
    return false
  end
  return abs(t.x - x) + abs(t.y - y) + abs(t.z - z) < 0.01
end
class AreaBot
  var step = 0
  var waits = 0
  var most = 0
  var hulls_were = 0
  var pellets = null
  fn start(self, me) then
    send_to("Gate", "turn", 2)      # far away and not loaded: arrives when it comes
  end
  fn next(self) then
    self.step = self.step + 1
    self.waits = 0
  end
  fn update(self, me, dt) then
    self.waits = self.waits + 1
    if self.waits > 400 then
      print("FAILED: waits for ever in step " + to_string(self.step))
      quit = true
    end
    if self.step == 0 then
      bot_expect(area_here("Yard") and not area_here("Far"), "the area around the player is there from the first picture on")
      bot_expect(bot_at(find("Crate"), 15, 0.5, 0), "its things stand around the World Area")
      bot_expect(len_of(find_all("Player")) == 1 and len_of(find_all("Camera")) == 1, "player and camera of an area are left out")
      bot_expect(len_of(find("Crate").kids) == 1 and len_of(find_all("Rock")) == 150, "families and everybody")
      # moved, hidden, hung somewhere else, switched, in one picture
      var c = find("Crate")
      c.x = 20.0
      c.r = 0.1
      find("Lantern").parent = me.id
      find("Pet").stays = 1
      find("Rock").active = 0
      remove(find("Coin"))
      send_to("Lever", "turn", 3)
      self.next(self)
    elif self.step == 1 and self.waits > 3 then
      bot_expect(bot_at(find("Lid"), 20, 1.1, 0), "a child comes along")
      bot_expect(find("Rock").on == 0 and find("Coin") == null, "switched off, and gone")
      bot_expect(len_of(me.kids) == 1, "the lantern hangs on the player")
      var hit = ray_from(20, 5, 0, 0, -1, 0, 10, me)
      bot_expect(hit != null, "the ray hits something")
      if hit != null then
        bot_expect(hit.thing.name == "Crate", "the ray finds the crate where it is now, not " + hit.thing.name)
      end
      hit = ray_from(15, 5, 0, 0, -1, 0, 10, me)
      if hit != null then
        bot_expect(hit.thing.name == "Floor", "and not where it was")
      end
      var twin = copy_of(find("Crate"), 0, 3, -4)
      bot_expect(len_of(twin.kids) == 1 and bot_at(twin, 0, 3, -4) and bot_at(twin.kids[0], 0, 3.6, -4), "a copy with its children")
      remove(twin)
      add_component(find("Lid"), "area_lever")
      send_to("Lid", "turn", 1)
      bot_expect(part(find("Lid"), "area_lever").turned == 1, "a component that was added works")
      me.x = 10.0
      me.z = -12.0
      self.next(self)
    elif self.step == 2 and self.waits > 3 then
      bot_expect(part(find("Zone"), "area_zone").met == 1, "somebody walked into the zone")
      me.x = 0.0
      me.z = 0.0
      self.most = len_of(things)
      self.hulls_were = len_of(hulls)
      self.pellets = []
      self.next(self)
    elif self.step == 3 then           # a rain of bullets
      if self.waits < 5 then
        for i in range(0, 60) then
          append_list(self.pellets, spawn("pellet", random(-10, 10), random(2, 6), random(-8, 8)))
        end
        bot_expect(len_of(self.pellets[0].kids) == 1 and self.pellets[0].rig != null, "a spawned family has its body at once")
      elif self.waits == 20 then
        bot_expect(len_of(rigs) == 241, "241 bodies, not " + to_string(len_of(rigs)))
        for p in self.pellets then
          remove(p)
        end
      elif self.waits == 24 then
        bot_expect(len_of(things) == self.most and len_of(rigs) == 1, "all of them are gone again: " + to_string(len_of(things)) + " of " + to_string(self.most))
        bot_expect(len_of(hulls) == self.hulls_were, "and their colliders: " + to_string(len_of(hulls)) + " of " + to_string(self.hulls_were))
        me.x = 300.0
        self.next(self)
      end
    elif self.step == 4 then
      if area_here("Far") and find("Crate") == null and len_of(hulls) < 10 then      # no collider is left behind
        bot_expect(bot_at(find("Gate"), 300, 3, -5), "a signal waited for the gate")
        bot_expect(find("Rock") == null and find("Zone") == null, "the yard is gone")
        bot_expect(len_of(find_all("Lantern")) == 1 and len_of(find_all("Pet")) == 1, "what is carried and what stays is still there")
        send_to("Lever", "turn", 1)    # the yard gets it later
        me.x = 0.0
        self.next(self)
      end
    elif self.step == 5 then
      if area_here("Yard") and not area_here("Far") then
        bot_expect(bot_at(find("Crate"), 20, 0.5, 0) and abs(find("Crate").r - 0.1) < 0.001, "the crate is where it was left, with its color")
        bot_expect(bot_at(find("Lid"), 20, 2.1, 0) and len_of(find("Crate").kids) == 1, "its lid too, with the component it got")
        bot_expect(find("Coin") == null, "what was taken stays away")
        bot_expect(len_of(find_all("Lantern")) == 1 and len_of(find_all("Pet")) == 1, "nothing is there twice")
        bot_expect(part(find("Lever"), "area_lever").turned == 4, "a script goes on with its values and its post, not " + to_string(part(find("Lever"), "area_lever").turned))
        bot_expect(find("Lever").y == 5, "from the place where it began: " + to_string(find("Lever").y))
        var off = 0
        for r in find_all("Rock") then
          off = off + (r.active == 0)
        end
        bot_expect(off == 1, "one rock is still switched off")
        find("Crate").x = 21.0
        me.x = 300.0
        self.next(self)
      end
    elif self.step == 6 then           # save far away from what was changed, load, come back
      if area_here("Far") and find("Crate") == null and len_of(hulls) < 10 then
        if bot_loads == 0 then
          save_game("areas")
          bot_loads = 1
        elif bot_loads == 1 and is_saved("areas") then
          find("Pet").name = "Nobody"
          load_game("areas")
          bot_loads = 2
        elif bot_loads == 2 then
          bot_expect(bot_at(find("Gate"), 300, 3, -5), "the gate is still open in the saved game")
          bot_expect(len_of(find_all("Lantern")) == 1 and len_of(find_all("Pet")) == 1 and len_of(me.kids) == 1, "what came along is there once, and hangs where it hung")
          me.x = 0.0
          self.next(self)
        end
      end
    elif self.step == 7 then           # and once more in the middle of an area
      if area_here("Yard") and not area_here("Far") and find("Gate") == null then
        bot_expect(bot_at(find("Crate"), 21, 0.5, 0) and len_of(find_all("Crate")) == 1, "the saved game knows where the crate was left")
        bot_expect(find("Coin") == null and len_of(find_all("Rock")) == 150, "and what was taken")
        bot_expect(part(find("Lever"), "area_lever").turned == 4, "and the lever")
        if bot_loads == 2 then
          find("Crate").x = 22.0
          save_game("areas")
          bot_loads = 3
          self.waits = 0
          self.step = 8
        end
      end
    elif self.step == 8 then
      if bot_loads == 3 and self.waits > 1 then
        find("Crate").x = 30.0
        load_game("areas")
        bot_loads = 4
      elif bot_loads == 4 and area_here("Yard") then
        bot_expect(bot_at(find("Crate"), 22, 0.5, 0) and len_of(find_all("Crate")) == 1, "saved inside of an area: the crate")
        bot_expect(len_of(find_all("Rock")) == 150 and len_of(find_all("Pet")) == 1 and len_of(find_all("Lantern")) == 1, "saved inside of an area: nothing twice, nothing missing")
        leave_area("Yard")
        load_area("Far")
        self.step = 9
        self.waits = 0
      end
    elif self.step == 9 then
      if area_here("Far") and not area_here("Yard") and find("Crate") == null then
        auto_area("Yard")
        auto_area("Far")
        self.next(self)
      end
    elif self.step == 10 then
      if area_here("Yard") and not area_here("Far") then
        if self.waits > 30 then
          if bot_bad == 0 then
            print("AREAS done")
          end
          quit = true
        end
      end
    end
  end
end
