# The terrain editor: brushes in the Scene view, and the cards of a terrain in the Inspector. The ground itself is in land.arc.
import "./profiler_panel.arc"

var LAND_TOOLS = [["raise", "Raise", "up_hill"], ["lower", "Lower", "down_hill"], ["smooth", "Smooth", "wave"], ["flat", "Flatten", "level"], ["paint", "Paint", "brush"], ["grass", "Grass", "blades"], ["plant", "Plants", "tree"], ["erase", "Erase", "close"]]
var land_brush = ""              # the tool in hand, "" = none
var brush_size = 6.0             # metres from its middle to the edge
var brush_power = 0.5
var brush_layer = 1
var brush_grass = 1
var brush_many = 0.7             # how dense grass and plants get
var brush_plants = ["oak"]
var brush_at = null              # where it is now, in metres from the middle of the terrain
var brush_level = null           # the height Flatten was started at
var brush_works = false          # a stroke is being drawn
var land_grows = true            # ready landscapes come with plants

# ---- undo and saving: every state of a terrain is one text ----
fn lands_here() then
  var out = []
  for m in models_ready then
    if m.land != null then
      append_list(out, m.land)
    end
    if m.own != null then        # shapes and tilemaps are kept the same way
      append_list(out, m.own)
    end
  end
  return out
end
fn keep_land(l) then             # after a change
  append_list(land_texts, own_text(l))
  l.state = len_of(land_texts)
end
fn first_state(l) then           # before the first change
  if l.state == 0 then
    keep_land(l)
    l.saved = l.state
    if snapshot != null then     # undo leads back to here
      snapshot[2][4] = land_states()
    end
  end
end
fn land_states() then            # [name, state, ...] for undo
  var out = []
  for l in lands_here() then
    if l.state > 0 then
      append_list(out, l.name)
      append_list(out, l.state)
    end
  end
  return out
end
fn lands_changed(a, b) then      # a terrain that was only now touched for the first time counts too
  for i in range(0, to_int(len_of(b) / 2)) then
    for k in range(0, to_int(len_of(a) / 2)) then
      if a[k * 2] == b[i * 2] and a[k * 2 + 1] != b[i * 2 + 1] then
        return 1
      end
    end
  end
  return 0
end
fn put_lands(list) then
  for l in lands_here() then
    for i in range(0, to_int(len_of(list) / 2)) then
      if list[i * 2] == l.name and list[i * 2 + 1] != l.state then
        own_read(l, land_texts[list[i * 2 + 1] - 1])
        l.state = list[i * 2 + 1]
      end
    end
  end
end
fn lands_unsaved() then
  for l in lands_here() then
    if l.state != l.saved then
      return 1
    end
  end
  return 0
end
fn save_lands() then
  for l in lands_here() then
    if l.state != l.saved then
      write_text(asset_file("models", l.name), land_texts[l.state - 1])
      l.saved = l.state
    end
  end
end

# ---- the brushes ----
fn touch_rows(l, a, b) then
  a = clamp(a, 0, l.n)
  b = clamp(b, 0, l.n)
  if l.stale == null then
    l.stale = [a, b]
  else
    l.stale = [clamp(l.stale[0], 0, a), clamp(l.stale[1], b, l.n)]
  end
end
# One moment of a brush at x, z (metres from the middle of the terrain t).
fn use_brush(t, l, what, x, z, dt) then
  var n = l.n
  var cx = t.sx / n
  var cz = t.sz / n
  var mx = (x / t.sx + 0.5) * n
  var mz = (z / t.sz + 0.5) * n
  var i0 = to_int(clamp(mx - brush_size / cx, 0, n))
  var i1 = to_int(clamp(mx + brush_size / cx + 1, 0, n))
  var k0 = to_int(clamp(mz - brush_size / cz, 0, n))
  var k1 = to_int(clamp(mz + brush_size / cz + 1, 0, n))
  var h = l.high
  var wide = n + 1
  if what == "plant" then
    grow_plants(t, l, x, z, dt)
    return 0
  end
  if what == "erase" then
    var left = []
    for p in l.plants then
      if ((p[1] - 0.5) * t.sx - x) ^ 2 + ((p[2] - 0.5) * t.sz - z) ^ 2 > brush_size ^ 2 then
        append_list(left, p)
      end
    end
    if len_of(left) != len_of(l.plants) then
      l.plants = left
      l.plants_stale = true
    end
  end
  if what == "grass" or what == "erase" then
    for k in range(k0, clamp(k1, 0, n)) then
      for i in range(i0, clamp(i1, 0, n)) then
        var d = (((i + 0.5 - mx) * cx) ^ 2 + ((k + 0.5 - mz) * cz) ^ 2) ^ 0.5 / brush_size
        if d < 1 then
          if what == "erase" then
            l.grass[k * n + i] = 0
          else
            var many = clamp(to_int(brush_many * 9 * clamp(1.6 - d * 1.2, 0, 1) + random_part() * 0.9), 1, 9)
            var now = l.grass[k * n + i]
            if to_int(now / 10) == brush_grass then
              many = clamp(many, now - brush_grass * 10, 9)
            end
            l.grass[k * n + i] = brush_grass * 10 + many
          end
        end
      end
    end
    touch_rows(l, k0, k1)
    return 0
  end
  var push = brush_power * dt * 14 / t.sy
  var soft = clamp(brush_power * dt * 12, 0, 1)
  var before = null
  if what == "smooth" then
    before = copy_list(h)
  end
  for k in range(k0, k1 + 1) then
    for i in range(i0, i1 + 1) then
      var d = ((i - mx) * cx) ^ 2 + ((k - mz) * cz) ^ 2
      d = d / (brush_size * brush_size)
      if d < 1 then
        var w = (1 - d) * (1 - d)
        var at = k * wide + i
        if what == "raise" then
          h[at] = clamp(h[at] + push * w, 0.0, 1.0)
        elif what == "lower" then
          h[at] = clamp(h[at] - push * w, 0.0, 1.0)
        elif what == "flat" then
          h[at] = h[at] + (brush_level - h[at]) * clamp(soft * w * 2, 0, 1)
        elif what == "smooth" then
          var a = before[k * wide + clamp(i - 1, 0, n)] + before[k * wide + clamp(i + 1, 0, n)] + before[clamp(k - 1, 0, n) * wide + i] + before[clamp(k + 1, 0, n) * wide + i]
          h[at] = h[at] + (a / 4 - h[at]) * clamp(soft * w * 3, 0, 1)
        else                         # paint: this layer gets more, the others less
          var s = clamp(soft * w * 1.6, 0, 1)
          for q in [0, 1, 2, 3] then
            var row = l.paint[q]
            row[at] = row[at] + ((q + 1 == brush_layer) - row[at]) * s
          end
        end
      end
    end
  end
  touch_rows(l, k0, k1)
end
var PLANT_ROOM = [["tree", 2.6], ["bush", 1.1], ["stone", 1.3]]
fn room_for(kind) then           # metres a plant wants for itself
  var f = plant_facts(kind)
  for r in PLANT_ROOM then
    if r[0] == f[2] then
      return r[1]
    end
  end
  return 1.0
end
fn put_plant(t, l, kind, x, z) then
  var f = plant_facts(kind)
  append_list(l.plants, [kind, x / t.sx + 0.5, z / t.sz + 0.5, f[5] + random_part() * (f[6] - f[5]), random_part()])
  l.plants_stale = true
end
fn grow_plants(t, l, x, z, dt) then
  if len_of(brush_plants) == 0 then
    return 0
  end
  var tries = to_int(clamp(brush_size * brush_size * 3 * dt * 6 * brush_many + random_part(), 0, 60))
  for i in range(0, tries) then
    var a = random_part() * 2 * PI
    var r = random_part() ^ 0.5 * brush_size
    var px = x + cos(a) * r
    var pz = z + sin(a) * r
    var kind = brush_plants[clamp(to_int(random_part() * len_of(brush_plants)), 0, len_of(brush_plants) - 1)]
    if abs(px) < t.sx / 2 and abs(pz) < t.sz / 2 then
      var room = room_for(kind) * (1.9 - brush_many)
      var free = true
      for p in l.plants then
        if ((p[1] - 0.5) * t.sx - px) ^ 2 + ((p[2] - 0.5) * t.sz - pz) ^ 2 < room * room then
          free = false
          break
        end
      end
      if free then
        put_plant(t, l, kind, px, pz)
      end
    end
  end
end
# Called by the Scene view before anything else gets the mouse. Gives true when the brush keeps it.
fn brush_scene(m, t, inside, dt) then
  var l = land_of(t)
  brush_at = null
  if l == null then
    land_brush = ""
    brush_works = false
    return false
  end
  lively = true                              # its plants move in the wind while it is selected
  scene_time = scene_time + dt
  if land_brush == "" then
    return false
  end
  if was_hit(fresh, "esc") and focus == "" then
    land_brush = ""
    return false
  end
  if inside and held[352] and wheel != 0 then           # Ctrl and the wheel change its size
    brush_size = clamp(brush_size * (1 + 0.12 * clamp(wheel, -3, 3)), 0.5, 60)
    wheel = 0
  end
  if inside or brush_works then
    var a = axes(t.rx, t.ry, t.rz)
    var d = mouse_ray(m)
    var o = [cam.x - t.x, cam.y - t.y, cam.z - t.z]
    o = [dot(o, a[0]), dot(o, a[1]), dot(o, a[2])]
    d = unit_of([dot(d, a[0]), dot(d, a[1]), dot(d, a[2])])
    var far = land_ray(l, o[0], o[1], o[2], d[0], d[1], d[2], 2000.0, t.sx, t.sy, t.sz)
    if far > 0 then
      brush_at = [o[0] + d[0] * far, o[2] + d[2] * far]
    end
  end
  if inside and clicked[1] and not held[354] and steer == "" and brush_at != null then
    brush_works = true
    first_state(l)
    brush_level = land_high(l, brush_at[0], brush_at[1], t.sx, t.sy, t.sz) / t.sy + 0.5
  end
  if brush_works then
    if not button[1] then
      brush_works = false
      keep_land(l)
    elif brush_at != null then
      var what = land_brush
      if held[353] then                                 # Shift does the opposite
        what = ["lower", "raise", "smooth", "flat", "paint", "erase", "erase", "erase"][brush_index(land_brush)]
      end
      var layer = brush_layer
      if held[353] then
        brush_layer = 0
      end
      use_brush(t, l, what, brush_at[0], brush_at[1], clamp(dt, 0.001, 0.05))
      brush_layer = layer
    end
  end
  return true
end
fn brush_index(name) then
  for i in range(0, len_of(LAND_TOOLS)) then
    if LAND_TOOLS[i][0] == name then
      return i
    end
  end
  return 0
end
fn draw_brush(t) then            # a ring that lies on the hills
  var l = land_of(t)
  if l == null or brush_at == null or land_brush == "" then
    return 0
  end
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 2929)
  push()
  place_thing(t)
  for ring in [[1.0, 0.95, 2.2], [0.5, 0.4, 1.2]] then
    ink([1, 1, 1], ring[1])
    call(gl, "glLineWidth", SIG_F, [ring[2] * win_w / (ui_w + 0.0)])
    begin_shape(2)
    for i in range(0, 64) then
      var x = brush_at[0] + cos(i * PI / 32) * brush_size * ring[0]
      var z = brush_at[1] + sin(i * PI / 32) * brush_size * ring[0]
      x = clamp(x, 0 - t.sx / 2, t.sx / 2)
      z = clamp(z, 0 - t.sz / 2, t.sz / 2)
      vertex(x, land_high(l, x, z, t.sx, t.sy, t.sz) + 0.05, z)
    end
    end_shape()
  end
  pop()
  gl_i("glEnable", 2929)
end

# ---- ready landscapes ----
var noise_table = []
fn noise_flat(x, z) then         # soft hills from -1 to 1
  var i = floor(x)
  var k = floor(z)
  var a = x - i
  var b = z - k
  a = a * a * (3 - 2 * a)
  b = b * b * (3 - 2 * b)
  var at = i * 57 + k * 131 + 100000
  at = at - to_int(at / 2048) * 2048
  var p = noise_table[at]
  var q = noise_table[at + 57]
  var r = noise_table[at + 131]
  var s = noise_table[at + 188]
  return p + (q - p) * a + (r - p + (s - r - q + p) * a) * b
end
fn hilly(x, z, rounds) then
  var sum = 0.0
  var w = 0.5
  for i in range(0, rounds) then
    sum = sum + noise_flat(x, z) * w
    x = x * 2.03 + 7.7
    z = z * 2.03 + 3.1
    w = w * 0.5
  end
  return sum
end
fn soft_step(a, b, x) then
  x = clamp((x - a) / (b - a + 0.0), 0, 1)
  return x * x * (3 - 2 * x)
end
# Every press gives another one. The middle stays quite flat, so there is a place to begin.
fn make_landscape(t, l, kind) then
  first_state(l)
  noise_table = []
  for i in range(0, 2048) then
    append_list(noise_table, random_part() * 2 - 1)
  end
  for i in range(0, 252) then      # the end leads back to the beginning
    append_list(noise_table, noise_table[i])
  end
  var n = l.n
  var wide = n + 1
  var shift = random_part() * 50
  var room = t.sx / 24.0         # about one hill every 24 metres
  l.plants = []
  l.plants_stale = true
  l.slope = [0.32, 0.0][kind == "Dunes"]
  for k in range(0, wide) then
    for i in range(0, wide) then
      var x = i / (n + 0.0)
      var z = k / (n + 0.0)
      var out = ((x - 0.5) ^ 2 + (z - 0.5) ^ 2) ^ 0.5 * 2
      var calm = soft_step(0.04, 0.34, out)
      var h = 0.25
      var u = x * room + shift
      var v = z * room + shift
      var sand = 0.0
      var snow = 0.0
      if kind == "Hills" then
        h = 0.25 + (hilly(u, v, 4) * 0.42 + 0.05) * (0.15 + 0.85 * calm)
      elif kind == "Mountains" then
        var ridge = 1 - abs(hilly(u * 0.55, v * 0.55, 5)) * 1.9
        h = 0.18 + ridge * ridge * 0.62 * calm + hilly(u * 1.7, v * 1.7, 3) * 0.05
        snow = soft_step(0.60, 0.70, h + hilly(u * 3, v * 3, 2) * 0.08)
      elif kind == "Island" then
        h = 0.25 + (0.10 + hilly(u, v, 4) * 0.34 * (0.3 + 0.7 * calm)) * soft_step(1.0, 0.45, out + hilly(u * 0.7, v * 0.7, 2) * 0.3) - 0.10 * soft_step(0.55, 0.95, out)
        sand = 1 - soft_step(0.262, 0.30, h)
      elif kind == "Dunes" then
        var wave = u * 1.1 + hilly(u * 0.5, v * 0.5, 2) * 2.2
        wave = wave - floor(wave)
        h = 0.22 + (wave * soft_step(1.0, 0.72, wave) * 0.16 + hilly(u * 0.4, v * 0.4, 3) * 0.2) * (0.3 + 0.7 * calm)
        sand = 1.0
      end
      var at = k * wide + i
      l.high[at] = clamp(h, 0.0, 1.0)
      l.paint[0][at] = 0.0
      l.paint[1][at] = sand + 0.0
      l.paint[2][at] = clamp(hilly(u * 1.9 + 9, v * 1.9, 3) * 2.2 - 0.55, 0, 0.85) * (sand == 0 and kind != "Flat")
      l.paint[3][at] = snow + 0.0
    end
  end
  for i in range(0, n * n) then
    l.grass[i] = 0
  end
  if land_grows and kind != "Flat" then
    grow_all(t, l, kind)
  end
  l.stale = [0, n]
  keep_land(l)
end
# Grass wherever the first layer shows, woods in patches, stones everywhere a few.
fn grow_all(t, l, kind) then
  var n = l.n
  var wide = n + 1
  for k in range(0, n) then
    for i in range(0, n) then
      var at = k * wide + i
      var green = 1 - l.paint[0][at] - l.paint[1][at] - l.paint[2][at] - l.paint[3][at]
      var steep = ((l.high[at + 1] - l.high[at]) ^ 2 + (l.high[at + wide] - l.high[at]) ^ 2) ^ 0.5 * t.sy * n / t.sx
      if green > 0.45 and steep < 0.85 then
        var meadow = noise_flat(i * 0.11 + 5, k * 0.11) > 0.25
        l.grass[k * n + i] = 10 + 10 * meadow + clamp(to_int(green * 8 + random_part() * 2 - steep * 4), 1, 9)
      end
    end
  end
  var kinds = [["oak", "birch", "bush", "flower_bush"], ["pine", "pine", "pine", "dead_tree"], ["palm", "palm", "bush", "flower_bush"], ["dead_tree", "bush", "stone", "boulder"]][index_in(["Hills", "Mountains", "Island", "Dunes"], kind)]
  var area = t.sx * t.sz
  for i in range(0, to_int(clamp(area / 9.0, 50, 9000))) then
    var x = (random_part() - 0.5) * t.sx * 0.98
    var z = (random_part() - 0.5) * t.sz * 0.98
    var h = land_high(l, x, z, t.sx, t.sy, t.sz) / t.sy + 0.5
    var steep = (slope_x * slope_x + slope_z * slope_z) ^ 0.5
    var wood = noise_flat(x * 0.07 + 40, z * 0.07 + 40)
    var what = kinds[to_int(random_part() * 3.99)]
    if random_part() < 0.10 then
      what = ["stone", "boulder"][random_part() < 0.35]
    end
    var tree = plant_facts(what)[2] == "tree"
    var ok = steep < [0.9, 0.75][tree] and x * x + z * z > 49
    if tree then
      ok = ok and wood > [0.12, -0.1][kind == "Mountains"] and h < 0.62
    else
      ok = ok and random_part() < [0.35, 0.08][kind == "Dunes"]
    end
    if kind == "Island" and h < 0.262 then
      ok = false
    end
    if kind == "Dunes" and tree and random_part() > 0.06 then
      ok = false
    end
    if ok then
      var room = room_for(what) * 1.15
      for p in l.plants then
        if ((p[1] - 0.5) * t.sx - x) ^ 2 + ((p[2] - 0.5) * t.sz - z) ^ 2 < room * room then
          ok = false
          break
        end
      end
    end
    if ok then
      put_plant(t, l, what, x, z)
    end
  end
end
fn resize_land(l, n) then        # the same hills with more or fewer squares
  first_state(l)
  var old = l.n
  var out = fresh_land(n, 0.0)
  for k in range(0, n + 1) then
    for i in range(0, n + 1) then
      var a = i * old / (n + 0.0)
      var b = k * old / (n + 0.0)
      var p = clamp(to_int(a), 0, old - 1)
      var q = clamp(to_int(b), 0, old - 1)
      a = a - p
      b = b - q
      var at = q * (old + 1) + p
      for row in [[l.high, out.high], [l.paint[0], out.paint[0]], [l.paint[1], out.paint[1]], [l.paint[2], out.paint[2]], [l.paint[3], out.paint[3]]] then
        var h = row[0]
        var top = h[at] + (h[at + 1] - h[at]) * a
        var low = h[at + old + 1] + (h[at + old + 2] - h[at + old + 1]) * a
        row[1][k * (n + 1) + i] = top + (low - top) * b
      end
      if i < n and k < n then
        out.grass[k * n + i] = l.grass[clamp(to_int((k + 0.5) * old / n), 0, old - 1) * old + clamp(to_int((i + 0.5) * old / n), 0, old - 1)]
      end
    end
  end
  l.n = n
  l.high = out.high
  l.paint = out.paint
  l.grass = out.grass
  l.stale = [0, n]
  l.plants_stale = true
  keep_land(l)
end
fn true_height(l) then           # for a terrain from before 1.8, see Land.exact
  first_state(l)
  l.exact = true
  l.stale = [0, l.n]
  l.plants_stale = true
  keep_land(l)
end
fn new_terrain() then
  var name = "terrain"
  var k = 1
  while exists(asset_file("models", name + ".land")) then
    k = k + 1
    name = "terrain_" + to_string(k)
  end
  var l = fresh_land(128, 0.25)
  l.name = name + ".land"
  write_text(asset_file("models", name + ".land"), land_text(l))
  refresh_files()
  var t = new_thing(free_name("Terrain"), name + ".land")
  t.sx = 100.0
  t.sy = 30.0
  t.sz = 100.0
  t.y = 7.5                          # so that the flat ground is at 0
  t.r = 1.0
  t.g = 1.0
  t.b = 1.0
  add_part(t, "terrain_collider")
  link_things()
  sel = t.id
  also = []
  show_tab("Inspector")
  show_tab("Scene")
  land_brush = "raise"
  say("A terrain of 100 x 100 metres. Pull hills up with the left mouse button, or press a Ready Landscape in the Inspector.")
  return t
end

# ---- the cards in the Inspector ----
fn brush_button(b, x, y, w, h) then
  var on = land_brush == b[0]
  plate(C_LINE, x, y, w, h + 1)
  plate([C_BUTTON, C_ON][on], x, y, w, h)
  icon(b[2], x + w / 2 - 8, y + 5, 16, C_WHITE)
  var words = fit(b[1], w - 4)
  label(words, x + (w - text_width(f_ui, words)) / 2, y + h - 7, C_TEXT)
  return over(x, y, w, h) and clicked[1]
end
fn toggle_plate(words, on, x, y, w) then
  plate(C_LINE, x, y, w, 21)
  plate([C_BUTTON, C_ON][on], x, y, w, 20)
  label(fit(words, w - 8), x + 6, y + 14, [C_TEXT, C_WHITE][on])
  return over(x, y, w, 20) and clicked[1]
end
fn terrain_cards(t) then
  var l = land_of(t)
  if card("Terrain", "hill", null, null, "Choose a brush, then draw in the Scene. Shift does the opposite. Ctrl and the mouse wheel change the size.") then
    var w = floor((ins_w - 30) / 4)
    for i in range(0, 8) then
      var row_n = to_int(i / 4)
      if brush_button(LAND_TOOLS[i], ins_x + 12 + (i - row_n * 4) * (w + 2), ins_y + row_n * 44, w, 41) then
        land_brush = [LAND_TOOLS[i][0], ""][land_brush == LAND_TOOLS[i][0]]
        show_tab("Scene")
      end
    end
    ins_y = ins_y + 94
    if land_brush == "" then
      ins_y = ins_y + 4 + paragraph("Without a brush the mouse selects and moves objects as usual.", ins_x + 14, ins_y, ins_w - 28, C_DIM)
    else
      var p = row("Brush Size", "Metres from the middle to the edge.")
      brush_size = clamp(ui_slider("brush size", brush_size, 0.5, 40, p[0], p[1], p[2], 19), 0.5, 60)
      if contains(["raise", "lower", "smooth", "flat", "paint"], land_brush) then
        p = row("Strength", "")
        brush_power = clamp(ui_slider("brush power", brush_power, 0.02, 1, p[0], p[1], p[2], 19), 0.02, 3)
      elif land_brush != "erase" then
        p = row("How Many", "")
        brush_many = clamp(ui_slider("brush many", brush_many, 0.1, 1, p[0], p[1], p[2], 19), 0.1, 1)
      end
      if land_brush == "paint" then
        for i in range(0, 5) then
          var y = ins_y
          if toggle_plate("", brush_layer == i, ins_x + 14, y, floor(ins_w * 0.38) - 20) then
            brush_layer = i
          end
          fill(l.colors[i], ins_x + 18, y + 4, 24, 12)
          label(LAND_LAYERS[i], ins_x + 50, y + 14, C_TEXT)
          var c = ui_color("land color " + to_string(i), l.colors[i], ins_x + floor(ins_w * 0.38), y, floor(ins_w * 0.62) - 12, 19)
          change_land_color(l, i, c)
          ins_y = ins_y + 24
        end
      elif land_brush == "grass" then
        var gw = floor((ins_w - 30) / 4)
        for i in range(0, 4) then
          if toggle_plate(LAND_GRASS[i], brush_grass == i + 1, ins_x + 12 + i * (gw + 2), ins_y, gw) then
            brush_grass = i + 1
          end
        end
        ins_y = ins_y + 27
      elif land_brush == "plant" then
        var gw = floor((ins_w - 28) / 3)
        for i in range(0, len_of(LAND_PLANTS)) then
          var f = LAND_PLANTS[i]
          var down = to_int(i / 3)
          var on = contains(brush_plants, f[0])
          if toggle_plate(f[1], on, ins_x + 12 + (i - down * 3) * (gw + 2), ins_y + down * 23, gw) then
            if on then
              brush_plants = without(brush_plants, f[0])
            else
              append_list(brush_plants, f[0])
            end
          end
        end
        ins_y = ins_y + 23 * 4 + 4
        ins_y = ins_y + 4 + paragraph("Choose several to mix them.", ins_x + 14, ins_y, ins_w - 28, C_DIM)
      end
    end
  end
  if card("Ready Landscapes", "globe", null, null, "Makes a whole landscape. Press again for another one. Undo brings the old one back.") then
    var gw = floor((ins_w - 28) / 3)
    var i = 0
    for kind in ["Hills", "Mountains", "Island", "Dunes", "Flat"] then
      var down = to_int(i / 3)
      if ui_button(kind, ins_x + 12 + (i - down * 3) * (gw + 2), ins_y + down * 25, gw, 22) then
        make_landscape(t, l, kind)
      end
      i = i + 1
    end
    if ui_button("Add Water", ins_x + 12 + 2 * (gw + 2), ins_y + 25, gw, 22) then
      add_lake(t)
    end
    ins_y = ins_y + 54
    var p = row("With Plants", "")
    land_grows = ui_check(land_grows, p[0], p[1] + 2)
  end
  if card("Terrain Settings", "gear", null, null, "") then
    var p = row("Squares", "How fine the ground is. More squares show smaller shapes and cost more.")
    var now = to_string(l.n)
    var new = ui_choice("land squares", now, now + " x " + now, [["64", "64 x 64"], ["128", "128 x 128"], ["256", "256 x 256"], ["512", "512 x 512"], ["1024", "1024 x 1024"]], p[0], p[1], p[2], 18)
    if new != now then
      resize_land(l, to_int(new))
    end
    p = row("Rock on Slopes", "Ground steeper than this shows rock by itself. 0 is never.")
    var v = clamp(ui_slider("land slope", l.slope, 0, 1, p[0], p[1], p[2], 19), 0, 1)
    p = row("Wind", "How much trees and grass sway.")
    var wind = clamp(ui_slider("land wind", l.wind, 0, 2, p[0], p[1], p[2], 19), 0, 5)
    p = row("Leaves", "Tints everything that grows: orange makes autumn.")
    var c = ui_color("land leaves", l.leaves, p[0], p[1], p[2], 19)
    if v != l.slope or wind != l.wind or c[0] != l.leaves[0] or c[1] != l.leaves[1] or c[2] != l.leaves[2] then
      first_state(l)
      l.slope = v + 0.0
      l.wind = wind + 0.0
      l.leaves = c
      l.waits = true
    end
    if not l.exact then
      if ui_button("Draw at True Height", ins_x + 18, ins_y + 3, ins_w - 30, 22) then
        true_height(l)
      end
      ins_y = ins_y + 28
      ins_y = ins_y + 4 + paragraph("This terrain is from an older Arcade, which drew the ground a little lower than things stand on it.", ins_x + 18, ins_y, ins_w - 30, C_DIM)
    end
    ins_y = ins_y + 4 + paragraph(to_string(len_of(l.plants)) + " trees, bushes and stones. The size of the ground is its Scale above.", ins_x + 18, ins_y, ins_w - 30, C_DIM)
  end
  if l.waits and not button[1] and color_id == "" and focus == "" then      # one undo step per change, not one per picture
    l.waits = false
    keep_land(l)
  end
end
fn change_land_color(l, i, c) then
  var was = l.colors[i]
  if c[0] != was[0] or c[1] != was[1] or c[2] != was[2] then
    first_state(l)
    l.colors[i] = c
    l.waits = true
  end
end
fn add_lake(t) then              # a sheet of water a little below the flat ground
  var w = new_thing(free_name("Water"), "box")
  w.look = "water"
  w.r = 0.25
  w.g = 0.55
  w.b = 0.65
  w.sx = t.sx + 0.0
  w.sz = t.sz + 0.0
  w.sy = 0.1
  w.x = t.x + 0.0
  w.z = t.z + 0.0
  w.y = t.y - t.sy * 0.25 - 0.35
  w.ry = t.ry + 0.0
  link_things()
  say("Added " + w.name + ". Move it up or down with the green arrow.")
end
