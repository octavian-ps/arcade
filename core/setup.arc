# The Settings panel, and what the settings of the editor switch.
import "./panels.arc"

fn apply_prefs() then
  C_ORANGE = setting("pick_color")
  HANDLES = setting("handle_size")
  ICON_SIZE = setting("icon_size")
  WHOLE_PREFAB = setting("whole_prefab")
  var half = setting("view_angle") * PI / 360
  VIEW_TAN = sin(half) / cos(half)
  grid_on = setting("grid_on")
  gizmos_on = setting("gizmos_on")
  all_colliders = setting("all_colliders")
  view_stats = setting("view_stats")
  lod_view = setting("lod_view")
  lod_next = 0
  snap_on = setting("snap_on")
  snap_size = clamp(setting("snap_size"), 0.001, 10000)
  local_axes = setting("local_axes")
  STATUS_H = 22 * setting("status_on")
  TAB_H = setting("tab_high")
  TAB_PICS = setting("tab_icons")
  BAR_W = setting("bar_width")
  ROUND = setting("round_corners")
  MENU_SHADE = setting("menu_shade")
  THUMB_TURN = setting("thumb_turn")
  THUMB_BACK = setting("thumb_back")
  if THEME == "dark" then
    THUMB_BACK = deepened(THUMB_BACK)
  end
  GRID = [setting("grid_color"), setting("grid_count"), setting("grid_bold"), setting("grid_high")]
  NAMES_ON = setting("names_on")
  REACH_ON = setting("reach_on")
  ICON_FAR = setting("icon_far")
  COMPASS = setting("compass_size") * setting("compass_on")
  STRIP_ON = setting("strip_on")
  HULL_INK = setting("hull_ink")
  ZONE_INK = setting("zone_ink")
  SNAP_FINE = clamp(setting("snap_fine"), 0.001, 1)
  EDIT_FPS = setting("edit_fps")
  IDLE_WAIT = setting("idle_wait")
  CODE_PAIRS = setting("code_pairs")
  CODE_GUIDES = setting("code_guides")
  CODE_RULE = setting("code_rule")
  CODE_SAME = setting("code_same")
  CODE_CURSOR = setting("code_cursor")
  CODE_WHEEL = setting("code_wheel")
  CODE_BACK = code_ink("code_back")
  if THEME == "dark" then
    CODE_BACK = deepened(CODE_BACK)
  end
  thumb = setting("thumb_size")
  CODE_TAB = to_int(setting("code_tab"))
  CODE_NUMBERS = setting("code_numbers")
  CODE_LINE = setting("code_line")
  CODE_INDENT = setting("code_indent")
  CODE_DOTS = setting("code_dots")
  if not button[1] then
    LINE_H = to_int(setting("code_size") * setting("code_high") + 0.5)
  end
  S_WORD = code_ink("ink_word")
  S_API = code_ink("ink_api")
  S_TEXT = code_ink("ink_text")
  S_NUM = code_ink("ink_number")
  S_NOTE = code_ink("ink_note")
  painted = []
  log_size = -1
  if addon_files != setting("addon_files") then
    refresh_files()
  end
end
fn code_ink(key) then
  if THEME == "light" then
    return themed(setting(key))
  end
  return setting(key)
end
fn apply_all() then
  if not button[1] then            # while a slider moves, the size under it must not change
    apply_look()
  end
  apply_prefs()
  apply_graphics()
end

# ---- the panel ----
var set_page = "General"
var set_find = ""
var set_top = 0.0
var catching = ""                # the shortcut that waits for its keys
fn pages_of(own) then
  var out = []
  for s in all_settings then
    if s.own == own and not contains(out, s.page) then
      append_list(out, s.page)
    end
  end
  return out
end
fn open_settings(page) then
  set_page = page
  set_find = ""
  set_top = 0.0
  show_tab("Settings")
end
# Modern needs finer light and shadows next to it: what still has its usual value goes along, and back again.
var WITH_MODERN = [["shading", "real"], ["shadow_kind", "real"], ["sun_parts", "3"], ["ao_strong", "0.7"], ["lamp_pictures", "9"], ["max_lights", "16"], ["anisotropic", "16"]]
fn change_opt(s, value) then
  if value != s.now then
    if s.key == "graphics" and (value == "classic" or s.now == "classic") then
      for p in WITH_MODERN then
        var o = setting_named(p[0])
        if value == "classic" and o.now == p[1] then
          o.now = o.usual
        elif value != "classic" and o.now == o.usual then
          o.now = p[1]
        end
      end
    end
    s.now = value
    mark_dirty(1 + s.own)
    apply_all()
  end
end
fn settings_panel(x, y, w, h) then
  var left = clamp(floor(w * 0.26), 120, 190)
  fill(C_LINE, x + left, y, 1, h)
  set_find = ui_search("set find", set_find, x + 8, y + 8, left - 16, 21)
  window_clip(x, y + 36, left, h - 36)
  var ry = y + 36
  for own in [0, 1] then
    ink(C_DIM, 1)
    text(f_small, ["Editor, for all projects", "This project"][own], x + 12, ry + 14)
    ry = ry + 21
    for p in pages_of(own) then
      if p == set_page and set_find == "" then
        fill(C_SELECT, x, ry, left, 20)
      elif over(x, ry, left, 20) then
        fill(C_ROW, x, ry, left, 20)
      end
      label(p, x + 22, ry + 15, C_TEXT)
      if over(x, ry, left, 20) and clicked[1] then
        set_page = p
        set_find = ""
        set_top = 0.0
        catching = ""
      end
      ry = ry + 20
    end
    ry = ry + 8
  end
  window_unclip()
  # the rows
  x = x + left + 1
  w = w - left - 1
  if over(x, y, w, h) then
    set_top = set_top - wheel * 40
  end
  window_clip(x, y, w - BAR_W, h)
  ins_x = x
  ins_w = clamp(w - BAR_W - 26, 200, 700)
  ins_y = y - set_top + 8
  var need = lower(trim(set_find))
  var shown = 0
  var last = ""
  for s in all_settings then
    var fits = s.page == set_page
    if need != "" then
      fits = find_in(lower(s.page + " " + s.title + " " + s.tip), need) >= 0
    end
    if fits then
      if s.page != last then
        last = s.page
        page_head(s)
      end
      if ins_y > y - 400 and ins_y < y + h then
        setting_row(s)
      else
        ins_y = ins_y + 23                 # out of sight
      end
      shown = shown + 1
    end
  end
  if shown == 0 then
    label("No setting is called that.", x + 18, y + 26, C_DIM)
  end
  window_unclip()
  var full = ins_y + set_top - y + 24
  set_top = clamp(set_top, 0, clamp(full - h, 0, 99999))
  set_top = scrollbar("settings bar", x + w - BAR_W, y, h, full, set_top)
end
fn page_head(s) then
  bold(s.page, ins_x + 14, ins_y + 16, C_WHITE)
  if ui_button("Reset Page", ins_x + ins_w - 90, ins_y, 80, 20) then
    for o in all_settings then
      if o.page == s.page then
        change_opt(o, o.usual)
      end
    end
  end
  ins_y = ins_y + 28
  if s.own then
    ins_y = ins_y + 4 + paragraph("Saved in project.txt inside the project. A running game takes it over at its next start.", ins_x + 18, ins_y - 4, ins_w - 30, C_DIM)
  end
  if s.page == "Graphics" then
    var q = row("Quality", "Sets several rows below at once.")
    var pick = ui_choice("quality", "", "Choose...", [["Lowest", "Lowest"], ["Low", "Low"], ["Usual", "Usual"], ["High", "High"], ["Best", "Best"]], q[0], q[1], q[2], 18)
    if pick != "" then
      use_quality(pick)
    end
  elif s.page == "Filters" or s.page == "Colors" then
    var q = row("Finished Look", "Sets the rows of the pages Colors and Filters, and shows them in the Scene view.")
    var names = []
    for l in FINISHED_LOOKS then
      append_list(names, [l[0], l[0]])
    end
    var pick = ui_choice("finished", "", "Choose...", names, q[0], q[1], q[2], 18)
    if pick != "" then
      use_look(pick)
    end
  end
end
var FINISHED_LOOKS = [
  ["None", []],
  ["Retro TV", [["scanlines", "0.6"], ["tube_dots", "0.35"], ["tube_curve", "0.5"], ["fringe", "0.5"], ["corners", "0.6"], ["picture_gamma", "1.2"]]],
  ["Old Computer", [["mosaic", "5"], ["color_steps", "4"], ["dither", "1"]]],
  ["Pocket Console", [["mosaic", "5"], ["two_inks", "1"], ["color_steps", "4"], ["dither", "0.7"]]],
  ["Comic", [["drawn_lines", "1"], ["halftone", "0.45"], ["halftone_size", "7"], ["saturation", "1.4"], ["contrast", "1.15"]]],
  ["Old Film", [["sepia", "0.9"], ["film_dirt", "0.6"], ["film_flicker", "0.25"], ["grain", "0.35"], ["corners", "0.8"], ["cinema_bars", "0.12"]]],
  ["Black and White", [["saturation", "0"], ["contrast", "1.3"], ["grain", "0.15"], ["corners", "0.4"]]],
  ["Night Vision", [["night_vision", "1"], ["corners", "1"], ["scanlines", "0.2"], ["scan_count", "360"]]],
  ["Security Camera", [["saturation", "0.15"], ["interference", "0.12"], ["scanlines", "0.35"], ["scan_roll", "true"], ["lens_bulge", "0.35"], ["grain", "0.3"]]],
  ["Dream", [["soft_focus", "2.5"], ["lift", "0.12"], ["warmth", "0.25"], ["vibrance", "0.4"], ["corners", "0.3"], ["corner_color", "1,0.95,0.98"]]],
  ["Miniature", [["miniature", "0.8"], ["saturation", "1.35"], ["contrast", "1.1"]]],
  ["Cinema", [["cinema_bars", "0.2"], ["dark_tint", "0.8,0.95,1.1"], ["light_tint", "1.05,0.98,0.88"], ["contrast", "1.12"], ["corners", "0.35"]]],
  ["Underwater", [["underwater", "0.6"], ["tint", "0.6,0.9,1"], ["warmth", "-0.4"], ["soft_focus", "1"]]],
  ["Broken Signal", [["interference", "0.55"], ["fringe", "0.8"], ["scanlines", "0.3"], ["grain", "0.3"]]]
]
fn use_look(name) then
  for s in all_settings then
    if s.page == "Filters" or s.page == "Colors" then
      s.now = s.usual
    end
  end
  for l in FINISHED_LOOKS then
    if l[0] == name then
      for p in l[1] then
        setting_named(p[0]).now = p[1]
      end
    end
  end
  put_setting("view_filters", "true")
  mark_dirty(2)
  apply_all()
  say("Look: " + name)
end
fn use_quality(name) then
  var i = index_in(["Lowest", "Low", "Usual", "High", "Best"], name)
  for q in [["render_scale", ["0.5", "0.8", "1.0", "1.0", "1.0"]], ["msaa", ["0", "2", "4", "4", "8"]], ["sun_shadows", ["false", "true", "true", "true", "true"]], ["lamp_shadows", ["false", "true", "true", "true", "true"]], ["shadow_size", ["512", "1024", "2048", "4096", "4096"]], ["max_lights", ["3", "5", "8", "8", "8"]], ["anisotropic", ["1", "4", "8", "16", "16"]], ["bloom_on", ["false", "true", "true", "true", "true"]], ["bits_max", ["200", "500", "900", "1200", "1500"]]] then
    change_opt(setting_named(q[0]), q[1][i])
  end
  if setting("graphics") != "classic" then
    change_opt(setting_named("graphics"), ["modern fast", "modern fast", "modern", "modern", "modern"][i])
  end
end
fn setting_row(s) then
  var top = ins_y
  if s.kind == "keys" then
    keys_row(s)
  elif s.kind == "actions" then
    actions_rows(s)
    return 0
  else
    change_opt(s, value_row("set " + s.key, s.title, s.kind, s.now, s.usual, s.tip, s.options))
  end
  if s.now != s.usual then         # a way back to the usual value
    if icon_button("close", ins_x + ins_w - 4, top, 20, 19, false, "Back to the usual value") then
      change_opt(s, s.usual)
    end
  end
end
fn keys_row(s) then
  var q = row(s.title, "Click, then press the new keys. Backspace clears it, Esc keeps the old ones.")
  var words = combo_words(s.now)
  if catching == s.key then
    words = "Press the keys..."
    if was_hit(fresh, "esc") or (clicked[1] and not over(q[0], q[1], 150, 19)) then
      catching = ""
    elif was_hit(fresh, "backspace") then
      change_opt(s, "")
      catching = ""
    elif pressed_combo() != "" then
      change_opt(s, pressed_combo())
      catching = ""
    end
  elif words == "" then
    words = "-"
  end
  if ui_button(words, q[0], q[1], 150, 19) then
    catching = s.key
  end
  if s.now != "" then
    for o in all_settings then
      if o.kind == "keys" and o.key != s.key and o.now == s.now then
        label("Also: " + o.title, q[0] + 160, q[1] + 14, C_RED)
        break
      end
    end
  end
end
# "jump=space pad_a;fire=mouse1", one row for each: its name and a button for every key. A click on it waits for the new one.
fn actions_rows(s) then
  var out = []
  var i = 0
  ins_y = ins_y + 6
  bold(s.title, ins_x + 18, ins_y + 12, C_TEXT)
  ins_y = ins_y + 18
  ins_y = ins_y + 6 + paragraph(s.tip, ins_x + 18, ins_y, ins_w - 30, C_DIM)
  var waits = cut(catching, 0, 7) == "action "
  if waits != PAD_ON then          # gamepads are only listened to while a key is waited for
    PAD_ON = waits
    PAD_PLAYS = 0
    close_pads()
  end
  for one in split_string(s.now, ";") then
    var p = split_string(one, "=")
    if len_of(p) == 2 then
      var name = ui_text("act name " + to_string(i), p[0], ins_x + 18, ins_y, 130, 19)
      if not only_letters(name, "") or name == "" or is_key(name) then
        name = p[0]
      end
      var gone = icon_button("close", ins_x + ins_w - 4, ins_y, 20, 19, false, "Remove this action")
      var keys = action_keys(i, split_string(p[1], " "))
      if not gone then
        append_list(out, name + "=" + join(keys, " "))
      end
      i = i + 1
      ins_y = ins_y + 23
    end
  end
  if ui_button("Add Action", ins_x + 18, ins_y, 100, 20) then
    var n = 1
    while find_in(";" + s.now, ";action" + to_string(n) + "=") >= 0 then
      n = n + 1
    end
    append_list(out, "action" + to_string(n) + "=space")
  end
  ins_y = ins_y + 28
  change_opt(s, join(out, ";"))
end
fn action_keys(i, keys) then       # gives the keys as they are after this picture
  var out = []
  var x = ins_x + 156
  for n in range(0, len_of(keys) + 1) then
    var id = "action " + to_string(i) + " " + to_string(n)
    var words = "+"
    if n < len_of(keys) then
      words = pretty_key(codes_from(keys[n] + " space")[0])
      if not is_key(keys[n]) then
        words = keys[n] + "?"
      end
      append_list(out, keys[n])
    end
    if catching == id then
      words = "Press it..."
    end
    var w = clamp(text_width(f_ui, words) + 18, 26, 200)
    if x + w > ins_x + ins_w - 12 and x > ins_x + 156 then
      x = ins_x + 156
      ins_y = ins_y + 23
    end
    if catching == id then
      var new = caught_key(over(x, ins_y, w, 19))
      if new == "backspace" then
        if n < len_of(keys) and len_of(keys) > 1 then
          out = trim_end(out)
        end
      elif new != "" and new != "esc" and not contains(keys, new) then
        if n < len_of(keys) then
          out[len_of(out) - 1] = new
        else
          append_list(out, new)
        end
      end
      if new != "" then
        catching = ""
      end
      ui_button(words, x, ins_y, w, 19)
    elif ui_button(words, x, ins_y, w, 19) and catching == "" then
      catching = id
    end
    if over(x, ins_y, w, 19) then
      hint(id, ["Another key, mouse button or gamepad button for this action", "Click, then press the new one. Backspace removes it, Esc keeps it. A second click means the left mouse button."][n < len_of(keys)])
    end
    x = x + w + 4
  end
  return out
end
fn trim_end(list) then
  var out = []
  for i in range(0, len_of(list) - 1) then
    append_list(out, list[i])
  end
  return out
end
# The key, mouse button or gamepad button pressed just now by its name, "" when there is none. "esc" also when the mouse clicked elsewhere.
fn caught_key(inside) then
  for k in fresh then
    if k == 27 or (k == 501 and not inside) then
      return "esc"
    elif bind_word(k) != "" then
      return bind_word(k)
    end
  end
  return ""
end
