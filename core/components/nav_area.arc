# NavMesh Area
# @group Navigation
# @icon grid
# Says how the NavMesh treats this object and its children: a floor, only a wall, or as if it were not there.
class PartNavArea
  var kind = "walk"                 # walk: agents may stand on it. wall: only in the way. ignore: not there. (one of: walk, wall, ignore)
  var cost = 1.0                    # Mud or water: 5 means agents rather walk five times as far around it. (1 to 20)
end
