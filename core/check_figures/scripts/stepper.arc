class Stepper
  fn signal(self, me, name, value) then
    if name == "step" and value == "walk" then
      share("steps", shared("steps", 0) + 1)
    end
  end
end
