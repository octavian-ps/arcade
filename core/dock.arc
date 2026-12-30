# The panels: four docks around the window. Tabs can be dragged to another dock, the gaps between docks can be moved.
import "./ui.arc"

class Dock
  var tabs = []
  var at = 0
  var x = 0
  var y = 0
  var w = 0
  var h = 0
end
var docks = [Dock(), Dock(), Dock(), Dock()]     # left, center, right, bottom
var sizes = [270, 0, 320, 270]                   # width of left, -, width of right, height of bottom
var ALL_TABS = ["Hierarchy", "Scene", "Game", "Script", "Inspector", "Commands", "Project", "Console", "Add-ons", "Viewer", "Settings", "Animation", "Animator", "Lighting", "Particles", "UI", "Visual", "Navigation", "Mixer", "Shader", "Profiler", "Tables", "Talk", "Sprites"]
var TAB_ICONS = ["list", "grid", "camera", "script", "info", "book", "folder", "console", "puzzle", "cube", "gear", "film", "states", "light", "burst", "screen", "visual", "states", "sound", "ball", "clock", "grid", "text", "picture"]
var TAB_HOME = [0, 1, 1, 1, 2, 2, 3, 3, 3, 1, 1, 3, 1, 2, 1, 1, 1, 2, 3, 1, 3, 1, 1, 1]      # the dock where each one opens
var ALWAYS = ["Hierarchy", "Scene", "Game", "Visual", "Inspector", "Project", "Console"]      # the others have a cross to close them
var active_tab = "Scene"        # the panel that was clicked last gets the keyboard
var maximized = -1
var gap_drag = -1
var LAYOUT_FILE = ROOT + "/.layout"
var MENU_H = 38                 # the only row at the top: menus, play, and what is open
var STATUS_H = 22
var TAB_H = 25
var TAB_PICS = 1

fn standard_layout() then
  docks[0].tabs = ["Hierarchy"]
  docks[1].tabs = ["Scene", "Game", "Visual"]
  docks[2].tabs = ["Inspector"]
  docks[3].tabs = ["Project", "Console"]
  sizes = [270, 0, 320, 270]
  maximized = -1
  for d in docks then
    d.at = 0
  end
end
fn save_layout() then
  var s = ""
  for i in range(0, 4) then
    s = s + to_string(to_int(sizes[i]))
    for t in docks[i].tabs then
      s = s + " " + t
    end
    s = s + "\n"
  end
  write_text(LAYOUT_FILE, s + "known Animation\nknown Lighting\nknown Particles\nknown UI\nknown Visual\nknown Tidy\n")
end
fn load_layout() then
  standard_layout()
  var rows = split_string(read_text(LAYOUT_FILE), "\n")
  if len_of(rows) < 4 then
    return 0
  end
  if not contains(rows, "known Tidy") then         # from when every panel was open at once: only the sizes stay
    for i in range(0, 4) then
      var size = split_string(rows[i], " ")[0]
      if is_whole(size) then
        sizes[i] = to_int(size)
      end
    end
    return 0
  end
  var seen = []
  for i in range(0, 4) then
    var w = split_string(rows[i], " ")
    docks[i].tabs = []
    if is_whole(w[0]) then
      sizes[i] = to_int(w[0])
    end
    for k in range(1, len_of(w)) then
      if contains(ALL_TABS, w[k]) and not contains(seen, w[k]) then
        append_list(docks[i].tabs, w[k])
        append_list(seen, w[k])
      end
    end
  end
  if not contains(seen, "Scene") then
    standard_layout()
  end
end
fn is_whole(s) then
  for c in s then
    if char_at(c, 0) < 48 or char_at(c, 0) > 57 then
      return 0
    end
  end
  return s != ""
end
fn tab_dock(name) then
  for i in range(0, 4) then
    if contains(docks[i].tabs, name) then
      return i
    end
  end
  return -1
end
fn tab_index(d, name) then
  for i in range(0, len_of(d.tabs)) then
    if d.tabs[i] == name then
      return i
    end
  end
  return 0
end
# Brings a panel to the front, and back if it was closed.
fn show_tab(name) then
  var i = tab_dock(name)
  if i < 0 then
    i = TAB_HOME[tab_index_of_all(name)]
    append_list(docks[i].tabs, name)
  end
  docks[i].at = tab_index(docks[i], name)
  active_tab = name
end
fn tab_index_of_all(name) then
  for i in range(0, len_of(ALL_TABS)) then
    if ALL_TABS[i] == name then
      return i
    end
  end
  return 0
end
fn close_tab(name) then
  var i = tab_dock(name)
  if i >= 0 and name != "Scene" then
    docks[i].tabs = without(docks[i].tabs, name)
    docks[i].at = 0
    if maximized == i then
      maximized = -1
    end
  end
end
fn move_tab(name, to) then
  var from = tab_dock(name)
  if from != to then
    docks[from].tabs = without(docks[from].tabs, name)
    docks[from].at = 0
    append_list(docks[to].tabs, name)
  else
    docks[to].tabs = without(docks[to].tabs, name)          # to the end of the same row
    append_list(docks[to].tabs, name)
  end
  show_tab(name)
end
fn is_shown(name) then
  var i = tab_dock(name)
  if i < 0 then
    return 0
  end
  return docks[i].tabs[docks[i].at] == name and docks[i].w > 0
end
fn place_docks() then
  var top = MENU_H
  var high = ui_h - top - STATUS_H
  if maximized >= 0 then
    for i in range(0, 4) then
      docks[i].w = 0
    end
    put_dock(maximized, 0, top, ui_w, high)
    return 0
  end
  var has = []
  for d in docks then
    append_list(has, len_of(d.tabs) > 0)
  end
  sizes[2] = clamp(sizes[2], 220, clamp(ui_w * 0.5, 220, 9999))
  sizes[0] = clamp(sizes[0], 150, clamp(ui_w - sizes[2] - 260, 150, 9999))
  sizes[3] = clamp(sizes[3], 90, clamp(high - 160, 90, 9999))
  var right = sizes[2] * has[2]
  var low = sizes[3] * has[3]
  var left = sizes[0] * has[0]
  put_dock(2, ui_w - right, top, right, high)
  put_dock(3, 0, top + high - low, ui_w - right - 3 * has[2], low)
  put_dock(0, 0, top, left, high - low - 3 * has[3])
  put_dock(1, left + 3 * has[0], top, ui_w - right - left - 3 * has[0] - 3 * has[2], high - low - 3 * has[3])
end
fn put_dock(i, x, y, w, h) then
  docks[i].x = to_int(x)
  docks[i].y = to_int(y)
  docks[i].w = to_int(w)
  docks[i].h = to_int(h)
end
fn move_gaps() then
  if maximized >= 0 then
    return 0
  end
  var a = docks[0]
  var c = docks[2]
  var b = docks[3]
  var spots = [[a.x + a.w - 2, a.y, 7, a.h], null, [c.x - 5, c.y, 7, c.h], [b.x, b.y - 5, b.w, 7]]
  for i in [0, 2, 3] then
    if len_of(docks[i].tabs) > 0 then
      var s = spots[i]
      var on = over(s[0], s[1], s[2], s[3])
      if (on and gap_drag < 0 and not button[1]) or gap_drag == i then
        cursor = 7 + (i == 3)
      end
      if on and clicked[1] then
        gap_drag = i
        clicked[1] = 0
      end
    end
  end
  if gap_drag >= 0 then
    if not button[1] then
      gap_drag = -1
      save_layout()
    elif gap_drag == 0 then
      sizes[0] = mouse_x
    elif gap_drag == 2 then
      sizes[2] = ui_w - mouse_x
    else
      sizes[3] = ui_h - STATUS_H - mouse_y
    end
  end
end
# Where a tab lands when it is dropped now: [dock, x, y, w, h]
fn drop_spot() then
  for i in [0, 2, 3, 1] then
    if len_of(docks[i].tabs) > 0 then
      if in_box([docks[i].x, docks[i].y, docks[i].w, docks[i].h]) then
        var center = docks[1]
        # the edges of the middle open a dock that is empty right now
        if i == 1 then
          if len_of(docks[0].tabs) == 0 and mouse_x < center.x + 90 then
            return [0, center.x, center.y, sizes[0], center.h]
          elif len_of(docks[2].tabs) == 0 and mouse_x > center.x + center.w - 90 then
            return [2, center.x + center.w - sizes[2], center.y, sizes[2], center.h]
          elif len_of(docks[3].tabs) == 0 and mouse_y > center.y + center.h - 90 then
            return [3, center.x, center.y + center.h - sizes[3], center.w, sizes[3]]
          end
        end
        return [i, docks[i].x, docks[i].y, docks[i].w, docks[i].h]
      end
    end
  end
  return null
end
# Draws the row of tabs and returns the place left for the panel: [name, x, y, w, h]
fn dock_frame(i) then
  var d = docks[i]
  fill(C_STRIP, d.x, d.y, d.w, TAB_H)
  fill([C_PANEL, C_LIST][i == 0 or i == 3], d.x, d.y + TAB_H, d.w, d.h - TAB_H)
  if over(d.x, d.y, d.w, d.h) and (clicked[1] or clicked[3]) then
    active_tab = d.tabs[d.at]
  end
  var x = d.x
  for k in range(0, len_of(d.tabs)) then
    var name = d.tabs[k]
    var extra = not contains(ALWAYS, name)
    var w = to_int(text_width(f_ui, name)) + 21 + 17 * TAB_PICS + 16 * extra
    var c = C_DIM
    if k == d.at then
      fill([C_PANEL, C_LIST][i == 0 or i == 3], x, d.y, w, TAB_H)
      c = C_WHITE
      if active_tab == name then
        fill(C_ACCENT, x, d.y, w, 2)
      end
    elif over(x, d.y, w, TAB_H) then
      fill(shade("303030"), x, d.y, w, TAB_H)
    end
    if TAB_PICS then
      icon(TAB_ICONS[tab_index_of_all(name)], x + 8, d.y + TAB_H - 19, 14, c)
    end
    label(name, x + 10 + 17 * TAB_PICS, d.y + TAB_H - 8, c)
    if extra then
      var cross = over(x + w - 20, d.y + 4, 16, TAB_H - 8)
      icon("close", x + w - 18, d.y + TAB_H - 18, 12, [C_DIM, C_WHITE][cross])
      if cross and clicked[1] then
        close_tab(name)
        save_layout()
        clicked[1] = 0
        if len_of(d.tabs) == 0 then
          place_docks()
          return ["", 0, 0, 0, 0]
        end
        break
      end
    end
    if over(x, d.y, w, TAB_H) then
      if clicked[1] then
        d.at = k
        active_tab = name
        if clicks == 2 then
          if maximized == i then
            maximized = -1
          else
            maximized = i
          end
        else
          pick_up("tab", name, name)
        end
      elif clicked[3] then
        open_menu("action", [["maximize " + to_string(i), "Maximize"], ["close " + name, "Close Tab"], ["-", ""], ["reset layout", "Reset Layout"]], mouse_x, mouse_y, 120)
      end
    end
    x = x + w + 1
  end
  # the panels of this place that are not open
  var more = [["", "Open a panel"]]
  for k in range(0, len_of(ALL_TABS)) then
    if TAB_HOME[k] == i and tab_dock(ALL_TABS[k]) < 0 and ALL_TABS[k] != "Viewer" and ALL_TABS[k] != "Settings" then
      append_list(more, ["window " + ALL_TABS[k], ALL_TABS[k]])
    end
  end
  if len_of(more) > 1 and x < d.x + d.w - 50 then
    if icon_button("plus", x + 3, d.y + 3, 20, 19, false, "Open another panel") then
      open_menu("action", more, x + 3, d.y + TAB_H, 140)
    end
  end
  if icon_button("dots", d.x + d.w - 22, d.y + 3, 18, 19, false, "") then
    open_menu("action", [["maximize " + to_string(i), "Maximize"], ["close " + d.tabs[d.at], "Close Tab"], ["-", ""], ["reset layout", "Reset Layout"]], mouse_x - 110, d.y + TAB_H, 120)
  end
  return [d.tabs[d.at], d.x, d.y + TAB_H, d.w, d.h - TAB_H]
end
fn drop_tabs() then
  if carry != null then
    if carry[0] == "tab" and carry[3] then
      var s = drop_spot()
      if s != null then
        ink(C_ACCENT, 0.35)
        rect(s[1], s[2], s[3], s[4])
        if released[1] then
          maximized = -1
          move_tab(carry[1], s[0])
          save_layout()
        end
      end
    end
  end
end
