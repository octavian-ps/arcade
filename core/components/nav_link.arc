# NavMesh Link
# @group Navigation
# @icon joint
# A way that is no ground: a jump over a gap, a ladder, a drop from a roof. Agents hop from this object to the other one.
class PartNavLink
  var to = ""                       # Where the way ends. (object)
  var both_ways = true              # Off: only from here to there, like a drop.
  var effort = 2.0                  # 1 is as good as walking. More is only used when walking takes much longer. (1 to 20)

  fn start(self, me) then
    nav_here()
    var b = find(self.to)
    if b == null then
      print("NavMesh Link on " + me.name + ": there is no object named " + self.to + ".")
    elif not nav_link([me.x, me.y + 0.3, me.z], [b.x, b.y + 0.3, b.z], self.both_ways, self.effort) then
      print("NavMesh Link on " + me.name + ": one of its ends is not on the NavMesh.")
    end
  end
end
