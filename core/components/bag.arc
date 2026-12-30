# Bag
# @group Items
# @icon folder
# How much the player can carry, and what is in the bag at the beginning.
class PartBag
  var slots = 20                    # How many stacks fit. 0 has no limit.
  var most_weight = 0.0             # How heavy it may get. 0 has no limit.
  var begins_with = ""              # For example: potion 2, coin 10
  var wears = ""                    # What the player has on: sword, helmet
  var begun = false

  fn start(self, me) then
    bag_slots = self.slots
    bag_weight = self.most_weight
    if not self.begun and shared("bag begun", 0) == 0 then       # only once in a game, not in every scene
      share("bag begun", 1)
      for i in roll_items(self.begins_with) then
        give(i[0], i[1])
      end
      for i in items_from(self.wears) then
        give(i[0], 1)
        wear(i[0])
      end
    end
    self.begun = true
  end
end
