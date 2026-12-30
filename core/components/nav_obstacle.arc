# NavMesh Obstacle
# @group Navigation
# @icon box
# Something that may stand in the way: a crate, a closed gate, a car. Agents walk around it, also when it is moved.
class PartNavObstacle
  var width = 0.0                   # Metres. 0 takes the size of the object.
  var height = 0.0                  # Metres. 0 takes the size of the object.
  var depth = 0.0                   # Metres. 0 takes the size of the object.
  var spots = []
  var was = null
  var mesh = 0
  var wait = 0.0

  fn start(self, me) then
    nav_here()
    self.look(self, me)
  end
  fn look(self, me) then
    self.was = [me.x, me.y, me.z, me.ry]
    if nav != null then
      if self.mesh == nav.id then
        nav_open(self.spots)
      end
    end
    self.spots = []
    if nav != null then
      self.mesh = nav.id
      measure(me)
      var a = [me.hx, self.width / 2][self.width > 0]
      var b = [me.hy, self.height / 2][self.height > 0]
      var c = [me.hz, self.depth / 2][self.depth > 0]
      self.spots = nav_shut(me.x - a, me.y - b, me.z - c, me.x + a, me.y + b, me.z + c)
    end
  end
  fn update(self, me, dt) then
    self.wait = self.wait - dt
    if self.wait < 0 then
      self.wait = 0.2
      if abs(me.x - self.was[0]) + abs(me.y - self.was[1]) + abs(me.z - self.was[2]) + abs(me.ry - self.was[3]) * 0.02 > 0.1 then
        self.look(self, me)
      end
    end
  end
  fn signal(self, me, name, value) then      # a gate that opens can say so
    if name == "off" and nav != null then
      if self.mesh == nav.id then
        nav_open(self.spots)
      end
      self.spots = []
    elif name == "on" then
      self.look(self, me)
    end
  end
end
