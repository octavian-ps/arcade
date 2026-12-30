# Chest
# @group Items
# @icon folder
# Has things inside. Opening it shows both the chest and the bag.
class PartChest
  var title = "Chest"
  var holds = "coin 5-20"           # Items with number and chance: potion 2, sword 1 30%. Or a row of the table drops.
  var slots = 12                    # How many stacks fit into it.
  var needs = ""                    # An item that opens it, such as a key. It is used up. (item)
  var reach = 2.5                   # How near one has to be.
  var use_key = "e"                 # (key)
  var words = "E  Open"             # Shown when it can be opened.
  var tell = ""                     # Told when it is opened. (object)
  var send_signal = "on"            # The signal.
  var inside = null

  fn start(self, me) then
    self.inside = roll_items(drops_of(self.holds))
  end
  fn signal(self, me, name, value) then
    if name == "on" then
      self.open(self, me)
    end
  end
  fn open(self, me) then
    if self.needs != "" then
      if not take(self.needs, 1) then
        sound("hurt")
        say(tr("It is locked.") + " " + tr("You need:") + " " + item_title(self.needs), 3)
        return 0
      end
      self.needs = ""
    end
    sound("click")
    send_to(self.tell, self.send_signal, 1)
    open_chest(me)
  end
  fn update(self, me, dt) then
    if dt > 0 then
      if usable(me, self.reach) then
        show(tr(self.words), 50, 62, 3.6)
        if key_hit(self.use_key) then
          self.open(self, me)
        end
      end
    end
  end
end
