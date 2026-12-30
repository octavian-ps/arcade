# Workbench
# @group Items
# @icon gear
# Here one makes things out of others: all recipes whose place is the one below.
class PartWorkbench
  var place = ""                    # Shows the recipes with this place, and those without any.
  var reach = 2.5                   # How near one has to be.
  var use_key = "e"                 # (key)
  var words = "E  Craft"            # Shown when one can use it.

  fn signal(self, me, name, value) then
    if name == "on" then
      open_crafting(self.place)
    end
  end
  fn update(self, me, dt) then
    if dt > 0 then
      if usable(me, self.reach) then
        show(tr(self.words), 50, 62, 3.6)
        if key_hit(self.use_key) then
          open_crafting(self.place)
        end
      end
    end
  end
end
