# What only the hero of Lantern Vale does: the blade one sees, steps, and looking at whoever talks.
class Lamplighter
  var stride = 1.05                 # Metres between two steps.
  var way = 0.0                     # (hidden)
  var foot = 1                      # (hidden)
  var last = null

  fn update(self, me, dt) then
    var hand = worn_in("hand")
    for t in branch(me) then
      if t.name == "Blade" then
        t.visible = hand == "sword"
      elif t.name == "Dawnblade" then
        t.visible = hand == "dawn"
      end
    end
    if self.last != null and me.on_ground and dt > 0 then
      self.way = self.way + ((me.x - self.last[0]) ^ 2 + (me.z - self.last[1]) ^ 2) ^ 0.5
      if self.way > self.stride then
        self.way = 0.0
        self.foot = 1 + randint(3)
        sound_near("step" + to_string(self.foot) + ".wav", me, 0.6, 12)
      end
    end
    self.last = [me.x, me.z]
    for t in find_with("item") then          # what lies around comes to the hand
      var far = distance(me, t)
      if far < 2.6 and far > 0.01 then
        var part_way = clamp(dt * 6 / far, 0, 1)
        t.x = t.x + (me.x - t.x) * part_way
        t.y = t.y + (me.y - t.y) * part_way
        t.z = t.z + (me.z - t.z) * part_way
      end
    end
    var head = find("Lio")
    if is_talking() and talk_with != null then
      var goal = find("Looked At")
      goal.x = talk_with.x
      goal.y = talk_with.y + abs(talk_with.sy) * 0.38
      goal.z = talk_with.z
      part(head, "look_with_head").works = true
      me.ry = turn_towards(me.ry, atan2(me.x - goal.x, me.z - goal.z) * 180 / PI, 360 * dt)
    else
      part(head, "look_with_head").works = false
    end
  end
  fn signal(self, me, name, value) then
    if name == "hurt" then
      sound("ouch.wav")
      camera_shake(me.x, me.y, me.z, 0.35, 0.25)
    end
  end
end
