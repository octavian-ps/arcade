class Flatear
  fn signal(self, me, name, value) then
    if name == "step" then
      send(find("Bot"), "step", value)
    end
  end
end
