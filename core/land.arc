# Terrain: a ground with hills, paint, trees, stones and grass. It is a model like any other, kept as a .land file.
# The heights live in lists here and in a texture on the graphics card, which moves every corner by itself (shaders/land.glsl).
# So a brush only has to change a few numbers.

var LAND_LAYERS = ["Grass", "Rock", "Sand", "Earth", "Snow"]
var LAND_COLORS = [[0.34, 0.42, 0.20], [0.50, 0.48, 0.45], [0.80, 0.70, 0.50], [0.42, 0.31, 0.21], [0.93, 0.95, 0.98]]
# What grows: [name, words, group, radius of its collider in metres (0 = none), its height, smallest and largest size]
var LAND_PLANTS = [["oak", "Oak", "tree", 0.28, 3.0, 0.8, 1.35], ["birch", "Birch", "tree", 0.15, 3.0, 0.8, 1.25], ["pine", "Pine", "tree", 0.22, 3.0, 0.75, 1.5], ["palm", "Palm", "tree", 0.18, 4.0, 0.8, 1.2], ["dead_tree", "Dead Tree", "tree", 0.2, 3.0, 0.7, 1.2],
  ["bush", "Bush", "bush", 0, 0, 0.7, 1.4], ["flower_bush", "Flower Bush", "bush", 0, 0, 0.7, 1.2], ["mushroom", "Mushrooms", "bush", 0, 0, 0.7, 1.5],
  ["stone", "Stones", "stone", 0, 0, 0.5, 1.6], ["boulder", "Boulder", "stone", 0.75, 0, 0.6, 1.9]]
var LAND_GRASS = ["Grass", "Meadow", "Wheat", "Fern"]        # number 1 to 4 in the squares
var LAND_TILE = 16               # squares per tile, what is drawn at once
var LAND_MAX = 1000000.0         # heights are kept as whole numbers from 0 to this in the file

class Land
  var name = ""
  var n = 128                    # squares along each side
  var high = []                  # (n + 1) * (n + 1) heights from 0 to 1, row by row along x
  var paint = []                 # four lists like it: rock, sand, earth and snow, 0 to 1. The rest is grass
  var grass = []                 # n * n squares: 10 * kind + how much (0 to 9)
  var plants = []                # [kind, x, z, size, turn]: x and z from 0 to 1, turn from 0 to 1
  var colors = []
  var leaves = [1.0, 1.0, 1.0]
  var slope = 0.32               # rock shows where it is steeper than this. 0 = never
  var wind = 0.5
  var size = [100.0, 30.0, 100.0]
  # for the graphics card
  var tex = null                 # heights, paint, plants
  var stale = null               # rows that changed: [first, last]
  var plants_stale = true
  var groups = []                # [kind, tile, first plant, how many]
  var grown = []                 # which kinds of grass every tile has
  var saved = 0                  # the state that is in the file
  var waits = false              # changed in the Inspector while the mouse is still down
  var state = 0                  # number of the text in land_texts that belongs to it, for undo
end
var land_texts = []              # every state a terrain had since the editor was opened
var LAND_GRASS_FAR = 55.0        # metres. These come from the project settings
var LAND_GRASS_ON = 1
var LAND_WIND = 1.0

fn fresh_land(n, level) then
  var l = Land()
  l.n = n
  for i in range(0, (n + 1) * (n + 1)) then
    append_list(l.high, level)
  end
  for k in range(0, 4) then
    var row = []
    for i in range(0, (n + 1) * (n + 1)) then
      append_list(row, 0.0)
    end
    append_list(l.paint, row)
  end
  for i in range(0, n * n) then
    append_list(l.grass, 0)
  end
  for c in LAND_COLORS then
    append_list(l.colors, copy_list(c))
  end
  return l
end

# ---- the file: lines of words. Lists of numbers are written as whole numbers ----
fn number_row(list, times) then
  var out = []
  for v in list then
    append_list(out, to_string(to_int(v * times + 0.5)))
  end
  return join(out, " ")
end
fn color_row(c) then
  return num(c[0]) + " " + num(c[1]) + " " + num(c[2])
end
fn land_text(l) then
  var out = ["arcade-land 1", "squares " + to_string(l.n), "size " + color_row(l.size), "slope " + num(l.slope), "wind " + num(l.wind), "leaves " + color_row(l.leaves)]
  for i in range(0, 5) then
    append_list(out, "color " + to_string(i) + " " + color_row(l.colors[i]))
  end
  append_list(out, "heights " + number_row(l.high, LAND_MAX))
  for k in range(0, 4) then
    var used = false
    for v in l.paint[k] then
      if v > 0.004 then
        used = true
        break
      end
    end
    if used then
      append_list(out, "paint " + to_string(k) + " " + number_row(l.paint[k], 100))
    end
  end
  append_list(out, "grass " + number_row(l.grass, 1))
  for p in l.plants then
    append_list(out, "plant " + p[0] + " " + to_string(to_int(p[1] * 100000 + 0.5)) + " " + to_string(to_int(p[2] * 100000 + 0.5)) + " " + num(round_to(p[3], 0.01)) + " " + num(round_to(p[4], 0.01)))
  end
  return join(out, "\n") + "\n"
end
fn numbers_into(list, words, from, over_by) then
  var n = clamp(len_of(words) - from, 0, len_of(list))
  for i in range(0, n) then
    list[i] = to_int(words[i + from]) / over_by
  end
end
fn read_land(l, text) then       # fills l with what the text says
  var rows = split_string(text, "\n")
  if rows[0] != "arcade-land 1" then
    print(l.name + " is not a terrain of this version.")
    return null
  end
  var made = fresh_land(clamp(to_int(split_string(rows[1], " ")[1]), 16, 512), 0.25)
  l.n = made.n
  l.high = made.high
  l.paint = made.paint
  l.grass = made.grass
  l.colors = made.colors
  l.plants = []
  for row in rows then
    var w = split_string(row, " ")
    var what = w[0]
    if what == "plant" then
      if plant_facts(w[1]) != null then
        append_list(l.plants, [w[1], to_int(w[2]) / 100000.0, to_int(w[3]) / 100000.0, to_float(w[4]), to_float(w[5])])
      end
    elif what == "heights" then
      numbers_into(l.high, w, 1, LAND_MAX)
    elif what == "paint" then
      numbers_into(l.paint[to_int(w[1])], w, 2, 100.0)
    elif what == "grass" then
      for i in range(0, clamp(len_of(w) - 1, 0, len_of(l.grass))) then
        l.grass[i] = to_int(w[i + 1])
      end
    elif what == "size" then
      l.size = [clamp(to_float(w[1]), 0.01, 100000), clamp(to_float(w[2]), 0.01, 100000), clamp(to_float(w[3]), 0.01, 100000)]
    elif what == "slope" then
      l.slope = to_float(w[1])
    elif what == "wind" then
      l.wind = to_float(w[1])
    elif what == "leaves" then
      l.leaves = [to_float(w[1]), to_float(w[2]), to_float(w[3])]
    elif what == "color" then
      l.colors[to_int(w[1])] = [to_float(w[2]), to_float(w[3]), to_float(w[4])]
    end
  end
  l.stale = [0, l.n]
  l.plants_stale = true
  return l
end
fn load_land(name) then          # gives a Model like load_mesh
  var m = new_shape(name)
  end_list()
  var l = Land()
  l.name = name
  var good = false
  if exists(asset_file("models", name)) then
    try                                 # a damaged file shows as a flat terrain and stops nothing
      good = read_land(l, join(split_string(read_text(asset_file("models", name)), "\r"), "")) != null
    catch problem then
      print(name + " is damaged: " + problem)
    end
  else
    print("Terrain not found: " + name)
  end
  if not good then
    l = fresh_land(16, 0.25)
    l.name = name
    l.stale = [0, l.n]
  end
  m.land = l
  m.size = l.size
  m.tris = l.n * l.n * 2
  return m
end
fn land_of(t) then               # the Land a thing shows, or null
  if t == null then
    return null
  end
  if not ends_with(t.shape, ".land") then
    return null
  end
  return model_of(t.shape).land
end
fn plant_facts(kind) then
  for p in LAND_PLANTS then
    if p[0] == kind then
      return p
    end
  end
  return null
end

# ---- how high is the ground? ----
var slope_x = 0.0                # land_high leaves here how steep it is
var slope_z = 0.0
# x and z in metres from the middle of the terrain, sizes as they are in the scene. Gives metres above its middle.
fn land_high(l, x, z, sx, sy, sz) then
  var n = l.n
  var a = clamp((x / sx + 0.5) * n, 0.0, n - 0.0001)
  var b = clamp((z / sz + 0.5) * n, 0.0, n - 0.0001)
  var i = to_int(a)
  var k = to_int(b)
  a = a - i
  b = b - k
  var at = k * (n + 1) + i
  var h = l.high
  var p = h[at]
  var q = h[at + 1]
  var r = h[at + n + 1]
  var s = h[at + n + 2]
  var top = p + (q - p) * a
  var low = r + (s - r) * a
  slope_x = (q - p + (s - r - q + p) * b) * n / sx * sy
  slope_z = (low - top) * n / sz * sy
  return (top + (low - top) * b - 0.5) * sy
end
fn ground_under(x, z) then       # height of the terrain at a place of the world, or null when there is none
  for t in things then
    if t.on then
      if ends_with(t.shape, ".land") then
        var m = axes(0, t.ry, 0)                 # shortcut: a terrain may be turned around, but not tilted
        var dx = x - t.x
        var dz = z - t.z
        var lx = dx * m[0][0] + dz * m[0][2]
        var lz = dx * m[2][0] + dz * m[2][2]
        if abs(lx) <= t.sx / 2 and abs(lz) <= t.sz / 2 then
          return t.y + land_high(land_of(t), lx, lz, t.sx, t.sy, t.sz)
        end
      end
    end
  end
  return null
end
fn ground_height(x, z) then      # the same for scripts: 0 without a terrain
  var y = ground_under(x, z)
  if y == null then
    return 0.0
  end
  return y
end
# How far along a ray the ground is hit, or -1. Place and direction as seen from the terrain, in metres.
fn land_ray(l, x, y, z, dx, dy, dz, far, sx, sy, sz) then
  var near = 0.0
  for s in [[x, dx, sx / 2], [y, dy, sy / 2 + 0.01], [z, dz, sz / 2]] then
    if abs(s[1]) < 0.0000001 then
      if abs(s[0]) > s[2] then
        return -1
      end
    else
      var a = (0 - s[2] - s[0]) / s[1]
      var b = (s[2] - s[0]) / s[1]
      near = clamp(near, clamp(a, -1000000.0, b), 1000000.0)
      far = clamp(far, -1000000.0, clamp(a, b, 1000000.0))
    end
  end
  if near > far then
    return -1
  end
  var step = sx / l.n * 0.6 / clamp((dx * dx + dz * dz) ^ 0.5, 0.15, 1)
  var at = near
  var was = near
  if y + dy * at < land_high(l, x + dx * at, z + dz * at, sx, sy, sz) then
    return -1                    # it begins below the ground: from there one can look out
  end
  while at < far then
    was = at
    at = clamp(at + step, 0, far)
    if y + dy * at < land_high(l, x + dx * at, z + dz * at, sx, sy, sz) then
      for i in range(0, 14) then
        var mid = (was + at) / 2
        if y + dy * mid < land_high(l, x + dx * mid, z + dz * mid, sx, sy, sz) then
          at = mid
        else
          was = mid
        end
      end
      return at
    end
  end
  return -1
end

# ---- to the graphics card ----
var LAND_NAMES = ["uLand", "uLandSize", "uCells", "uTile", "uWind", "uGrassEye", "uGrassFar", "uLayers[0]", "uLayers[1]", "uLayers[2]", "uLayers[3]", "uLayers[4]", "uLayerMore", "uLeaves"]
var land_uniforms = []           # [program, places]
fn land_u() then
  for u in land_uniforms then
    if u[0] == prog_now then
      return u[1]
    end
  end
  var list = []
  for name in LAND_NAMES then
    append_list(list, uniform(prog_now, name))
  end
  append_list(land_uniforms, [prog_now, list])
  gl_ii("glUniform1i", uniform(prog_now, "uHeights"), 15)
  gl_ii("glUniform1i", uniform(prog_now, "uPaint"), 16)
  gl_ii("glUniform1i", uniform(prog_now, "uPlants"), 17)
  return list
end
fn point_filter(tex) then
  gl_ii("glBindTexture", 3553, tex)
  tex_filter(9728, 9728)
end
fn send_land(l) then
  var n = l.n
  gl_ii("glPixelStorei", 3317, 4)
  if l.tex == null then
    l.tex = [gen("glGenTextures"), gen("glGenTextures"), gen("glGenTextures"), n]
    for i in [0, 1, 2] then
      point_filter(l.tex[i])
    end
    l.stale = [0, n]
    l.tex[3] = 0
  end
  if l.stale != null then
    if l.tex[3] != n then
      l.tex[3] = n
      tex_image(l.tex[0], 33328, n + 1, n + 1, 33319, 5124, null)
      tex_image(l.tex[1], 32856, n + 1, n + 1, 6408, 5121, null)
      l.stale = [0, n]
    end
    var a = l.stale[0]
    var rows = l.stale[1] - a + 1
    var buf = alloc((n + 1) * rows * 8)
    var at = 0
    var from = a * (n + 1)
    var high = l.high
    for i in range(from, from + (n + 1) * rows) then
      put_int(offset(buf, at), to_int(high[i] * 2000000000))
      at = at + 8
    end
    for k in range(a, clamp(a + rows, 0, n)) then              # the last row and column have no square of their own
      at = (k - a) * (n + 1) * 8 + 4
      for i in range(k * n, k * n + n) then
        put_int(offset(buf, at), l.grass[i] * 1000000)
        at = at + 8
      end
    end
    gl_ii("glBindTexture", 3553, l.tex[0])
    call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, a, n + 1, rows, 33319, 5124, buf])
    var p0 = l.paint[0]
    var p1 = l.paint[1]
    var p2 = l.paint[2]
    var p3 = l.paint[3]
    at = 0
    for i in range(from, from + (n + 1) * rows) then
      put_int(offset(buf, at), to_int(p0[i] * 255) + to_int(p1[i] * 255) * 256 + to_int(p2[i] * 255) * 65536 + to_int(p3[i] * 127) * 16777216 * 2)
      at = at + 4
    end
    gl_ii("glBindTexture", 3553, l.tex[1])
    call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, a, n + 1, rows, 6408, 5121, buf])
    call(libc, "free", [V, P], [buf])
    # which kinds of grass grow in which tile
    var wide = tiles_along(l)
    if len_of(l.grown) != wide * wide or a == 0 then
      l.grown = []
      for i in range(0, wide * wide) then
        append_list(l.grown, 0)
      end
      a = 0
      rows = n
    end
    for tk in range(to_int(a / LAND_TILE), clamp(to_int((a + rows - 1) / LAND_TILE) + 1, 0, wide)) then
      for ti in range(0, wide) then
        l.grown[tk * wide + ti] = grass_in(l, ti, tk)
      end
    end
    l.stale = null
  end
  if l.plants_stale then
    l.plants_stale = false
    sort_plants(l)
  end
end
fn tiles_along(l) then
  return to_int((l.n + LAND_TILE - 1) / LAND_TILE)
end
fn grass_in(l, ti, tk) then      # bits: 1 = kind 1, 2 = kind 2, 4 = kind 3, 8 = kind 4. As a list of kinds, or 0
  var found = [0, 0, 0, 0, 0]
  var any = false
  for k in range(tk * LAND_TILE, clamp((tk + 1) * LAND_TILE, 0, l.n)) then
    for i in range(k * l.n + ti * LAND_TILE, k * l.n + clamp((ti + 1) * LAND_TILE, 0, l.n)) then
      if l.grass[i] > 10 then
        found[clamp(to_int(l.grass[i] / 10), 1, 4)] = 1
        any = true
      end
    end
  end
  if not any then
    return 0
  end
  var out = []
  for i in range(1, 5) then
    if found[i] then
      append_list(out, i)
    end
  end
  return out
end
# Plants of the same kind in the same tile stand next to each other in the texture, so one call draws them all.
fn sort_plants(l) then
  l.groups = []
  var count = len_of(l.plants)
  if count == 0 then
    return 0
  end
  var wide = tiles_along(l)
  var rows = to_int((count + 1023) / 1024)
  var buf = alloc(rows * 1024 * 16)
  var at = 0
  for f in LAND_PLANTS then
    var boxes = []
    for i in range(0, wide * wide) then
      append_list(boxes, null)
    end
    for p in l.plants then
      if p[0] == f[0] then
        var i = clamp(to_int(p[2] * l.n / LAND_TILE), 0, wide - 1) * wide + clamp(to_int(p[1] * l.n / LAND_TILE), 0, wide - 1)
        if boxes[i] == null then
          boxes[i] = [p]
        else
          append_list(boxes[i], p)
        end
      end
    end
    for i in range(0, wide * wide) then
      if boxes[i] != null then
        append_list(l.groups, [f[0], i, at, len_of(boxes[i])])
        for p in boxes[i] then
          put_int(offset(buf, at * 16), to_int(p[1] * 1000000000))
          put_int(offset(buf, at * 16 + 4), to_int(p[2] * 1000000000))
          put_int(offset(buf, at * 16 + 8), to_int(p[3] * 50000000))
          put_int(offset(buf, at * 16 + 12), to_int(p[4] * 1000000000))
          at = at + 1
        end
      end
    end
  end
  tex_image(l.tex[2], 34836, 1024, rows, 6408, 5124, null)
  call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, 0, 1024, rows, 6408, 5124, buf])
  call(libc, "free", [V, P], [buf])
end

# ---- drawing ----
var land_tile_list = 0
var land_see = null              # what the light or camera that draws now can see, see land_visible
fn land_tile_shape() then
  if land_tile_list == 0 then
    var m = new_shape("(tile)")
    begin_shape(4)
    for k in range(0, LAND_TILE) then
      for i in range(0, LAND_TILE) then
        for c in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]] then
          vertex(i + c[0], 0, k + c[1])
        end
      end
    end
    end_shape()
    end_list()
    land_tile_list = m.list
  end
  return land_tile_list
end
fn land_visible(x, y, z, r) then
  var s = land_see
  if s == null then
    return 1
  end
  var m = s[1]
  x = x - s[2]
  y = y - s[3]
  z = z - s[4]
  var a = abs(x * m[0][0] + y * m[0][1] + z * m[0][2])
  var b = abs(x * m[1][0] + y * m[1][1] + z * m[1][2])
  var c = x * m[2][0] + y * m[2][1] + z * m[2][2]
  if s[0] == "sun" then
    r = r + s[5]
    return a < r and b < r and c < r and c > 0 - r - s[6]
  end
  c = 0 - c
  return c > 0 - r and c < s[7] + r and a < c * s[5] + r * (1 + s[5] * s[5]) ^ 0.5 and b < c * s[6] + r * (1 + s[6] * s[6]) ^ 0.5
end
var instanced_f = glf("glDrawArraysInstanced")
# more: also what grows on it. That cannot be kept in a display list, so baked light only knows the ground.
fn draw_land(t, m, more) then
  var l = m.land
  if l.stale != null or l.plants_stale or l.tex == null then
    if not more then
      return 0
    end
    send_land(l)
  end
  var u = land_u()
  for i in [0, 1, 2] then
    bind_texture(15 + i, l.tex[i])
  end
  var n = l.n
  var wide = tiles_along(l)
  var d = axes(t.rx, t.ry, t.rz)
  var tx = t.sx / n * LAND_TILE
  var tz = t.sz / n * LAND_TILE
  var r = (tx * tx + tz * tz + t.sy * t.sy) ^ 0.5 / 2 + 5
  var shown = []
  var see = []
  for k in range(0, wide) then
    for i in range(0, wide) then
      var a = (i + 0.5) * tx - t.sx / 2
      var b = (k + 0.5) * tz - t.sz / 2
      var ok = 1
      if more then
        ok = land_visible(t.x + d[0][0] * a + d[2][0] * b, t.y + d[0][1] * a + d[2][1] * b, t.z + d[0][2] * a + d[2][2] * b, r)
      end
      append_list(see, ok)
      if ok then
        append_list(shown, [i, k, a, b])
      end
    end
  end
  push()
  place_thing(t)
  color(t.r, t.g, t.b)
  material(t.glow, 97)
  set1(u[0], 1)
  set3(u[1], t.sx, t.sy, t.sz)
  set3(u[2], n, n, LAND_TILE)
  var tile = land_tile_shape()
  var picture = prog_now == scene_prog
  if picture then
    for i in range(0, 5) then
      var c = l.colors[i]
      set3(u[7 + i], c[0], c[1], c[2])
    end
    set3(u[12], l.slope, 0, 0)
  end
  for s in shown then
    c_run(uniform3f_f, SIG_IFFF, [u[3], s[0] * LAND_TILE, s[1] * LAND_TILE, 0])
    c_run(calllist_f, SIG_I, [tile])
  end
  if more and t.sx > 1.5 then                  # a small picture of the file shows only the ground
    var turn = land_turn(t)
    set3(u[4], (turn[0] * 0.8 + turn[1] * 0.6) * l.wind * LAND_WIND, (turn[2] * 0.8 + turn[3] * 0.6) * l.wind * LAND_WIND, scene_time - to_int(scene_time / 6000) * 6000)
    material(t.glow, 96)
    set_v(u[13], l.leaves)
    set1(u[0], 2)
    var mesh = null
    for g in l.groups then
      if see[g[1]] then
        if mesh == null then
          mesh = plant_mesh(g[0])
          gl_i("glBindVertexArray", mesh[1])
        elif mesh[0] != g[0] then
          mesh = plant_mesh(g[0])
          gl_i("glBindVertexArray", mesh[1])
        end
        c_run(uniform3f_f, SIG_IFFF, [u[3], g[2], 0, 0])
        c_run(instanced_f, SIG_IIII, [4, 0, mesh[2], g[3]])
        drawn_tris = drawn_tris + mesh[2] / 3 * g[3]
      end
    end
    if picture and LAND_GRASS_ON and land_see != null then
      draw_grass(t, l, u, shown, wide, d)
    end
    gl_i("glBindVertexArray", 0)
  end
  set1(u[0], 0)
  pop()
  gl_i("glActiveTexture", 33984)
end
fn land_turn(t) then              # the wind blows the same way over a terrain that is turned around
  return [cos(t.ry * PI / 180), 0 - sin(t.ry * PI / 180), sin(t.ry * PI / 180), cos(t.ry * PI / 180)]
end
fn draw_grass(t, l, u, shown, wide, d) then
  var ex = land_see[2] - t.x
  var ey = land_see[3] - t.y
  var ez = land_see[4] - t.z
  var x = ex * d[0][0] + ey * d[0][1] + ez * d[0][2]
  var z = ex * d[2][0] + ey * d[2][1] + ez * d[2][2]
  set1(u[0], 3)
  set3(u[5], x, 0, z)
  set1(u[6], LAND_GRASS_FAR)
  var c = l.colors[0]
  set3(u[13], c[0] * 1.12 * l.leaves[0], c[1] * 1.12 * l.leaves[1], c[2] * l.leaves[2])
  var reach = (t.sx / l.n + t.sz / l.n) * LAND_TILE * 0.36
  for kind in range(1, 5) then
    var mesh = null
    for s in shown then
      var kinds = l.grown[s[1] * wide + s[0]]
      if kinds != 0 then
        if contains(kinds, kind) then
          var far = ((s[2] - x) ^ 2 + (s[3] - z) ^ 2) ^ 0.5 - reach
          if far < LAND_GRASS_FAR then
            if mesh == null then
              mesh = plant_mesh(LAND_GRASS[kind - 1])
              gl_i("glBindVertexArray", mesh[1])
            end
            # further away there are fewer blades, and the first ones stand spread over the whole square
            var part = clamp(1.6 - 1.6 * far / LAND_GRASS_FAR, 0.05, 1)
            c_run(uniform3f_f, SIG_IFFF, [u[3], s[0] * LAND_TILE, s[1] * LAND_TILE, kind])
            c_run(instanced_f, SIG_IIII, [4, 0, to_int(mesh[3] * part + 1) * mesh[4], LAND_TILE * LAND_TILE])
          end
        end
      end
    end
  end
end

# ---- the shapes of plants, made once each: [kind, vertex array, corners, blades, corners per blade] ----
var plant_meshes = []
var pm_buf = null
var pm_n = 0
var PM_MOST = 30000
var pm_seed = 1
fn pm_dice() then                # the same numbers every time, so a plant never changes its form
  pm_seed = pm_seed * 16807 - to_int(pm_seed * 16807 / 2147483647) * 2147483647
  return pm_seed / 2147483647.0
end
fn low_half(v) then              # a whole number as 16 bits
  v = to_int(v)
  if v < 0 then
    return v + 65536
  end
  return v
end
fn low_byte(v) then
  v = to_int(clamp(v, -127, 127))
  if v < 0 then
    return v + 256
  end
  return v
end
fn small_int(v) then             # 32 bits without a sign to a number C can take
  if v > 2147483647 then
    return v - 4294967296
  end
  return v
end
# A corner: place in metres, direction, colour, how far the wind bends it, rank of the blade from 0 to 1
fn pm_corner(p, n, c, sway, rank) then
  if pm_n >= PM_MOST then
    return 0
  end
  var at = offset(pm_buf, pm_n * 16)
  put_int(at, small_int(low_half(p[0] * 1000) + low_half(p[1] * 1000) * 65536))
  put_int(offset(at, 4), small_int(low_half(p[2] * 1000) + low_half(rank * 1000) * 65536))
  put_int(offset(at, 8), low_byte(n[0] * 127) + low_byte(n[1] * 127) * 256 + low_byte(n[2] * 127) * 65536)
  put_int(offset(at, 12), small_int(to_int(clamp(c[0], 0, 1) * 255) + to_int(clamp(c[1], 0, 1) * 255) * 256 + to_int(clamp(c[2], 0, 1) * 255) * 65536 + to_int(clamp(sway, 0, 1) * 255) * 16777216))
  pm_n = pm_n + 1
end
fn unit_of(v) then
  var long = (v[0] * v[0] + v[1] * v[1] + v[2] * v[2]) ^ 0.5 + 0.0000001
  return [v[0] / long, v[1] / long, v[2] / long]
end
fn shaded_color(c, k) then
  return [c[0] * k, c[1] * k, c[2] * k]
end
# A branch or trunk from a to b.
fn pm_tube(a, b, ra, rb, c, sides, sway) then
  var d = unit_of([b[0] - a[0], b[1] - a[1], b[2] - a[2]])
  var u = unit_of([d[1], 0 - d[0], 0.001])
  if abs(d[1]) > 0.9 then
    u = unit_of([1.0, 0 - d[0] / d[1], 0.0])
  end
  var w = [d[1] * u[2] - d[2] * u[1], d[2] * u[0] - d[0] * u[2], d[0] * u[1] - d[1] * u[0]]
  var rim = []
  for i in range(0, sides + 1) then
    var x = cos(i * 2 * PI / sides)
    var y = sin(i * 2 * PI / sides)
    append_list(rim, [u[0] * x + w[0] * y, u[1] * x + w[1] * y, u[2] * x + w[2] * y])
  end
  for i in range(0, sides) then
    var p = rim[i]
    var q = rim[i + 1]
    var low = shaded_color(c, 0.75)
    var a0 = [a[0] + p[0] * ra, a[1] + p[1] * ra, a[2] + p[2] * ra]
    var a1 = [a[0] + q[0] * ra, a[1] + q[1] * ra, a[2] + q[2] * ra]
    var b0 = [b[0] + p[0] * rb, b[1] + p[1] * rb, b[2] + p[2] * rb]
    var b1 = [b[0] + q[0] * rb, b[1] + q[1] * rb, b[2] + q[2] * rb]
    pm_corner(a0, p, low, 0, 0)
    pm_corner(b0, p, c, 0, 0)
    pm_corner(b1, q, c, 0, 0)
    pm_corner(a0, p, low, 0, 0)
    pm_corner(b1, q, c, 0, 0)
    pm_corner(a1, q, low, 0, 0)
  end
end
var BALL_20 = null
fn ball_corners() then           # the triangles of a ball: 20 sides, each cut into four
  if BALL_20 != null then
    return BALL_20
  end
  var g = 1.618034
  var p = [[-1, g, 0], [1, g, 0], [-1, 0 - g, 0], [1, 0 - g, 0], [0, -1, g], [0, 1, g], [0, -1, 0 - g], [0, 1, 0 - g], [g, 0, -1], [g, 0, 1], [0 - g, 0, -1], [0 - g, 0, 1]]
  BALL_20 = []
  for f in [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]] then
    var a = unit_of(p[f[0]])
    var b = unit_of(p[f[1]])
    var c = unit_of(p[f[2]])
    var ab = unit_of([a[0] + b[0], a[1] + b[1], a[2] + b[2]])
    var bc = unit_of([c[0] + b[0], c[1] + b[1], c[2] + b[2]])
    var ca = unit_of([a[0] + c[0], a[1] + c[1], a[2] + c[2]])
    for q in [a, ab, ca, ab, b, bc, ca, bc, c, ab, bc, ca] then
      append_list(BALL_20, q)
    end
  end
  return BALL_20
end
fn rough_at(q, seed) then        # -1 to 1, the same for the same corner
  return sin(q[0] * 5.3 + seed * 1.7) * 0.5 + sin(q[1] * 6.1 + seed * 2.3 + q[2] * 3.7) * 0.5
end
# A lump: the crown of a tree, a bush or a stone.
fn pm_lump(m, r, c, rough, sway, seed) then
  var list = ball_corners()
  for one in range(0, to_int(len_of(list) / 3)) then
    var i = one * 3
    var corners = []
    for k in [0, 1, 2] then
      var q = list[i + k]
      var s = 1 + rough * rough_at(q, seed)
      append_list(corners, [m[0] + q[0] * r[0] * s, m[1] + q[1] * r[1] * s, m[2] + q[2] * r[2] * s])
    end
    var flat = null
    if sway == 0 then            # stones have edges
      var a = corners[0]
      var u = [corners[1][0] - a[0], corners[1][1] - a[1], corners[1][2] - a[2]]
      var w = [corners[2][0] - a[0], corners[2][1] - a[1], corners[2][2] - a[2]]
      flat = unit_of([u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]])
    end
    for k in [0, 1, 2] then
      var q = list[i + k]
      var n = unit_of([q[0] / r[0], q[1] / r[1] + 0.25, q[2] / r[2]])
      if flat != null then
        if dot(flat, q) < 0 then
          flat = [0 - flat[0], 0 - flat[1], 0 - flat[2]]
        end
        n = unit_of([flat[0] * 2 + n[0], flat[1] * 2 + n[1], flat[2] * 2 + n[2]])
      end
      pm_corner(corners[k], n, shaded_color(c, 0.62 + 0.38 * (q[1] * 0.5 + 0.5)), sway, 0)
    end
  end
end
fn card_code(k, u, v) then       # which corner of a piece with leaves (k 1) or needles (k 2): the shader cuts them out
  return (k * 10000 + to_int(u * 99) * 100 + to_int(v * 99)) / 1000.0
end
# Many flat pieces with leaves over the skin of a lump: they are the crown one sees.
fn pm_leaves(m, r, count, long, c, sway) then
  for i in range(0, count) then
    var a = pm_dice() * 2 * PI
    var y = pm_dice() * 1.9 - 0.9
    var o = clamp(1 - y * y, 0, 1) ^ 0.5
    var q = [cos(a) * o, y, sin(a) * o]
    var k = 0.84 + pm_dice() * 0.26
    var p = [m[0] + q[0] * r[0] * k, m[1] + q[1] * r[1] * k, m[2] + q[2] * r[2] * k]
    # it lies on the skin, turned a little out of it
    var up = unit_of([q[0] * 0.55 + pm_dice() - 0.5, q[1] * 0.55 + pm_dice() - 0.35, q[2] * 0.55 + pm_dice() - 0.5])
    var side = unit_of([up[1] * q[2] - up[2] * q[1], up[2] * q[0] - up[0] * q[2], up[0] * q[1] - up[1] * q[0]])
    var l = long * (0.7 + pm_dice() * 0.7)
    var n = unit_of([q[0], q[1] + 0.35, q[2]])
    var tone = shaded_color(c, (0.62 + 0.38 * (y * 0.5 + 0.5)) * (0.78 + pm_dice() * 0.44))
    for e in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] then
      var x = (e[0] * 2 - 1) * l
      var z = (e[1] * 2 - 1) * l
      pm_corner([p[0] + side[0] * x + up[0] * z, p[1] + side[1] * x + up[1] * z, p[2] + side[2] * x + up[2] * z], n, tone, sway, card_code(1, e[0], e[1]))
    end
  end
end
# A leaf blade or frond that bows over: parts pieces from the root to the tip.
fn pm_blade(root, way, long, wide, bow, c, parts, sway, rank) then
  var side = [way[1], 0 - way[0]]
  var was = null
  for i in range(0, parts + 1) then
    var k = i / (parts + 0.0)
    var out = bow * k * k * long
    var y = root[1] + long * k * (1 - 0.35 * bow * k)
    var w = wide * (1 - k) * (0.75 + k)
    var now = [[root[0] + way[0] * out - side[0] * w, y, root[2] + way[1] * out - side[1] * w], [root[0] + way[0] * out + side[0] * w, y, root[2] + way[1] * out + side[1] * w], sway * k * k, shaded_color(c, 0.66 + 0.44 * k)]
    if was != null then
      var n = [way[0] * 0.25, 1.0, way[1] * 0.25]
      n = unit_of(n)
      if i < parts then
        for q in [[was, 0], [was, 1], [now, 1], [was, 0], [now, 1], [now, 0]] then
          pm_corner(q[0][q[1]], n, q[0][3], q[0][2], rank)
        end
      else
        for q in [[was, 0], [was, 1], [now, 0]] then
          pm_corner(q[0][q[1]], n, q[0][3], q[0][2], rank)
        end
      end
    end
    was = now
  end
end
fn plant_mesh(kind) then
  for p in plant_meshes then
    if p[0] == kind then
      return p
    end
  end
  pm_buf = alloc(PM_MOST * 16)
  pm_n = 0
  pm_seed = 77
  var blades = 0
  var GREEN = [0.27, 0.42, 0.13]
  if kind == "oak" then
    var bark = [0.34, 0.25, 0.17]
    pm_tube([0, 0, 0], [0.05, 1.2, 0.0], 0.34, 0.22, bark, 8, 0)
    pm_tube([0.05, 1.2, 0], [0.0, 3.0, 0.1], 0.22, 0.14, bark, 7, 0)
    for b in [[1.3, 3.0, 0.4], [-1.2, 3.2, 0.5], [0.2, 3.3, -1.3], [-0.3, 3.0, 1.2]] then
      pm_tube([0.02, 1.9, 0.03], b, 0.12, 0.05, bark, 5, 0)
    end
    for b in [[0, 4.3, 0, 1.7, 1.35], [1.35, 3.5, 0.4, 1.2, 0.95], [-1.3, 3.7, 0.5, 1.25, 0.95], [0.2, 3.6, -1.35, 1.25, 0.95], [-0.3, 3.4, 1.35, 1.15, 0.85]] then
      pm_lump([b[0], b[1], b[2]], [b[3], b[4], b[3]], shaded_color(GREEN, 0.75), 0.18, 0.10, b[0] * 3 + b[2])
      pm_leaves([b[0], b[1], b[2]], [b[3] * 1.05, b[4] * 1.08, b[3] * 1.05], 230, 0.30, GREEN, 0.14)
    end
  elif kind == "birch" then
    var bark = [0.86, 0.85, 0.80]
    pm_tube([0, 0, 0], [0.08, 2.4, 0.0], 0.15, 0.11, bark, 7, 0)
    pm_tube([0.08, 2.4, 0], [0.0, 5.2, 0.05], 0.11, 0.04, bark, 6, 0)
    for y in [0.5, 1.0, 1.35, 1.9, 2.2] then
      pm_tube([0.03 * y, y, 0], [0.03 * y, y + 0.06, 0], 0.152 - y * 0.012, 0.152 - y * 0.012, [0.13, 0.12, 0.11], 7, 0)
    end
    var leaf = [0.42, 0.53, 0.17]
    for b in [[0, 5.0, 0, 0.75, 1.1], [0.5, 3.9, 0.2, 0.8, 0.9], [-0.5, 4.1, -0.3, 0.8, 0.9], [0.0, 3.4, 0.5, 0.75, 0.7]] then
      pm_lump([b[0], b[1], b[2]], [b[3] * 0.85, b[4] * 0.85, b[3] * 0.85], shaded_color(leaf, 0.7), 0.2, 0.12, b[0] * 5)
      pm_leaves([b[0], b[1], b[2]], [b[3] * 1.08, b[4] * 1.08, b[3] * 1.08], 190, 0.20, leaf, 0.2)
    end
  elif kind == "pine" then
    pm_tube([0, 0, 0], [0, 6.0, 0], 0.2, 0.03, [0.30, 0.21, 0.15], 7, 0)
    var needle = [0.17, 0.31, 0.15]
    for ring in range(0, 13) then
      var y = 0.9 + ring * 0.41
      var r = 1.8 * (1 - ring / 13.8)
      var arms = 14 - to_int(ring * 0.75)
      for i in range(0, arms) then                  # branches hang a little, two flat triangles each
        var a = (i + pm_dice() * 0.5) * 2 * PI / arms + ring * 0.7
        var x = cos(a)
        var z = sin(a)
        var long = r * (0.85 + pm_dice() * 0.3)
        var w = long * 0.30 + 0.05
        var c = shaded_color(needle, 0.8 + pm_dice() * 0.45)
        var n = unit_of([x * 0.8, 0.9, z * 0.8])
        for side in [-1, 1] then                    # both halves of a branch, folded like a roof
          var a0 = [x * 0.03, y + 0.42, z * 0.03]
          var a1 = [x * long, y - 0.10 - long * 0.10, z * long]
          var b0 = [0 - z * w * side * 0.55, y + 0.20, x * w * side * 0.55]
          var b1 = [x * long * 0.8 - z * w * side, y - 0.24 - long * 0.10, z * long * 0.8 + x * w * side]
          for e in [[a0, 0.5, 0.02, 0, 0.5], [b0, 0.6, 0.03, 0, 1], [b1, 1.05, 0.10, 0.9, 1], [a0, 0.5, 0.02, 0, 0.5], [b1, 1.05, 0.10, 0.9, 1], [a1, 1.25, 0.12, 0.99, 0.5]] then
            pm_corner(e[0], n, shaded_color(c, e[1]), e[2], card_code(2, e[3], e[4]))
          end
        end
      end
    end
  elif kind == "palm" then
    var bark = [0.50, 0.40, 0.28]
    var was = [0.0, 0.0, 0.0]
    for i in range(1, 8) then
      var now = [0.028 * i * i, i * 0.72, 0.0]
      pm_tube(was, now, 0.2 - i * 0.012, 0.17 - i * 0.012, shaded_color(bark, 0.85 + 0.3 * (i - to_int(i / 2) * 2)), 7, 0)
      was = now
    end
    for i in range(0, 13) then
      var a = i * 2 * PI / 13 + pm_dice() * 0.3
      var rise = 0.35 + pm_dice() * 0.5
      var before = was
      for k in range(1, 6) then                     # a frond: a strip that hangs down more and more
        var o = k / 5.0 * 2.3
        var now = [was[0] + cos(a) * o, was[1] + rise * o - 0.30 * o * o, was[2] + sin(a) * o]
        var w0 = 0.34 * (1 - (k - 1) / 5.0) ^ 0.5 * (0.35 + (k > 1) * 0.65)
        var w1 = 0.34 * (1 - k / 5.0) ^ 0.5
        var c = shaded_color([0.24, 0.40, 0.14], 0.7 + k * 0.11)
        for way in [-1, 1] then                     # both halves hang like a roof
          var p0 = [before[0] - sin(a) * w0 * way, before[1] - w0 * 0.5, before[2] + cos(a) * w0 * way]
          var p1 = [now[0] - sin(a) * w1 * way, now[1] - w1 * 0.5, now[2] + cos(a) * w1 * way]
          var n = unit_of([0 - sin(a) * way * 0.4, 1, cos(a) * way * 0.4])
          var s0 = 0.35 * (k - 1) * (k - 1) / 25.0
          var s1 = 0.35 * k * k / 25.0
          for q in [[before, s0, 0, 0.5], [p0, s0, 0, 1], [p1, s1, 0.99, 1], [before, s0, 0, 0.5], [p1, s1, 0.99, 1], [now, s1, 0.99, 0.5]] then
            pm_corner(q[0], n, c, q[1] + 0.02, card_code(2, q[2], q[3]))
          end
        end
        before = now
      end
    end
    pm_lump([was[0] + 0.15, was[1] - 0.12, 0.1], [0.14, 0.16, 0.14], [0.35, 0.22, 0.10], 0.02, 0, 1)
    pm_lump([was[0] - 0.12, was[1] - 0.14, -0.1], [0.14, 0.16, 0.14], [0.35, 0.22, 0.10], 0.02, 0, 2)
  elif kind == "dead_tree" then
    var bark = [0.42, 0.37, 0.32]
    pm_tube([0, 0, 0], [0.15, 1.6, 0.05], 0.26, 0.17, bark, 7, 0)
    pm_tube([0.15, 1.6, 0.05], [-0.1, 3.4, 0.0], 0.17, 0.06, bark, 6, 0)
    for b in [[0.15, 1.7, 1.25, 2.9, 0.5], [0.05, 2.1, -1.2, 3.1, 0.4], [0.0, 2.5, 0.3, 3.9, -1.0], [0.12, 1.5, 0.5, 2.3, -1.1], [-0.05, 2.9, -0.5, 4.2, 0.4]] then
      var tip = [b[2], b[3], b[4]]
      pm_tube([b[0], b[1], 0.04], tip, 0.09, 0.03, bark, 5, 0)
      for k in range(0, 3) then
        pm_tube(tip, [tip[0] + (pm_dice() - 0.5) * 1.1, tip[1] + 0.25 + pm_dice() * 0.5, tip[2] + (pm_dice() - 0.5) * 1.1], 0.03, 0.008, bark, 4, 0)
      end
    end
  elif kind == "bush" or kind == "flower_bush" then
    var leaf = [0.24, 0.38, 0.13]
    for b in [[0, 0.42, 0, 0.62, 0.46], [0.45, 0.32, 0.15, 0.42, 0.34], [-0.4, 0.34, 0.2, 0.44, 0.36], [0.05, 0.32, -0.42, 0.42, 0.34]] then
      pm_lump([b[0], b[1], b[2]], [b[3] * 0.9, b[4] * 0.9, b[3] * 0.9], shaded_color(leaf, 0.7), 0.2, 0.03, b[0] * 7)
      pm_leaves([b[0], b[1], b[2]], [b[3] * 1.02, b[4] * 1.05, b[3] * 1.02], 130, 0.13, leaf, 0.06)
      if kind == "flower_bush" then
        pm_leaves([b[0], b[1], b[2]], [b[3] * 1.12, b[4] * 1.15, b[3] * 1.12], 26, 0.07, [0.95, 0.42, 0.62], 0.06)
      end
    end
  elif kind == "mushroom" then
    for b in [[0, 0, 0.16, 0.10], [0.16, 0.08, 0.10, 0.07], [-0.1, 0.14, 0.08, 0.05]] then
      pm_tube([b[0], 0, b[1]], [b[0], b[2], b[1]], b[3] * 0.32, b[3] * 0.25, [0.90, 0.86, 0.76], 6, 0)
      pm_lump([b[0], b[2], b[1]], [b[3], b[3] * 0.6, b[3]], [0.78, 0.16, 0.10], 0.03, 0.021, 3)
    end
  elif kind == "stone" then
    for b in [[0, 0, 0.26, 0.16], [0.34, 0.14, 0.14, 0.09], [-0.24, 0.26, 0.11, 0.08], [0.08, -0.32, 0.09, 0.06]] then
      pm_lump([b[0], b[3] * 0.35, b[1]], [b[2], b[3], b[2] * 0.85], [0.52, 0.50, 0.47], 0.22, 0, b[0] * 9 + 1)
    end
  elif kind == "boulder" then
    pm_lump([0, 0.42, 0], [0.95, 0.72, 0.82], [0.50, 0.48, 0.45], 0.24, 0, 4)
    pm_lump([0.75, 0.16, 0.45], [0.42, 0.32, 0.38], [0.47, 0.45, 0.42], 0.24, 0, 9)
  else                             # grass: blades over a square of 1 x 1, the first ones already cover all of it
    var facts = [["Grass", 70, 0.36, 0.030, 0.45, 2], ["Meadow", 64, 0.42, 0.026, 0.4, 2], ["Wheat", 64, 0.85, 0.020, 0.22, 3], ["Fern", 26, 0.55, 0.075, 0.9, 3]][index_in(LAND_GRASS, kind)]
    blades = facts[1]
    for i in range(0, blades) then
      var x = i * 0.7548777 + pm_dice() * 0.08
      var z = i * 0.5698403 + pm_dice() * 0.08
      var root = [x - to_int(x), 0.0, z - to_int(z)]
      var a = pm_dice() * 2 * PI
      var way = [cos(a), sin(a)]
      var rank = (i + 0.5) / blades
      var long = facts[2] * (0.6 + pm_dice() * 0.7)
      var c = shaded_color([1.0, 1.0, 1.0], 0.8 + pm_dice() * 0.35)
      if kind == "Wheat" then
        c = shaded_color([1.9, 1.35, 1.2], 0.5 + pm_dice() * 0.12)
      elif kind == "Fern" then
        c = shaded_color([0.62, 0.85, 0.75], 0.8 + pm_dice() * 0.3)
      end
      if kind == "Meadow" and i - to_int(i / 5) * 5 == 0 then       # a flower: its last piece is wide and coloured
        # a thin stem, and four petals as a flat square. A rank below zero keeps its colour from being mixed with the green
        var ink = [[1.0, 0.96, 0.92], [1.0, 0.78, 0.10], [0.86, 0.22, 0.24], [0.52, 0.42, 0.95]][to_int(pm_dice() * 3.99)]
        var y = long * 1.15
        var top = [root[0] + way[0] * 0.05, y, root[2] + way[1] * 0.05]
        pm_corner([root[0] - way[1] * 0.012, 0, root[2] + way[0] * 0.012], [0, 1, 0], c, 0.0, rank)
        pm_corner([root[0] + way[1] * 0.012, 0, root[2] - way[0] * 0.012], [0, 1, 0], c, 0.0, rank)
        pm_corner(top, [0, 1, 0], c, 0.10, rank)
        var w = 0.05 + pm_dice() * 0.03
        var e = [[top[0] - w, y - 0.02, top[2]], [top[0], y + 0.02, top[2] - w], [top[0] + w, y + 0.03, top[2]], [top[0], y, top[2] + w]]
        for q in [0, 1, 2, 0, 2, 3] then
          pm_corner(e[q], [way[0] * 0.3, 1, way[1] * 0.3], shaded_color(ink, [0.8, 1.0][q == 0 or q == 2]), 0.10, 0 - rank - 0.001)
        end
      else
        pm_blade(root, way, long, facts[3], facts[4] * (0.5 + pm_dice()), c, facts[5], 0.10 + 0.08 * (facts[2] > 0.5), rank)
      end
    end
  end
  var vao = gen("glGenVertexArrays")
  gl_i("glBindVertexArray", vao)
  var vbo = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34962, vbo)
  call(gl, "glBufferData", [V, I, I, P, I], [34962, pm_n * 16, pm_buf, 35044])
  call(gl, "glVertexPointer", [V, I, I, I, I], [4, 5122, 16, 0])
  call(gl, "glNormalPointer", [V, I, I, I], [5120, 16, 8])
  call(gl, "glColorPointer", [V, I, I, I, I], [4, 5121, 16, 12])
  for k in [32884, 32885, 32886] then
    gl_i("glEnableClientState", k)
  end
  gl_i("glBindVertexArray", 0)
  gl_ii("glBindBuffer", 34962, 0)
  call(libc, "free", [V, P], [pm_buf])
  append_list(plant_meshes, [kind, vao, pm_n, blades, 0])
  var made = plant_meshes[len_of(plant_meshes) - 1]
  if blades > 0 then
    made[4] = to_int(pm_n / blades)
  end
  return made
end
