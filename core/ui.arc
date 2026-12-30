# Buttons, fields and menus for the editor. Every widget is drawn and asked in one call.
import "./icons.arc"

var THEME = "dark"                 # these come from the settings, see prefs.arc
var ACCENT = [0.227, 0.475, 0.733]
var TIP_WAIT = 0.55
fn shade(hex) then             # "383838" -> [0.22, 0.22, 0.22], and what the theme makes of it
  var out = []
  for i in [0, 2, 4] then
    append_list(out, (hex_digit(hex[i]) * 16 + hex_digit(hex[i + 1])) / 255.0)
  end
  if THEME != "dark" then
    out = themed(out)
  end
  if TINT != null then
    out = tinted(out)
  end
  if THEME == "dark" then                # a tint of one's own is no grey any more and stays as it is
    out = deepened(out)
  end
  return out
end
# In the dark theme every grey becomes a step of a blue slate, further apart than the greys are:
# gaps and lists lie low, cards and buttons stand out. [grey, red, green, blue]
var SLATE = [[0, 0, 0, 0], [25, 12, 14, 19], [36, 17, 20, 27], [42, 21, 25, 33], [48, 27, 31, 41], [56, 32, 37, 48], [62, 44, 51, 66], [68, 51, 60, 78], [81, 58, 68, 88], [88, 66, 77, 99], [103, 84, 97, 122], [116, 104, 114, 134], [154, 148, 158, 178], [210, 213, 219, 230], [242, 244, 246, 250], [255, 255, 255, 255]]
fn deepened(c) then
  if abs(c[0] - c[1]) > 0.02 or abs(c[1] - c[2]) > 0.02 then
    return c
  end
  var v = c[0] * 255
  for i in range(1, len_of(SLATE)) then
    var a = SLATE[i - 1]
    var b = SLATE[i]
    if v <= b[0] then
      var part = (v - a[0]) / (b[0] - a[0] + 0.0)
      var out = []
      for k in [1, 2, 3] then
        append_list(out, (a[k] + (b[k] - a[k]) * part) / 255.0)
      end
      return out
    end
  end
  return c
end
var TINT = null                    # [colour, how much, brightness of panels, brightness of text]
fn tinted(c) then
  if abs(c[0] - c[1]) > 0.02 or abs(c[1] - c[2]) > 0.02 then
    return c
  end
  var letters = c[0] > 0.5
  if THEME == "light" then
    letters = c[0] < 0.5
  end
  var out = []
  for i in [0, 1, 2] then
    if letters then
      append_list(out, clamp(c[i] * TINT[3], 0, 1))
    else
      append_list(out, clamp(c[i] * TINT[2] * (1 + (TINT[0][i] * 2 - 1) * TINT[1] * 0.6), 0, 1))
    end
  end
  return out
end
# All colours are written down for the dark theme. The others are worked out from it.
fn themed(c) then
  var out = []
  var sum = c[0] + c[1] + c[2]
  var gray = abs(c[0] - c[1]) < 0.02 and abs(c[1] - c[2]) < 0.02
  for v in c then
    if THEME == "black" and gray and v < 0.5 then
      v = v * 0.55
    elif THEME == "soft" and gray and v < 0.5 then
      v = v * 0.85 + 0.10
    elif THEME == "light" then
      if gray then
        v = 1 - v
      elif sum > 1.5 then
        v = v * 0.55                       # light letters become dark ones
      else
        v = v * 0.5 + 0.5
      end
    end
    append_list(out, v)
  end
  return out
end
fn hex_digit(c) then
  var b = char_at(lower(c), 0)
  if b >= 97 then
    return b - 87
  end
  return b - 48
end
var C_GAP = null        # behind and between the panels
var C_STRIP = null      # the row of tabs
var C_PANEL = null
var C_LIST = null       # lists of things and folders: a step lower than the panels
var ROW_H = 22          # a row in those lists
var C_HEAD = null       # component titles
var C_LINE = null
var C_FIELD = null
var C_FIELD_EDGE = null
var C_BUTTON = null
var C_DROP = null
var C_HOVER = null
var C_ROW = null
var C_SELECT = null
var C_ON = null         # a switched-on tool
var C_BLUE = null       # prefabs
var C_TEXT = null
var C_WHITE = null
var C_DIM = null
var C_RED = null
var C_YELLOW = null
var C_ACCENT = null
var C_OVER = [0.95, 0.95, 0.95]      # letters on dark plates over a picture
var ICON_INKS = null    # filled by icon_ink()
fn mix_colors() then
  ICON_INKS = null
  C_GAP = shade("191919")
  C_STRIP = shade("282828")
  C_PANEL = shade("383838")
  C_LIST = shade("2E2E2E")
  C_HEAD = shade("3E3E3E")
  C_LINE = shade("242424")
  C_FIELD = shade("2A2A2A")
  C_FIELD_EDGE = shade("1C1C1C")
  C_BUTTON = shade("585858")
  C_DROP = shade("515151")
  C_HOVER = shade("676767")
  C_ROW = shade("444444")
  C_BLUE = shade("7BAEFA")
  C_TEXT = shade("D2D2D2")
  C_WHITE = shade("F2F2F2")
  C_DIM = shade("9A9A9A")
  C_RED = shade("FF6E60")
  C_YELLOW = shade("F5C32C")
  C_ACCENT = ACCENT
  C_SELECT = []
  C_ON = []
  for v in ACCENT then
    append_list(C_SELECT, [v * 0.76, v * 0.5 + 0.5][THEME == "light"])
    append_list(C_ON, [v * 0.5 + 0.14, v * 0.6 + 0.4][THEME == "light"])
  end
end
mix_colors()
var AXIS_INK = [shade("DB3E1D"), shade("9AF348"), shade("3A7AF8")]

var f_ui = null
var f_bold = null
var f_code = null
var f_small = null

var focus = ""                 # the field being typed into
var focus_text = ""
var focus_at = 0               # the cursor in it
var focus_from = 0             # the other end of the selected part
var focus_drag = false         # the mouse is selecting
var focus_shift = 0.0          # how far a long text is moved to the left
var drag_id = ""               # the number or slider being dragged
var drag_from = 0.0
var drag_way = 0.0
var menu = null                # an open list: [id, options, x, y, w]
var picked = null              # what was chosen in it: [id, option]
var tip = ""
var tip_at = ["", 0.0]         # which tip is waiting to appear, and since when
var clip_box = null            # widgets outside the visible part of a scrolled panel do not react
var shield = null              # an open window on top: nothing under it reacts
var cursor = 0
var cursors = []

fn over(x, y, w, h) then
  if mouse_x < x or mouse_x >= x + w or mouse_y < y or mouse_y >= y + h then
    return 0
  end
  if clip_box != null then
    if not in_box(clip_box) then
      return 0
    end
  end
  if shield != null then
    if in_box(shield) then
      return 0
    end
  end
  if carry != null then
    return carry[3] == 0
  end
  return 1
end
fn in_box(b) then
  return mouse_x >= b[0] and mouse_x < b[0] + b[2] and mouse_y >= b[1] and mouse_y < b[1] + b[3]
end
fn window_clip(x, y, w, h) then
  clip(x, y, w, h)
  clip_box = [x, y, w, h]
end
fn window_unclip() then
  unclip()
  clip_box = null
end
fn fill(c, x, y, w, h) then
  ink(c, 1)
  rect(x, y, w, h)
end
# Limits drawing to a part of the panel, and back.
fn inner_clip(x, y, w, h) then
  if clip_box != null then
    var x1 = clamp(x + w, clip_box[0], clip_box[0] + clip_box[2])
    var y1 = clamp(y + h, clip_box[1], clip_box[1] + clip_box[3])
    x = clamp(x, clip_box[0], x1)
    y = clamp(y, clip_box[1], y1)
    w = x1 - x
    h = y1 - y
  end
  clip(x, y, w, h)
end
fn outer_clip() then
  if clip_box != null then
    clip(clip_box[0], clip_box[1], clip_box[2], clip_box[3])
  else
    unclip()
  end
end
# The bar at the right edge of a panel. full = height of everything, at = how far it is scrolled. Returns the new place.
var BAR_W = 9
var ROUND = 3.0
var MENU_SHADE = 0.35
fn scrollbar(id, x, y, h, full, at) then
  if full <= h or h < 30 then
    if drag_id == id then
      drag_id = ""
    end
    return 0
  end
  var long = clamp(h * h / full, 24, h)
  var room = h - long
  var top = y + room * clamp(at / (full - h + 0.0), 0, 1)
  fill(shade("303030"), x, y, BAR_W, h)
  var c = shade("5C5C5C")
  if drag_id == id then
    c = shade("8A8A8A")
  elif over(x, y, BAR_W, h) then
    c = shade("747474")
  end
  plate(c, x + 1, top + 1, BAR_W - 2, long - 2)
  if over(x, y, BAR_W, h) and clicked[1] then
    if mouse_y < top or mouse_y > top + long then
      at = (mouse_y - y - long / 2) / room * (full - h)
    end
    drag_id = id
    drag_from = mouse_y - (y + room * clamp(at / (full - h + 0.0), 0, 1))
    clicked[1] = 0
  end
  if drag_id == id then
    at = (mouse_y - drag_from - y) / (room + 0.001) * (full - h)
    if not button[1] then
      drag_id = ""
    end
  end
  return clamp(at, 0, full - h)
end
# a rectangle with softly rounded corners
fn plate(c, x, y, w, h) then
  ink(c, 1)
  begin_shape(9)
  var r = clamp(ROUND, 0, clamp(w, 0, h) / 2.0)
  var q = r * 0.3
  for p in [[x + r, y], [x + w - r, y], [x + w - q, y + q], [x + w, y + r], [x + w, y + h - r], [x + w - q, y + h - q], [x + w - r, y + h], [x + r, y + h], [x + q, y + h - q], [x, y + h - r], [x, y + r], [x + q, y + q]] then
    vertex(p[0], p[1], 0)
  end
  end_shape()
end
fn field_plate(x, y, w, h) then
  plate(C_FIELD_EDGE, x, y, w, h)
  plate(C_FIELD, x + 1, y + 1, w - 2, h - 2)
end
fn label(words, x, y, c) then
  ink(c, 1)
  text(f_ui, words, floor(x), floor(y))
end
fn bold(words, x, y, c) then
  ink(c, 1)
  text(f_bold, words, floor(x), floor(y))
end
fn fit(words, w) then
  if len_of(words) < 400 then
    if text_width(f_ui, words) <= w then
      return words
    end
  end
  var dots = text_width(f_ui, "...")
  var low = 0
  var high = clamp(len_of(words), 1, 400)
  while high - low > 1 then
    var mid = to_int((low + high) / 2)
    if text_width(f_ui, cut(words, 0, mid)) + dots <= w then
      low = mid
    else
      high = mid
    end
  end
  return cut(words, 0, low) + "..."
end
fn hint(id, words) then
  if tip_at[0] != id then
    tip_at = [id, perf_counter()]
  elif perf_counter() - tip_at[1] > TIP_WAIT then
    tip = words
  end
end
fn ui_button(words, x, y, w, h) then
  var hot = over(x, y, w, h)
  var c = C_BUTTON
  if hot then
    c = C_HOVER
    if button[1] then
      c = C_ON
    end
  end
  plate(C_LINE, x, y, w, h + 1)
  plate(c, x, y, w, h)
  label(fit(words, w - 6), x + (w - text_width(f_ui, fit(words, w - 6))) / 2, y + floor(h / 2) + 5, C_WHITE)
  return hot and clicked[1]
end
# The one button of a panel that matters most.
fn main_button(words, x, y, w, h) then
  var hot = over(x, y, w, h)
  var c = C_ACCENT
  if hot then
    c = [c[0] * 0.8 + 0.2, c[1] * 0.8 + 0.2, c[2] * 0.8 + 0.2]
  end
  plate(c, x, y, w, h)
  bold(words, x + (w - text_width(f_bold, words)) / 2, y + floor(h / 2) + 5, C_OVER)
  return hot and clicked[1]
end
# A row of a list one can choose from: quiet until the mouse is on it.
fn list_button(name, words, x, y, w) then
  var hot = over(x, y, w, ROW_H)
  if hot then
    plate(C_ROW, x, y, w, ROW_H)
  end
  icon(name, x + 7, y + 4, 14, icon_ink(name))
  label(fit(words, w - 36), x + 28, y + 16, [C_TEXT, C_WHITE][hot])
  return hot and clicked[1]
end
# What belongs together has one colour everywhere: in the Hierarchy, the Inspector and the lists.
fn icon_ink(name) then
  if ICON_INKS == null then
    ICON_INKS = [[["light", "clock"], shade("F5C95C")], [["camera", "eye"], shade("6FB4FF")], [["body", "capsule", "ball", "ball_wire", "box", "joint", "ramp", "ring", "magnet", "drop"], shade("7CCB8A")], [["mesh", "model", "grid", "globe"], shade("6FC7CF")], [["visual"], shade("8FD18A")], [["script"], shade("7FB8B0")], [["sound", "drum"], shade("E0A458")], [["heart", "error"], shade("F07A78")], [["person", "gun", "car", "move", "rotate", "arrow", "hand", "door"], shade("B9A2F0")], [["burst", "star"], shade("F0A45A")], [["text", "screen", "list", "book"], shade("8FB7EC")], [["film", "states"], shade("E27BD0")], [["folder"], shade("C9A661")]]
  end
  for i in ICON_INKS then
    if contains(i[0], name) then
      return i[1]
    end
  end
  return C_TEXT
end
fn paragraph(words, x, y, w, c) then      # wraps words into lines, returns the height
  var line = ""
  var top = y
  ink(c, 1)
  for word in split_string(words, " ") then
    if line != "" then
      if text_width(f_small, line + " " + word) > w then
        text(f_small, line, floor(x), floor(y) + 11)
        y = y + 15
        line = word
      else
        line = line + " " + word
      end
    else
      line = word
    end
  end
  if line != "" then
    text(f_small, line, floor(x), floor(y) + 11)
    y = y + 15
  end
  return y - top
end
fn icon_button(name, x, y, w, h, on, says) then
  var hot = over(x, y, w, h)
  if on then
    plate(C_ON, x, y, w, h)
  elif hot then
    plate(C_ROW, x, y, w, h)
  end
  icon(name, x + floor((w - 16) / 2), y + floor((h - 16) / 2), 16, C_TEXT)
  if hot and says != "" then
    hint(says, says)
  end
  return hot and clicked[1]
end
fn ui_check(value, x, y) then
  field_plate(x, y, 15, 15)
  if value then
    icon("check", x + 0.5, y + 0.5, 14, C_WHITE)
  end
  if over(x - 2, y - 2, 19, 19) and clicked[1] then
    return not value
  end
  return value
end

# ---- typing into a field ----
fn focus_on(id, value) then
  focus = id
  focus_text = value
  focus_at = len_of(value)
  focus_from = 0
  focus_drag = false
end
fn clipboard_get() then
  return string_at(call(libc, "strdup", [P, P], [call(sdl, "SDL_GetClipboardText", [P], [])]))
end
fn clipboard_set(words) then
  call(sdl, "SDL_SetClipboardText", [I, S], [words])
end
fn plain(s) then              # fields and code only take plain letters
  var out = ""
  for c in s then
    var b = char_at(c, 0)
    if b >= 32 and b < 127 then
      out = out + c
    end
  end
  return out
end
fn put_in_field(words) then
  var a = clamp(focus_at, 0, focus_from)
  var b = clamp(focus_at, focus_from, 999999)
  focus_text = cut(focus_text, 0, a) + words + cut(focus_text, b, len_of(focus_text))
  focus_at = a + len_of(words)
  focus_from = focus_at
end
fn field_spot(px) then          # which letter is at this place
  for i in range(0, len_of(focus_text)) then
    if text_width(f_ui, cut(focus_text, 0, i + 1)) - text_width(f_ui, focus_text[i]) / 2 > px then
      return i
    end
  end
  return len_of(focus_text)
end
# Returns 1 when finished, -1 when given up, 0 while typing.
fn draw_typing(x, y, w, h) then
  plate(AXIS_INK[2], x, y, w, h)
  plate(C_FIELD, x + 1, y + 1, w - 2, h - 2)
  var at = text_width(f_ui, cut(focus_text, 0, focus_at))
  focus_shift = clamp(focus_shift, clamp(at - w + 14, 0, 99999), at)
  var left = x + 5 - focus_shift
  inner_clip(x + 2, y, w - 4, h)
  if focus_from != focus_at then
    var a = text_width(f_ui, cut(focus_text, 0, clamp(focus_at, 0, focus_from)))
    var b = text_width(f_ui, cut(focus_text, 0, clamp(focus_at, focus_from, 999999)))
    fill(C_SELECT, left + a, y + 3, b - a, h - 6)
  end
  label(focus_text, left, y + floor(h / 2) + 5, C_WHITE)
  fill(C_WHITE, left + at, y + 3, 1.2, h - 6)
  outer_clip()
  if over(x, y, w, h) then
    cursor = 1
    if clicked[1] then
      focus_at = field_spot(mouse_x - left)
      if not held[353] then
        focus_from = focus_at
      end
      focus_drag = true
      if clicks == 2 then
        focus_from = 0
        focus_at = len_of(focus_text)
        focus_drag = false
      end
    end
  end
  if focus_drag then
    if button[1] then
      focus_at = field_spot(mouse_x - left)
    else
      focus_drag = false
    end
  end
  for k in hits then
    var go = -1
    if held[352] and k == 97 then
      focus_from = 0
      focus_at = len_of(focus_text)
    elif held[352] and (k == 99 or k == 120) then
      if focus_from != focus_at then
        clipboard_set(cut(focus_text, clamp(focus_at, 0, focus_from), clamp(focus_at, focus_from, 999999)))
        if k == 120 then
          put_in_field("")
        end
      end
    elif held[352] and k == 118 then
      put_in_field(plain(clipboard_get()))
    elif k == 8 or k == 127 then
      if focus_from == focus_at then
        if k == 8 then
          focus_from = clamp(focus_at - 1, 0, 999999)
        else
          focus_from = clamp(focus_at + 1, 0, len_of(focus_text))
        end
      end
      put_in_field("")
    elif k == 208 then
      go = clamp(focus_at - 1, 0, 999999)
    elif k == 207 then
      go = clamp(focus_at + 1, 0, len_of(focus_text))
    elif k == 202 then
      go = 0
    elif k == 205 then
      go = len_of(focus_text)
    end
    if go >= 0 then
      focus_at = go
      if not held[353] then
        focus_from = go
      end
    end
  end
  var add = plain(typed)
  if add != "" and not held[352] then
    put_in_field(add)
  end
  if was_hit(hits, "esc") then
    focus = ""
    return -1
  end
  if was_hit(hits, "enter") or was_hit(hits, "tab") or ((clicked[1] or clicked[3]) and not over(x, y, w, h)) then
    focus = ""
    return 1
  end
  return 0
end
fn ui_text(id, value, x, y, w, h) then
  if focus == id then
    if draw_typing(x, y, w, h) == 1 then
      return focus_text
    end
    return value
  end
  field_plate(x, y, w, h)
  label(fit(value, w - 10), x + 5, y + floor(h / 2) + 5, C_TEXT)
  if over(x, y, w, h) then
    cursor = 1
    if clicked[1] then
      focus_on(id, value)
    end
  end
  return value
end
# A search field gives back what is typed at once.
fn ui_search(id, value, x, y, w, h) then
  if focus == id then
    draw_typing(x, y, w, h)
    return focus_text
  end
  field_plate(x, y, w, h)
  icon("search", x + 4, y + floor(h / 2) - 6, 12, C_DIM)
  if value == "" then
    label("Search", x + 20, y + floor(h / 2) + 5, C_DIM)
  else
    label(fit(value, w - 40), x + 20, y + floor(h / 2) + 5, C_TEXT)
    icon("close", x + w - 17, y + floor(h / 2) - 6, 12, C_DIM)
    if over(x + w - 20, y, 20, h) and clicked[1] then
      return ""
    end
  end
  if over(x, y, w, h) and clicked[1] then
    focus_on(id, value)
  end
  return value
end
# A number: drag sideways to change it, click to type.
fn ui_number(id, value, step, x, y, w, h) then
  if focus == id then
    if draw_typing(x, y, w, h) == 1 then
      return to_float(focus_text)
    end
    return value
  end
  var hot = over(x, y, w, h)
  field_plate(x, y, w, h)
  label(num(value), x + 5, y + floor(h / 2) + 5, C_TEXT)
  if hot or drag_id == id then
    cursor = 7
  end
  if hot and clicked[1] then
    drag_id = id
    drag_from = value
    drag_way = 0.0
  end
  if drag_id == id then
    drag_way = drag_way + look_x
    if released[1] then
      drag_id = ""
      if abs(drag_way) < 3 then
        focus_on(id, num(value))
      end
    elif abs(drag_way) >= 3 then
      return round_to(drag_from + drag_way * step, step)
    end
  end
  return value
end
fn ui_slider(id, value, low, high, x, y, w, h) then
  var bar = w - 58
  var mid = y + floor(h / 2)
  fill(shade("5E5E5E"), x + 5, mid - 1, bar - 10, 2)
  var at = x + 5 + (bar - 10) * clamp((value - low) / (high - low + 0.0), 0, 1)
  icon("ball", at - 6, mid - 6, 12, shade("999999"))
  if over(x, y, bar, h) and clicked[1] then
    drag_id = id
  end
  if drag_id == id then
    if released[1] then
      drag_id = ""
    end
    value = round_to(low + clamp((mouse_x - x - 5) / (bar - 10.0), 0, 1) * (high - low), (high - low) / 200.0)
  end
  return clamp(ui_number(id + "#", value, (high - low) / 200.0, x + bar + 4, y, 54, h), low, 100000)
end
# A field that opens a list of options. options: [value, words shown]
fn ui_choice(id, value, shown, options, x, y, w, h) then
  var hot = over(x, y, w, h)
  var c = C_DROP
  if hot then
    c = C_HOVER
  end
  plate(C_LINE, x, y, w, h + 1)
  plate(c, x, y, w, h)
  label(fit(shown, w - 24), x + 6, y + floor(h / 2) + 5, C_TEXT)
  icon("down", x + w - 15, y + floor(h / 2) - 5, 10, C_TEXT)
  if hot and clicked[1] then
    open_menu(id, options, x, y + h + 1, w)
  end
  if picked != null then
    if picked[0] == id then
      value = picked[1]
      picked = null
    end
  end
  return value
end

# A text that can also be chosen from a list. What is dropped onto it is taken too.
fn ui_pick(id, value, offer, kind, x, y, w, h) then
  value = ui_text(id, value, x, y, w - 20, h)
  if picked != null then
    if picked[0] == id then
      value = picked[1]
      if value == "(none)" then
        value = ""
      end
      picked = null
    end
  end
  if carried_over(kind, x, y, w, h) then
    ink(C_ACCENT, 0.45)
    rect(x, y, w, h)
  end
  if dropped_on(kind, x, y, w, h) then
    value = carry[1 + (kind != "picture" and kind != "model")]            # pictures and models keep their ending
    carry = null
  end
  if icon_button("down", x + w - 19, y, 19, h, false, "") then
    open_menu(id, words_for(offer), x, y + h + 1, w)      # words_for is in panels.arc
  end
  return value
end

# ---- lists that open: options are [value, words] or [value, words, shortcut]; value "" is a title, "-" a line ----
fn open_menu(id, options, x, y, w) then
  for o in options then
    var need = text_width(f_ui, o[1]) + 44
    if len_of(o) > 2 then
      need = need + text_width(f_ui, o[2]) + 24
    end
    w = clamp(w, need, 9999)
  end
  menu_scroll = 0
  menu = [id, options, clamp(x, 0, clamp(ui_w - w - 2, 0, 9999)), y, w]
  clicked[1] = 0
  clicked[3] = 0
end
var menu_scroll = 0
fn menu_full() then
  var h = 8
  for o in menu[1] then
    h = h + option_height(o)
  end
  return h
end
fn menu_height() then
  return clamp(menu_full(), 0, ui_h - 12)
end
fn option_height(o) then
  if o[0] == "-" then
    return 9
  end
  return 22
end
fn menu_top() then
  return clamp(menu[3], 0, clamp(ui_h - menu_height() - 2, 0, 99999))
end
# Runs before all other widgets, so an open list gets the click first.
fn menu_input() then
  if menu != null then
    if wheel != 0 then
      menu_scroll = clamp(menu_scroll - wheel * 44, 0, menu_full() - menu_height())
      wheel = 0
    end
    if clicked[1] or clicked[3] then
      var y = menu_top() + 4 - menu_scroll
      for o in menu[1] then
        if o[0] != "-" and o[0] != "" and in_box([menu[2], y, menu[4], option_height(o)]) then
          picked = [menu[0], o[0]]
        end
        y = y + option_height(o)
      end
      menu = null
      clicked[1] = 0
      clicked[3] = 0
    elif was_hit(hits, "esc") then
      menu = null
      hits = []
      fresh = []
    end
  end
end
fn draw_menu() then
  if menu != null then
    var x = menu[2]
    var y = menu_top()
    var w = menu[4]
    ink([0, 0, 0], MENU_SHADE)
    rect(x + 4, y + 5, w, menu_height())
    plate(shade("111111"), x - 1, y - 1, w + 2, menu_height() + 2)
    plate(shade("3C3C3C"), x, y, w, menu_height())
    clip(x, y, w, menu_height())
    y = y + 4 - menu_scroll
    for o in menu[1] then
      var h = option_height(o)
      if o[0] == "-" then
        fill(shade("585858"), x + 8, y + 4, w - 16, 1)
      elif o[0] == "" then
        ink(C_DIM, 1)
        text(f_small, o[1], x + 12, y + 15)
      else
        if in_box([x, y, w, h]) then
          fill(C_SELECT, x + 3, y, w - 6, h)
        end
        label(o[1], x + 22, y + 15, C_TEXT)
        if len_of(o) > 2 then
          label(o[2], x + w - 14 - text_width(f_ui, o[2]), y + 15, C_DIM)
        end
      end
      y = y + h
    end
    unclip()
    if menu_full() > menu_height() then              # more above or below
      if menu_scroll > 0 then
        fill(shade("3C3C3C"), x, menu_top(), w, 12)
        icon("down", x + w / 2 + 5, menu_top() + 11, -10, C_TEXT)
      end
      if menu_scroll < menu_full() - menu_height() then
        fill(shade("3C3C3C"), x, menu_top() + menu_height() - 12, w, 12)
        icon("down", x + w / 2 - 5, menu_top() + menu_height() - 11, 10, C_TEXT)
      end
    end
  end
end

# ---- the colour window ----
var color_id = ""
var color_hsv = [0.0, 0.0, 0.0]
var color_now = [0.0, 0.0, 0.0]
var color_at = [0, 0]
var color_drag = ""
fn from_hsv(h, s, v) then
  var out = []
  for shift in [0.0, 4.0, 2.0] then
    var k = h * 6 + shift
    k = k - to_int(k / 6) * 6
    append_list(out, round_to(v * (1 - s + s * clamp(abs(k - 3) - 1, 0, 1)), 0.001))
  end
  return out
end
fn to_hsv(c) then
  var hi = clamp(clamp(c[0], c[1], 1), c[2], 1)
  var lo = clamp(clamp(c[0], 0, c[1]), 0, c[2])
  var d = hi - lo
  if d < 0.0001 then
    return [0.0, 0.0, hi]
  end
  var h = 0.0
  if hi == c[0] then
    h = (c[1] - c[2]) / d
  elif hi == c[1] then
    h = (c[2] - c[0]) / d + 2
  else
    h = (c[0] - c[1]) / d + 4
  end
  if h < 0 then
    h = h + 6
  end
  return [h / 6.0, d / hi, hi]
end
fn ui_color(id, c, x, y, w, h) then
  field_plate(x, y, w, h)
  fill(c, x + 2, y + 2, w - 4, h - 4)
  if over(x, y, w, h) and clicked[1] then
    color_id = id
    color_now = c
    color_hsv = to_hsv(c)
    color_at = [clamp(x - 40, 0, ui_w - 236), clamp(y + h + 4, 0, ui_h - 260)]
    clicked[1] = 0
  end
  if color_id == id then
    return color_now
  end
  return c
end
fn color_input() then           # early in the frame: keeps clicks away from what is underneath
  shield = null
  if color_id != "" then
    shield = [color_at[0], color_at[1], 232, 252]
    if (clicked[1] and not in_box(shield)) or was_hit(hits, "esc") then
      color_id = ""
      shield = null
    end
  end
end
fn draw_color_window() then
  if color_id == "" then
    return 0
  end
  shield = null
  var x = color_at[0]
  var y = color_at[1]
  plate(shade("111111"), x - 1, y - 1, 234, 254)
  plate(shade("3C3C3C"), x, y, 232, 252)
  bold("Color", x + 10, y + 18, C_TEXT)
  var sx = x + 10
  var sy = y + 28
  var pure = from_hsv(color_hsv[0], 1.0, 1.0)
  begin_shape(QUADS)
  for p in [[0, 0, [1, 1, 1]], [1, 0, pure], [1, 1, [0, 0, 0]], [0, 1, [0, 0, 0]]] then
    ink(p[2], 1)
    vertex(sx + p[0] * 180, sy + p[1] * 180, 0)
  end
  for i in range(0, 6) then
    ink(from_hsv(i / 6.0, 1.0, 1.0), 1)
    vertex(sx + 190, sy + i * 30, 0)
    vertex(sx + 212, sy + i * 30, 0)
    ink(from_hsv((i + 1) / 6.0, 1.0, 1.0), 1)
    vertex(sx + 212, sy + i * 30 + 30, 0)
    vertex(sx + 190, sy + i * 30 + 30, 0)
  end
  end_shape()
  icon("infodisc", sx + color_hsv[1] * 180 - 7, sy + (1 - color_hsv[2]) * 180 - 7, 14, [1, 1, 1])
  icon("infodisc", sx + color_hsv[1] * 180 - 5, sy + (1 - color_hsv[2]) * 180 - 5, 10, color_now)
  fill([1, 1, 1], sx + 187, sy + color_hsv[0] * 180 - 1, 28, 3)
  if clicked[1] then
    if over(sx, sy, 180, 180) then
      color_drag = "sv"
    elif over(sx + 188, sy, 26, 180) then
      color_drag = "h"
    end
  end
  if not button[1] then
    color_drag = ""
  end
  if color_drag == "sv" then
    color_hsv[1] = clamp((mouse_x - sx) / 180.0, 0, 1)
    color_hsv[2] = clamp(1 - (mouse_y - sy) / 180.0, 0, 1)
  elif color_drag == "h" then
    color_hsv[0] = clamp((mouse_y - sy) / 180.0, 0, 0.9999)
  end
  if color_drag != "" then
    color_now = from_hsv(color_hsv[0], color_hsv[1], color_hsv[2])
  end
  var out = []
  for i in [0, 1, 2] then
    label(["R", "G", "B"][i], sx + i * 72, y + 234, C_DIM)
    append_list(out, clamp(to_int(ui_number("color" + to_string(i), to_int(color_now[i] * 255 + 0.5), 1, sx + 13 + i * 72, y + 219, 54, 20)), 0, 255) / 255.0)
  end
  if abs(out[0] - color_now[0]) + abs(out[1] - color_now[1]) + abs(out[2] - color_now[2]) > 0.006 then
    color_now = out
    color_hsv = to_hsv(out)
  end
end

# ---- carrying something with the mouse: [kind, what, words, started] ----
var carry = null
var carry_from = [0, 0]
fn pick_up(kind, what, words) then
  carry = [kind, what, words, 0]
  carry_from = [mouse_x, mouse_y]
end
# Asked by every place that can take something: is it dropped here now?
fn dropped_on(kind, x, y, w, h) then
  if carry == null then
    return 0
  end
  if carry[0] != kind or not carry[3] or not in_box([x, y, w, h]) then
    return 0
  end
  return released[1]
end
fn carried_over(kind, x, y, w, h) then
  if carry == null then
    return 0
  end
  return carry[0] == kind and carry[3] and in_box([x, y, w, h])
end
fn carry_move() then
  if carry != null then
    if abs(mouse_x - carry_from[0]) + abs(mouse_y - carry_from[1]) > 6 then
      carry[3] = 1
    end
  end
end
fn draw_carry() then
  if carry != null then
    if carry[3] then
      var w = text_width(f_ui, carry[2]) + 20
      ink([0.17, 0.36, 0.53], 0.9)
      rect(mouse_x + 12, mouse_y + 8, w, 22)
      label(carry[2], mouse_x + 22, mouse_y + 23, C_WHITE)
    end
    if not button[1] then
      carry = null
    end
  end
end
fn set_cursor_shape() then
  if len_of(cursors) == 0 then
    for i in range(0, 12) then
      append_list(cursors, call(sdl, "SDL_CreateSystemCursor", [P, I], [i]))
    end
  end
  call(sdl, "SDL_SetCursor", [V, P], [cursors[cursor]])
end
