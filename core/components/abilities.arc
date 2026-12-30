# Abilities
# @group Fight
# @icon burst
# Blows, shots and spells from the table abilities, each with its own pause. The player uses them with keys, a Mind by itself.
class PartAbilities
  var list = "slash"                # Their names in the table, with commas between them: slash, fireball
  var keys = ""                     # The keys for them in the same order: left mouse, q. Empty for everybody but the player.
  var show_bar = true               # Shows them at the bottom of the screen, when there are keys.
  var waits = []                    # (hidden)

  fn update(self, me, dt) then
    for w in self.waits then
      w[1] = w[1] - dt
    end
    if self.keys != "" and dt > 0 and not is_talking() then
      var names = words_list(self.list)
      var keys = words_list(self.keys)
      for i in range(0, len_of(names)) then
        if i < len_of(keys) then
          if ability_key(keys[i]) then
            use_ability(me, names[i], null)
          end
        end
      end
      if self.show_bar then
        ability_bar_of = me
      end
    end
  end
  fn signal(self, me, name, value) then
    if name == "use" then
      use_ability(me, value, null)
    end
  end
end
