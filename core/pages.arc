# The ready pages of a big game: bag, chest, shop, crafting, quests, saved games, talks, and what stands at the edges of the screen.
# A page is one function that runs twice for every picture: once with the mouse and the keys, once to be drawn.
# It lies in an element of the kind "page" of a UI screen, so everybody can put it into a screen of their own (see screens.arc).
# Whoever imports this has screens.arc already.

var PAGE_TITLES = [["inventory", "Bag"], ["chest", "Chest"], ["shop", "Shop"], ["crafting", "Crafting"], ["journal", "Quests"], ["saves", "Saved Games"]]
var PAGE_SIZES = [["inventory", 860, 520], ["chest", 880, 500], ["shop", 880, 520], ["crafting", 820, 500], ["journal", 820, 520], ["saves", 820, 540], ["conversation", 860, 230]]

var page_keys = []               # [key, page], see the component Game Pages
var page_shows = [false, false, false]       # goals, marks, status
var ability_bar_of = null        # whose abilities stand at the bottom
var page_at = null               # the element that is drawn or asked now
var page_draws = true
var pk = 1.0                     # window units for one unit of a screen
var pa = 1.0                     # how far it has come in
var frame_real = 0.0               # seconds since the last picture, also while the game rests
var page_clock = 0.0
var p_mx = -1.0
var p_my = -1.0
var p_click = false
var p_double = false
var p_drop = false
var p_right = false
var p_spots = []                 # [id, x, y, w, h] of everything one can choose, for arrow keys and gamepads
var p_hot = ""                   # the one the mouse or the keys are on
var p_keys_on = false            # it was chosen with the keys
var p_enter = false
var p_carry = null               # [from, item, how many, place]: what the mouse or the keys carry
var p_carry_far = false          # the mouse has really moved
var p_carry_at = [0.0, 0.0]
var p_chosen = []                # [page, what is chosen there]
var p_push = 0                   # the arrow keys at the end of a list: one row on
var p_tops = []                  # [list, first row]
var p_last = ["", 0.0]           # what was clicked last, and when: twice is a double click
var p_words = ["", 0.0]          # a line at the bottom of the page: "Not enough money."
var p_sure = ""                  # a button that wants to be pressed twice
var chest_now = null             # the chest that is open
var shop_now = ""
var craft_place = ""
var crafted_at = -10.0
var P_DARK = [0.075, 0.085, 0.115]
var P_BOX = [0.135, 0.15, 0.195]
var P_DIM = [0.62, 0.66, 0.74]
var P_GOOD = [0.45, 0.85, 0.5]
var P_BAD = [0.95, 0.45, 0.4]

# ---- opening and closing ----
fn page_screen(name) then        # a screen that is not in any file
  for s in ui_open then
    if s.name == "page " + name then
      return s
    end
  end
  var s = UiScreen()
  s.name = "page " + name
  s.mouse = true
  s.pause = true
  var w = 860
  var h = 500
  for p in PAGE_SIZES then
    if p[0] == name then
      w = p[1]
      h = p[2]
    end
  end
  if name == "conversation" then
    ui_item(s, "page", name, 0, ["anchor", "bottom", "y", 28.0, "w", w + 0.0, "h", h + 0.0, "page", name, "comes", "from below"])
  else
    ui_item(s, "panel", "shade", 0, ["stretch", "both", "color", [0.0, 0.0, 0.02], "clear", 0.45, "round", 0.0, "comes", "fades in"])
    ui_item(s, "page", name, 0, ["anchor", "middle", "w", w + 0.0, "h", h + 0.0, "page", name, "comes", "fades in"])
  end
  return s
end
fn own_page_screen(name) then    # a screen of the project with this page in it, or null
  for s in ui_open then
    for t in s.items then
      if t.kind == "page" then
        if t.v[U_PAGE] == name then
          return s
        end
      end
    end
  end
  return null
end
fn open_page(name) then          # open_page("inventory")
  if not contains(UI_PAGES, name) then
    print("There is no page " + name + ". There are: " + join(UI_PAGES, ", "))
    return 0
  end
  if page_open(name) then
    return 0
  end
  p_carry = null
  p_words = ["", 0.0]
  p_sure = ""
  var own = screen_named("page-" + name)      # the project may have drawn its own: screens/page-inventory.ui
  if own != null then
    show_screen("page-" + name)
    return 0
  end
  var s = page_screen(name)
  s.age = 0.0
  append_list(ui_open, s)
end
fn page_open(name) then
  return own_page_screen(name) != null
end
fn close_page(name) then
  var s = own_page_screen(name)
  if s != null then
    hide_screen(s.name)
  end
  p_carry = null
end
fn open_chest(t) then
  chest_now = t
  open_page("chest")
end
fn open_shop(name) then
  shop_now = name
  open_page("shop")
end
fn open_crafting(place) then
  craft_place = place
  open_page("crafting")
end
fn pages_look() then             # the keys of Game Pages, and Esc. Asked by ui_look before anything else
  if is_talking() then
    return 0
  end
  var shut = was_hit(fresh, "esc") or was_hit(fresh, "pad_b")
  for s in copy_list(ui_open) then
    if cut(s.name, 0, 5) == "page " and shut then
      hide_screen(s.name)
      p_carry = null
      eat_key("esc")
      eat_key("pad_b")
      return 0
    end
  end
  for k in page_keys then
    if k[0] != "" then
      if any_key(k[0], true) then
        if page_open(k[1]) then
          close_page(k[1])
        elif len_of(ui_open) == 0 or not page_rests() then
          open_page(k[1])
        end
        eat_key(k[0])
      end
    end
  end
end
fn page_rests() then
  for s in ui_open then
    if s.pause == true then
      return true
    end
  end
  return false
end
fn page_wants_esc() then
  for s in ui_open then
    if cut(s.name, 0, 5) == "page " then
      return true
    end
  end
  return false
end
fn eat_key(name) then            # nobody else hears of it in this picture
  var left = []
  for f in fresh then
    if f != key_number(name) then
      append_list(left, f)
    end
  end
  fresh = left
end

# ---- the little things a page is made of ----
fn page_run(t, k, draws) then
  page_at = t
  page_draws = draws
  pk = k
  pa = t.strong * t.v[U_CLEAR]
  p_spots = []
  var name = t.v[U_PAGE]
  if draws and name != "conversation" then
    round_box(t.x * k, t.y * k, t.w * k, t.h * k, t.v[U_ROUND] * k, t.v[U_COLOR], pa * 0.97, t.v[U_SHADE])
    round_edge(t.x * k, t.y * k, t.w * k, t.h * k, t.v[U_ROUND] * k, clamp(t.v[U_BORDER], 0, 12) * k + 0.01, t.v[U_EDGE], pa * 0.5)
  end
  var x = t.x + 24
  var y = t.y + 20
  var w = t.w - 48
  var h = t.h - 40
  if name != "conversation" then
    var title = word_of(PAGE_TITLES, name)
    if name == "shop" then
      title = table_or("shops", shop_now, "title", title)
    elif name == "chest" and chest_now != null then
      title = part(chest_now, "chest").title
    end
    p_text(tr(title), x, y + 24, 27, t.v[U_INK], "left", w * 0.6)
    if p_button("close", "×", t.x + t.w - 52, t.y + 14, 34, 30, false) then
      close_page(name)
    end
    y = y + 44
    h = h - 44
  end
  if name == "inventory" then
    page_inventory(x, y, w, h)
  elif name == "chest" then
    page_chest(x, y, w, h)
  elif name == "shop" then
    page_shop(x, y, w, h)
  elif name == "crafting" then
    page_crafting(x, y, w, h)
  elif name == "journal" then
    page_journal(x, y, w, h)
  elif name == "saves" then
    page_saves(x, y, w, h)
  elif name == "conversation" then
    page_conversation(t.x, t.y, t.w, t.h)
  end
  if draws and p_words[1] > 0 then
    p_text(p_words[0], x, t.y + t.h - 14, 16, P_BAD, "middle", w)
  end
  if draws and p_carry != null then
    if p_carry_far or p_keys_on then
      var at = [p_mx, p_my]
      if p_keys_on then
        for s in p_spots then
          if s[0] == p_hot then
            at = [s[1] + s[3] - 6, s[2] + 8]
          end
        end
      end
      p_goods(p_carry[1], p_carry[2], at[0] - 28, at[1] - 28, 56)
    end
  end
end
fn word_of(list, name) then
  for l in list then
    if l[0] == name then
      return l[1]
    end
  end
  return name
end
fn page_ask(t, mx, my, k, dt) then           # the mouse and the keys, once per picture
  frame_real = dt
  page_clock = page_clock + dt
  p_click = clicked[1] == 1
  p_drop = released[1] == 1
  p_right = clicked[3] == 1
  p_enter = was_hit(fresh, "enter")
  if abs(mx - p_mx) + abs(my - p_my) > 1 or p_click or p_right then
    p_keys_on = false
  end
  p_mx = mx
  p_my = my
  if p_carry != null and not p_keys_on then
    if abs(mx - p_carry_at[0]) + abs(my - p_carry_at[1]) > 8 then
      p_carry_far = true
    end
  end
  p_double = false
  if p_words[1] > 0 then
    p_words[1] = p_words[1] - dt
  end
  if not p_keys_on then
    p_hot = ""
  end
  if p_click then
    p_sure = [p_sure, "!" + p_sure][p_sure != "" and cut(p_sure, 0, 1) != "!"]
  end
  page_run(t, k, false)
  if p_drop and not p_keys_on then
    p_carry = null
  end
  var way = [was_hit(fresh, "right") - was_hit(fresh, "left") + was_hit(fresh, "stick_right") - was_hit(fresh, "stick_left"), was_hit(fresh, "down") - was_hit(fresh, "up") + was_hit(fresh, "stick_down") - was_hit(fresh, "stick_up")]
  if way[0] != 0 or way[1] != 0 then
    p_click = false
    p_drop = false
    p_right = false
    p_enter = false
    var was = p_hot
    p_walk(way[0], way[1])
    if was != "" and way[1] != 0 and (p_hot == was or split_string(p_hot, " ")[0] != split_string(was, " ")[0]) then
      p_hot = was                # before it leaves the list, the list moves
      p_push = way[1]
      page_run(t, k, false)
      p_push = 0
      p_walk(way[0], way[1])
    end
  end
  p_click = false
  p_drop = false
  p_right = false
  p_enter = false
end
fn p_walk(dx, dy) then           # to the next thing in this direction.
  p_keys_on = true
  var from = null
  for s in p_spots then
    if s[0] == p_hot then
      from = s
    end
  end
  if from == null then
    for s in p_spots then
      if s[0] != "close" and from == null then
        from = s
        p_hot = s[0]
      end
    end
    return 0
  end
  var best = null
  var least = 1000000.0
  var x = from[1] + from[3] / 2
  var y = from[2] + from[4] / 2
  for s in p_spots then
    var a = (s[1] + s[3] / 2 - x) * dx + (s[2] + s[4] / 2 - y) * dy
    # how far it lies beside the way, measured from its nearest edge
    var b = clamp(abs(s[1] + s[3] / 2 - x) * abs(dy) - s[3] / 2, 0, 10000) + clamp(abs(s[2] + s[4] / 2 - y) * abs(dx) - s[4] / 2, 0, 10000)
    if a > 1 and s[0] != p_hot then
      if a + b * 3 < least then
        least = a + b * 3
        best = s
      end
    end
  end
  if best != null then
    p_hot = best[0]
  end
end
# Something one can choose. Returns "" or what happens to it: "click", "double", "drop"
fn p_spot(id, x, y, w, h) then
  append_list(p_spots, [id, x, y, w, h])
  var over_it = p_mx >= x and p_my >= y and p_mx < x + w and p_my < y + h
  if over_it and not p_keys_on then
    p_hot = id
  end
  if page_draws or p_hot != id then
    return ""
  end
  if p_carry != null and ((p_drop and over_it and p_carry_far) or (p_enter and p_keys_on)) then
    return "drop"
  end
  if p_right and over_it then
    return "double"
  end
  if (p_click and over_it) or (p_enter and p_keys_on) then
    var now = page_clock
    var twice = p_last[0] == id and now - p_last[1] < 0.4
    p_last = [id, now]
    if twice then
      p_last = ["", 0.0]
      return "double"
    end
    return "click"
  end
  return ""
end
fn p_fill(x, y, w, h, r, c, a) then
  if page_draws and w > 0 then
    round_box(x * pk, y * pk, w * pk, h * pk, r * pk, c, a * pa, 0)
  end
end
fn p_line(x, y, w, h, r, thick, c, a) then
  if page_draws then
    round_edge(x * pk, y * pk, w * pk, h * pk, r * pk, thick * pk, c, a * pa)
  end
end
fn p_text(words, x, y, size, c, align, w) then           # one line, y is its foot. Too long ones become narrower letters
  if not page_draws or words == "" then
    return 0
  end
  var long = text_width(ui_font, words) * size / ui_font.size
  if long > w then
    size = size * clamp(w / long, 0.3, 1)
    long = w
  end
  if align == "middle" then
    x = x + (w - long) / 2
  elif align == "right" then
    x = x + w - long
  end
  ui_letters(words, x * pk, y * pk, size * pk, c, pa, 0)
end
fn p_lines(words, x, y, w, size, c, most) then           # several lines. Returns where the next one would stand
  if not page_draws or words == "" then
    return y
  end
  var k = size / ui_font.size
  var gap = text_width(ui_font, " ") * k
  var n = 0
  for part in split_string(words, "\n") then
    var line = ""
    var long = 0.0
    for one in split_string(part, " ") then
      var need = text_width(ui_font, one) * k
      if line != "" and long + gap + need > w then
        if n < most then
          p_text(line, x, y, size, c, "left", w)
        end
        n = n + 1
        y = y + size * 1.35
        line = one
        long = need
      else
        line = line + ["", " "][line != ""] + one
        long = long + gap * (line != one) + need
      end
    end
    if n < most then
      p_text(line, x, y, size, c, "left", w)
    end
    n = n + 1
    y = y + size * 1.35
  end
  return y
end
fn p_button(id, words, x, y, w, h, main) then            # true when it was pressed
  var got = p_spot(id, x, y, w, h)
  if page_draws then
    var c = [0.21, 0.235, 0.3]
    if main then
      c = page_at.v[U_FILL]
    end
    if p_hot == id then
      c = page_at.v[U_HOVER]
    end
    p_fill(x, y, w, h, 7, c, 1)
    if p_hot == id and p_keys_on then
      p_line(x, y, w, h, 7, 2, [1, 1, 1], 0.8)
    end
    p_text(words, x + 8, y + h / 2 + 6, 17, page_at.v[U_INK], "middle", w - 16)
  end
  if got == "click" or got == "double" then
    sound("click")
    return true
  end
  return false
end
fn p_sure_button(id, words, x, y, w, h) then              # one that wants to be pressed twice
  var asks = p_sure == id or p_sure == "!" + id
  var got = p_button(id, [words, tr("Really?")][asks], x, y, w, h, false)
  if got then
    if asks then
      p_sure = ""
      return true
    end
    p_sure = id
  elif p_sure == "!" + id and p_click then
    p_sure = ""
  end
  return false
end
fn p_choice(page) then
  for c in p_chosen then
    if c[0] == page then
      return c[1]
    end
  end
  return ""
end
fn p_choose(page, what) then
  for c in p_chosen then
    if c[0] == page then
      c[1] = what
      return 0
    end
  end
  append_list(p_chosen, [page, what])
end
fn p_goods(name, count, x, y, s) then        # an item with its number
  if not page_draws then
    return 0
  end
  var tex = item_picture(name)
  if tex != 0 then
    ui_image(tex, (x + s * 0.12) * pk, (y + s * 0.12) * pk, s * 0.76 * pk, s * 0.76 * pk, [1, 1, 1], pa)
  else
    # without a picture: a coloured coin with its first letters
    var n = char_at(name, 0) * 7 + len_of(name) * 13 + abs(char_at(name, len_of(name) - 1)) * 3
    var c = [[0.75, 0.42, 0.3], [0.32, 0.56, 0.75], [0.45, 0.66, 0.36], [0.72, 0.6, 0.28], [0.58, 0.42, 0.7], [0.32, 0.64, 0.6]][n - to_int(n / 6) * 6]
    p_fill(x + s * 0.16, y + s * 0.16, s * 0.68, s * 0.68, s * 0.18, c, 1)
    p_text(cut(item_title(name), 0, 2), x, y + s * 0.62, s * 0.34, [1, 1, 1], "middle", s)
  end
  if count > 1 then
    var words = to_string(count)
    var size = clamp(s * 0.27, 12, 18)
    ui_letters(words, (x + s - 5) * pk - text_width(ui_font, words) * size * pk / ui_font.size, (y + s - 6) * pk, size * pk, [1, 1, 1], pa, 0.8)
  end
end
# A grid of places. list: [[item, count], ...]. Returns [what happened, place] or null.
fn p_grid(id, list, first, places, x, y, cols, s, gap) then       # first: what the first place shows, a multiple of cols
  var out = null
  for i in range(first, first + places) then
    var row = to_int((i - first) / cols)
    var px = x + (i - first - row * cols) * (s + gap)
    var py = y + row * (s + gap)
    var me = id + " " + to_string(i)
    var got = p_spot(me, px, py, s, s)
    var full = i < len_of(list)
    if page_draws then
      p_fill(px, py, s, s, 7, [P_BOX, [0.2, 0.225, 0.29]][p_hot == me], 1)
      var chosen = false
      if full then
        chosen = p_choice(page_at.v[U_PAGE]) == list[i][0]
        if p_carry == null or not (p_carry_far or p_keys_on) then
          p_goods(list[i][0], list[i][1], px, py, s)
        elif p_carry[0] != id or p_carry[3] != i then
          p_goods(list[i][0], list[i][1], px, py, s)
        end
      end
      if chosen then
        p_line(px, py, s, s, 7, 2.5, page_at.v[U_FILL], 1)
      elif p_hot == me then
        p_line(px, py, s, s, 7, 1.5, [1, 1, 1], 0.35 + 0.4 * p_keys_on)
      end
    end
    if got != "" then
      out = [got, i]
      if got == "click" and full and p_click and p_carry == null then
        p_take_up(id, list[i], i)
      end
    elif p_keys_on and p_hot == me and not page_draws and full and p_carry == null then
      if was_hit(fresh, "x") or was_hit(fresh, "pad_x") then
        p_take_up(id, list[i], i)
      end
    end
  end
  return out
end
fn p_take_up(id, b, i) then
  p_carry = [id, b[0], b[1], i]
  p_carry_far = false
  p_carry_at = [p_mx, p_my]
end
fn p_top(id, rows, count, fits) then   # the first row of a long list, moved with the wheel and by the keys
  var at = null
  for l in p_tops then
    if l[0] == id then
      at = l
    end
  end
  if at == null then
    at = [id, 0]
    append_list(p_tops, at)
  end
  if not page_draws and wheel != 0 then
    at[1] = at[1] - wheel * 2
  end
  if not page_draws and p_push != 0 and contains(split_string(rows, " "), split_string(p_hot, " ")[0]) then
    at[1] = at[1] + p_push
  end
  at[1] = to_int(clamp(at[1], 0, clamp(count - fits, 0, 100000)))
  return at[1]
end
fn p_bar(x, y, h, count, fits, top) then     # shows how long the list is
  if count > fits then
    p_fill(x, y, 4, h, 2, P_BOX, 1)
    p_fill(x, y + h * top / count, 4, h * fits / count, 2, P_DIM, 0.8)
  end
end

# ---- the bag ----
fn full_places() then            # what the bag shows
  var out = []
  for b in bag then
    if b[1] > 0 then
      append_list(out, b)
    end
  end
  return out
end
fn swap_places(a, b) then        # two places of the bag, or two stacks that become one
  var list = full_places()
  if a == b or a >= len_of(list) then
    return 0
  end
  var one = list[a]
  if b < len_of(list) then
    var two = list[b]
    if one[0] == two[0] then
      var n = clamp(stack_of(one[0]) - two[1], 0, one[1])
      two[1] = two[1] + n
      one[1] = one[1] - n
    else
      var keep = [one[0], one[1]]
      one[0] = two[0]
      one[1] = two[1]
      two[0] = keep[0]
      two[1] = keep[1]
    end
  else                           # to the end
    var left = []
    for x in list then
      if x[0] != one[0] or x[1] != one[1] then
        append_list(left, x)
      end
    end
    append_list(left, one)
    if len_of(left) == len_of(list) then
      bag = left
    end
  end
  bag_changed()
end
fn p_bag_words(x, y, w) then     # money, places and weight
  var words = to_string(has(money_name())) + "  " + item_title(money_name())
  if bag_slots > 0 then
    words = words + "      " + to_string(len_of(full_places())) + " / " + to_string(bag_slots)
  end
  if bag_weight > 0 then
    words = words + "      " + num(round_to(bag_load(), 0.1)) + " / " + num(bag_weight) + " kg"
  end
  p_text(words, x, y, 17, P_DIM, "right", w)
end
fn p_details(name, x, y, w) then # everything about an item. Returns where one can go on
  p_fill(x, y, w, 84, 9, P_BOX, 1)
  p_goods(name, 0, x + 6, y + 6, 72)
  p_text(item_title(name), x + 88, y + 36, 20, page_at.v[U_INK], "left", w - 96)
  p_text(tr(capital_word(item_fact(name, "kind", ""))), x + 88, y + 60, 15, P_DIM, "left", w - 96)
  y = p_lines(tr(item_fact(name, "about", "")), x, y + 108, w, 16, P_DIM, 4) + 4
  for c in changes_from(item_fact(name, "gives", "")) then
    var words = "+" + num(c[1])
    if c[1] < 0 then
      words = num(c[1])
    elif c[2] != 1 then
      words = "×" + num(c[2])
    end
    p_text(words + "  " + tr(capital_word(c[0])), x, y, 16, [P_GOOD, P_BAD][c[1] < 0 or c[2] < 1], "left", w)
    y = y + 21
  end
  var weight = item_fact(name, "weight", 0)
  if weight > 0 then
    p_text(num(weight) + " kg", x, y, 15, P_DIM, "left", w)
    y = y + 21
  end
  return y
end
fn page_inventory(x, y, w, h) then
  p_bag_words(x, y - 20, w - 44)
  var slots = worn_slots()
  var side = 0
  var list = full_places()
  var chosen = p_choice("inventory")
  if len_of(slots) > 0 then      # what one wears, on the left
    side = 92
    for i in range(0, clamp(len_of(slots), 0, 5)) then
      var s = slots[i]
      var me = "worn " + s
      var py = y + i * 88
      var got = p_spot(me, x, py, 64, 64)
      var name = worn_in(s)
      p_fill(x, py, 64, 64, 9, [P_BOX, [0.2, 0.225, 0.29]][p_hot == me], 1)
      p_line(x, py, 64, 64, 9, 1.5, page_at.v[U_FILL], [0.45, 1][name != ""])
      if name != "" then
        p_goods(name, 0, x, py, 64)
      end
      p_text(tr(capital_word(s)), x - 6, py + 79, 13, P_DIM, "middle", 76)
      if got == "click" and name != "" then
        p_choose("inventory", name)
      elif got == "double" and name != "" then
        if bag_room(name, 1) > 0 then
          take_off(s)
          sound("click")
        else
          p_words = [tr("Your bag is full."), 2.5]
        end
      elif got == "drop" then
        if item_fact(p_carry[1], "slot", "") == s then
          wear(p_carry[1])
          sound("click")
        else
          p_words = [tr("That does not fit there."), 2.5]
        end
        p_carry = null
      end
    end
  end
  var places = clamp([24, bag_slots][bag_slots > 0], len_of(list), 1000)
  var cols = 7
  var s = 64
  var fits = 6
  var rows = to_int((places + cols - 1) / cols)
  var top = p_top("bag", "bag", rows, fits)
  var got = p_grid("bag", list, top * cols, clamp(places - top * cols, 0, fits * cols), x + side, y, cols, s, 6)
  p_bar(x + side + cols * (s + 6), y, fits * (s + 6) - 6, rows, fits, top)
  if got != null then
    var at = got[1]
    if got[0] == "drop" then
      if p_carry[0] == "bag" then
        swap_places(p_carry[3], at)
      end
      p_carry = null
    elif at < len_of(list) then
      if got[0] == "double" then
        page_use(list[at][0])
      else
        p_choose("inventory", list[at][0])
      end
    end
  end
  var dx = x + side + cols * (s + 6) + 18
  var dw = x + w - dx
  if has(chosen) < 1 and not is_worn(chosen) then
    p_lines(tr("Click on something to see more about it."), dx, y + 20, dw, 16, P_DIM, 4)
    return 0
  end
  p_details(chosen, dx, y, dw)
  var by = y + h - 44
  if is_worn(chosen) then
    if p_button("off", tr("Take off"), dx, by, dw, 38, true) then
      take_off(item_fact(chosen, "slot", ""))
    end
  else
    if item_fact(chosen, "slot", "") != "" then
      if p_button("use", tr("Put on"), dx, by, dw * 0.55, 38, true) then
        page_use(chosen)
      end
    elif item_fact(chosen, "use", "") != "" then
      if p_button("use", tr("Use"), dx, by, dw * 0.55, 38, true) then
        page_use(chosen)
      end
    end
    if p_button("drop", tr("Drop"), dx + dw * 0.6, by, dw * 0.4, 38, false) then
      put_down(chosen, 1)
    end
  end
end
fn page_use(name) then
  if use_item(name) then
    sound("power")
  end
end

# ---- a chest ----
fn list_put(list, name, count) then
  for b in list then
    if b[0] == name then
      b[1] = b[1] + count
      return 0
    end
  end
  append_list(list, [name, count])
end
fn chest_to_bag(i) then
  var c = part(chest_now, "chest")
  var b = c.inside[i]
  var n = bag_room(b[0], b[1])
  if n < b[1] then
    p_words = [tr("Your bag is full."), 2.5]
  end
  if n > 0 then
    give(b[0], n)
    b[1] = b[1] - n
    if b[1] <= 0 then
      c.inside = without_place(c.inside, i)
    end
  end
  return n == b[1] or b[1] <= 0
end
fn bag_to_chest(at) then
  var c = part(chest_now, "chest")
  var list = full_places()
  if at >= len_of(list) then
    return 0
  end
  var b = list[at]
  var there = false
  for i in c.inside then
    there = there or i[0] == b[0]
  end
  if not there and len_of(c.inside) >= c.slots then
    p_words = [tr("The chest is full."), 2.5]
    return 0
  end
  var name = b[0]
  var n = b[1]
  b[1] = 0
  bag = full_places()
  bag_changed()
  list_put(c.inside, name, n)
end
fn page_chest(x, y, w, h) then
  var c = part(chest_now, "chest")
  if c == null then
    close_page("chest")
    return 0
  end
  p_bag_words(x, y - 20, w - 44)
  var s = 64
  var list = full_places()
  var bx = x + 5 * (s + 6) + 50
  p_text(tr("Inside"), x, y + 12, 16, P_DIM, "left", 200)
  p_text(tr("Your Bag"), bx, y + 12, 16, P_DIM, "left", 200)
  y = y + 24
  var got = p_grid("chest", c.inside, 0, clamp(c.slots, len_of(c.inside), 25), x, y, 5, s, 6)
  if got != null then
    if got[0] == "drop" then
      if p_carry[0] == "bag" then
        bag_to_chest(p_carry[3])
        sound("click")
      end
      p_carry = null
    elif got[1] < len_of(c.inside) then
      if got[0] == "double" then
        p_carry = null
        chest_to_bag(got[1])
        sound("click")
      else
        p_choose("chest", c.inside[got[1]][0])
      end
    end
  end
  var top = p_top("chest bag", "bag", to_int((len_of(list) + 5) / 6), 5)
  got = p_grid("bag", list, top * 6, 30, bx, y, 6, s, 6)
  p_bar(bx + 6 * (s + 6), y, 5 * (s + 6) - 6, to_int((len_of(list) + 5) / 6), 5, top)
  if got != null then
    if got[0] == "drop" then
      if p_carry[0] == "chest" then
        chest_to_bag(p_carry[3])
        sound("click")
      elif p_carry[0] == "bag" then
        swap_places(p_carry[3], got[1])
      end
      p_carry = null
    elif got[1] < len_of(list) then
      if got[0] == "double" then
        p_carry = null
        bag_to_chest(got[1])
        sound("click")
      else
        p_choose("chest", list[got[1]][0])
      end
    end
  end
  var by = y + 5 * (s + 6) + 4
  if p_button("all", tr("Take All"), x, by, 5 * (s + 6) - 6, 38, true) then
    var i = len_of(c.inside) - 1
    while i >= 0 then
      chest_to_bag(i)
      i = i - 1
    end
  end
  var chosen = p_choice("chest")
  if chosen != "" then
    p_text(item_title(chosen), bx, by + 18, 18, page_at.v[U_INK], "left", 400)
    p_text(tr(item_fact(chosen, "about", "")), bx, by + 38, 14, P_DIM, "left", 410)
  end
end

# ---- a shop ----
fn p_row(id, name, count, words, c, x, y, w, on) then      # one item in a list: "click", "double" or ""
  var got = p_spot(id, x, y, w, 46)
  p_fill(x, y, w, 46, 7, [P_BOX, [0.2, 0.225, 0.29]][p_hot == id], 1)
  if on then
    p_line(x, y, w, 46, 7, 2, page_at.v[U_FILL], 1)
  end
  p_goods(name, 0, x + 3, y + 3, 40)
  var title = item_title(name)
  if count > 1 then
    title = title + "  ×" + to_string(count)
  end
  p_text(title, x + 50, y + 29, 17, page_at.v[U_INK], "left", w - 140)
  p_text(words, x + w - 88, y + 29, 17, c, "right", 80)
  return got
end
fn page_shop(x, y, w, h) then
  p_text(to_string(has(money_name())) + "  " + item_title(money_name()), x, y - 20, 17, [0.95, 0.8, 0.4], "right", w - 44)
  var half = (w - 30) / 2
  p_text(tr("For Sale"), x, y + 12, 16, P_DIM, "left", 200)
  p_text(tr("Your Bag"), x + half + 30, y + 12, 16, P_DIM, "left", 200)
  y = y + 24
  var chosen = p_choice("shop")
  var stock = []
  for s in shop_stock(shop_now) then
    if s[1] != 0 then
      append_list(stock, s)
    end
  end
  var top = p_top("stock", "stock", len_of(stock), 6)
  for i in range(top, clamp(top + 6, 0, len_of(stock))) then
    var s = stock[i]
    var price = price_to_buy(shop_now, s[0])
    var got = p_row("stock " + s[0], s[0], s[1], to_string(price), [P_BAD, [0.95, 0.8, 0.4]][has(money_name()) >= price], x, y + (i - top) * 52, half - 12, chosen == "+" + s[0])
    if got == "click" then
      p_choose("shop", "+" + s[0])
    elif got == "double" then
      page_buy(s[0])
    end
  end
  p_bar(x + half - 6, y, 306, len_of(stock), 6, top)
  var mine = []                  # the same item only once
  for b in full_places() then
    if b[0] != money_name() then
      list_put(mine, b[0], b[1])
    end
  end
  top = p_top("mine", "mine", len_of(mine), 6)
  for i in range(top, clamp(top + 6, 0, len_of(mine))) then
    var b = mine[i]
    var price = price_to_sell(shop_now, b[0])
    var got = p_row("mine " + b[0], b[0], b[1], [to_string(price), "-"][price < 1], P_DIM, x + half + 30, y + (i - top) * 52, half - 12, chosen == "-" + b[0])
    if got == "click" then
      p_choose("shop", "-" + b[0])
    elif got == "double" then
      page_sell(b[0])
    end
  end
  p_bar(x + w - 6, y, 306, len_of(mine), 6, top)
  var by = y + 322
  if len_of(chosen) > 1 then
    var name = cut(chosen, 1, len_of(chosen))
    p_text(item_title(name), x, by + 18, 18, page_at.v[U_INK], "left", w - 200)
    var words = tr(item_fact(name, "about", ""))
    for c in changes_from(item_fact(name, "gives", "")) then
      words = words + "   " + [["+", ""][c[1] < 0] + num(c[1]), "×" + num(c[2])][c[2] != 1] + " " + tr(capital_word(c[0]))
    end
    p_text(words, x, by + 42, 15, P_DIM, "left", w - 200)
    if chosen[0] == "+" then
      if p_button("buy", tr("Buy"), x + w - 180, by, 180, 44, true) then
        page_buy(name)
      end
    elif has(name) > 0 then
      if p_button("sell", tr("Sell"), x + w - 180, by, 180, 44, true) then
        page_sell(name)
      end
    end
  end
end
fn page_buy(name) then
  var why = buy(shop_now, name)
  if why == "" then
    sound("coin")
  else
    p_words = [why, 2.5]
    sound("hurt")
  end
end
fn page_sell(name) then
  var why = sell(shop_now, name)
  if why == "" then
    sound("coin")
  else
    p_words = [why, 2.5]
    sound("hurt")
  end
end

# ---- crafting ----
fn page_crafting(x, y, w, h) then
  var list = []
  for r in table_rows("recipes") then
    var place = table_or("recipes", r, "place", "")
    if place == "" or place == craft_place then
      append_list(list, r)
    end
  end
  if len_of(list) == 0 then
    p_text(tr("There is nothing one could make here."), x, y + 60, 18, P_DIM, "middle", w)
    return 0
  end
  var chosen = p_choice("crafting")
  if not contains(list, chosen) then
    chosen = list[0]
  end
  var half = w * 0.45
  var top = p_top("recipes", "recipe", len_of(list), 7)
  for i in range(top, clamp(top + 7, 0, len_of(list))) then
    var r = list[i]
    var made = items_from(table_or("recipes", r, "makes", r))
    var face = r
    var count = 1
    if len_of(made) > 0 then
      face = made[0][0]
      count = made[0][2]
    end
    var got = p_row("recipe " + r, face, count, ["", tr("ready")][can_make(r)], P_GOOD, x, y + (i - top) * 52, half, r == chosen)
    if got == "click" then
      p_choose("crafting", r)
    elif got == "double" then
      page_make(r)
    end
  end
  p_bar(x + half + 6, y, 358, len_of(list), 7, top)
  var dx = x + half + 28
  var dw = w - half - 28
  var made = items_from(table_or("recipes", chosen, "makes", ""))
  var at = y
  if len_of(made) > 0 then
    at = p_details(made[0][0], dx, y, dw)
  end
  at = clamp(at, y + 160, 100000) + 10
  p_text(tr("You need"), dx, at, 16, P_DIM, "left", dw)
  at = at + 8
  for n in items_from(table_or("recipes", chosen, "needs", "")) then
    var enough = has(n[0]) >= n[2]
    p_goods(n[0], 0, dx, at, 32)
    p_text(item_title(n[0]), dx + 40, at + 22, 16, page_at.v[U_INK], "left", dw - 130)
    p_text(to_string(has(n[0])) + " / " + to_string(n[2]), dx, at + 22, 16, [P_BAD, P_GOOD][enough], "right", dw)
    at = at + 34
  end
  if p_button("make", tr("Make It"), dx, y + h - 44, dw, 42, can_make(chosen)) then
    page_make(chosen)
  end
end
fn page_make(r) then
  if craft(r) then
    sound("power")
  else
    sound("hurt")
    p_words = [tr("Something is missing."), 2.5]
  end
end

# ---- quests ----
fn page_journal(x, y, w, h) then
  if len_of(quest_log) == 0 then
    p_text(tr("There is nothing to do yet."), x, y + 60, 18, P_DIM, "middle", w)
    return 0
  end
  var list = []
  for state in ["active", "done", "failed"] then
    for i in range(0, len_of(quest_log)) then
      var q = quest_log[len_of(quest_log) - 1 - i]
      if q[1] == state then
        append_list(list, q)
      end
    end
  end
  var chosen = quest_entry(p_choice("journal"))
  if chosen == null then
    chosen = list[0]
  end
  var half = w * 0.4
  var top = p_top("quests", "quest", len_of(list), 9)
  var follow = followed_quest()
  for i in range(top, clamp(top + 9, 0, len_of(list))) then
    var q = list[i]
    var id = "quest " + q[0]
    var py = y + (i - top) * 46
    var got = p_spot(id, x, py, half, 40)
    p_fill(x, py, half, 40, 7, [P_BOX, [0.2, 0.225, 0.29]][p_hot == id], [0.45, 1][q[1] == "active"])
    if q[0] == chosen[0] then
      p_line(x, py, half, 40, 7, 2, page_at.v[U_FILL], 1)
    end
    var c = page_at.v[U_INK]
    if q[1] != "active" then
      c = P_DIM
    end
    p_text(quest_title(q[0]), x + 32, py + 26, 17, c, "left", half - 44)
    if q[1] == "done" then
      p_tick(x + 11, py + 14, P_GOOD)
    elif q[1] == "failed" then
      p_text("×", x + 10, py + 27, 20, P_BAD, "left", 20)
    elif follow != null then
      if follow[0] == q[0] then
        p_fill(x + 12, py + 15, 10, 10, 5, page_at.v[U_FILL], 1)
      end
    end
    if got != "" then
      p_choose("journal", q[0])
      if got == "double" and q[1] == "active" then
        quest_followed = q[0]
      end
    end
  end
  var dx = x + half + 28
  var dw = w - half - 28
  p_text(quest_title(chosen[0]), dx, y + 22, 23, page_at.v[U_INK], "left", dw)
  var at = p_lines(tr(table_or("quests", chosen[0], "about", "")), dx, y + 52, dw, 16, P_DIM, 6) + 14
  for g in goals_of(chosen[0], -1) then
    if table_or("goals", g, "stage", 1) <= chosen[2] then
      var n = goal_need(g)
      for e in chosen[3] then
        if e[0] == g then
          n = e[1]
        end
      end
      var done = n >= goal_need(g) or chosen[1] == "done"
      p_line(dx, at - 13, 15, 15, 4, 1.5, P_DIM, 1)
      if done then
        p_tick(dx + 2, at - 11, P_GOOD)
      end
      var words = goal_words(g)
      if goal_need(g) > 1 then
        words = words + "   " + to_string([n, goal_need(g)][done]) + " / " + to_string(goal_need(g))
      end
      p_text(words, dx + 24, at, 17, [page_at.v[U_INK], P_DIM][done], "left", dw - 24)
      at = at + 28
    end
  end
  var reward = items_from(table_or("quests", chosen[0], "reward", ""))
  var points = table_or("quests", chosen[0], "points", 0)
  if len_of(reward) > 0 or points > 0 then
    at = at + 12
    p_text(tr("Reward"), dx, at, 16, P_DIM, "left", dw)
    at = at + 10
    for i in range(0, clamp(len_of(reward), 0, 6)) then
      p_fill(dx + i * 62, at, 54, 54, 7, P_BOX, 1)
      p_goods(reward[i][0], reward[i][2], dx + i * 62, at, 54)
    end
    if points > 0 then
      p_text(num(points) + "  " + tr("Experience"), dx + len_of(reward) * 62 + 6, at + 33, 16, [0.6, 0.8, 1], "left", 160)
    end
  end
  if chosen[1] == "active" then
    var on = false
    if follow != null then
      on = follow[0] == chosen[0]
    end
    if p_button("follow", [tr("Show on the Screen"), tr("Is shown on the Screen")][on], dx, y + h - 40, dw, 38, not on) then
      quest_followed = chosen[0]
    end
  end
end
fn p_tick(x, y, c) then
  if page_draws then
    ink(c, pa)
    line_2d(x * pk, (y + 6) * pk, (x + 4) * pk, (y + 10) * pk, 2.6 * pk)
    line_2d((x + 4) * pk, (y + 10) * pk, (x + 11) * pk, (y + 1) * pk, 2.6 * pk)
  end
end

# ---- saved games ----
fn page_saves(x, y, w, h) then
  var list = saves_list()
  var fits = 4
  var top = p_top("saves", "load over kill", len_of(list), fits)
  var can = not is_over()
  if can then
    if p_button("new save", "+  " + tr("New Saved Game"), x, y, w, 40, true) then
      var n = 1
      while is_there_slot("Game " + to_string(n)) then
        n = n + 1
      end
      save_game("Game " + to_string(n))
    end
  end
  y = y + 50
  if len_of(list) == 0 then
    p_text(tr("Nothing is saved yet."), x, y + 60, 18, P_DIM, "middle", w)
  end
  for i in range(top, clamp(top + fits, 0, len_of(list))) then
    var g = list[i]
    var py = y + (i - top) * 94
    p_fill(x, py, w - 12, 86, 9, P_BOX, 1)
    p_fill(x + 8, py + 8, 124, 70, 4, [0.05, 0.05, 0.07], 1)
    if g.picture != "" and page_draws then
      var tex = picture_named(g.picture)
      if tex != 0 then
        ui_image(tex, (x + 8) * pk, (py + 8) * pk, 124 * pk, 70 * pk, [1, 1, 1], pa)
      end
    end
    if g.bad then
      p_text(g.slot, x + 146, py + 34, 19, page_at.v[U_INK], "left", w - 430)
      p_text(tr("This file is damaged."), x + 146, py + 60, 15, P_BAD, "left", w - 430)
    else
      p_text(g.words, x + 146, py + 32, 19, page_at.v[U_INK], "left", w - 430)
      p_text(g.date, x + 146, py + 53, 15, P_DIM, "left", w - 430)
      p_text(tr("Played") + "  " + long_time(g.played) + "      " + g.slot, x + 146, py + 73, 14, P_DIM, "left", w - 430)
    end
    var bx = x + w - 276
    if not g.bad then
      if p_button("load " + g.slot, tr("Load"), bx, py + 24, 86, 38, true) then
        close_page("saves")
        load_game(g.slot)
      end
    end
    if can then
      if p_sure_button("over " + g.slot, tr("Save"), bx + 92, py + 24, 80, 38) then
        save_game(g.slot)
      end
    end
    if p_sure_button("kill " + g.slot, tr("Delete"), bx + 178, py + 24, 80, 38) then
      delete_save(g.slot)
    end
  end
  p_bar(x + w - 6, y, fits * 94 - 8, len_of(list), fits, top)
end
fn is_there_slot(slot) then
  for g in saves_list() then
    if g.slot == slot then
      return true
    end
  end
  return false
end
fn is_over() then                # nobody saves a game in which the player lies dead
  var h = part(find("Player"), "health")
  if h == null then
    return false
  end
  return h.points <= 0
end
fn long_time(secs) then          # 3725 -> "1 h 2 min"
  var m = to_int(secs / 60)
  var h = to_int(m / 60)
  if h > 0 then
    return to_string(h) + " h " + to_string(m - h * 60) + " min"
  end
  return to_string(m) + " min"
end

# ---- a talk ----
fn page_conversation(x, y, w, h) then
  if talk_step_now == null then
    return 0
  end
  if not page_draws then
    talk_shown = talk_shown + TALK_SPEED * frame_real
  end
  var all = talk_shown >= len_of(talk_words)
  var n = 0
  if all then
    n = len_of(talk_answers)
  end
  if n > 0 then                  # the answers stand above the words, so nothing jumps
    var ah = 40
    var aw = w * 0.62
    for i in range(0, n) then
      var py = y - (n - i) * (ah + 8) - 6
      var id = "answer " + to_string(i)
      var got = p_spot(id, x + w - aw, py, aw, ah)
      p_fill(x + w - aw, py, aw, ah, 9, [page_at.v[U_COLOR], page_at.v[U_HOVER]][p_hot == id], 0.95)
      p_line(x + w - aw, py, aw, ah, 9, 1.5, page_at.v[U_EDGE], 0.35)
      p_text(to_string(i + 1) + ".   " + talk_answers[i][0], x + w - aw + 18, py + 26, 18, page_at.v[U_INK], "left", aw - 36)
      if not page_draws then
        if got == "click" or got == "double" or was_hit(fresh, to_string(i + 1)) then
          sound("click")
          talk_next(i)
          return 0
        end
      end
    end
    if p_hot == "" and pad_last and not page_draws then
      p_hot = "answer 0"
      p_keys_on = true
    end
  end
  p_fill(x, y, w, h, page_at.v[U_ROUND], page_at.v[U_COLOR], 0.95)
  p_line(x, y, w, h, page_at.v[U_ROUND], 1.5, page_at.v[U_EDGE], 0.35)
  var tx = x + 34
  if talk_face != 0 then
    p_fill(x + 22, y + 24, h - 48, h - 48, 10, P_BOX, 1)
    if page_draws then
      ui_image(talk_face, (x + 26) * pk, (y + 28) * pk, (h - 56) * pk, (h - 56) * pk, [1, 1, 1], pa)
    end
    tx = x + h
  end
  if talk_words != "" then
    p_text(talk_who, tx, y + 46, 22, page_at.v[U_FILL], "left", w - (tx - x) - 30)
    p_lines(cut(talk_words, 0, whole_letters(talk_words, to_int(talk_shown))), tx, y + 82, w - (tx - x) - 34, 20, page_at.v[U_INK], 5)
  end
  if all and n == 0 and game_blink() then
    p_fill(x + w - 40, y + h - 32, 12, 12, 6, page_at.v[U_FILL], 1)
  end
  if not page_draws then
    if p_click or was_hit(fresh, "space") or was_hit(fresh, "enter") or was_hit(fresh, "e") or was_hit(fresh, "pad_a") then
      if n == 0 or not all then
        talk_next(-1)
      end
    end
  end
end
fn whole_letters(words, n) then  # never half of a letter that needs two bytes
  n = clamp(n, 0, len_of(words))
  while n < len_of(words) and n > 0 and is_second_byte(words, n) then
    n = n + 1
  end
  return n
end
fn is_second_byte(words, n) then
  if n >= len_of(words) then
    return false
  end
  var b = char_at(words, n)
  if b < 0 then
    b = b + 256
  end
  return b >= 128 and b < 192
end

# ---- what stands at the edges while the game runs ----
var HUD_ITEM = null              # the pages take their colours from an element of a screen
fn draw_edges() then
  if ui_font == null then
    if len_of(news) == 0 and not (page_shows[0] or page_shows[1] or page_shows[2]) and ability_bar_of == null then
      return 0
    end
    make_ui_font()
  end
  if HUD_ITEM == null then
    var s = UiScreen()
    HUD_ITEM = ui_item(s, "page", "edges", 0, [])
  end
  page_at = HUD_ITEM
  page_draws = true
  p_spots = []
  pa = 1.0
  pk = ui_scale(ui_w, ui_h)
  var w = ui_w / pk
  var h = ui_h / pk
  draw_news(w)
  if page_rests() then
    ability_bar_of = null
    return 0
  end
  if page_shows[2] then
    draw_status()
  end
  if page_shows[0] or page_shows[1] then
    draw_goals(w, h)
  end
  if ability_bar_of != null then
    draw_abilities(ability_bar_of, w, h)
    ability_bar_of = null
  end
end
fn draw_news(w) then
  var y = 92.0
  for n in news then
    pa = clamp(n[2] * 2, 0, 1) * clamp((3.5 - n[2]) * 6, 0, 1)
    var long = text_width(ui_font, n[0]) * 17 / ui_font.size + 28 + 34 * (n[1] != 0)
    var x = (w - long) / 2
    p_fill(x, y, long, 32, 8, P_DARK, 0.82)
    if n[1] != 0 then
      ui_image(n[1], (x + 8) * pk, (y + 3) * pk, 26 * pk, 26 * pk, [1, 1, 1], pa)
      x = x + 34
    end
    p_text(n[0], x + 14, y + 22, 17, [1, 1, 1], "left", 2000)
    y = y + 38
  end
  pa = 1.0
end
fn draw_status() then
  var t = find("Player")
  if t == null then
    return 0
  end
  var h = part(t, "health")
  var s = part(t, "stats")
  var y = 22.0
  if h != null then
    var part_ = clamp(h.points / clamp(h.full, 0.001, 1000000), 0, 1)
    p_fill(22, y, 236, 22, 7, P_DARK, 0.8)
    p_fill(25, y + 3, 230 * part_, 16, 5, [0.88 - 0.6 * part_, 0.24 + 0.4 * part_, 0.26], 1)
    p_text(to_string(to_int(h.points + 0.5)) + " / " + to_string(to_int(h.full + 0.5)), 22, y + 17, 14, [1, 1, 1], "middle", 236)
    y = y + 28
  end
  if s != null then
    var need = s.next_level * s.level
    if need > 0 then
      p_fill(22, y, 236, 8, 4, P_DARK, 0.8)
      p_fill(24, y + 2, 232 * clamp(s.experience / need, 0, 1), 4, 2, [0.45, 0.7, 1], 1)
      p_text(tr("Level") + " " + to_string(s.level), 266, y + 9, 15, [1, 1, 1], "left", 120)
      y = y + 16
    end
  end
  var x = 22
  for a in afflicted then
    if a[0].id == t.id then
      var c = read_vector(table_or("effects", a[1], "color", "1,1,1"))
      var words = tr(table_or("effects", a[1], "title", a[1])) + "  " + to_string(to_int(a[2]) + 1)
      var long = text_width(ui_font, words) * 14 / ui_font.size + 20
      p_fill(x, y + 4, long, 24, 7, P_DARK, 0.8)
      p_text(words, x + 10, y + 21, 14, c, "left", 200)
      x = x + long + 6
    end
  end
end
fn draw_goals(w, h) then
  var q = followed_quest()
  if q == null then
    return 0
  end
  var y = 84.0
  var goals = []
  for g in q[3] then
    append_list(goals, [g[0], g[1], goal_need(g[0])])
  end
  if page_shows[0] then
    var bw = 270
    p_fill(w - bw - 20, y, bw, 40 + 24 * len_of(goals), 9, P_DARK, 0.62)
    p_text(quest_title(q[0]), w - bw - 6, y + 25, 17, page_at.v[U_FILL], "left", bw - 28)
    y = y + 49
    for g in goals then
      var done = g[1] >= g[2]
      if done then
        p_tick(w - bw - 6, y - 11, P_GOOD)
      else
        p_line(w - bw - 6, y - 10, 10, 10, 3, 1.5, P_DIM, 1)
      end
      var words = goal_words(g[0])
      if g[2] > 1 then
        words = words + "  " + to_string(g[1]) + "/" + to_string(g[2])
      end
      p_text(words, w - bw + 13, y, 15, [[1, 1, 1], P_DIM][done], "left", bw - 44)
      y = y + 24
    end
  end
  if page_shows[1] then
    for g in goals then
      var where = table_or("goals", g[0], "where", "")
      if g[1] < g[2] and where != "" then
        var t = nearest(where, find("Player"))
        if t != null then
          draw_goal_mark(t, w, h)
        end
      end
    end
  end
end
fn draw_goal_mark(t, w, h) then  # over the goal, or at the edge of the screen it lies behind
  var p = on_view(t.x, t.y + abs(t.sy) / 2 + 0.7, t.z)
  var c = page_at.v[U_FILL]
  var x = 0.0
  var y = 0.0
  var inside = false
  if p != null then
    x = p[0] / 100 * w
    y = p[1] / 100 * h
    inside = x > 30 and x < w - 30 and y > 30 and y < h - 30
  end
  if not inside then
    var m = axes(camera.rx, camera.ry, camera.rz)
    var d = [t.x - camera.x, t.y - camera.y, t.z - camera.z]
    var a = dot(d, m[0])
    var b = 0 - dot(d, m[1])
    if dot(d, m[2]) > 0 then     # behind the camera: down is the honest way
      b = abs(b) + abs(a) * 0.3
    end
    var k = clamp((w / 2 - 34) / clamp(abs(a), 0.0001, 100000), 0, (h / 2 - 34) / clamp(abs(b), 0.0001, 100000))
    x = w / 2 + a * k
    y = h / 2 + b * k
  end
  var player = find("Player")
  p_mark(x, y, 9, P_DARK, 0.9)
  p_mark(x, y, 6.5, c, 1)
  if player != null then
    p_text(to_string(to_int(distance(player, t) + 0.5)) + " m", x - 40, y + 26 - 46 * (y > h - 60), 14, [1, 1, 1], "middle", 80)
  end
end
fn p_mark(x, y, r, c, a) then
  ink(c, a)
  begin_shape(9)
  for q in [[0, 0 - r], [r, 0], [0, r], [0 - r, 0]] then
    vertex((x + q[0]) * pk, (y + q[1]) * pk, 0)
  end
  end_shape()
end
fn draw_abilities(t, w, h) then
  var a = part(t, "abilities")
  if a == null then
    return 0
  end
  var names = words_list(a.list)
  var keys = words_list(a.keys)
  var n = clamp(len_of(names), 0, len_of(keys))
  var x = (w - n * 64 + 8) / 2
  for i in range(0, n) then
    p_fill(x, h - 82, 56, 56, 9, P_DARK, 0.85)
    var tex = clear_picture(table_or("abilities", names[i], "picture", ""))
    var title = tr(table_or("abilities", names[i], "title", names[i]))
    if tex != 0 then
      ui_image(tex, (x + 6) * pk, (h - 76) * pk, 44 * pk, 44 * pk, [1, 1, 1], pa)
    else
      p_text(title, x + 4, h - 50, 14, [1, 1, 1], "middle", 48)
    end
    var wait = ability_wait(t, names[i])
    if wait > 0 then
      var most = clamp(table_or("abilities", names[i], "wait", 1), 0.001, 100000)
      p_fill(x, h - 82, 56, clamp(56 * wait / most, 1, 56), 9, [0, 0, 0], 0.65)
      if most > 1.5 then
        p_text(num(round_to(wait, 0.1)), x, h - 46, 20, [1, 1, 1], "middle", 56)
      end
    end
    p_line(x, h - 82, 56, 56, 9, 1.5, [P_DIM, page_at.v[U_FILL]][wait <= 0], 0.8)
    var words = key_title(keys[i])
    var long = clamp(text_width(ui_font, words) * 12 / ui_font.size + 10, 0, 62)
    p_fill(x + 28 - long / 2, h - 24, long, 16, 5, P_DARK, 0.7)
    p_text(words, x - 2, h - 12, 12, [1, 1, 1], "middle", 60)
    x = x + 64
  end
end
fn key_title(name) then
  if name == "left mouse" or name == "mouse1" then
    return tr("Left Click")
  elif name == "right mouse" or name == "mouse3" then
    return tr("Right Click")
  end
  return pretty_key(key_number(name))
end
fn ability_key(name) then        # "left mouse" is easier to remember than mouse1
  if name == "left mouse" then
    return mouse_hit()
  elif name == "right mouse" then
    return key_hit("mouse3")
  end
  return key_hit(name)
end
fn set_language(name) then       # stays until the next start of the game, too
  if contains(language_names(), name) then
    language = name
    save_text("language", name)
    read_languages()
  end
end
fn next_language() then
  var list = language_names()
  if len_of(list) > 0 then
    var i = index_in(list, language) + 1
    set_language(list[i * (i < len_of(list))])
  end
end
