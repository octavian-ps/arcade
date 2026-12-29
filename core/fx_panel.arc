# The Particles panel: the layers of an effect, a live picture of it, and everything that can be changed.
import "./ground.arc"

var effects_list = []            # .fx files of the project and its add-ons
var fxe = null                   # the open effect
var fxe_saved = ""
var fxe_at = 0                   # the chosen layer
var fxe_run = null
var fxe_play = true
var fxe_solo = false
var fxe_top = 0.0
var fxe_turn = 25.0
var fxe_high = 12.0
var fxe_far = 7.0
var fxe_mid = 1.2
var fxe_drag = ""
var fxe_studio = []
var fxe_floor = true
var fxe_dark = true
var fxe_wait = 0.0               # a short rest before an effect that ends begins again
var fxe_key = ["", 0]         # the point of a curve or the colour that is held: what, number

fn ready_effects() then          # those of the engine the project has no own copy of
  var out = []
  for f in list_files(ROOT + "/core/effects", ".fx") then
    if not contains(effects_list, f) then
      append_list(out, f)
    end
  end
  return out
end
fn effect_options() then
  var out = []
  for f in effects_list then
    append_list(out, [cut(f, 0, len_of(f) - 3), nice_name(cut(f, 0, len_of(f) - 3))])
  end
  append_list(out, ["", "Ready"])
  for f in ready_effects() then
    append_list(out, [cut(f, 0, len_of(f) - 3), nice_name(cut(f, 0, len_of(f) - 3))])
  end
  return out
end
fn keep_fx() then                # writes the open effect when it was changed. A ready one becomes the project's own this way
  if fxe != null then
    var words = fx_text(fxe)
    if words != fxe_saved then
      system("mkdir -p \"$ENGINE_PROJECT/effects\"")
      write_text(PROJECT + "/effects/" + fxe.name + ".fx", words)
      fxe_saved = words
      if not contains(effects_list, fxe.name + ".fx") then
        refresh_files()
      end
    end
  end
end
fn open_fx(name) then
  keep_fx()
  fxe = fx_named(name)
  fxe_run = null
  fxe_at = 0
  fxe_top = 0.0
  fxe_solo = false
  if fxe != null then
    fxe_saved = fx_text(fxe)
    # stand far enough away to see all of it
    var most = 1.0
    for l in fxe.layers then
      var a = l.v[8]
      most = clamp(clamp(a[0], a[1], 1000) * [1.0, 0.45][l.v[7] == "box"] + l.v[28] * 0.4 + abs(l.v[11]) * clamp(l.v[2], 0, 1.5) * [1.0, 0.35][l.v[16] > 1] * 0.6, most, 30)
    end
    fxe_far = clamp(most * 2.4, 3, 40)
    fxe_mid = clamp(most * 0.5, 0.3, 6)
  end
end
fn put_fx(f) then                # undo: [name, text]
  if f[0] == "" then
    return 0
  end
  if fxe != null then
    if fxe.name == f[0] and fx_text(fxe) == f[1] then
      return 0
    end
  end
  if fxe == null then
    open_fx(f[0])
  elif fxe.name != f[0] then
    open_fx(f[0])
  end
  if fxe != null then
    fxe.layers = fx_from(f[0], f[1]).layers
    fxe_at = clamp(fxe_at, 0, clamp(len_of(fxe.layers) - 1, 0, 1000))
    keep_fx()
  end
end
fn create_effect(name) then
  keep_fx()
  var f = Fx()
  f.name = name
  append_list(f.layers, fresh_layer("Layer 1"))
  system("mkdir -p \"$ENGINE_PROJECT/effects\"")
  write_text(PROJECT + "/effects/" + name + ".fx", fx_text(f))
  fx_files = []
  refresh_files()
  open_fx(name)
  give_effect(name)
  show_tab("Particles")
end
fn give_effect(name) then        # the chosen object plays it, when it has nothing to play yet
  var t = thing_by_id(sel)
  if t != null then
    var p = part_of(t, "particle_effect")
    if p != null then
      set_val(p, "effect", name)
    end
  end
end

# ---- effects in the Scene view: every object that has one shows it, the chosen ones keep moving ----
var scene_fx = []
fn effect_of(t) then
  var p = part_of(t, "particle_effect")
  if p == null then
    return null
  end
  if not p.on or not t.on or fx_named(value_of(p, "effect", "fire")) == null then
    return null
  end
  return p
end
fn play_scene_fx(dt) then
  var now = []
  var picks = with_first([sel], also)
  for t in things then
    if len_of(t.parts) > 0 and not t.gone then
      var p = effect_of(t)
      if p != null then
        var f = fx_named(value_of(p, "effect", "fire"))
        var r = null
        for q in scene_fx then
          if q.id == t.id and q.fx == f then
            r = q
          end
        end
        if r == null then
          r = FxRun()
          r.fx = f
          r.id = t.id
          r.clock = 1.5                    # so there is something to see at once
        end
        r.of = t
        r.size = to_float(value_of(p, "size", "1"))
        r.speed = to_float(value_of(p, "speed", "1"))
        r.tint = read_numbers(value_of(p, "tint_color", "1,1,1"))
        var chosen = contains(picks, t.id) or contains(picks, t.parent)
        if chosen and setting("live_effects") and not running then
          lively = true
        end
        fx_move(r, clamp(dt, 0, 0.1))
        if r.done then
          fx_again(r)
        end
        append_list(now, r)
      end
    end
  end
  scene_fx = now
  fx_runs = now
end

# ---- fields for curves and colours ----
fn ui_curve(id, keys, most, x, y, w, h) then     # changes the points in place, 1 when something moved
  var top = 1.0
  for k in keys then
    top = clamp(k[1], top, most)
  end
  top = clamp(0.0 + to_int(top + 0.999), 1.0, most)
  field_plate(x, y, w, h)
  for i in [0.25, 0.5, 0.75] then
    fill(shade("353535"), floor(x + w * i), y + 1, 1, h - 2)
  end
  fill(shade("404040"), x + 1, floor(y + 6 + (h - 12) * (1 - 1 / top)), w - 2, 1)
  var px = x + 6
  var pw = w - 12
  var py = y + 6
  var ph = h - 12
  ink(C_ACCENT, 1)
  call(gl, "glLineWidth", SIG_F, [2.0 * win_w / (ui_w + 0.0)])
  begin_shape(3)
  for i in range(0, 41) then
    var t = i / 40.0
    vertex(px + pw * t, py + ph * (1 - clamp(curve_at(keys, t), 0, top) / top), 0)
  end
  end_shape()
  var changed = 0
  var hot = -1
  for i in range(0, len_of(keys)) then
    var kx = px + pw * keys[i][0]
    var ky = py + ph * (1 - clamp(keys[i][1], 0, top) / top)
    if abs(mouse_x - kx) < 8 and abs(mouse_y - ky) < 8 and over(x, y, w, h) then
      hot = i
    end
    icon("ball", kx - 5, ky - 5, 10, [C_TEXT, C_WHITE][hot == i or (fxe_key[0] == id and fxe_key[1] == i)])
  end
  var at = clamp((mouse_x - px) / pw, 0, 1)
  var value = clamp((1 - (mouse_y - py) / ph) * top, 0, most)
  if over(x, y, w, h) then
    hint("curve " + id, "Drag the points. Click adds one, right click removes it")
    if clicked[1] then
      if hot < 0 then
        hot = 0
        while hot < len_of(keys) then
          if keys[hot][0] > at then
            break
          end
          hot = hot + 1
        end
        insert_at(keys, hot, [at, value])
        changed = 1
      end
      fxe_key = [id, hot]
    elif clicked[3] and hot >= 0 and len_of(keys) > 2 then
      remove_at(keys, hot)
      return 1
    end
  end
  if fxe_key[0] == id and button[1] and fxe_key[1] < len_of(keys) then
    var i = fxe_key[1]
    var lo = 0.0
    var hi = 1.0
    if i > 0 then
      lo = keys[i - 1][0] + 0.01
    end
    if i < len_of(keys) - 1 then
      hi = keys[i + 1][0] - 0.01
    end
    if mouse_y < y - 4 then                       # above the field: more than it shows
      value = clamp(top + 0.25, 0, most)
    end
    var new = [round_to(clamp(at, lo, clamp(hi, lo, 1)), 0.01), round_to(value, 0.01)]
    if new[0] != keys[i][0] or new[1] != keys[i][1] then
      keys[i] = new
      changed = 1
    end
  elif fxe_key[0] == id and released[1] then
    fxe_key = ["", 0]
  end
  return changed
end
fn insert_at(list, i, v) then
  append_list(list, v)
  var k = len_of(list) - 1
  while k > i then
    list[k] = list[k - 1]
    k = k - 1
  end
  list[i] = v
end
fn remove_at(list, i) then
  for k in range(i, len_of(list) - 1) then
    list[k] = list[k + 1]
  end
  pop_list(list)
end
var ramp_pick = ["", 0]
fn ui_ramp(id, keys, x, y, w, h) then            # colours from left to right, with the chosen one below
  plate(C_LINE, x, y, w, h)
  begin_shape(QUADS)
  var was = colors_at(keys, 0.0)
  for i in range(1, 25) then
    var c = colors_at(keys, i / 24.0)
    var x0 = x + 1 + (w - 2) * (i - 1) / 24.0
    var x1 = x + 1 + (w - 2) * i / 24.0
    ink(was, 1)
    vertex(x0, y + 1, 0)
    ink(c, 1)
    vertex(x1, y + 1, 0)
    vertex(x1, y + h - 1, 0)
    ink(was, 1)
    vertex(x0, y + h - 1, 0)
    was = c
  end
  end_shape()
  var changed = 0
  var hot = -1
  if ramp_pick[0] != id then
    ramp_pick = [id, 0]
  end
  ramp_pick[1] = clamp(ramp_pick[1], 0, len_of(keys) - 1)
  for i in range(0, len_of(keys)) then
    var kx = x + w * keys[i][0]
    if abs(mouse_x - kx) < 7 and over(x - 6, y, w + 12, h + 13) then
      hot = i
    end
    icon("ball", kx - 6, y + h, 12, [C_DIM, C_WHITE][ramp_pick[1] == i])
    icon("ball", kx - 4, y + h + 2, 8, keys[i][1])
  end
  var at = clamp((mouse_x - x) / (w + 0.0), 0, 1)
  if over(x - 6, y, w + 12, h + 13) then
    hint("ramp " + id, "Click adds a colour, drag moves it, right click removes it")
    if clicked[1] then
      if hot < 0 then
        var c = colors_at(keys, at)
        hot = 0
        while hot < len_of(keys) then
          if keys[hot][0] > at then
            break
          end
          hot = hot + 1
        end
        insert_at(keys, hot, [round_to(at, 0.01), [c[0], c[1], c[2]]])
        changed = 1
      end
      ramp_pick[1] = hot
      fxe_key = [id, hot]
    elif clicked[3] and hot >= 0 and len_of(keys) > 2 then
      remove_at(keys, hot)
      ramp_pick[1] = 0
      return 1
    end
  end
  if fxe_key[0] == id and button[1] and fxe_key[1] < len_of(keys) then
    var i = fxe_key[1]
    var lo = 0.0
    var hi = 1.0
    if i > 0 then
      lo = keys[i - 1][0] + 0.01
    end
    if i < len_of(keys) - 1 then
      hi = keys[i + 1][0] - 0.01
    end
    var new = round_to(clamp(at, lo, clamp(hi, lo, 1)), 0.01)
    if new != keys[i][0] and abs(new - keys[i][0]) > 0.005 then
      keys[i][0] = new
      changed = 1
    end
  elif fxe_key[0] == id and released[1] then
    fxe_key = ["", 0]
  end
  return changed
end

# ---- the panel ----
fn particles_panel(x, y, w, h, dt) then
  if fxe != null then
    if len_of(fxe.layers) == 0 then
      append_list(fxe.layers, fresh_layer("Layer 1"))
    end
    if not exists(fx_path(fxe.name)) then
      fxe = null
    end
  end
  fx_bar(x, y, w)
  y = y + 28
  h = h - 28
  if fxe == null then
    no_effect(x, y, w, h)
    return 0
  end
  fxe_at = clamp(fxe_at, 0, len_of(fxe.layers) - 1)
  var left = clamp(floor(w * 0.2), 130, 210)
  var right = clamp(floor(w * 0.36), 280, 400)
  fx_layers(x, y, left, h)
  fill(C_LINE, x + left, y, 1, h)
  fx_values(x + w - right, y, right, h)
  fill(C_LINE, x + w - right - 1, y, 1, h)
  if w - left - right > 60 then
    fx_picture(x + left + 1, y, w - left - right - 2, h, dt)
  end
end
fn fx_bar(x, y, w) then
  fill(C_LINE, x, y + 27, w, 1)
  x = x + 4
  if fxe != null then
    if icon_button(["play", "pause"][fxe_play], x, y + 3, 26, 22, fxe_play, "Play") then
      fxe_play = not fxe_play
    end
    if icon_button("first", x + 27, y + 3, 24, 22, false, "From the beginning") then
      fxe_run = null
      fxe_play = true
    end
    if icon_button("grid", x + 52, y + 3, 24, 22, fxe_floor, "Floor and boxes, to see how particles land on them") then
      fxe_floor = not fxe_floor
      fxe_studio = []
    end
    if icon_button("light", x + 77, y + 3, 24, 22, not fxe_dark, "Day or night") then
      fxe_dark = not fxe_dark
    end
    x = x + 110
  end
  var name = ""
  var shown = "Open an Effect"
  if fxe != null then
    name = fxe.name
    shown = nice_name(name)
  end
  var got = ui_choice("fx open", name, shown, effect_options(), x, y + 4, 150, 20)
  if got != name and got != "" then
    open_fx(got)
  end
  x = x + 158
  if ui_button("New...", x, y + 4, 60, 20) then
    do_action("new effect")
  end
  x = x + 66
  if fxe != null then
    if ui_button("Put into Scene", x, y + 4, 110, 20) then
      put_asset("effect", fxe.name, spot_ahead())
      show_tab("Scene")
    end
    if over(x, y + 4, 110, 20) then
      hint("fx place", "Makes an object that plays this effect. By script: play_effect(\"" + fxe.name + "\", x, y, z)")
    end
  end
end
fn no_effect(x, y, w, h) then
  label("Fire, rain, magic: open one of the ready effects and change it, or begin with an empty one.", x + 14, y + 24, C_DIM)
  var i = 0
  var bw = 130
  for f in with_first(effects_list, ready_effects()) then
    var across = clamp(to_int((w - 20) / (bw + 8)), 1, 100)
    var line = to_int(i / across)
    var bx = x + 14 + (i - line * across) * (bw + 8)
    var by = y + 42 + line * 30
    if by < y + h - 24 then
      if ui_button(nice_name(cut(f, 0, len_of(f) - 3)), bx, by, bw, 24) then
        open_fx(cut(f, 0, len_of(f) - 3))
      end
    end
    i = i + 1
  end
end
fn free_layer(word) then
  var n = 1
  var name = word
  var taken = true
  while taken then
    taken = false
    for l in fxe.layers then
      if l.name == name then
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
fn fx_action(what) then
  if fxe == null then
    return 0
  end
  var l = fxe.layers[clamp(fxe_at, 0, len_of(fxe.layers) - 1)]
  if what == "add" then
    append_list(fxe.layers, fresh_layer(free_layer("Layer")))
    fxe_at = len_of(fxe.layers) - 1
  elif what == "double" then
    var c = fresh_layer(free_layer(l.name))
    c.v = fx_copy(l.v)
    insert_at(fxe.layers, fxe_at + 1, c)
    fxe_at = fxe_at + 1
  elif what == "delete" then
    if len_of(fxe.layers) > 1 then
      remove_at(fxe.layers, fxe_at)
      fxe_at = clamp(fxe_at, 0, len_of(fxe.layers) - 1)
    else
      say("An effect needs at least one layer.")
    end
  elif what == "up" and fxe_at > 0 then
    fxe.layers[fxe_at] = fxe.layers[fxe_at - 1]
    fxe.layers[fxe_at - 1] = l
    fxe_at = fxe_at - 1
  elif what == "down" and fxe_at < len_of(fxe.layers) - 1 then
    fxe.layers[fxe_at] = fxe.layers[fxe_at + 1]
    fxe.layers[fxe_at + 1] = l
    fxe_at = fxe_at + 1
  end
end
var LAYER_MENU = [["fx double", "Duplicate"], ["fx up", "Further Back"], ["fx down", "Further in Front"], ["-", ""], ["fx delete", "Delete"]]
fn fx_layers(x, y, w, h) then
  fill(C_HEAD, x, y, w, 24)
  bold("Layers", x + 10, y + 17, C_WHITE)
  if icon_button("plus", x + w - 26, y + 2, 22, 20, false, "Add a layer") then
    fx_action("add")
  end
  y = y + 26
  for i in range(0, len_of(fxe.layers)) then
    var l = fxe.layers[i]
    if fxe_at == i then
      fill(C_SELECT, x, y, w, 24)
    elif over(x, y, w, 24) then
      fill(C_ROW, x, y, w, 24)
    end
    var was = l.on
    l.on = 0 + (ui_check(l.on, x + 8, y + 5) == true)
    label(fit(l.name, w - 80), x + 31, y + 16, [C_DIM, C_TEXT][l.on])
    label(to_string(l.count), x + w - 10 - text_width(f_ui, to_string(l.count)), y + 16, C_DIM)
    if over(x, y, w, 24) then
      hint("layer " + l.name, "How many particles there are at a time stands on the right")
      if (clicked[1] or clicked[3]) and l.on == was then
        if fxe_at != i then
          fxe_top = 0.0
        end
        fxe_at = i
        if clicked[3] then
          open_menu("action", LAYER_MENU, mouse_x, mouse_y, 150)
        end
      end
    end
    y = y + 24
  end
  if len_of(fxe.layers) > 1 then
    fxe_solo = ui_check(fxe_solo, x + 8, y + 10)
    label("Show only this one", x + 31, y + 21, C_DIM)
  end
end
fn fx_applies(l, name) then      # values that would do nothing are not shown
  if name == "life_vary" or name == "speed_vary" or name == "size_vary" then
    return 1
  elif name == "area" then
    return l.v[7] != "point"
  elif name == "angle" then
    return l.v[7] == "cone"
  elif name == "bounce" then
    return l.v[21] == "bounce"
  elif contains(["own", "columns", "rows"], name) then
    return l.v[23] == "own"
  elif name == "random_cell" then
    return l.v[23] == "own" and l.v[25] * l.v[26] > 1
  elif name == "swirl_size" then
    return l.v[17] > 0
  elif name == "time" then
    return l.v[4] != true or l.v[1] > 0
  elif name == "turned" or name == "spin" then
    return l.v[31] == 0 or l.v[32] == true
  end
  return 1
end
fn fx_values(x, y, w, h) then
  var l = fxe.layers[fxe_at]
  if over(x, y, w, h) then
    fxe_top = fxe_top - wheel * 40
  end
  var inner = w - BAR_W
  window_clip(x, y, inner, h)
  ins_x = x
  ins_w = inner
  ins_y = y - fxe_top
  ins_y = ins_y + 4
  var q = row("Name", "")
  var name = trim(ui_text("fx name", l.name, q[0], q[1], q[2], 19))
  if name != l.name and name != "" then
    l.name = join(split_string(name, "\t"), " ")
  end
  ins_y = ins_y + 4
  var icons = [["Birth", "plus"], ["Place", "move"], ["Motion", "arrow"], ["Collision", "box"], ["Look", "eye"], ["Color", "drop"]]
  for page in icons then
    if card(page[0], page[1], null, null, "") then
      for i in range(0, len_of(FX_PROPS)) then
        var p = FX_PROPS[i]
        if p[1] == page[0] and fx_applies(l, p[0]) then
          fx_row(l, i, p)
        end
      end
      ins_y = ins_y + 5
    end
  end
  window_unclip()
  var full = ins_y + fxe_top - y + 10
  fxe_top = clamp(fxe_top, 0, clamp(full - h, 0, 99999))
  fxe_top = scrollbar("fx bar", x + inner, y, h, full, fxe_top)
end
fn fx_row(l, i, p) then
  var id = "fx " + p[0]
  var kind = p[3]
  if kind == "curve" then
    var q = row(p[2], p[6])
    if ui_curve(id, l.v[i], [4.0, 1.0][p[0] == "clear"], q[0], q[1], q[2], 62) then
      l.stale = true
    end
    ins_y = ins_y + 44
  elif kind == "colors" then
    var q = row(p[2], p[6])
    if ui_ramp(id, l.v[i], q[0] + 6, q[1], q[2] - 12, 18) then
      l.stale = true
    end
    ins_y = ins_y + 13
    q = row("Chosen Color", "")
    var k = l.v[i][ramp_pick[1]]
    var c = ui_color(id + " " + to_string(ramp_pick[1]), k[1], q[0], q[1], q[2], 19)
    if c[0] != k[1][0] or c[1] != k[1][1] or c[2] != k[1][2] then
      k[1] = [c[0], c[1], c[2]]
      l.stale = true
    end
  else
    # the same fields as in the Inspector, they work with words
    var now = ""
    if kind == "bool" then
      now = ["false", "true"][l.v[i] == true]
    elif kind == "vector" then
      now = num(l.v[i][0]) + "," + num(l.v[i][1]) + "," + num(l.v[i][2])
    elif kind == "choice" or kind == "texture" then
      now = l.v[i]
    else
      now = num(l.v[i])
    end
    var usual = "1.0"
    if contains(["burst", "rate", "columns", "rows", "orbit", "spin"], p[0]) then
      usual = "1"
    end
    var new = value_row(id, p[2], kind, now, usual, p[6], p[5])
    if new != now then
      if kind == "bool" then
        l.v[i] = new == "true"
      elif kind == "vector" then
        l.v[i] = read_numbers(new)
      elif kind == "choice" or kind == "texture" then
        l.v[i] = new
      else
        var v = to_float(new)
        if not contains(["gravity", "orbit", "pull", "spin", "speed"], p[0]) then
          v = clamp(v, 0, 100000)
        end
        l.v[i] = v
      end
      l.stale = true
    end
  end
end
fn fx_picture(x, y, w, h, dt) then
  if over(x, y, w, h) then
    if clicked[1] then
      fxe_drag = "turn"
    elif clicked[2] or clicked[3] then
      fxe_drag = "lift"
    end
    if wheel != 0 then
      fxe_far = clamp(fxe_far * (1 - 0.12 * clamp(wheel, -4, 4)), 0.5, 80)
    end
  end
  if not button[1] and not button[2] and not button[3] then
    fxe_drag = ""
  end
  if fxe_drag == "turn" then
    fxe_turn = fxe_turn - look_x * 0.4
    fxe_high = clamp(fxe_high + look_y * 0.4, -10, 89)
  elif fxe_drag == "lift" then
    fxe_mid = clamp(fxe_mid + look_y * fxe_far * 1.2 / h, -20, 40)
  end
  if len_of(fxe_studio) == 0 then
    var f = studio_thing("box", 0, -0.25, 0, 60, 0.5, 60)
    f.r = 0.30
    f.g = 0.31
    f.b = 0.33
    fxe_studio = [f]
    if fxe_floor then
      add_part(f, "box_collider")
      var a = studio_thing("box", 1.9, 0.4, -0.6, 0.8, 0.8, 0.8)
      a.ry = 25.0
      add_part(a, "box_collider")
      append_list(fxe_studio, a)
      a = studio_thing("ball", -1.7, 0.5, 0.5, 1, 1, 1)
      add_part(a, "ball_collider")
      append_list(fxe_studio, a)
    end
  end
  if fxe_run == null then
    fxe_run = FxRun()
    fxe_run.fx = fxe
    fxe_wait = 0.0
  end
  # where it plays: what falls from above starts above
  var high = 0.15
  for l in fxe.layers then
    if l.v[7] == "box" and l.v[15][1] < -0.5 then
      high = clamp(abs(l.v[15][1]) * l.v[2] * 0.6, high, 12)
    end
  end
  fxe_run.y = high
  fxe_run.solid_at = [fxe_run.solid_at, -10.0][fxe_run.solids == 0]
  if fxe_play then
    lively = true
    fx_move(fxe_run, clamp(dt, 0, 0.05))
    if fxe_run.done then
      fxe_wait = fxe_wait + dt
      if fxe_wait > 0.5 then
        fxe_wait = 0.0
        fx_again(fxe_run)
      end
    end
  elif len_of(fxe_run.path) == 0 then
    fx_move(fxe_run, 0.0)
  end
  var m = axes(0 - fxe_high, fxe_turn, 0)
  view_eye.rx = 0 - fxe_high
  view_eye.ry = fxe_turn
  view_eye.x = m[2][0] * fxe_far
  view_eye.y = clamp(fxe_mid + m[2][1] * fxe_far, 0.1, 1000)
  view_eye.z = m[2][2] * fxe_far
  var keep = [things, world, wireframe, REACH, fx_runs, GI_MODE]
  var on = []
  if fxe_solo then
    for i in range(0, len_of(fxe.layers)) then
      append_list(on, fxe.layers[i].on)
      fxe.layers[i].on = 0 + (i == fxe_at)
    end
  end
  things = fxe_studio
  world = studio_world
  wireframe = false
  GI_MODE = "off"
  REACH = clamp(fxe_far * 2.5, 2, 400)
  world.sun_turn = 30.0
  world.sun_height = 50.0
  world.sun = [0.9, 0.12][fxe_dark]
  world.ambient = [0.6, 0.25][fxe_dark]
  world.r = [0.62, 0.05][fxe_dark]
  world.g = [0.74, 0.06][fxe_dark]
  world.b = [0.88, 0.09][fxe_dark]
  world.fog = 0.0
  world.bloom = 0.35
  fx_runs = [fxe_run]
  var k = win_w / (ui_w + 0.0)
  draw_scene(view_eye, to_int(x * k), to_int((ui_h - y - h) * k), to_int(w * k), to_int(h * k))
  things = keep[0]
  world = keep[1]
  wireframe = keep[2]
  REACH = keep[3]
  fx_runs = keep[4]
  GI_MODE = keep[5]
  studio_world.sun = 1.0
  for i in range(0, len_of(on)) then
    fxe.layers[i].on = on[i]
  end
  unclip()
  begin_2d()
  label(to_string(fx_drawn) + " particles, " + num(round_to(fxe_run.clock, 0.1)) + " s", x + 12, y + 20, C_OVER)
end
