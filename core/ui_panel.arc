# The UI panel: menus, health bars and inventories are put together here with the mouse.
import "./fx_panel.arc"

var uie = null                   # the open screen
var uie_saved = ""
var uie_sel = 0                  # id of the chosen element
var uie_top = 0.0                # how far the values are scrolled, and the list of elements
var uie_rows = 0.0
var uie_drag = null              # [what, mouse x, y, box before]
var uie_guides = []              # lines shown while something snaps: [x or -1, y or -1]
var uie_shape = "16:9"
var uie_scene = true             # the scene behind it
var uie_snap = true
var uie_box = [0, 0, 1, 1]       # the canvas in the window
var uie_k = 1.0
var uie_wide = 1280.0
var screen_start = "Empty"
var uie_copy = null              # what Ctrl+C took: lines of a file
var READY_SCREENS = ["Main Menu", "Pause Menu", "Health and Score", "Inventory", "Dialog", "Settings", "Game Over", "Title with Saves"]

fn keep_ui() then
  if uie != null then
    var words = ui_file_text(uie)
    if words != uie_saved then
      write_text(own_file(screen_path(uie.name)), words)
      uie_saved = words
    end
  end
end
fn open_screen(name) then
  keep_ui()
  uie = screen_named(name)
  uie_sel = 0
  uie_drag = null
  uie_top = 0.0
  if uie != null then
    uie.age = 1.0
    uie_saved = ui_file_text(uie)
  end
end
fn put_ui(f) then                # undo: [name, text]
  if f[0] == "" then
    return 0
  end
  if uie != null then
    if uie.name == f[0] and ui_file_text(uie) == f[1] then
      return 0
    end
  end
  if uie == null then
    open_screen(f[0])
  elif uie.name != f[0] then
    open_screen(f[0])
  end
  if uie != null then
    var s = ui_from(f[0], f[1])
    uie.items = s.items
    uie.next = s.next
    uie.mouse = s.mouse
    uie.pause = s.pause
    if ui_by_id(uie, uie_sel) == null then
      uie_sel = 0
    end
    keep_ui()
  end
end
fn create_screen(name, start) then
  keep_ui()
  var s = UiScreen()
  s.name = name
  if start != "Empty" then
    ready_screen(s, start)
  end
  write_text(screen_path(name), ui_file_text(s))
  if start == "Main Menu" and not exists(screen_path("settings")) then       # its button opens it
    var more = UiScreen()
    ready_screen(more, "Settings")
    write_text(screen_path("settings"), ui_file_text(more))
  end
  ui_files = []
  refresh_files()
  open_screen(name)
  show_tab("UI")
  if not shows_screen(name) then
    say("Press Put into Scene when it is ready: then the game shows it.")
  end
end
fn shows_screen(name) then       # does something in this scene open it?
  for t in things then
    for p in t.parts then
      if p.kind == "ui_screen" and value_of(p, "screen", "") == name then
        return true
      end
    end
  end
  return false
end

# ---- screens that are ready ----
fn ready_screen(s, kind) then
  if kind == "Main Menu" then
    s.mouse = true
    ui_item(s, "panel", "Background", 0, ["stretch", "both", "x", 0.0, "y", 0.0, "round", 0.0, "color", [0.04, 0.05, 0.08], "clear", 0.55, "comes", "fades in"])
    ui_item(s, "text", "Title", 0, ["anchor", "top", "y", 120.0, "w", 900.0, "h", 90.0, "words", "My Game", "letters", 72.0, "comes", "from above"])
    var y = -20.0
    for b in [["Play", "open scene", "main", [0.16, 0.42, 0.30]], ["Settings", "show screen", "settings", [0.16, 0.30, 0.50]], ["Quit", "quit game", "", [0.30, 0.17, 0.19]]] then
      ui_item(s, "button", b[0], 0, ["anchor", "middle", "y", y, "w", 300.0, "h", 62.0, "words", b[0], "color", b[3], "action", b[1], "target", b[2], "shade", 0.25, "comes", "from below"])
      y = y + 78
    end
  elif kind == "Pause Menu" then
    s.mouse = true
    s.pause = true
    ui_item(s, "panel", "Dark", 0, ["stretch", "both", "x", 0.0, "y", 0.0, "round", 0.0, "color", [0.0, 0.0, 0.0], "clear", 0.6, "comes", "fades in"])
    var p = ui_item(s, "panel", "Box", 0, ["anchor", "middle", "w", 380.0, "h", 380.0, "round", 18.0, "color", [0.10, 0.11, 0.15], "clear", 0.95, "border", 2.0, "border_color", [0.28, 0.32, 0.42], "comes", "from below"])
    ui_item(s, "text", "Title", p.id, ["anchor", "top", "y", 28.0, "w", 340.0, "h", 50.0, "words", "Paused", "letters", 40.0])
    var y = 104.0
    for b in [["Continue", "close", "", [0.16, 0.42, 0.30]], ["Start Again", "start again", "", [0.16, 0.30, 0.50]], ["Quit", "quit game", "", [0.30, 0.17, 0.19]]] then
      ui_item(s, "button", b[0], p.id, ["anchor", "top", "y", y, "w", 300.0, "h", 60.0, "words", b[0], "color", b[3], "action", b[1], "shade", 0.25])
      y = y + 78
    end
  elif kind == "Health and Score" then
    ui_item(s, "bar", "Health", 0, ["x", 28.0, "y", 28.0, "w", 320.0, "h", 30.0, "value", "Player.health.points", "words", "{Player.health.points}", "shade", 0.35, "round", 8.0])
    ui_item(s, "text", "Coins", 0, ["anchor", "top right", "x", 28.0, "y", 24.0, "w", 300.0, "h", 40.0, "words", "Coins  {coin}", "letters", 30.0, "align", "right", "ink", [1.0, 0.85, 0.35]])
    ui_item(s, "text", "Time", 0, ["anchor", "top", "y", 24.0, "w", 200.0, "h", 40.0, "words", "{time}", "letters", 28.0])
    var k = ui_item(s, "panel", "Key", 0, ["anchor", "bottom right", "x", 28.0, "y", 28.0, "w", 120.0, "h", 44.0, "round", 10.0, "clear", 0.7, "when", "key"])
    ui_item(s, "text", "Key Words", k.id, ["stretch", "both", "words", "Key", "letters", 22.0])
  elif kind == "Inventory" then
    s.mouse = true
    var p = ui_item(s, "panel", "Bag", 0, ["anchor", "middle", "w", 560.0, "h", 420.0, "round", 16.0, "color", [0.11, 0.11, 0.14], "clear", 0.95, "border", 2.0, "border_color", [0.35, 0.33, 0.28], "comes", "from below"])
    ui_item(s, "text", "Title", p.id, ["x", 30.0, "y", 20.0, "w", 300.0, "h", 44.0, "words", "Inventory", "letters", 32.0, "align", "left"])
    ui_item(s, "button", "Close", p.id, ["anchor", "top right", "x", 20.0, "y", 20.0, "w", 44.0, "h", 44.0, "words", "x", "letters", 24.0, "color", [0.30, 0.17, 0.19], "hover", [0.75, 0.25, 0.25], "action", "close"])
    ui_item(s, "slots", "Slots", p.id, ["anchor", "bottom", "y", 30.0, "w", 500.0, "h", 310.0, "columns", 5.0, "rows", 3.0, "gap", 10.0, "round", 10.0])
  elif kind == "Dialog" then
    s.mouse = true
    var p = ui_item(s, "panel", "Box", 0, ["anchor", "bottom", "stretch", "width", "x", 160.0, "y", 40.0, "h", 190.0, "round", 16.0, "color", [0.08, 0.09, 0.12], "clear", 0.92, "border", 2.0, "border_color", [0.55, 0.50, 0.38], "comes", "from below"])
    ui_item(s, "text", "Name", p.id, ["x", 28.0, "y", 16.0, "w", 400.0, "h", 34.0, "words", "Old Man", "letters", 24.0, "align", "left", "ink", [1.0, 0.82, 0.45]])
    ui_item(s, "text", "Speech", p.id, ["stretch", "width", "x", 28.0, "y", 54.0, "h", 76.0, "words", "It is dangerous to go alone. Take the lantern with you, and do not look into the well.", "letters", 24.0, "align", "left"])
    ui_item(s, "button", "Next", p.id, ["anchor", "bottom right", "x", 20.0, "y", 16.0, "w", 140.0, "h", 42.0, "words", "Next", "letters", 22.0, "action", "close"])
  elif kind == "Settings" then
    s.mouse = true
    var p = ui_item(s, "panel", "Box", 0, ["anchor", "middle", "w", 540.0, "h", 400.0, "round", 18.0, "color", [0.10, 0.11, 0.15], "clear", 0.97, "border", 2.0, "border_color", [0.28, 0.32, 0.42], "comes", "fades in"])
    ui_item(s, "text", "Title", p.id, ["anchor", "top", "y", 22.0, "w", 400.0, "h", 50.0, "words", "Settings", "letters", 36.0])
    ui_item(s, "text", "Loud Words", p.id, ["x", 40.0, "y", 104.0, "w", 170.0, "words", "Volume", "letters", 24.0, "align", "left"])
    ui_item(s, "slider", "Loud", p.id, ["x", 230.0, "y", 110.0, "w", 270.0, "value", "setting.volume_all", "most", 1.0])
    ui_item(s, "text", "Mouse Words", p.id, ["x", 40.0, "y", 164.0, "w", 170.0, "words", "Mouse Speed", "letters", 24.0, "align", "left"])
    ui_item(s, "slider", "Mouse", p.id, ["x", 230.0, "y", 170.0, "w", 270.0, "value", "setting.mouse_times", "most", 2.0])
    ui_item(s, "tick", "Shadows", p.id, ["x", 40.0, "y", 232.0, "w", 300.0, "words", "Shadows", "value", "setting.sun_shadows"])
    ui_item(s, "button", "Back", p.id, ["anchor", "bottom", "y", 28.0, "w", 200.0, "h", 54.0, "words", "Back", "action", "close"])
  elif kind == "Game Over" then
    s.mouse = true
    s.pause = true
    ui_item(s, "panel", "Red", 0, ["stretch", "both", "x", 0.0, "y", 0.0, "round", 0.0, "color", [0.20, 0.02, 0.03], "clear", 0.72, "comes", "fades in"])
    ui_item(s, "text", "Title", 0, ["anchor", "middle", "y", -110.0, "w", 900.0, "h", 100.0, "words", "Game Over", "letters", 80.0, "comes", "from above"])
    ui_item(s, "button", "Again", 0, ["anchor", "middle", "y", 30.0, "w", 300.0, "h", 62.0, "words", "Try Again", "action", "start again", "shade", 0.25, "comes", "from below"])
    ui_item(s, "button", "Quit", 0, ["anchor", "middle", "y", 110.0, "w", 300.0, "h", 62.0, "words", "Quit", "color", [0.44, 0.20, 0.22], "action", "quit game", "shade", 0.25, "comes", "from below"])
  elif kind == "Title with Saves" then
    s.mouse = true
    s.pause = true
    ui_item(s, "panel", "Side", 0, ["stretch", "height", "x", 0.0, "y", 0.0, "w", 420.0, "round", 0.0, "color", [0.04, 0.05, 0.08], "clear", 0.82, "comes", "from the left"])
    ui_item(s, "text", "Title", 0, ["x", 50.0, "y", 90.0, "w", 340.0, "h", 70.0, "words", "My Game", "letters", 54.0, "align", "left", "comes", "from the left"])
    var y = 230.0
    for b in [["Continue", "load game", "", "saved_games"], ["New Game", "new game", "main", ""], ["Saved Games", "open page", "saves", ""], ["Language: {language}", "next language", "", ""], ["Quit", "quit game", "", ""]] then
      ui_item(s, "button", split_string(b[0], ":")[0], 0, ["x", 50.0, "y", y, "w", 320.0, "h", 56.0, "words", b[0], "letters", 24.0, "color", [[0.13, 0.15, 0.20], [0.16, 0.42, 0.30]][b[1] == "load game"], "action", b[1], "target", b[2], "when", b[3], "comes", "from the left"])
      y = y + 70
    end
  end
end

# ---- changing the tree ----
fn ui_children(s, id) then
  var out = []
  for t in s.items then
    if t.parent == id then
      append_list(out, t)
    end
  end
  return out
end
fn ui_family(s, t, out) then     # the element and everything in it
  append_list(out, t)
  for c in ui_children(s, t.id) then
    ui_family(s, c, out)
  end
  return out
end
fn ui_sort(s) then               # parents before what lies in them
  var out = []
  for t in s.items then
    if ui_by_id(s, t.parent) == null then
      t.parent = 0
    end
  end
  for t in ui_children(s, 0) then
    ui_family(s, t, out)
  end
  s.items = out
end
fn ui_free_name(word) then
  var n = 1
  var name = word
  var taken = true
  while taken then
    taken = false
    for t in uie.items then
      if t.name == name then
        taken = true
      end
    end
    if taken then
      n = n + 1
      name = word + " " + to_string(n)
    end
  end
  return name
end
# Gives an element the values that put it at this place of the screen, whatever it hangs on.
fn ui_put_box(t, x, y, w, h) then
  var px = 0.0
  var py = 0.0
  var pw = uie_wide
  var ph = 720.0
  var p = ui_by_id(uie, t.parent)
  if p != null then
    px = p.x
    py = p.y
    pw = p.w
    ph = p.h
  end
  var e = ui_edges(t.v[U_ANCHOR])
  var how = t.v[U_STRETCH]
  if how == "width" or how == "both" then
    t.v[U_X] = round_to(clamp(x - px, 0, pw / 2), 1) + 0.0
  else
    t.v[U_W] = round_to(clamp(w, 4, 10000), 1) + 0.0
    t.v[U_X] = round_to((x - px - e[0] * (pw - w)) * [1, -1][e[0] == 1], 1) + 0.0
  end
  if how == "height" or how == "both" then
    t.v[U_Y] = round_to(clamp(y - py, 0, ph / 2), 1) + 0.0
  else
    t.v[U_H] = round_to(clamp(h, 4, 10000), 1) + 0.0
    t.v[U_Y] = round_to((y - py - e[1] * (ph - h)) * [1, -1][e[1] == 1], 1) + 0.0
  end
end
fn ui_hang(t, parent) then       # into another element, or 0: it stays where it is on the screen
  if parent == t.id or t.parent == parent then
    return 0
  end
  for c in ui_family(uie, t, []) then
    if c.id == parent then
      return 0                    # not into itself
    end
  end
  ui_layout(uie, uie_wide, 720.0)
  var b = [t.x, t.y, t.w, t.h]
  t.parent = parent
  ui_put_box(t, b[0], b[1], b[2], b[3])
  ui_sort(uie)
end
fn ui_add(kind, x, y) then       # its middle at this place, or null: in the middle of what is chosen
  var words = word_for(UI_KINDS, kind)
  var parent = 0
  ui_layout(uie, uie_wide, 720.0)
  if x == null then
    var c = ui_by_id(uie, uie_sel)
    if c != null then
      if c.kind == "panel" then
        parent = c.id
      else
        parent = c.parent
      end
    end
  else
    for t in uie.items then
      if t.kind == "panel" and t.v[U_STRETCH] != "both" and x > t.x and y > t.y and x < t.x + t.w and y < t.y + t.h then
        parent = t.id
      end
    end
  end
  var t = ui_item(uie, kind, ui_free_name(words), parent, ["anchor", "middle"])
  if contains(["text", "button", "tick"], kind) then
    t.v[U_WORDS] = words
  elif kind == "field" then
    t.v[U_WORDS] = "Type here"
    t.v[U_VALUE] = lower(join(split_string(t.name, " "), "_"))
  elif kind == "slider" or kind == "bar" then
    t.v[U_VALUE] = lower(join(split_string(t.name, " "), "_"))
  end
  if x != null then
    if parent == 0 then                         # it hangs on the edge it was dropped near
      var col = (x > uie_wide * 0.36) + (x > uie_wide * 0.64)
      var line = (y > 720 * 0.36) + (y > 720 * 0.64)
      t.v[U_ANCHOR] = UI_ANCHORS[line * 3 + col]
    end
    ui_put_box(t, x - t.v[U_W] / 2, y - t.v[U_H] / 2, t.v[U_W], t.v[U_H])
  end
  ui_sort(uie)
  uie_sel = t.id
  uie_top = 0.0
  return t
end
fn ui_action(what) then
  if uie == null then
    return 0
  end
  var t = ui_by_id(uie, uie_sel)
  if what == "paste" and uie_copy != null then
    var into = ui_from("", uie_copy)
    var first = 0
    var ids = []
    for c in into.items then
      append_list(ids, [c.id, uie.next])
      c.id = uie.next
      uie.next = uie.next + 1
      var parent = 0
      for i in ids then
        if i[0] == c.parent then
          parent = i[1]
        end
      end
      c.parent = parent
      if first == 0 then
        first = c.id
        c.parent = 0
        if t != null then
          c.parent = [t.parent, t.id][t.kind == "panel" and t.name != c.name]
        end
        c.v[U_X] = c.v[U_X] + 16
        c.v[U_Y] = c.v[U_Y] + 16
      end
      c.name = ui_free_name(c.name)
      append_list(uie.items, c)
    end
    ui_sort(uie)
    uie_sel = first
    return 0
  end
  if t == null then
    return 0
  end
  if what == "delete" then
    var gone = ui_family(uie, t, [])
    var left = []
    for c in uie.items then
      var keep = true
      for g in gone then
        if g.id == c.id then
          keep = false
        end
      end
      if keep then
        append_list(left, c)
      end
    end
    uie.items = left
    uie_sel = 0
  elif what == "copy" or what == "double" then
    var was = uie_copy
    var s = UiScreen()
    s.items = ui_family(uie, t, [])
    var parent = t.parent
    t.parent = 0
    uie_copy = ui_file_text(s)
    t.parent = parent
    if what == "double" then
      uie_sel = 0
      ui_action("paste")
      var c = ui_by_id(uie, uie_sel)
      c.parent = parent
      ui_sort(uie)
      uie_copy = was
    end
  elif what == "front" or what == "back" then
    var out = []
    if what == "back" then
      append_list(out, t)
    end
    for c in uie.items then
      if c.id != t.id then
        append_list(out, c)
      end
    end
    if what == "front" then
      append_list(out, t)
    end
    uie.items = out
    ui_sort(uie)
  elif what == "free" then
    ui_hang(t, 0)
  end
end
var UI_ITEM_MENU = [["ui copy", "Copy", "Ctrl C"], ["ui paste", "Paste", "Ctrl V"], ["ui double", "Duplicate", "Ctrl D"], ["-", ""], ["ui front", "To the Front"], ["ui back", "To the Back"], ["ui free", "Take Out of Its Panel"], ["-", ""], ["ui delete", "Delete", "Del"]]

# ---- the panel ----
fn screen_panel(x, y, w, h) then
  if uie != null then
    if not exists(screen_path(uie.name)) then
      uie = null
    end
  end
  ui_bar(x, y, w)
  y = y + 28
  h = h - 28
  if uie == null then
    no_screen(x, y, w, h)
    return 0
  end
  var left = clamp(floor(w * 0.18), 150, 220)
  var right = clamp(floor(w * 0.32), 270, 380)
  uie_wide = 720.0 * [16 / 9.0, 4 / 3.0, 21 / 9.0, 1.0][index_in(["16:9", "4:3", "21:9", "1:1"], uie_shape)]
  ui_keys_pressed()
  ui_palette(x, y, left, h)
  fill(C_LINE, x + left, y, 1, h)
  ui_values_card(x + w - right, y, right, h)
  fill(C_LINE, x + w - right - 1, y, 1, h)
  if w - left - right > 80 then
    ui_canvas(x + left + 1, y, w - left - right - 2, h)
  end
end
fn screen_options() then
  var out = []
  for f in screens_list then
    append_list(out, [cut(f, 0, len_of(f) - 3), nice_name(cut(f, 0, len_of(f) - 3))])
  end
  if len_of(out) == 0 then
    append_list(out, ["", "None yet"])
  end
  return out
end
fn new_screen_menu() then
  var out = [["new screen Empty", "Empty..."], ["-", ""], ["", "Ready"]]
  for r in READY_SCREENS then
    append_list(out, ["new screen " + r, r + "..."])
  end
  return out
end
fn ui_bar(x, y, w) then
  fill(C_LINE, x, y + 27, w, 1)
  x = x + 6
  var name = ""
  var shown = "Open a Screen"
  if uie != null then
    name = uie.name
    shown = nice_name(name)
  end
  var got = ui_choice("ui open", name, shown, screen_options(), x, y + 4, 150, 20)
  if got != name and got != "" then
    open_screen(got)
  end
  x = x + 156
  if ui_button("New...", x, y + 4, 60, 20) then
    open_menu("action", new_screen_menu(), x, y + 26, 150)
  end
  x = x + 66
  if uie == null then
    return 0
  end
  if ui_button("Put into Scene", x, y + 4, 110, 20) then
    if shows_screen(uie.name) then
      say("This scene already shows " + uie.name + ".")
    else
      put_asset("screen", uie.name, [0, 0, 0])
      show_tab("Inspector")
      active_tab = "UI"
      say("Added an object that shows " + uie.name + ". Give it a key in the Inspector if it should open later.")
    end
  end
  if over(x, y + 4, 110, 20) then
    hint("ui place", "Makes an object that opens this screen. By script: show_screen(\"" + uie.name + "\")")
  end
  x = x + 118
  uie_shape = ui_choice("ui shape", uie_shape, uie_shape, [["16:9", "16:9"], ["4:3", "4:3"], ["21:9", "21:9"], ["1:1", "1:1"]], x, y + 4, 62, 20)
  x = x + 68
  if icon_button("scene", x, y + 3, 24, 22, uie_scene, "The scene behind it, seen by the camera of the game") then
    uie_scene = not uie_scene
  end
  if icon_button("magnet", x + 25, y + 3, 24, 22, uie_snap, "Snap to the edges and middles of the others. Ctrl while dragging does the opposite") then
    uie_snap = not uie_snap
  end
  if icon_button("play", x + 50, y + 3, 24, 22, false, "See how everything appears") then
    uie.age = 0.0
  end
end
fn no_screen(x, y, w, h) then
  label("A menu, a health bar, an inventory: begin with a ready one, or with an empty screen.", x + 14, y + 24, C_DIM)
  var i = 0
  for r in with_first(["Empty"], READY_SCREENS) then
    var across = clamp(to_int((w - 20) / 158), 1, 100)
    var line = to_int(i / across)
    if ui_button(r, x + 14 + (i - line * across) * 158, y + 42 + line * 34, 150, 27) then
      do_action("new screen " + r)
    end
    i = i + 1
  end
  y = y + 42 + (to_int((i - 1) / clamp(to_int((w - 20) / 158), 1, 100)) + 1) * 34 + 20
  if len_of(screens_list) > 0 then
    label("Of this project", x + 14, y, C_DIM)
    y = y + 10
    for f in screens_list then
      if y < y + h then
        if ui_button(nice_name(cut(f, 0, len_of(f) - 3)), x + 14, y, 150, 24) then
          open_screen(cut(f, 0, len_of(f) - 3))
        end
        y = y + 29
      end
    end
  end
end
fn ui_keys_pressed() then        # the keyboard, while this panel is the active one
  if active_tab != "UI" or focus != "" or menu != null or naming != "" or tap then
    return 0
  end
  var t = ui_by_id(uie, uie_sel)
  if held[352] then
    for k in [["c", "copy"], ["v", "paste"], ["d", "double"]] then
      if was_hit(fresh, k[0]) then
        ui_action(k[1])
      end
    end
    return 0
  end
  if t == null then
    return 0
  end
  if was_hit(fresh, "delete") or was_hit(fresh, "backspace") then
    ui_action("delete")
    return 0
  elif was_hit(fresh, "esc") then
    uie_sel = 0
  end
  var step = [1, 10][held[353]]
  var dx = (was_hit(hits, "right") - was_hit(hits, "left")) * step
  var dy = (was_hit(hits, "down") - was_hit(hits, "up")) * step
  if dx != 0 or dy != 0 then
    ui_layout(uie, uie_wide, 720.0)
    ui_put_box(t, t.x + dx, t.y + dy, t.w, t.h)
  end
end
fn ui_kind_icon(kind) then
  for k in UI_KINDS then
    if k[0] == kind then
      return k[2]
    end
  end
  return "box"
end
fn ui_rows_of(parent, depth, out) then           # the front one first, as one sees it
  var list = ui_children(uie, parent)
  var i = len_of(list) - 1
  while i >= 0 then
    append_list(out, [list[i], depth])
    ui_rows_of(list[i].id, depth + 1, out)
    i = i - 1
  end
  return out
end
fn ui_palette(x, y, w, h) then
  fill(C_HEAD, x, y, w, 24)
  bold("Add", x + 10, y + 17, C_WHITE)
  y = y + 28
  var cw = floor((w - 12) / 3)
  for i in range(0, len_of(UI_KINDS)) then
    var k = UI_KINDS[i]
    var line = to_int(i / 3)
    var bx = x + 6 + (i - line * 3) * cw
    var by = y + line * 46
    var hot = over(bx, by, cw - 3, 43)
    plate([C_BUTTON, C_HOVER][hot], bx, by, cw - 3, 43)
    icon(k[2], bx + floor(cw / 2) - 10, by + 5, 18, C_TEXT)
    ink(C_TEXT, 1)
    var words = fit(k[1], cw - 6)
    text(f_small, words, floor(bx + (cw - 3 - text_width(f_small, words)) / 2), by + 37)
    if hot then
      hint("ui kind " + k[0], "Drag it onto the screen, or click")
      if clicked[1] then
        pick_up("ui kind", k[0], k[1])
      elif released[1] and carry != null then
        if carry[0] == "ui kind" and carry[1] == k[0] and not carry[3] then
          ui_add(k[0], null, null)
          carry = null
        end
      end
    end
  end
  y = y + 142
  h = h - 170
  fill(C_HEAD, x, y, w, 24)
  bold("Elements", x + 10, y + 17, C_WHITE)
  y = y + 24
  h = h - 24
  if over(x, y, w, h) then
    uie_rows = uie_rows - wheel * 40
  end
  var rows = ui_rows_of(0, 0, [])
  var full = len_of(rows) * 21 + 10
  uie_rows = clamp(uie_rows, 0, clamp(full - h, 0, 99999))
  window_clip(x, y, w, h)
  var ry = y + 2 - uie_rows
  var on_row = false
  for r in rows then
    var t = r[0]
    var inset = r[1] * 14
    if ry > y - 22 and ry < y + h then
      if uie_sel == t.id then
        fill(C_SELECT, x, ry, w, 21)
      elif over(x, ry, w, 21) then
        fill(C_ROW, x, ry, w, 21)
      end
      icon(ui_kind_icon(t.kind), x + 8 + inset, ry + 3, 14, [C_DIM, C_TEXT][t.on])
      label(fit(t.name, w - 62 - inset), x + 28 + inset, ry + 15, [C_DIM, C_TEXT][t.on])
      if not t.on then
        fill(C_DIM, x + w - 21, ry + 10, 14, 1)
      end
      if icon_button(["", "eye"][t.on], x + w - 24, ry + 1, 20, 19, false, "Seen at the beginning") then
        t.on = 0 + not t.on
      elif over(x, ry, w - 26, 21) then
        on_row = true
        if clicked[1] or clicked[3] then
          if uie_sel != t.id then
            uie_top = 0.0
          end
          uie_sel = t.id
          if clicked[3] then
            open_menu("action", UI_ITEM_MENU, mouse_x, mouse_y, 160)
          else
            pick_up("ui item", t.id, t.name)
          end
        end
      end
      if carried_over("ui item", x, ry, w, 21) then
        on_row = true
        if carry[1] != t.id then
          ink(C_ACCENT, 0.45)
          if t.kind == "panel" then
            rect(x, ry, w, 21)
          else
            rect(x, ry, w, 3)
          end
          if released[1] then
            var one = ui_by_id(uie, carry[1])
            if one != null then
              if t.kind == "panel" then
                ui_hang(one, t.id)
              else
                ui_after(one, t)
              end
            end
          end
        end
      end
    end
    ry = ry + 21
  end
  window_unclip()
  if len_of(rows) == 0 then
    paragraph("Nothing on it yet. Drag something from above onto the screen.", x + 10, y + 18, w - 18, C_DIM)
  end
  if not on_row and dropped_on("ui item", x, y, w, h) then
    var one = ui_by_id(uie, carry[1])
    if one != null then
      ui_hang(one, 0)
    end
  end
end
fn ui_after(one, t) then         # in front of another one, inside the same panel
  ui_hang(one, t.parent)
  if one.parent != t.parent then
    return 0
  end
  var out = []
  for c in uie.items then
    if c.id != one.id then
      append_list(out, c)
      if c.id == t.id then
        append_list(out, one)
      end
    end
  end
  uie.items = out
  ui_sort(uie)
end

# ---- its values ----
fn ui_applies(t, name) then
  if not has_prop(UI_PROPS[up_at(name)], t.kind) then
    return 0
  end
  var v = t.v
  var act = v[U_ACTION]
  if name == "w" then
    return v[U_STRETCH] != "width" and v[U_STRETCH] != "both"
  elif name == "h" then
    return v[U_STRETCH] != "height" and v[U_STRETCH] != "both"
  elif name == "target" then
    return contains(["open scene", "new game", "show screen", "hide screen", "go to screen", "send signal"], act)
  elif name == "signal" then
    return act == "send signal"
  elif name == "border_color" then
    return v[U_BORDER] > 0
  elif name == "color" and t.kind == "text" then
    return v[U_CLEAR] > 0
  end
  return 1
end
fn ui_values_card(x, y, w, h) then
  if over(x, y, w, h) then
    uie_top = uie_top - wheel * 40
  end
  var inner = w - BAR_W
  window_clip(x, y, inner, h)
  ins_x = x
  ins_w = inner
  ins_y = y - uie_top + 4
  var t = ui_by_id(uie, uie_sel)
  if t == null then
    if card("Screen", "screen", null, null, "") then
      var q = row("Mouse Is Free", "For menus: the mouse can click while this screen is open. Without it the screen only shows something.")
      uie.mouse = ui_check(uie.mouse, q[0], q[1] + 2) == true
      q = row("Game Rests", "Nothing moves while it is open.")
      uie.pause = ui_check(uie.pause, q[0], q[1] + 2) == true
      ins_y = ins_y + 8
      paragraph("Click an element to change it. Drag new ones from the left onto the screen.", ins_x + 18, ins_y + 8, ins_w - 34, C_DIM)
      ins_y = ins_y + 60
    end
  else
    var q = row("Name", "Scripts ask for it: ui_pressed(\"" + t.name + "\")")
    var name = trim(ui_text("ui name", t.name, q[0], q[1], q[2], 19))
    if name != "" and name != t.name then
      t.name = ui_plain(name)
    end
    ins_y = ins_y + 4
    for page in [["Words", "text"], ["Value", "level"], ["Slots", "grid"], ["Click", "play"], ["Look", "eye"], ["Place", "move"]] then
      var some = false
      for p in UI_PROPS then
        if p[1] == page[0] then
          some = some or has_prop(p, t.kind)
        end
      end
      if some then
        if card(page[0], page[1], null, null, "") then
          for i in range(0, UP_COUNT) then
            var p = UI_PROPS[i]
            if p[1] == page[0] and ui_applies(t, p[0]) then
              ui_value_row(t, i, p)
            end
          end
          ins_y = ins_y + 5
        end
      end
    end
  end
  window_unclip()
  var full = ins_y + uie_top - y + 10
  uie_top = clamp(uie_top, 0, clamp(full - h, 0, 99999))
  uie_top = scrollbar("ui bar", x + inner, y, h, full, uie_top)
end
fn ui_value_row(t, i, p) then
  var kind = p[3]
  if p[0] == "anchor" then
    ui_anchor_row(t, p)
    return 0
  elif p[0] == "target" then
    kind = [["screen", "scene"][t.v[U_ACTION] == "open scene" or t.v[U_ACTION] == "new game"], "object"][t.v[U_ACTION] == "send signal"]
  end
  var now = t.v[i]
  if kind == "color" then
    now = vector_text(now)
  elif kind == "number" or kind == "slider" then
    now = num(now)
  end
  # the id has the number of the element in it: a field that is being typed in must not land in another one
  var new = value_row("ui " + to_string(t.id) + p[0], p[2], kind, now, "1", p[6], p[5])
  if new != now then
    if p[0] == "stretch" then
      ui_layout(uie, uie_wide, 720.0)
      t.v[i] = new
      t.v[U_X] = clamp(t.v[U_X], 0, 400)
      t.v[U_Y] = clamp(t.v[U_Y], 0, 300)
    elif kind == "color" then
      t.v[i] = read_numbers(new)
    elif kind == "number" or kind == "slider" then
      t.v[i] = to_float(new)
      if contains(["w", "h", "letters", "columns", "rows"], p[0]) then
        t.v[i] = clamp(t.v[i], 1, 10000) + 0.0
      end
    else
      t.v[i] = ui_plain(new)
    end
  end
end
fn ui_anchor_row(t, p) then      # nine squares, like the screen itself
  var q = row(p[2], p[6])
  ins_y = ins_y + 30
  plate(C_FIELD, q[0], q[1], 78, 50)
  for i in range(0, 9) then
    var line = to_int(i / 3)
    var bx = q[0] + 3 + (i - line * 3) * 24
    var by = q[1] + 3 + line * 15
    var c = C_DROP
    if t.v[U_ANCHOR] == UI_ANCHORS[i] then
      c = C_ACCENT
    elif over(bx, by, 24, 14) then
      c = C_HOVER
    end
    fill(c, bx + 1, by + 1, 22, 12)
    if over(bx, by, 24, 14) then
      hint("anchor " + to_string(i), capital(UI_ANCHORS[i]))
      if clicked[1] then
        ui_layout(uie, uie_wide, 720.0)
        var b = [t.x, t.y, t.w, t.h]
        t.v[U_ANCHOR] = UI_ANCHORS[i]
        ui_put_box(t, b[0], b[1], b[2], b[3])
      end
    end
  end
  if q[2] > 170 then
    if ui_button("Set There", q[0] + 86, q[1] + 14, clamp(q[2] - 86, 40, 90), 20) then       # right onto that edge
      t.v[U_X] = 0.0
      t.v[U_Y] = 0.0
    end
  end
end

# ---- the canvas ----
fn ui_canvas(x, y, w, h) then
  fill(shade("202020"), x, y, w, h)
  uie_k = clamp((w - 40) / uie_wide, 0.05, (h - 40) / 720.0)
  var cw = uie_wide * uie_k
  var ch = 720.0 * uie_k
  var ox = floor(x + (w - cw) / 2)
  var oy = floor(y + (h - ch) / 2)
  uie_box = [ox, oy, cw, ch]
  var eye = null
  for t in things then
    if t.shape == "camera" and t.on and eye == null then
      eye = t
    end
  end
  if uie_scene and eye != null and cw > 20 then
    var d = win_w / (ui_w + 0.0)
    var hidden = []                                  # the game does not show who one looks through
    for t in things then
      if t.visible and part_of(t, "first_person") != null then
        t.visible = 0
        append_list(hidden, t)
      end
    end
    draw_scene(eye, to_int(ox * d), to_int((ui_h - oy - ch) * d), to_int(cw * d), to_int(ch * d))
    for t in hidden then
      t.visible = 1
    end
    unclip()
    begin_2d()
  else
    fill([0.22, 0.24, 0.28], ox, oy, cw, ch)
  end
  if uie.age < 0.6 then
    uie.age = uie.age + clamp(look_dt(), 0, 0.05)
    lively = true
  end
  window_clip(ox, oy, cw, ch)
  ui_draw(uie, uie_wide, 720.0, ox, oy, uie_k)
  window_unclip()
  ui_canvas_mouse(x, y, w, h)
  var t = ui_by_id(uie, uie_sel)
  if t != null then
    ui_frame(t.x, t.y, t.w, t.h, C_ACCENT, 1.6)
    var p = ui_by_id(uie, t.parent)
    if p != null then
      ui_frame(p.x, p.y, p.w, p.h, [0.6, 0.6, 0.6], 1.0)
    end
    for c in ui_grips(t) then
      fill([1, 1, 1], floor(c[0]) - 4, floor(c[1]) - 4, 8, 8)
      fill(C_ACCENT, floor(c[0]) - 3, floor(c[1]) - 3, 6, 6)
    end
  end
  for g in uie_guides then
    ink([1.0, 0.35, 0.65], 1)
    if g[0] >= 0 then
      line_2d(ox + g[0] * uie_k, oy, ox + g[0] * uie_k, oy + ch, 1.2)
    else
      line_2d(ox, oy + g[1] * uie_k, ox + cw, oy + g[1] * uie_k, 1.2)
    end
  end
  if uie_drag != null and t != null then
    if uie_drag[3] then
      var words = num(round_to(t.x, 1)) + ", " + num(round_to(t.y, 1)) + "   " + num(round_to(t.w, 1)) + " x " + num(round_to(t.h, 1))
      plate(shade("111111"), mouse_x + 14, mouse_y + 16, text_width(f_ui, words) + 14, 20)
      label(words, mouse_x + 21, mouse_y + 30, C_WHITE)
    end
  end
  if carried_over("ui kind", x, y, w, h) then
    ink(C_ACCENT, 0.12)
    rect(ox, oy, cw, ch)
  end
  if dropped_on("ui kind", x, y, w, h) then
    ui_add(carry[1], clamp((mouse_x - ox) / uie_k, 0, uie_wide), clamp((mouse_y - oy) / uie_k, 0, 720))
    carry = null
  end
  if dropped_on("picture", x, y, w, h) then        # a texture becomes a picture on the screen, or fills the one below
    var t = ui_add("image", clamp((mouse_x - ox) / uie_k, 0, uie_wide), clamp((mouse_y - oy) / uie_k, 0, 720))
    t.v[U_PIC] = carry[1]
    var f = facts_of(ui_picture(carry[1]))
    if f != null then
      t.v[U_W] = round_to(t.v[U_H] * f[1] / clamp(f[2], 1, 100000), 1) + 0.0
    end
    carry = null
  end
end
var look_last = 0.0
fn look_dt() then
  var now = perf_counter()
  var dt = now - look_last
  look_last = now
  return dt
end
fn ui_frame(x, y, w, h, c, thick) then
  ink(c, 1)
  var a = uie_box[0] + x * uie_k
  var b = uie_box[1] + y * uie_k
  var e = a + w * uie_k
  var f = b + h * uie_k
  line_2d(a, b, e, b, thick)
  line_2d(e, b, e, f, thick)
  line_2d(e, f, a, f, thick)
  line_2d(a, f, a, b, thick)
end
fn ui_grips(t) then              # [x, y, which side: -1 0 1, -1 0 1]
  var out = []
  var how = t.v[U_STRETCH]
  for q in [[-1, -1], [0, -1], [1, -1], [-1, 0], [1, 0], [-1, 1], [0, 1], [1, 1]] then
    # on small elements the grips in the middle would leave nothing to drag it by
    var room = [t.h, t.w][q[1] == 0] * uie_k > 26
    if (room or (q[0] != 0 and q[1] != 0)) and (q[0] == 0 or (how != "width" and how != "both")) and (q[1] == 0 or (how != "height" and how != "both")) then
      append_list(out, [uie_box[0] + (t.x + t.w * (q[0] + 1) / 2.0) * uie_k, uie_box[1] + (t.y + t.h * (q[1] + 1) / 2.0) * uie_k, q[0], q[1]])
    end
  end
  return out
end
fn ui_canvas_mouse(x, y, w, h) then
  uie_guides = []
  var mx = (mouse_x - uie_box[0]) / uie_k
  var my = (mouse_y - uie_box[1]) / uie_k
  var t = ui_by_id(uie, uie_sel)
  var grip = null
  if t != null and uie_drag == null then
    for g in ui_grips(t) then
      if abs(mouse_x - g[0]) < 7 and abs(mouse_y - g[1]) < 7 then
        grip = g
      end
    end
  end
  var shape = grip
  if uie_drag != null then
    shape = uie_drag[4]
  end
  if shape != null then
    cursor = [7, 8][shape[2] == 0]
    if shape[2] != 0 and shape[3] != 0 then
      cursor = [6, 5][shape[2] == shape[3]]
    end
  end
  if over(x, y, w, h) and (clicked[1] or clicked[3]) then
    if grip == null or clicked[3] then
      # the front one under the mouse. A second click on the same place takes the one behind it
      var hit = []
      for c in uie.items then
        if c.seen and mx >= c.x and my >= c.y and mx < c.x + c.w and my < c.y + c.h then
          hit = with_first([c.id], hit)
        end
      end
      var take = 0
      if len_of(hit) > 0 then
        take = hit[0]
        if clicks == 2 and contains(hit, uie_sel) then
          take = hit[clamp(index_in(hit, uie_sel) + 1, 0, len_of(hit) - 1)]
        elif contains(hit, uie_sel) and clicked[1] then
          take = uie_sel                             # what is chosen can be dragged although something lies on it
        end
      end
      if take != uie_sel then
        uie_top = 0.0
      end
      uie_sel = take
      t = ui_by_id(uie, uie_sel)
    end
    if clicked[3] then
      if t != null then
        open_menu("action", UI_ITEM_MENU, mouse_x, mouse_y, 160)
      end
    elif t != null then
      uie_drag = [[t.x, t.y, t.w, t.h], mx, my, false, grip]
    end
  end
  if uie_drag == null or t == null then
    uie_drag = null
    return 0
  end
  if not button[1] then
    if uie_drag[3] == false and uie_drag[4] == null then      # only a click: the front one after all
      var front = 0
      for c in uie.items then
        if c.seen and mx >= c.x and my >= c.y and mx < c.x + c.w and my < c.y + c.h then
          front = c.id
        end
      end
      if front != uie_sel and front != 0 and clicks < 2 then
        uie_sel = front
        uie_top = 0.0
      end
    end
    uie_drag = null
    return 0
  end
  var dx = mx - uie_drag[1]
  var dy = my - uie_drag[2]
  if not uie_drag[3] and (abs(dx) + abs(dy)) * uie_k < 4 then
    return 0
  end
  uie_drag[3] = true
  var b = uie_drag[0]
  var g = uie_drag[4]
  var x0 = b[0]
  var y0 = b[1]
  var x1 = b[0] + b[2]
  var y1 = b[1] + b[3]
  if g == null then
    if held[353] then                                # Shift: only along one direction
      if abs(dx) > abs(dy) then
        dy = 0
      else
        dx = 0
      end
    end
    x0 = x0 + dx
    x1 = x1 + dx
    y0 = y0 + dy
    y1 = y1 + dy
  else
    if g[2] < 0 then
      x0 = clamp(x0 + dx, -100000, x1 - 4)
    elif g[2] > 0 then
      x1 = clamp(x1 + dx, x0 + 4, 100000)
    end
    if g[3] < 0 then
      y0 = clamp(y0 + dy, -100000, y1 - 4)
    elif g[3] > 0 then
      y1 = clamp(y1 + dy, y0 + 4, 100000)
    end
    if held[353] and g[2] != 0 and g[3] != 0 then    # Shift: the same proportions
      var high = (x1 - x0) * b[3] / clamp(b[2], 1, 100000)
      if g[3] > 0 then
        y1 = y0 + high
      else
        y0 = y1 - high
      end
    end
  end
  if uie_snap != (held[352] == 1) then
    var sx = ui_snap(t, 0, [[x0, true], [(x0 + x1) / 2, true], [x1, true]], g)
    var sy = ui_snap(t, 1, [[y0, true], [(y0 + y1) / 2, true], [y1, true]], g)
    if g == null then
      x0 = x0 + sx
      x1 = x1 + sx
      y0 = y0 + sy
      y1 = y1 + sy
    else
      if g[2] < 0 then
        x0 = x0 + sx
      elif g[2] > 0 then
        x1 = x1 + sx
      end
      if g[3] < 0 then
        y0 = y0 + sy
      elif g[3] > 0 then
        y1 = y1 + sy
      end
    end
  end
  ui_put_box(t, x0, y0, x1 - x0, y1 - y0)
  ui_layout(uie, uie_wide, 720.0)
end
# How far to move so that an edge or the middle meets one of the others. way: 0 across, 1 down
fn ui_snap(t, way, mine, g) then
  var lines = []
  var family = ui_family(uie, t, [])
  if ui_by_id(uie, t.parent) == null then
    var full = [uie_wide, 720.0][way]
    lines = [0.0, full / 2, full, 24.0, full - 24]
  end
  for c in uie.items then
    if c.seen and (c.parent == t.parent or c.id == t.parent) then
      var own = false
      for f in family then
        own = own or f.id == c.id
      end
      if not own then
        var a = [c.x, c.y][way]
        var long = [c.w, c.h][way]
        append_list(lines, a)
        append_list(lines, a + long / 2)
        append_list(lines, a + long)
      end
    end
  end
  var use = mine
  if g != null then
    var side = g[2 + way]
    if side == 0 then
      return 0.0
    end
    use = [mine[1 + side]]
  end
  var best = 6.0 / uie_k
  var by = 0.0
  var line = -1.0
  for m in use then
    for l in lines then
      if abs(l - m[0]) < best then
        best = abs(l - m[0])
        by = l - m[0]
        line = l
      end
    end
  end
  if line >= 0 then
    append_list(uie_guides, [[line, -1.0][way], [-1.0, line][way]])
  end
  return by
end
