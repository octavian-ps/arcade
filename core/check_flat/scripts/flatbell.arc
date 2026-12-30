class Flatbell
  var rang = 0
  fn touch(self, me, other) then
    if other.name == "Player" then
      self.rang = self.rang + 1
    end
  end
end
