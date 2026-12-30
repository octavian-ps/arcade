# Things to carry: the bag, what is worn, shops, recipes, drops, and the small effects that items, talks and quests share.
# The facts about an item come from the table items. Without that table a name and a number are enough.

var bag_slots = 0                # how many stacks fit, 0 for no limit. Set by the component Bag
var bag_weight = 0.0             # the most one can carry, 0 for no limit
var worn = []                    # [slot, item]
var stores = []                  # [shop, [[item, how many are left, -1 for no end], ...]]
var item_faces = []              # [name, texture]

# ---- facts ----
fn item_fact(name, column, usual) then
  return table_or("items", name, column, usual)
end
fn item_title(name) then
  var t = item_fact(name, "title", "")
  return tr([t, name][t == ""])
end
fn item_picture(name) then       # a texture, 0 when there is no picture
  for f in item_faces then
    if f[0] == name then
      return f[1]
    end
  end
  var tex = clear_picture(item_fact(name, "picture", ""))
  if tex == 0 then
    tex = ui_goods_picture(name)
  end
  append_list(item_faces, [name, tex])
  return tex
end
fn stack_of(name) then
  return clamp(to_int(item_fact(name, "stack", 999999)), 1, 999999)
end
fn money_name() then             # the item of the kind money
  var names = table_where("items", "kind", "money")
  if len_of(names) > 0 then
    return names[0]
  end
  return "coin"
end

# ---- the bag ----
var bag_turn = 0                 # counts its changes
fn bag_changed() then
  bag_turn = bag_turn + 1
  paces_stale = true
end
fn has(name) then
  var n = 0
  for b in bag then
    if b[0] == name then
      n = n + b[1]
    end
  end
  return n
end
# Puts something in, or takes it out with a number below 0. Tells how many there are then.
# It never loses anything: whoever picks things up asks bag_room() before.
fn give(name, count) then
  bag_changed()
  var most = stack_of(name)
  if count > 0 then
    for b in bag then
      if b[0] == name and b[1] < most and count > 0 then
        var n = clamp(most - b[1], 0, count)
        b[1] = b[1] + n
        count = count - n
      end
    end
    while count > 0 then
      append_list(bag, [name, clamp(count, 0, most)])
      count = count - most
    end
  else
    var stacks = 0
    for b in bag then
      stacks = stacks + (b[0] == name)
    end
    var i = len_of(bag) - 1
    while i >= 0 then
      var b = bag[i]
      if b[0] == name then
        var n = clamp(0 - count, 0, b[1])
        b[1] = b[1] - n
        count = count + n
        if b[1] == 0 and stacks > 1 then
          bag = without_place(bag, i)
          stacks = stacks - 1
        end
      end
      i = i - 1
    end
    if stacks == 0 then
      append_list(bag, [name, 0])
    end
  end
  return has(name)
end
fn without_place(list, at) then
  var out = []
  for i in range(0, len_of(list)) then
    if i != at then
      append_list(out, list[i])
    end
  end
  return out
end
fn take(name, count) then        # true when there were enough
  if has(name) < count then
    return false
  end
  give(name, 0 - count)
  return true
end
fn bag_load() then               # how heavy it is
  var w = 0.0
  for b in bag then
    w = w + b[1] * item_fact(b[0], "weight", 0)
  end
  return w
end
fn bag_room(name, count) then    # so many of them still fit
  if bag_weight > 0 then
    var w = item_fact(name, "weight", 0)
    if w > 0 then
      count = clamp(to_int((bag_weight - bag_load()) / w + 0.0001), 0, count)
    end
  end
  if bag_slots > 0 then
    var most = stack_of(name)
    var used = 0
    var free = 0
    for b in bag then
      if b[1] > 0 then
        used = used + 1
        if b[0] == name then
          free = free + most - b[1]
        end
      end
    end
    count = clamp(free + clamp(bag_slots - used, 0, 100000) * most, 0, count)
  end
  return count
end
fn pick_up_item(name, count) then            # as many as fit. Tells how many that were
  var n = bag_room(name, count)
  if n > 0 then
    give(name, n)
    tell_news("+" + to_string(n) + "  " + item_title(name), item_picture(name))
  end
  if n < count then
    tell_news(tr("Your bag is full."), 0)
  end
  return n
end
fn put_down(name, count) then    # out of the bag, onto the ground in front of the player
  var t = find("Player")
  if t != null and take(name, count) then
    var d = ahead(t)
    drop_item(name, count, t.x + d[0] * 1.6, t.y, t.z + d[2] * 1.6)
  end
end

# ---- wearing ----
fn worn_in(slot) then            # the item, or ""
  for w in worn then
    if w[0] == slot then
      return w[1]
    end
  end
  return ""
end
fn is_worn(name) then
  for w in worn then
    if w[1] == name then
      return true
    end
  end
  return false
end
fn wear(name) then               # from the bag onto the body. What was there comes back into the bag
  var slot = item_fact(name, "slot", "")
  if slot == "" then
    return false
  end
  if not take(name, 1) then
    return false
  end
  take_off(slot)
  append_list(worn, [slot, name])
  bag_changed()
  return true
end
fn take_off(slot) then
  var left = []
  for w in worn then
    if w[0] == slot then
      give(w[1], 1)
    else
      append_list(left, w)
    end
  end
  worn = left
  bag_changed()
end
fn worn_slots() then             # every slot the table items knows
  var out = []
  for n in table_rows("items") then
    var s = item_fact(n, "slot", "")
    if s != "" and not contains(out, s) then
      append_list(out, s)
    end
  end
  return out
end
fn use_item(name) then           # eats, drinks, reads or puts it on
  if has(name) < 1 then
    return false
  end
  if item_fact(name, "slot", "") != "" then
    return wear(name)
  end
  var words = item_fact(name, "use", "")
  if words == "" then
    return false
  end
  take(name, 1)
  do_effects(words, find("Player"))
  send_to("Player", "used", name)
  return true
end

# ---- shops ----
fn shop_stock(shop) then         # [[item, how many are left], ...]
  for s in stores then
    if s[0] == shop then
      return s[1]
    end
  end
  var list = []
  for i in items_from(table_or("shops", shop, "sells", "")) then
    append_list(list, [i[0], [-1, i[2]][i[4]]])
  end
  append_list(stores, [shop, list])
  return list
end
fn price_to_buy(shop, name) then
  return clamp(to_int(item_fact(name, "price", 0) + 0.5), 0, 999999)
end
fn price_to_sell(shop, name) then            # 0: nobody wants it
  if table_or("shops", shop, "buys", true) != true or name == money_name() then
    return 0
  end
  return to_int(item_fact(name, "price", 0) * table_or("shops", shop, "pays", 0.5) + 0.0001)
end
fn buy(shop, name) then          # "" when it worked, or why not
  for s in shop_stock(shop) then
    if s[0] == name and s[1] != 0 then
      if bag_room(name, 1) < 1 then
        return tr("Your bag is full.")
      end
      if not take(money_name(), price_to_buy(shop, name)) then
        return tr("Not enough money.")
      end
      give(name, 1)
      if s[1] > 0 then
        s[1] = s[1] - 1
      end
      return ""
    end
  end
  return tr("Sold out.")
end
fn sell(shop, name) then
  var price = price_to_sell(shop, name)
  if price < 1 then
    return tr("Nobody wants that here.")
  end
  if take(name, 1) then
    give(money_name(), price)
    for s in shop_stock(shop) then           # one can buy it back
      if s[0] == name then
        if s[1] >= 0 then
          s[1] = s[1] + 1
        end
        return ""
      end
    end
    append_list(shop_stock(shop), [name, 1])
  end
  return ""
end

# ---- recipes ----
fn can_make(recipe) then
  for n in items_from(table_or("recipes", recipe, "needs", "")) then
    if has(n[0]) < n[2] then
      return false
    end
  end
  return table_has("recipes", recipe)
end
fn craft(recipe) then            # true when it was made
  if not can_make(recipe) then
    return false
  end
  for n in items_from(table_or("recipes", recipe, "needs", "")) then
    take(n[0], n[2])
  end
  for n in items_from(table_or("recipes", recipe, "makes", "")) then
    give(n[0], n[2])
  end
  send_to("Player", "crafted", recipe)
  return true
end

# ---- what falls out ----
fn roll_items(words) then        # "coin 2-6, potion 10%" -> [["coin", 4]]
  var out = []
  for i in items_from(words) then
    if random(0, 100) < i[3] then
      var n = i[1] + randint(i[2] - i[1] + 1)
      if n > 0 then
        append_list(out, [i[0], n])
      end
    end
  end
  return out
end
fn drops_of(words) then          # a row of the table drops, or the items themselves
  if table_has("drops", words) then
    return table_or("drops", words, "gives", "")
  end
  return words
end
fn drop_items(words, x, y, z) then
  for i in roll_items(drops_of(words)) then
    var a = random(0, 6.28)
    drop_item(i[0], i[1], x + cos(a) * 0.6, y, z + sin(a) * 0.6)
  end
end
fn drop_item(name, count, x, y, z) then      # something to pick up: the prefab of the item, or a small shining box
  var t = null
  var made = item_fact(name, "prefab", "")
  if made != "" and exists(prefab_path(made)) then
    t = add_prefab(made, x, y, z)
  else
    t = new_thing(item_title(name), "box")
    t.x = x
    t.y = y
    t.z = z
    t.sx = 0.35
    t.sy = 0.35
    t.sz = 0.35
    t.ry = random(0, 360)
    t.r = 0.95
    t.g = 0.75
    t.b = 0.25
    t.glow = 0.25
  end
  if part_of(t, "item") == null then
    var p = add_part(t, "item")
    set_val(p, "take_key", "")
    var solid = false
    for q in t.parts then
      solid = solid or contains(COLLIDER_KINDS, q.kind)
    end
    if not solid then
      set_val(add_part(t, "box_collider"), "trigger", "true")
    end
  end
  set_val(part_of(t, "item"), "item_name", name)
  set_val(part_of(t, "item"), "count", to_string(count))
  var down = ray(x, y + 0.5, z, 0, -1, 0, 20, t)
  if down != null and made == "" then
    t.y = down.y + 0.25
  end
  return wake_all(t)
end

# ---- effects in words: "heal 50, give coin 5, start quest wolves" ----
# Items, talks, quests and goals all use the same few. who: the one it happens to, mostly the player.
var DEED_KINDS = [["heal", "Heal"], ["hurt", "Hurt"], ["effect", "Effect over Time"], ["give", "Give an Item"], ["take", "Take an Item"], ["points", "Give Experience"], ["quest", "Start a Quest"], ["goal", "Reach a Goal"], ["fail", "Fail a Quest"], ["set", "Set a Value"], ["add", "Add to a Value"], ["signal", "Send a Signal"], ["shop", "Open a Shop"], ["page", "Open a Page"], ["sound", "Play a Sound"], ["say", "Show Words"], ["scene", "Open a Scene"], ["save", "Save the Game"], ["friends", "Make Peace with a Team"], ["enemies", "Make a Team Angry"]]
fn do_effects(words, who) then
  for one in split_string(words, ",") then
    one = trim(one)
    if one != "" then
      var w = split_string(one, " ")
      var what = trim(cut(one, len_of(w[0]) + 1, len_of(one)))
      var amount = "1"
      if len_of(w) > 2 and is_number(w[len_of(w) - 1]) then
        amount = w[len_of(w) - 1]
        what = trim(cut(what, 0, len_of(what) - len_of(amount)))
      end
      do_effect(w[0], what, amount, who)
    end
  end
end
fn do_effect(kind, what, amount, who) then
  var n = file_number(amount)
  if n == to_int(n) then
    n = to_int(n)
  end
  if kind == "heal" then
    send(who, "heal", file_number([what, amount][what == ""]))
  elif kind == "hurt" then
    hurt(who, file_number([what, amount][what == ""]), "", null)
  elif kind == "effect" then
    affect(who, what)
  elif kind == "give" then
    give(what, n)
    tell_news("+" + num(n) + "  " + item_title(what), item_picture(what))
  elif kind == "take" then
    give(what, 0 - n)
  elif kind == "points" then
    give_points(who, file_number([what, amount][what == ""]))
  elif kind == "quest" then
    start_quest(what)
  elif kind == "goal" then
    quest_event("signal", what, n)
  elif kind == "fail" then
    fail_quest(what)
  elif kind == "set" then
    share(what, n)
  elif kind == "add" then
    share(what, to_float(words_of(shared(what, 0))) + n)
  elif kind == "signal" then     # "signal Door on"
    var w = split_string(what, " ")
    var name = pop_list(w)
    if len_of(w) > 0 then
      send_to(join(w, " "), name, n)
    else
      send_to(name, "on", n)
    end
  elif kind == "shop" then
    open_shop(what)
  elif kind == "page" then
    open_page(what)
  elif kind == "sound" then
    sound(what)
  elif kind == "say" then
    say(tr(what), 4)
  elif kind == "scene" then
    load_scene(what)
  elif kind == "save" then
    save_game([what, "auto"][what == ""])
  elif kind == "friends" or kind == "enemies" then
    make_friends("Player", what, kind == "friends")
  else
    print("No such effect: " + kind)
  end
end
fn is_true(words) then
  words = trim(words)
  if words == "" then
    return true
  end
  if cut(words, 0, 4) == "not " then
    return not is_true(cut(words, 4, len_of(words)))
  end
  var w = split_string(words, " ")
  var what = trim(cut(words, len_of(w[0]) + 1, len_of(words)))
  var n = 1.0
  if len_of(w) > 2 and is_number(w[len_of(w) - 1]) then
    n = to_float(w[len_of(w) - 1])
    what = trim(cut(what, 0, len_of(what) - len_of(w[len_of(w) - 1])))
  end
  return ask_true(w[0], what, n)
end
fn ask_true(kind, what, n) then
  if kind == "has" then
    return has(what) + is_worn(what) >= n
  elif kind == "value" then
    return to_float(words_of(shared(what, 0))) >= n
  elif kind == "done" then
    return quest_state(what) == "done"
  elif kind == "active" then
    return quest_state(what) == "active"
  elif kind == "new" then
    return quest_state(what) == ""
  elif kind == "ready" then
    return quest_ready(what)
  elif kind == "wears" then
    return is_worn(what)
  elif kind == "level" then
    return stat_of(find("Player"), "level") >= file_number([what, num(n)][what == ""])
  elif kind == "said" then
    return contains(talk_known, what)
  elif kind == "chance" then
    return random(0, 100) < file_number([what, num(n)][what == ""])
  end
  print("No such question: " + kind)
  return false
end

# ---- short news at the edge of the screen: "+3 Wood" ----
var news = []                    # [words, texture, seconds left]
fn tell_news(words, tex) then
  if len_of(news) > 4 then
    news = without_place(news, 0)
  end
  append_list(news, [words, tex, 3.5])
end
