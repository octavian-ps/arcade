# Loot
# @group Fight
# @icon star
# Leaves something behind when its Health is used up, or when it gets the signal "drop".
class PartLoot
  var drops = "coin 1-5"            # Items with number and chance: coin 2-6, potion 1 20%. Or the name of a row in the table drops.
  var into_bag = false              # Straight into the bag instead of onto the ground.
  var done = false

  fn signal(self, me, name, value) then
    if (name == "died" or name == "drop") and not self.done then
      self.done = true
      if self.into_bag then
        for i in roll_items(drops_of(self.drops)) then
          if bag_room(i[0], i[1]) >= i[1] then
            pick_up_item(i[0], i[1])
          else
            drop_item(i[0], i[1], me.x, me.y, me.z)
          end
        end
      else
        drop_items(self.drops, me.x, me.y, me.z)
      end
    end
  end
end
