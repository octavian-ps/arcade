# Random Place
# @group Game
# @icon star
# Moves to the place of a random object at the start, so every game is different.
class PartRandomPlace
  var places = "Place"              # Every object with this name is a possible place. (object)
  var turn_too = true               # Takes over the direction as well.

  fn start(self, me) then
    var free = []
    for t in find_all(self.places) then
      if not contains(taken_places, t.id) then
        append_list(free, t)
      end
    end
    if len_of(free) > 0 then
      var t = free[randint(len_of(free))]
      append_list(taken_places, t.id)          # no two in the same place
      me.x = t.x
      me.y = t.y
      me.z = t.z
      if self.turn_too then
        me.rx = t.rx
        me.ry = t.ry
        me.rz = t.rz
      end
    else
      print("No free object named " + self.places + " for " + me.name)
    end
  end
end
