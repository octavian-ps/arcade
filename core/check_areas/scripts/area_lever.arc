class AreaLever
  var turned = 0
  var origin = []
  fn start(self, me) then
    self.origin = [me.x, me.y, me.z]
  end
  fn signal(self, me, name, value) then
    if name == "turn" then
      self.turned = self.turned + value
      me.y = self.origin[1] + self.turned
    end
  end
end
