# Shop
# @group Items
# @icon folder
# Buys and sells. What there is stands in the table shops. A talk can open a shop as well.
class PartShop
  var shop = "smith"                # The name of its row in the table shops. (shop)
  var reach = 2.5                   # How near one has to be.
  var use_key = "e"                 # (key)
  var words = "E  Trade"            # Shown when one can trade.

  fn signal(self, me, name, value) then
    if name == "on" then
      open_shop(self.shop)
    end
  end
  fn update(self, me, dt) then
    if dt > 0 and self.use_key != "" then
      if usable(me, self.reach) then
        show(tr(self.words), 50, 62, 3.6)
        if key_hit(self.use_key) then
          open_shop(self.shop)
        end
      end
    end
  end
end
