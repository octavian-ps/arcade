# Menus, health bars and inventories, made in the UI panel: files screens/NAME.ui.
# Everything is measured on a screen 720 units high. It grows with the window, and what hangs on an edge stays there.
# Whoever imports this has it already, see scene.arc.

var UI_KINDS = [["panel", "Panel", "box"], ["text", "Text", "text"], ["button", "Button", "play"], ["image", "Picture", "grid"], ["bar", "Bar", "level"], ["slider", "Slider", "switch"], ["tick", "Tick Box", "check"], ["field", "Field", "script"], ["slots", "Slots", "folder"], ["page", "Game Page", "book"]]
var UI_ANCHORS = ["top left", "top", "top right", "left", "middle", "right", "bottom left", "bottom", "bottom right"]
var UI_ACTIONS = ["nothing", "open scene", "start again", "quit game", "show screen", "hide screen", "go to screen", "close", "send signal", "save game", "load game", "open page", "next language", "new game"]
var UI_PAGES = ["inventory", "chest", "shop", "crafting", "journal", "saves", "conversation"]
var UI_COMES = ["at once", "fades in", "from below", "from above", "from the left", "from the right"]
# name, card, words, kind, usual value, choices or limits, help, which kinds have it (null: all)
var UI_PROPS = [
  ["anchor", "Place", "Hangs On", "choice", "top left", UI_ANCHORS, "This corner or edge of the screen, or of the element it lies in, keeps its distance in every window.", null],
  ["x", "Place", "X", "number", 0.0, null, "Distance from that edge.", null],
  ["y", "Place", "Y", "number", 0.0, null, "Distance from that edge.", null],
  ["w", "Place", "Width", "number", 200.0, null, "The whole screen is 720 high, and 1280 wide in a 16 to 9 window.", null],
  ["h", "Place", "Height", "number", 60.0, null, "", null],
  ["stretch", "Place", "Fills", "choice", "nothing", ["nothing", "width", "height", "both"], "Grows with the screen. X and Y are then the border left free.", null],
  ["comes", "Place", "Appears", "choice", "at once", UI_COMES, "How it comes in when the screen opens.", null],
  ["when", "Place", "Only When", "text", "", null, "A value: seen only while it is not 0. With ! in front: only while it is 0.", null],
  ["words", "Words", "Words", "text", "", null, "{coins} shows a value, \\n begins a new line.", ["text", "button", "bar", "tick", "field"]],
  ["letters", "Words", "Letter Size", "number", 26.0, null, "", ["text", "button", "bar", "tick", "field", "slots"]],
  ["ink", "Words", "Letter Color", "color", [1.0, 1.0, 1.0], null, "", ["text", "button", "bar", "tick", "field", "slots", "page"]],
  ["align", "Words", "Stand", "choice", "middle", ["left", "middle", "right"], "", ["text", "button", "bar"]],
  ["shadow", "Words", "Shadow", "slider", 0.4, [0, 1], "Dark behind the letters, so they can be read on everything.", ["text", "button", "bar", "tick"]],
  ["value", "Value", "Shows Value", "text", "", null, "What it shows or changes: a name from ui_set(name, value), an item of the inventory, Object.component.value such as Player.health.points, or setting.volume_all", ["bar", "slider", "tick", "field"]],
  ["most", "Value", "Full At", "number", 100.0, null, "The value that fills it.", ["bar", "slider"]],
  ["fill", "Value", "Fill Color", "color", [0.85, 0.22, 0.20], null, "", ["bar", "slider", "tick", "page"]],
  ["way", "Value", "Fills To", "choice", "right", ["right", "up"], "", ["bar"]],
  ["columns", "Slots", "Columns", "number", 5.0, null, "", ["slots"]],
  ["rows", "Slots", "Rows", "number", 2.0, null, "", ["slots"]],
  ["gap", "Slots", "Gap", "number", 8.0, null, "", ["slots"]],
  ["page", "Page", "Page", "choice", "inventory", UI_PAGES, "One of the ready pages: bag, chest, shop, quests and so on. A screen with the name page-inventory takes the place of the ready one.", ["page"]],
  ["color", "Look", "Color", "color", [0.10, 0.11, 0.14], null, "", null],
  ["clear", "Look", "Opacity", "slider", 1.0, [0, 1], "0 is not seen at all.", null],
  ["shade", "Look", "Shading", "slider", 0.0, [0, 1], "Darker towards the bottom.", ["panel", "button", "bar", "slots", "page"]],
  ["round", "Look", "Round Corners", "slider", 0.0, [0, 60], "", ["panel", "button", "bar", "field", "slots", "image", "tick", "page"]],
  ["border", "Look", "Border", "slider", 0.0, [0, 12], "", ["panel", "button", "bar", "field", "slots", "image", "tick", "page"]],
  ["border_color", "Look", "Border Color", "color", [1.0, 1.0, 1.0], null, "", ["panel", "button", "bar", "field", "slots", "image", "tick", "page"]],
  ["picture", "Look", "Picture", "texture", "", null, "A file from the folder Textures. Color tints it.", ["panel", "button", "image"]],
  ["hover", "Click", "Hover Color", "color", [0.24, 0.46, 0.75], null, "While the mouse is over it.", ["button", "slots", "page"]],
  ["action", "Click", "Does", "choice", "nothing", UI_ACTIONS, "What a click does. Scripts can ask ui_pressed(\"its name\").", ["button", "slots"]],
  ["target", "Click", "Which", "text", "", null, "The scene, the screen, or the object that gets the signal.", ["button", "slots"]],
  ["signal", "Click", "Signal", "text", "on", null, "Every component of the object hears it, for example on, off, toggle.", ["button", "slots"]],
  ["click_sound", "Click", "Sound", "sound", "click", null, "", ["button", "slots", "tick"]]
]
class UiItem
  var id = 0
  var parent = 0                 # the id of the element it lies in
  var kind = "panel"
  var name = ""
  var v = []                     # its values in the order of UI_PROPS
  var on = 1
  var x = 0.0                    # where it is now, worked out by ui_layout
  var y = 0.0
  var w = 0.0
  var h = 0.0
  var strong = 1.0               # how far it has come in
  var seen = 1
  var lines = null               # the words cut into lines: [words, width, size, [[line, width], ...]]
end
class UiScreen
  var name = ""
  var items = []                 # parents before what lies in them, the last one is in front
  var next = 1
  var mouse = false              # the mouse is free while it is open
  var pause = false              # and the game rests
  var age = 0.0
end
var ui_files = []                # [name, UiScreen]
var ui_font = null
var UP_COUNT = len_of(UI_PROPS)
var UP_NAMES = []
for p in UI_PROPS then
  append_list(UP_NAMES, p[0])
end
fn up_at(name) then
  return index_in(UP_NAMES, name)
end
var U_ANCHOR = up_at("anchor")
var U_X = up_at("x")
var U_Y = up_at("y")
var U_W = up_at("w")
var U_H = up_at("h")
var U_STRETCH = up_at("stretch")
var U_COMES = up_at("comes")
var U_WHEN = up_at("when")
var U_WORDS = up_at("words")
var U_LETTERS = up_at("letters")
var U_INK = up_at("ink")
var U_ALIGN = up_at("align")
var U_DARK = up_at("shadow")
var U_VALUE = up_at("value")
var U_MOST = up_at("most")
var U_FILL = up_at("fill")
var U_WAY = up_at("way")
var U_COLS = up_at("columns")
var U_ROWS = up_at("rows")
var U_GAP = up_at("gap")
var U_PAGE = up_at("page")
var U_COLOR = up_at("color")
var U_CLEAR = up_at("clear")
var U_SHADE = up_at("shade")
var U_ROUND = up_at("round")
var U_BORDER = up_at("border")
var U_EDGE = up_at("border_color")
var U_PIC = up_at("picture")
var U_HOVER = up_at("hover")
var U_ACTION = up_at("action")
var U_TARGET = up_at("target")
var U_SIGNAL = up_at("signal")
var U_SOUND = up_at("click_sound")

fn ui_item(s, kind, name, parent, sets) then     # sets: [name, value, name, value, ...]
  var t = UiItem()
  t.id = s.next
  s.next = s.next + 1
  t.kind = kind
  t.name = name
  t.parent = parent
  for p in UI_PROPS then
    append_list(t.v, fx_copy(p[4]))
  end
  # what a new one of this kind looks like
  for k in [["text", "clear", 0.0, "w", 300.0, "h", 40.0], ["button", "color", [0.16, 0.30, 0.50], "round", 8.0, "w", 240.0, "h", 56.0], ["image", "color", [1.0, 1.0, 1.0], "w", 96.0, "h", 96.0], ["bar", "w", 260.0, "h", 24.0, "round", 6.0, "border", 2.0, "border_color", [0.0, 0.0, 0.0], "letters", 16.0], ["slider", "w", 260.0, "h", 28.0, "fill", [0.24, 0.46, 0.75], "color", [0.25, 0.27, 0.32]], ["tick", "w", 220.0, "h", 32.0, "round", 6.0, "fill", [0.24, 0.46, 0.75], "color", [0.18, 0.20, 0.25], "letters", 22.0], ["field", "w", 280.0, "h", 44.0, "round", 6.0, "border", 2.0, "border_color", [0.35, 0.38, 0.45], "letters", 22.0], ["slots", "w", 392.0, "h", 152.0, "round", 6.0, "color", [0.16, 0.17, 0.21], "letters", 15.0], ["panel", "w", 360.0, "h", 240.0, "round", 12.0, "clear", 0.85], ["page", "w", 860.0, "h", 520.0, "round", 14.0, "border", 1.5, "border_color", [0.45, 0.52, 0.66], "color", [0.075, 0.085, 0.115], "fill", [0.93, 0.70, 0.28]]] then
    if k[0] == kind then
      put_pairs(t, k, 1)
    end
  end
  put_pairs(t, sets, 0)
  append_list(s.items, t)
  return t
end
fn put_pairs(t, list, from) then
  var i = from
  while i + 1 < len_of(list) then
    t.v[up_at(list[i])] = fx_copy(list[i + 1])
    i = i + 2
  end
end
fn has_prop(p, kind) then
  if p[7] == null then
    return 1
  end
  return contains(p[7], kind)
end

# ---- the file ----
fn ui_plain(s) then              # tabs and line ends divide the file
  return join(split_string(join(split_string(s, "\t"), " "), "\n"), "\\n")
end
fn ui_file_text(s) then
  var out = ["arcade-screen\t1\t" + ["", "mouse"][s.mouse == true] + "\t" + ["", "pause"][s.pause == true]]
  for t in s.items then
    append_list(out, "item\t" + to_string(t.id) + "\t" + to_string(t.parent) + "\t" + t.kind + "\t" + ui_plain(t.name) + "\t" + to_string(0 + (t.on == true)))
    for i in range(0, UP_COUNT) then
      var p = UI_PROPS[i]
      if has_prop(p, t.kind) then
        var now = ui_words_of(p[3], t.v[i])
        if now != ui_words_of(p[3], p[4]) then
          append_list(out, p[0] + "\t" + now)
        end
      end
    end
  end
  return join(out, "\n") + "\n"
end
fn ui_words_of(kind, v) then
  if kind == "color" then
    return num(v[0]) + " " + num(v[1]) + " " + num(v[2])
  elif kind == "number" or kind == "slider" then
    return num(v)
  end
  return ui_plain(v)
end
fn ui_from(name, text) then
  var s = UiScreen()
  s.name = name
  var t = null
  for line in split_string(text, "\n") then
    var w = split_string(line, "\t")
    if w[0] == "arcade-screen" and len_of(w) > 3 then
      s.mouse = w[2] == "mouse"
      s.pause = w[3] == "pause"
    elif w[0] == "item" and len_of(w) > 5 then
      t = UiItem()
      t.id = to_int(to_float(w[1]))
      t.parent = to_int(to_float(w[2]))
      t.kind = w[3]
      t.name = w[4]
      t.on = 0 + (w[5] != "0")
      for p in UI_PROPS then
        append_list(t.v, fx_copy(p[4]))
      end
      s.next = clamp(s.next, t.id + 1, 1000000)
      append_list(s.items, t)
    elif t != null and len_of(w) > 1 then
      var i = up_at(w[0])
      if i >= 0 then
        var kind = UI_PROPS[i][3]
        if kind == "color" then
          var c = fx_value("vector", w[1], null)
          if c != null then
            t.v[i] = c
          end
        elif kind == "number" or kind == "slider" then
          t.v[i] = to_float(w[1])
        else
          t.v[i] = w[1]
        end
      end
    end
  end
  return s
end
fn screen_path(name) then
  return asset_file("screens", name + ".ui")
end
fn screen_named(name) then
  for f in ui_files then
    if f[0] == name then
      return f[1]
    end
  end
  var s = null
  if name != "" and exists(screen_path(name)) then
    s = ui_from(name, read_text(screen_path(name)))
  end
  append_list(ui_files, [name, s])
  return s
end
fn ui_by_id(s, id) then
  if id != 0 then
    for t in s.items then
      if t.id == id then
        return t
      end
    end
  end
  return null
end

# ---- values ----
var ui_values = []               # [name, value] set by scripts, sliders and fields
var ui_live = false              # true in a game: names of objects and items mean something
fn ui_set(name, value) then
  for v in ui_values then
    if v[0] == name then
      v[1] = value
      return value
    end
  end
  var w = split_string(name, ".")
  if w[0] == "setting" and ui_live and len_of(w) == 2 then       # setting.volume_all
    change_setting(w[1], value)
    return value
  end
  append_list(ui_values, [name, value])
  return value
end
fn ui_get(name) then             # null when nobody knows it
  for v in ui_values then
    if v[0] == name then
      return v[1]
    end
  end
  if not ui_live then
    return null
  end
  var w = split_string(name, ".")
  if w[0] == "setting" and len_of(w) == 2 then
    return setting(w[1])
  elif len_of(w) == 3 then
    var t = find(w[0])
    if t != null then
      var p = part_of(t, w[1])
      if p != null then
        if p.brain != null then
          return get_var(w[1], p.brain, w[2])
        end
      end
    end
    return null
  elif name == "time" then
    return time_words(scene_clock)
  elif name == "scene" then
    return scene_name
  elif name == "language" then
    return language
  elif name == "saved_games" then
    return len_of(saves_list())
  elif name == "fps" then
    return to_int(fps_shown)
  end
  return has(name)
end
fn ui_number_of(name, usual) then
  var v = ui_get(name)
  if v == null then
    return usual
  end
  var kind = typeof(v)
  if kind == "string" then
    return to_float(v)
  elif kind == "int" or kind == "float" or kind == "bool" then
    return v + 0.0
  end
  return usual
end
fn ui_say(v) then
  if v == null then
    return ""
  end
  var kind = typeof(v)
  if kind == "float" then
    return num(round_to(v, 0.1))
  elif kind == "string" then
    return v
  end
  return to_string(v)
end
fn ui_filled(words) then         # "Coins: {coins}" -> "Coins: 3"
  words = tr(words)
  if find_in(words, "{") < 0 and find_in(words, "\\n") < 0 then
    return words
  end
  var out = ""
  var first = true
  for part in split_string(words, "{") then
    if first then
      out = part
      first = false
    else
      var w = split_string(part, "}")
      if len_of(w) < 2 then
        out = out + "{" + part
      else
        var v = ui_get(w[0])
        if v == null and not ui_live then
          out = out + "12"                      # the editor has no game to ask
        else
          out = out + ui_say(v)
        end
        out = out + cut(part, len_of(w[0]) + 1, len_of(part))
      end
    end
  end
  return join(split_string(out, "\\n"), "\n")
end
fn ui_allowed(t) then
  var when = t.v[U_WHEN]
  if when == "" or not ui_live then
    return 1
  end
  if when[0] == "!" then
    return ui_number_of(cut(when, 1, len_of(when)), 0) == 0
  end
  return ui_number_of(when, 0) != 0
end

# ---- where everything is ----
fn ui_scale(w, h) then           # window units for one unit of a screen
  return clamp(h / 720.0, 0.01, clamp(w / 960.0, 0.01, 100))       # narrow windows show all of the width that matters
end
fn ui_edges(anchor) then
  var i = clamp(index_in(UI_ANCHORS, anchor), 0, 8)
  var row = to_int(i / 3)
  return [(i - row * 3) / 2.0, row / 2.0]
end
fn ui_layout(s, wide, high) then
  for t in s.items then
    var px = 0.0
    var py = 0.0
    var pw = wide
    var ph = high
    t.strong = 1.0
    t.seen = t.on and ui_allowed(t)
    var p = ui_by_id(s, t.parent)
    if p != null then
      px = p.x
      py = p.y
      pw = p.w
      ph = p.h
      t.strong = p.strong
      t.seen = t.seen and p.seen
    end
    var v = t.v
    var e = ui_edges(v[U_ANCHOR])
    t.w = v[U_W]
    t.h = v[U_H]
    var x = v[U_X] * [1, -1][e[0] == 1]
    var y = v[U_Y] * [1, -1][e[1] == 1]
    if v[U_STRETCH] == "width" or v[U_STRETCH] == "both" then
      t.w = clamp(pw - 2 * v[U_X], 1, 100000)
      e[0] = 0
      x = v[U_X]
    end
    if v[U_STRETCH] == "height" or v[U_STRETCH] == "both" then
      t.h = clamp(ph - 2 * v[U_Y], 1, 100000)
      e[1] = 0
      y = v[U_Y]
    end
    t.x = px + e[0] * (pw - t.w) + x
    t.y = py + e[1] * (ph - t.h) + y
    if s.age < 0.3 and v[U_COMES] != "at once" then
      var k = clamp(s.age / 0.28, 0, 1)
      var left = (1 - k) * (1 - k)
      t.strong = t.strong * k
      var i = index_in(UI_COMES, v[U_COMES])
      if i == 2 then
        t.y = t.y + left * 60
      elif i == 3 then
        t.y = t.y - left * 60
      elif i == 4 then
        t.x = t.x - left * 90
      elif i == 5 then
        t.x = t.x + left * 90
      end
    end
  end
end

# ---- drawing. ox, oy: the upper left corner, k: how large one unit is ----
fn round_points(x, y, w, h, r) then
  r = clamp(r, 0, clamp(w, 0, h) / 2.0)
  if r < 0.5 then
    return [[x, y], [x + w, y], [x + w, y + h], [x, y + h]]
  end
  var out = []
  for c in [[x + r, y + r, 180], [x + w - r, y + r, 270], [x + w - r, y + h - r, 0], [x + r, y + h - r, 90]] then
    for i in range(0, 7) then
      var a = (c[2] + i * 15) * PI / 180
      append_list(out, [c[0] + cos(a) * r, c[1] + sin(a) * r])
    end
  end
  return out
end
fn round_box(x, y, w, h, r, c, a, shade_) then
  begin_shape(9)
  for p in round_points(x, y, w, h, r) then
    if shade_ > 0 then
      var k = 1 - shade_ * (p[1] - y) / clamp(h, 0.01, 100000)
      ink([c[0] * k, c[1] * k, c[2] * k], a)
    else
      ink(c, a)
    end
    vertex(p[0], p[1], 0)
  end
  end_shape()
end
fn round_edge(x, y, w, h, r, thick, c, a) then
  var o = round_points(x, y, w, h, r)
  var i = round_points(x + thick, y + thick, w - 2 * thick, h - 2 * thick, clamp(r - thick, 0.6 * (r >= 0.5), 1000))
  ink(c, a)
  begin_shape(8)
  for k in range(0, len_of(o) + 1) then
    var n = [k, 0][k == len_of(o)]
    vertex(o[n][0], o[n][1], 0)
    vertex(i[n][0], i[n][1], 0)
  end
  end_shape()
end
fn ui_picture(name) then
  return clear_picture(name)
end
fn ui_image(tex, x, y, w, h, c, a) then
  gl_i("glEnable", 3553)
  gl_ii("glBindTexture", 3553, tex)
  ink(c, a)
  begin_shape(QUADS)
  for q in [[0, 0], [1, 0], [1, 1], [0, 1]] then
    c_run(texcoord_f, SIG_FF, [q[0], q[1]])
    vertex(x + q[0] * w, y + q[1] * h, 0)
  end
  end_shape()
  gl_i("glDisable", 3553)
end
fn ui_letters(words, x, y, size, c, a, dark) then      # y is the baseline
  var k = size / ui_font.size
  push()
  translate(x, y, 0)
  scale(k, k, 1)
  if dark > 0 then
    ink([0, 0, 0], dark * a)
    text(ui_font, words, 1.5, 3)
  end
  ink(c, a)
  text(ui_font, words, 0, 0)
  pop()
end
# Words cut into lines that fit. Measuring letters is slow, so it is only done when something changed.
fn ui_lines(t, words, w, size) then
  if t.lines != null then
    if t.lines[0] == words and t.lines[1] == w and t.lines[2] == size then
      return t.lines[3]
    end
  end
  var out = []
  var k = size / ui_font.size
  var gap = text_width(ui_font, " ") * k
  for part in split_string(words, "\n") then
    var line = ""
    var long = 0.0
    for one in split_string(part, " ") then
      var need = text_width(ui_font, one) * k
      if line != "" and long + gap + need > w + 1 then
        append_list(out, [line, long])
        line = one
        long = need
      elif line == "" then
        line = one
        long = need
      else
        line = line + " " + one
        long = long + gap + need
      end
    end
    append_list(out, [line, long])
  end
  t.lines = [words, w, size, out]
  return out
end
fn ui_write(t, words, x, y, w, h, k, align) then
  var size = t.v[U_LETTERS]
  var lines = ui_lines(t, words, w, size)
  var step = size * 1.25
  var at = y + (h - step * len_of(lines)) / 2 + size * 0.95
  for l in lines then
    var lx = x
    if align == "middle" then
      lx = x + (w - l[1]) / 2
    elif align == "right" then
      lx = x + w - l[1]
    end
    ui_letters(l[0], lx * k, at * k, size * k, t.v[U_INK], t.strong, t.v[U_DARK])
    at = at + step
  end
end
var ui_hot = 0                   # id of the element under the mouse, and which of its slots
var ui_hot_slot = -1
var ui_down = 0
var ui_typing = 0                # the field that gets the keyboard
var ui_choice_slot = ""          # the item chosen in an inventory
fn make_ui_font() then
  if ui_font == null then
    ui_font = make_font(font_path("Noto Sans:bold"), 40)
    gl_ii("glBindTexture", 3553, ui_font.tex)     # small letters stay clear
    call(gl, "glGenerateMipmap", [V, I], [3553])
    tex_filter(9987, 9729)
    call(gl, "glTexParameteri", [V, I, I, I], [3553, 33085, 1])      # even smaller ones would mix with their neighbours
  end
end
fn ui_draw(s, wide, high, ox, oy, k) then
  make_ui_font()
  ui_layout(s, wide, high)
  push()
  translate(ox, oy, 0)
  for t in s.items then
    if t.seen then
      ui_draw_item(t, k)
    end
  end
  pop()
end
fn ui_draw_item(t, k) then
  var v = t.v
  var a = v[U_CLEAR] * t.strong
  var x = t.x * k
  var y = t.y * k
  var w = t.w * k
  var h = t.h * k
  var r = v[U_ROUND] * k
  var c = v[U_COLOR]
  var kind = t.kind
  if kind == "button" then
    if ui_hot == t.id then
      c = v[U_HOVER]
      if ui_down == t.id then
        c = [c[0] * 0.75, c[1] * 0.75, c[2] * 0.75]
        y = y + 1.5 * k
      end
    end
  end
  if kind == "slots" then
    ui_draw_slots(t, k, a)
    return 0
  elif kind == "page" then
    if ui_live then
      page_run(t, k, true)
    else                         # the editor has no game to ask
      round_box(x, y, w, h, r, c, a, v[U_SHADE])
      round_edge(x, y, w, h, r, v[U_BORDER] * k + 0.01, v[U_EDGE], a)
      ui_write(t, "Page:  " + v[U_PAGE], t.x, t.y, t.w, t.h, k, "middle")
    end
    return 0
  elif kind == "slider" then
    var part = clamp(ui_number_of(v[U_VALUE], v[U_MOST] * 0.6) / clamp(v[U_MOST], 0.0001, 1000000), 0, 1)
    var line = h * 0.28
    round_box(x, y + (h - line) / 2, w, line, line / 2, c, a, 0)
    round_box(x, y + (h - line) / 2, clamp((w - h) * part + h / 2, line, w), line, line / 2, v[U_FILL], a, 0)
    round_box(x + (w - h) * part, y, h, h, h / 2, [0.95, 0.95, 0.95], a, [0.12, 0.0][ui_hot == t.id])
    return 0
  elif kind == "tick" then
    round_box(x, y, h, h, r, c, a, 0)
    if ui_number_of(v[U_VALUE], 1) != 0 then
      round_box(x + h * 0.22, y + h * 0.22, h * 0.56, h * 0.56, r * 0.5, v[U_FILL], a, 0)
    end
    if v[U_BORDER] > 0 then
      round_edge(x, y, h, h, r, v[U_BORDER] * k, v[U_EDGE], a)
    end
    ui_write(t, ui_filled(v[U_WORDS]), t.x + t.h + 12, t.y, t.w - t.h - 12, t.h, k, "left")
    return 0
  end
  var tex = 0
  if has_prop(UI_PROPS[U_PIC], kind) then
    tex = ui_picture(v[U_PIC])
  end
  if tex != 0 then
    ui_image(tex, x, y, w, h, c, a)
  elif a > 0.004 then
    if kind == "image" and not ui_live then        # the editor shows where a picture is missing
      round_box(x, y, w, h, r, [0.45, 0.47, 0.52], a * 0.5, 0)
      ink([1, 1, 1], 0.5 * a)
      line_2d(x, y, x + w, y + h, 1.5)
      line_2d(x + w, y, x, y + h, 1.5)
    elif kind != "image" then
      round_box(x, y, w, h, r, c, a, v[U_SHADE])
    end
  end
  if kind == "bar" then
    var part = clamp(ui_number_of(v[U_VALUE], v[U_MOST] * 0.7) / clamp(v[U_MOST], 0.0001, 1000000), 0, 1)
    var rim = v[U_BORDER] * k
    if part > 0.001 then
      var fr = clamp(r - rim, 0, 1000)
      if v[U_WAY] == "up" then
        round_box(x + rim, y + rim + (h - 2 * rim) * (1 - part), w - 2 * rim, (h - 2 * rim) * part, fr, v[U_FILL], a, v[U_SHADE])
      else
        round_box(x + rim, y + rim, (w - 2 * rim) * part, h - 2 * rim, fr, v[U_FILL], a, v[U_SHADE])
      end
    end
  end
  if v[U_BORDER] > 0 and a > 0.004 then
    if kind != "text" then
      round_edge(x, y, w, h, r, v[U_BORDER] * k, v[U_EDGE], a)
    end
  end
  if kind == "field" then
    var words = ui_say(ui_get(v[U_VALUE]))
    if ui_typing == t.id then
      if game_blink() then
        words = words + "|"
      end
    elif words == "" or (words == "0" and v[U_VALUE] != "") then
      words = ui_filled(v[U_WORDS])
    end
    ui_write(t, words, t.x + 12, t.y, t.w - 24, t.h, k, "left")
  elif kind == "text" or kind == "button" or kind == "bar" then
    if v[U_WORDS] != "" then
      var room = [0, 10][kind != "text"]
      ui_write(t, ui_filled(v[U_WORDS]), t.x + room, t.y + (y - t.y * k) / k, t.w - room * 2, t.h, k, v[U_ALIGN])
    end
  end
end
fn game_blink() then
  var t = perf_counter() * 1.6
  return t - to_int(t) < 0.6
end
fn ui_slot_box(t, i) then        # [x, y, w, h] of one place of an inventory
  var v = t.v
  var cols = clamp(to_int(v[U_COLS]), 1, 40)
  var rows = clamp(to_int(v[U_ROWS]), 1, 40)
  var gap = v[U_GAP]
  var w = (t.w - gap * (cols - 1)) / cols
  var h = (t.h - gap * (rows - 1)) / rows
  var row = to_int(i / cols)
  return [t.x + (i - row * cols) * (w + gap), t.y + row * (h + gap), w, h]
end
fn ui_slot_count(t) then
  return clamp(to_int(t.v[U_COLS]), 1, 40) * clamp(to_int(t.v[U_ROWS]), 1, 40)
end
fn ui_bag() then                 # what lies in the inventory: [name, how many]
  if not ui_live then
    return [["key", 1], ["coin", 12], ["potion", 3]]
  end
  var out = []
  for b in bag then
    if b[1] > 0 then
      append_list(out, b)
    end
  end
  return out
end
fn ui_draw_slots(t, k, a) then
  var v = t.v
  var list = ui_bag()
  for i in range(0, ui_slot_count(t)) then
    var q = ui_slot_box(t, i)
    var c = v[U_COLOR]
    var hot = ui_hot == t.id and ui_hot_slot == i
    if hot then
      c = v[U_HOVER]
    end
    round_box(q[0] * k, q[1] * k, q[2] * k, q[3] * k, v[U_ROUND] * k, c, a, v[U_SHADE])
    var edge = v[U_BORDER]
    var ec = v[U_EDGE]
    if i < len_of(list) then
      if list[i][0] == ui_choice_slot and ui_live then
        edge = clamp(edge, 3, 100)
        ec = v[U_HOVER]
      end
      ui_draw_goods(list[i], q[0] * k, q[1] * k, q[2] * k, q[3] * k, v, t.strong, k)
    end
    if edge > 0 then
      round_edge(q[0] * k, q[1] * k, q[2] * k, q[3] * k, v[U_ROUND] * k, edge * k, ec, a)
    end
  end
end
fn ui_goods_picture(name) then   # a texture with the name of the item
  for e in [".webp", ".png"] then
    var tex = picture_named(asset_file("textures", name + e))
    if tex != 0 then
      return tex
    end
  end
  return 0
end
fn ui_draw_goods(b, x, y, w, h, v, a, k) then
  var tex = 0
  if ui_live then
    tex = item_picture(b[0])
  else
    tex = ui_goods_picture(b[0])
  end
  var size = v[U_LETTERS] * k
  var side = clamp(w, 0, h) * 0.72
  if tex != 0 then
    ui_image(tex, x + (w - side) / 2, y + (h - side) / 2, side, side, [1, 1, 1], a)
  else
    var words = b[0]
    var long = text_width(ui_font, words) * size / ui_font.size
    var fits = clamp((w - 6 * k) / clamp(long, 1, 10000), 0.1, 1)
    ui_letters(words, x + (w - long * fits) / 2, y + h / 2 + size * fits * 0.3, size * fits, v[U_INK], a, 0.4)
  end
  if b[1] > 1 then
    var words = to_string(b[1])
    ui_letters(words, x + w - text_width(ui_font, words) * size / ui_font.size - 5 * k, y + h - 5 * k, size, v[U_INK], a, 0.7)
  end
end

# ---- in the game ----
var ui_open = []                 # the screens that are open, the last one in front
var ui_taps = []                 # names of the elements clicked in this picture
var ui_keys = []                 # [key, screen]: opens and closes it
var ui_carry = -1                # the slot an item is carried from
var ui_mouse_was = false
fn show_screen(name) then
  var s = screen_named(name)
  if s == null then
    print("Screen not found: " + name)
    return null
  end
  ui_open = without_screen(name)
  s.age = 0.0
  append_list(ui_open, s)
  return s
end
fn without_screen(name) then
  var out = []
  for s in ui_open then
    if s.name != name then
      append_list(out, s)
    end
  end
  return out
end
fn hide_screen(name) then
  ui_open = without_screen(name)
end
fn screen_open(name) then
  for s in ui_open then
    if s.name == name then
      return true
    end
  end
  return false
end
fn ui_pressed(name) then         # was the element with this name clicked just now?
  return contains(ui_taps, name)
end
fn clear_ui() then               # a new scene begins without open screens, the values stay
  ui_open = []
  ui_keys = []
  ui_taps = []
  ui_hot = 0
  ui_down = 0
  ui_carry = -1
  if ui_typing != 0 then
    ui_typing = 0
    typing(false)
  end
end
fn ui_wants_esc() then
  if keys_waiting then
    return true
  end
  for k in ui_keys then
    if k[0] == "esc" then
      return true
    end
  end
  return page_wants_esc()
end
fn ui_can_click(t) then
  if t.kind == "button" or t.kind == "slider" or t.kind == "tick" or t.kind == "field" then
    return 1
  end
  return t.kind == "slots" or t.kind == "page"
end
# Once per picture, before anything else hears of the mouse. Gives true while the game has to rest.
var ui_rested = false            # clicks made while the game rests are told when it goes on
fn ui_step(dt) then
  if not ui_rested then
    ui_taps = []
  end
  ui_rested = ui_look(dt)
  return ui_rested
end
fn ui_look(dt) then
  if ui_typing == 0 then
    pages_look()
    for k in ui_keys then
      if any_key(k[0], true) or (k[0] == "esc" and was_hit(fresh, "pad_start")) then
        if screen_open(k[1]) then
          hide_screen(k[1])
        else
          show_screen(k[1])
        end
      end
    end
  end
  var free = false
  var rest = false
  for s in ui_open then
    s.age = s.age + dt
    free = free or s.mouse == true
    rest = rest or s.pause == true
  end
  if free != ui_mouse_was then
    ui_mouse_was = free
    free_mouse(free)
  end
  if not free then
    ui_hot = 0
    ui_down = 0
    ui_carry = -1
    if ui_typing != 0 then
      ui_typing = 0
      typing(false)
    end
    return rest
  end
  look_x = 0                     # the mouse belongs to the menu, not to the view
  look_y = 0
  pad_axis[2] = 0.0
  pad_axis[3] = 0.0
  # what is under the mouse: the screens from front to back, and in each the last element first
  var k = ui_scale(ui_w, ui_h)
  var mx = mouse_x / k
  var my = mouse_y / k
  var at = null
  var of = null
  var solid = false
  var n = len_of(ui_open) - 1
  while n >= 0 and not solid then
    var s = ui_open[n]
    if s.mouse == true then
      ui_layout(s, ui_w / k, ui_h / k)
      var i = len_of(s.items) - 1
      while i >= 0 and not solid then
        var t = s.items[i]
        if t.seen and mx >= t.x and my >= t.y and mx < t.x + t.w and my < t.y + t.h then
          if ui_can_click(t) then
            at = t
            of = s
            solid = true
          elif t.kind == "panel" and t.v[U_CLEAR] > 0.05 then
            solid = true
          end
        end
        i = i - 1
      end
    end
    n = n - 1
  end
  var page = null                # a ready page looks after the mouse and the keys itself
  for s in ui_open then
    if s.mouse == true then
      page = null
      for t in s.items then
        if t.kind == "page" and t.seen then
          page = t
        end
      end
    end
  end
  if page == null then
    ui_walk(mx, my)              # arrow keys and Enter do the same
  elif at == null then           # its answers may stand outside of it
    page_ask(page, mx, my, k, dt)
  elif at.id == page.id then
    page_ask(page, mx, my, k, dt)
  end
  ui_hot_slot = -1
  if at != null and not ui_by_keys then
    ui_hot = at.id
    ui_hot_of = of
    if at.kind == "slots" then
      for i in range(0, ui_slot_count(at)) then
        var q = ui_slot_box(at, i)
        if mx >= q[0] and my >= q[1] and mx < q[0] + q[2] and my < q[1] + q[3] then
          ui_hot_slot = i
        end
      end
    end
  elif not ui_by_keys then
    ui_hot = 0
  end
  if clicked[1] then
    ui_by_keys = false
    ui_down = 0
    if ui_typing != 0 then
      ui_typing = 0
      typing(false)
    end
    if at != null then
      ui_down = at.id
      ui_down_of = of
      if at.kind == "slots" and ui_hot_slot >= 0 and ui_hot_slot < len_of(ui_bag()) then
        ui_carry = ui_hot_slot
      elif at.kind == "field" then
        ui_typing = at.id
        ui_field = at
        typing(true)
      end
    end
  end
  if ui_down != 0 then
    var t = ui_by_id(ui_down_of, ui_down)
    if t != null then
      if t.kind == "slider" and t.v[U_VALUE] != "" and (button[1] or released[1]) then
        var part = clamp((mx - t.x - t.h / 2) / clamp(t.w - t.h, 1, 100000), 0, 1)
        ui_change(t.v[U_VALUE], part * t.v[U_MOST])
        if released[1] then
          append_list(ui_taps, t.name)
        end
      elif released[1] and at != null then
        if at.id == ui_down and of.name == ui_down_of.name then
          ui_click(t, ui_down_of)
        end
      end
    end
    if released[1] or not button[1] then
      ui_down = 0
      ui_carry = -1
    end
  end
  if ui_typing != 0 then
    var words = ui_say(ui_get(ui_field.v[U_VALUE]))
    if words == "0" then
      words = ""
    end
    var new = words + typed
    if was_hit(hits, "backspace") then
      new = cut(new, 0, len_of(new) - 1)
    end
    if new != words then
      ui_change(ui_field.v[U_VALUE], new)
    end
    if was_hit(fresh, "enter") then
      append_list(ui_taps, ui_field.name)
      ui_typing = 0
      typing(false)
    end
    hits = []                     # letters are not commands meanwhile
    fresh = []
  end
  # the game behind does not get these clicks
  clicked[1] = 0
  button[1] = 0 + (button[1] and ui_down != 0)
  held[501] = 0
  var left = []
  for f in fresh then
    if f != 501 then
      append_list(left, f)
    end
  end
  fresh = left
  return rest
end
var ui_hot_of = null
var ui_down_of = null
var ui_field = null
var ui_by_keys = false
var ui_mouse_at = [0.0, 0.0]
fn ui_walk(mx, my) then
  if abs(mx - ui_mouse_at[0]) + abs(my - ui_mouse_at[1]) > 1 then
    ui_by_keys = false
  end
  ui_mouse_at = [mx, my]
  if ui_typing != 0 then
    return 0
  end
  var way = (was_hit(fresh, "down") or was_hit(fresh, "right") or was_hit(fresh, "stick_down")) - (was_hit(fresh, "up") or was_hit(fresh, "left") or was_hit(fresh, "stick_up"))
  var s = null
  for o in ui_open then
    if o.mouse == true then
      s = o
    end
  end
  if way != 0 then
    var list = []
    var now = -1
    for t in s.items then
      if t.seen and (t.kind == "button" or t.kind == "tick") then
        if t.id == ui_hot then
          now = len_of(list)
        end
        append_list(list, t)
      end
    end
    if len_of(list) > 0 then
      now = now + way
      if now < 0 then
        now = len_of(list) - 1
      elif now >= len_of(list) then
        now = 0
      end
      ui_hot = list[now].id
      ui_hot_of = s
      ui_by_keys = true
    end
  elif ui_by_keys and was_hit(fresh, "enter") then
    var t = ui_by_id(ui_hot_of, ui_hot)
    if t != null then
      ui_click(t, ui_hot_of)
    end
  end
end
# A value was changed by hand. Values of components are changed in the component itself.
fn ui_change(name, value) then
  var w = split_string(name, ".")
  if len_of(w) == 3 then
    var t = find(w[0])
    if t != null then
      var p = part_of(t, w[1])
      if p != null then
        if p.brain != null then
          set_var(w[1], p.brain, w[2], ui_say(value))
          return 0
        end
      end
    end
  end
  ui_set(name, value)
end
fn ui_click(t, s) then
  append_list(ui_taps, t.name)
  if t.v[U_SOUND] != "" then
    sound(t.v[U_SOUND])
  end
  if t.kind == "tick" then
    if t.v[U_VALUE] != "" then
      var on = ui_number_of(t.v[U_VALUE], 0) != 0
      if len_of(split_string(t.v[U_VALUE], ".")) == 3 then
        ui_change(t.v[U_VALUE], ["true", "false"][on])
      else
        ui_change(t.v[U_VALUE], 0 + not on)
      end
    end
    return 0
  end
  var value = 1
  if t.kind == "slots" then
    var list = ui_bag()
    if ui_carry >= 0 and ui_hot_slot >= 0 and ui_hot_slot != ui_carry then    # carried to another place
      if ui_hot_slot < len_of(list) then
        var a = index_of_goods(list[ui_carry][0])
        var b = index_of_goods(list[ui_hot_slot][0])
        var keep = bag[a]
        bag[a] = bag[b]
        bag[b] = keep
      end
      return 0
    end
    if ui_hot_slot < 0 or ui_hot_slot >= len_of(list) then
      return 0
    end
    ui_choice_slot = list[ui_hot_slot][0]
    value = ui_choice_slot
  end
  var target = t.v[U_TARGET]
  var what = t.v[U_ACTION]
  if what == "open scene" and target != "" then
    next_scene = target
  elif what == "new game" and target != "" then
    new_game(target)
  elif what == "start again" then
    next_scene = scene_name
  elif what == "quit game" then
    quit = true
  elif what == "show screen" then
    show_screen(target)
  elif what == "hide screen" then
    hide_screen(target)
  elif what == "go to screen" then
    hide_screen(s.name)
    show_screen(target)
  elif what == "close" then
    hide_screen(s.name)
  elif what == "send signal" then
    send_to(target, t.v[U_SIGNAL], value)
  elif what == "save game" then
    save_game([target, "game"][target == ""])
  elif what == "load game" then
    if target == "" then
      load_last()
    else
      load_game(target)
    end
  elif what == "open page" then
    open_page(target)
  elif what == "next language" then
    next_language()
  end
end
fn index_of_goods(name) then
  for i in range(0, len_of(bag)) then
    if bag[i][0] == name then
      return i
    end
  end
  return 0
end
fn draw_screens() then
  if len_of(ui_open) == 0 then
    return 0
  end
  var k = ui_scale(ui_w, ui_h)
  for s in ui_open then
    ui_draw(s, ui_w / k, ui_h / k, 0, 0, k)
  end
  if ui_carry >= 0 and ui_down != 0 then      # the item in the hand
    var t = ui_by_id(ui_down_of, ui_down)
    var list = ui_bag()
    if t != null and ui_carry < len_of(list) then
      var q = ui_slot_box(t, 0)
      ui_draw_goods(list[ui_carry], mouse_x - q[2] * k / 2, mouse_y - q[3] * k / 2, q[2] * k, q[3] * k, t.v, 0.85, k)
    end
  end
end
