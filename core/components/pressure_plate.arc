# Pressure Plate
# @group Game
# @icon switch
# Sends on while something stands on it, and off afterwards. Make its collider a trigger that sticks out on top.
class PartPressurePlate
  var tell = ""                     # Doors, movers, spawners and others. (object)
  var only = ""                     # Only this object counts. Empty means everything. (object)
  var stays_on = false              # Never sends off.
  var count = 0
  var color_before = null

  fn touch(self, me, other) then
    if self.only == "" or other.name == self.only then
      self.count = self.count + 1
      if self.count == 1 then
        self.color_before = me.glow
        me.glow = 0.8
        sound("click")
        send_to(self.tell, "on", 0)
      end
    end
  end
  fn leave(self, me, other) then
    if (self.only == "" or other.name == self.only) and not self.stays_on then
      self.count = self.count - 1
      if self.count == 0 then
        me.glow = self.color_before
        send_to(self.tell, "off", 0)
      end
    end
  end
end
