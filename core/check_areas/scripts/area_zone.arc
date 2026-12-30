class AreaZone
  var met = 0
  fn touch(self, me, other) then
    if other.name == "Player" then
      self.met = self.met + 1
    end
  end
end
