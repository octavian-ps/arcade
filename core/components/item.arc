# Item
# @group Game
# @icon star
# Can be taken into the bag: by looking at it and pressing a key, or by walking over it.
class PartItem
  var item_name = "Key"             # Its name in the bag. A Lock asks for the same name. (item)
  var count = 1
  var take_key = "e"                # Empty takes it by touching. (key)
  var reach = 2.0                   # How near one has to be to press the key.
  var words = "E  Take"             # Shown when it can be taken.
  var sound_name = "power"          # (sound)
  var sound_group = "auto"          # Its group in the Mixer. (group)
  var tell = ""                     # Told when it is taken. (object)
  var send_signal = "add"           # The signal.

  fn got(self, me) then
    var n = bag_room(self.item_name, self.count)
    if n < self.count then                # the rest stays where it is
      tell_news(tr("Your bag is full."), 0)
    end
    if n == 0 and self.count > 0 then
      return 0
    end
    give(self.item_name, n)
    sound_in(self.sound_group, self.sound_name)
    send_to(self.tell, self.send_signal, n)
    self.count = self.count - n
    if self.count <= 0 then
      remove(me)
    end
  end
  fn touch(self, me, other) then
    if self.take_key == "" and other.name == "Player" then
      self.got(self, me)
    end
  end
  fn update(self, me, dt) then
    if self.take_key != "" and dt > 0 then
      if can_use(me, self.reach) then
        show(self.words, 50, 62, 3.6)
        if key_hit(self.take_key) then
          self.got(self, me)
        end
      end
    end
  end
end
