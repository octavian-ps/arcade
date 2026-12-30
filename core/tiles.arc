# Tilemaps: a grid of tiles from one picture, standing for 2D games or lying as a floor. Kept as text in .tiles files.
# Only used through render.arc. The brushes are in tile_panel.arc.
class TileMap
  var name = ""
  var stand = true               # false: it lies flat like a floor, row 0 is the near one
  var w = 40
  var h = 20
  var cell = 1.0                 # metres of one tile
  var speed = 6.0                # pictures per second of animated tiles
  var sheet = ""                 # the picture with the tiles, their size in pixels and the gap between them
  var px = 32
  var gap = 0
  var kinds = []                 # tile 1, 2, ...: [name, "pic" "auto" "color" or "prefab", place on the picture or value, solid, frames]
  var cells = []                 # w * h numbers, 0 = empty, row 0 is the lowest
  var tex = null                 # [texture, width, height]
  var chunks = []                # [pictures list, colours list, a list per moment of its moving tiles, needs drawing, solid boxes or null, solid tiles list]
  var wide = 0                   # chunks in one row
  var list = 0                   # draws all chunks
  var round = 1                  # moments until all moving tiles begin again
  var moments = []               # one list per moment, draws the moving tiles of all chunks
  var state = 0
  var saved = 0
  var waits = false
  var version = 0                # goes up with every change, for the shadows of 2D lamps
  var used = false               # a script has changed it, so the next scene reads it again
end
var CHUNK = 32                   # tiles along one side of a chunk
var TILES_MOST = 512             # tiles along one side of a map
var tile_sheets = []             # [path, texture, width, height]
var tiles_stale = []             # maps with something to draw again
var uv_f = glf("glMultiTexCoord2f")
var SIG_UV = [V, I, F, F]

# The pixels of a picture as red, green, blue, alpha, to be freed: [memory or null, width, height]
fn picture_pixels(path) then
  var w = 0
  var h = 0
  var pixels = null
  if not exists(path) then
    print("Picture not found: " + last_name(path))
  elif ends_with(path, ".png") then
    if png == null then
      png = dl_open("libpng16.so.16")
    end
    var info = alloc(104)                    # see load_texture in render.arc, format 3 = with the see-through part
    put_int(offset(info, 8), 1)
    if call(png, "png_image_begin_read_from_file", [I, P, S], [info, path]) then
      w = int_at(offset(info, 12))
      h = int_at(offset(info, 16))
      put_int(offset(info, 20), 3)
      pixels = alloc(w * h * 4)
      if call(png, "png_image_finish_read", [I, P, P, P, I, P], [info, null, pixels, 0, null]) == 0 then
        call(libc, "free", [V, P], [pixels])
        pixels = null
      end
    end
    call(libc, "free", [V, P], [info])
  else
    if webp == null then
      webp = dl_open("libwebp.so.7")
    end
    var data = load_bytes(path)
    pixels = call(webp, "WebPDecodeRGBA", [P, P, I, P, P], [data[0], data[1], size_buf, size_buf2])
    w = int_at(size_buf)
    h = int_at(size_buf2)
    call(libc, "free", [V, P], [data[0]])
  end
  return [pixels, w, h]
end
# ---- the picture. Unlike other pictures it keeps what is see-through ----
fn tile_sheet(file) then         # [texture, width, height], texture 0 when it cannot be read
  if file == "" then
    return [0, 1, 1]
  end
  var path = asset_file("textures", file)
  for s in tile_sheets then
    if s[0] == path then
      return [s[1], s[2], s[3]]
    end
  end
  var p = picture_pixels(path)
  var pixels = p[0]
  var w = p[1]
  var h = p[2]
  var tex = 0
  if pixels != null then
    tex = gen("glGenTextures")
    gl_ii("glBindTexture", 3553, tex)
    gl_ii("glPixelStorei", 3317, 1)
    call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 32856, w, h, 0, 6408, 5121, pixels])
    call(libc, "free", [V, P], [pixels])
  elif exists(path) then
    print("Not a readable picture: " + path)
  end
  append_list(tile_sheets, [path, tex, clamp(w, 1, 100000), clamp(h, 1, 100000)])
  return tile_sheet(file)
end
# Smaller versions for far away, but never so small that neighbouring tiles run into each other.
fn sheet_params(l) then
  if l.tex[0] == 0 then
    return 0
  end
  var levels = 0
  if l.gap == 0 then
    while l.px >= 2 ^ (levels + 1) and to_int(l.px / 2 ^ (levels + 1)) * 2 ^ (levels + 1) == l.px then
      levels = levels + 1
    end
  end
  var smooth = mark_of(mark_name(l.sheet), "filter", "project") == "smooth"
  gl_ii("glBindTexture", 3553, l.tex[0])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 33085, to_int(levels)])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10241, [9986, 9987][smooth]])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10240, [9728, 9729][smooth]])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10242, 33071])
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 10243, 33071])
  call(gl, "glGenerateMipmap", [V, I], [3553])
end
fn sheet_across(l) then          # tiles in one row of the picture
  return clamp(to_int((l.tex[1] + l.gap) / (l.px + l.gap)), 1, 10000)
end
fn sheet_down(l) then
  return clamp(to_int((l.tex[2] + l.gap) / (l.px + l.gap)), 1, 10000)
end
fn tile_part(l, n) then          # the part of the picture with tile n: [u0, v0, u1, v1], v0 is above
  var across = sheet_across(l)
  var row = to_int(n / across)
  var x = (n - row * across) * (l.px + l.gap)
  var y = row * (l.px + l.gap)
  var e = 0.02                   # a hair inside, so no neighbour shines through
  return [(x + e) / l.tex[1], (y + e) / l.tex[2], (x + l.px - e) / l.tex[1], (y + l.px - e) / l.tex[2]]
end

# ---- the file ----
fn tiles_text(l) then
  var out = ["arcade-tiles 1", "stand " + to_string(0 + (l.stand == true)), "size " + to_string(l.w) + " " + to_string(l.h), "cell " + num(l.cell), "speed " + num(l.speed), "sheet " + to_string(l.px) + " " + to_string(l.gap) + " " + l.sheet]
  for k in l.kinds then
    append_list(out, "tile " + k[1] + " " + k[2] + " " + to_string(0 + (k[3] == true)) + " " + to_string(k[4]) + " " + k[0])
  end
  for y in range(0, l.h) then            # 12*3 means twelve times tile 3
    var row = []
    var some = false
    var was = l.cells[y * l.w]
    var n = 0
    for x in range(y * l.w, y * l.w + l.w) then
      var v = l.cells[x]
      if v == was then
        n = n + 1
      else
        append_list(row, to_string(n) + "*" + to_string(was))
        was = v
        n = 1
        some = true
      end
    end
    if some or was != 0 then
      append_list(row, to_string(n) + "*" + to_string(was))
      append_list(out, "row " + to_string(y) + " " + join(row, " "))
    end
  end
  return join(out, "\n") + "\n"
end
fn whole_from(s, low, high) then
  return to_int(clamp(file_number(s), low, high))
end
# Fills l with what the text says, or gives null. A broken line is left out.
fn read_tiles(l, text) then
  var lines = split_string(join(split_string(text, "\r"), ""), "\n")
  if lines[0] != "arcade-tiles 1" then
    return null
  end
  l.kinds = []
  l.cells = []
  var broken = 0
  for one in lines then
    var w = split_string(one, " ")
    var n = len_of(w)
    if w[0] == "stand" and n > 1 then
      l.stand = w[1] == "1"
    elif w[0] == "size" and n > 2 then
      l.w = whole_from(w[1], 1, TILES_MOST)
      l.h = whole_from(w[2], 1, TILES_MOST)
    elif w[0] == "cell" and n > 1 then
      l.cell = clamp(file_number(w[1]), 0.01, 1000) + 0.0
    elif w[0] == "speed" and n > 1 then
      l.speed = clamp(file_number(w[1]), 0, 100) + 0.0
    elif w[0] == "sheet" and n > 3 then
      l.px = whole_from(w[1], 1, 4096)
      l.gap = whole_from(w[2], 0, 4096)
      l.sheet = cut(one, len_of(join([w[0], w[1], w[2]], " ")) + 1, len_of(one))
    elif w[0] == "tile" then
      var k = ["damaged", "pic", "0", false, 1]             # stays in the list: the cells count the tiles
      if n > 5 then
        if contains(["pic", "auto", "color", "prefab"], w[1]) then
          var name = cut(one, len_of(join([w[0], w[1], w[2], w[3], w[4]], " ")) + 1, len_of(one))
          k = [name, w[1], w[2], w[3] == "1", whole_from(w[4], 1, 16)]
          if (w[1] == "pic" or w[1] == "auto") and not whole_number(w[2]) then
            k[2] = "0"
          end
        end
      end
      append_list(l.kinds, k)
    end
  end
  for i in range(0, l.w * l.h) then
    append_list(l.cells, 0)
  end
  for one in lines then
    if cut(one, 0, 4) == "row " then
      var w = split_string(one, " ")
      var y = whole_from(w[1], 0, TILES_MOST)
      var x = 0
      for i in range(2, len_of(w)) then
        var p = split_string(w[i], "*")
        if len_of(p) == 2 and y < l.h then
          var v = whole_from(p[1], 0, len_of(l.kinds))
          for q in range(0, whole_from(p[0], 0, l.w - x)) then
            l.cells[y * l.w + x] = v
            x = x + 1
          end
        else
          broken = broken + 1
        end
      end
    end
  end
  if broken > 0 then
    print(l.name + ": " + to_string(broken) + " damaged places were left out.")
  end
  return l
end
fn load_tiles(name) then         # gives a Model like load_mesh
  var m = new_shape(name)
  end_list()
  var l = TileMap()
  l.name = name
  var good = false
  if exists(asset_file("models", name)) then
    try                                 # a damaged file shows as an empty map and stops nothing
      good = read_tiles(l, read_text(asset_file("models", name))) != null
    catch problem then
      print(name + " is damaged: " + problem)
    end
    if not good then
      print(name + " cannot be read and shows as an empty tilemap.")
    end
  else
    print("Tilemap not found: " + name)
  end
  if len_of(l.cells) != l.w * l.h then
    l.cells = []
    for i in range(0, l.w * l.h) then
      append_list(l.cells, 0)
    end
  end
  m.own = l
  fresh_tiles(m)
  draw_stale_tiles()
  return m
end
fn tiles_of(t) then              # the TileMap a thing shows, or null
  if t == null then
    return null
  end
  if not ends_with(t.shape, ".tiles") then
    return null
  end
  return model_of(t.shape).own
end

# ---- drawing: one display list per chunk ----
fn fresh_tiles(m) then           # everything has to be drawn again: after loading, undo, or another picture
  var l = m.own
  l.tex = tile_sheet(l.sheet)
  sheet_params(l)
  m.pic = l.tex[0]
  m.mode = 3
  m.size = [l.w * l.cell, [1.0, l.h * l.cell][l.stand], [l.h * l.cell, 1.0][l.stand]]
  m.tris = 0
  l.wide = to_int((l.w + CHUNK - 1) / CHUNK)
  var many = l.wide * to_int((l.h + CHUNK - 1) / CHUNK)
  while len_of(l.chunks) < many then
    append_list(l.chunks, [next_list, next_list + 1, [], true, null, next_list + 2])
    next_list = next_list + 3
  end
  while len_of(l.chunks) > many then     # shortcut: the display lists of a map that shrinks stay unused until the editor closes
    pop_list(l.chunks)
  end
  for c in l.chunks then
    c[2] = []
    c[3] = true
    c[4] = null
  end
  l.moments = []                         # shortcut: 24 numbers of lists stay unused each time, there are two billion
  l.round = 1
  for k in l.kinds then
    var step = l.round
    while l.round - to_int(l.round / k[4]) * k[4] != 0 then
      l.round = l.round + step
    end
  end
  l.round = clamp(l.round, 1, 24)        # shortcut: tiles whose numbers of pictures have no common round below 24 jump once per round
  if l.list == 0 then
    l.list = next_list
    next_list = next_list + 1
  end
  gl_ii("glNewList", l.list, 4864)       # all pictures first, then the colours: those change the ink
  for i in [0, 1] then
    for c in l.chunks then
      draw_list(c[i])
    end
  end
  end_list()
  gl_ii("glNewList", m.list, 4864)       # only solid tiles throw shadows, the others are full of holes
  for c in l.chunks then
    draw_list(c[5])
  end
  end_list()
  m.skins = l                            # so draw_skins is called for it
  tiles_changed(l)
end
fn tiles_changed(l) then
  l.version = l.version + 1
  for o in tiles_stale then
    if o.name == l.name then
      return 0
    end
  end
  append_list(tiles_stale, l)
end
fn draw_stale_tiles() then       # called before every picture
  for l in tiles_stale then
    var moving = false
    for i in range(0, len_of(l.chunks)) then
      if l.chunks[i][3] then
        draw_chunk(l, l.chunks[i], i)
      end
      moving = moving or len_of(l.chunks[i][2]) > 0
    end
    if not moving then
      l.moments = []
    end
    for k in range(0, l.round) then
      if moving then
        if k == len_of(l.moments) then
          append_list(l.moments, next_list)
          next_list = next_list + 1
        end
        gl_ii("glNewList", l.moments[k], 4864)
        for c in l.chunks then
          if len_of(c[2]) > 0 then
            draw_list(c[2][k])
          end
        end
        end_list()
      end
    end
  end
  tiles_stale = []
end
fn tile_goes_on(l, x, y, v) then         # outside the map every tile goes on
  if x < 0 or y < 0 or x >= l.w or y >= l.h then
    return 1
  end
  return l.cells[y * l.w + x] == v
end
fn tile_index(l, k, x, y, v) then        # the place on the picture
  if k[1] == "auto" then
    var n = tile_goes_on(l, x, y + 1, v) + 2 * tile_goes_on(l, x + 1, y, v) + 4 * tile_goes_on(l, x, y - 1, v) + 8 * tile_goes_on(l, x - 1, y, v)
    var row = to_int(n / 4)
    return to_int(k[2]) + row * sheet_across(l) + n - row * 4
  end
  return to_int(k[2])
end
fn draw_chunk(l, c, i) then
  var cy = to_int(i / l.wide)
  var x0 = (i - cy * l.wide) * CHUNK
  var y0 = cy * CHUNK
  var x1 = clamp(x0 + CHUNK, 0, l.w)
  var y1 = clamp(y0 + CHUNK, 0, l.h)
  var plain = []
  var hard = []
  var moving = []
  c[3] = false
  gl_ii("glNewList", c[0], 4864)
  begin_shape(QUADS)
  tile_way(l)
  for y in range(y0, y1) then
    for x in range(x0, x1) then
      var v = l.cells[y * l.w + x]
      if v > 0 then
        var k = l.kinds[v - 1]
        if k[3] then
          append_list(hard, [x, y])
        end
        if k[1] == "color" then
          append_list(plain, [x, y, k])
        elif k[4] > 1 and k[1] == "pic" then
          append_list(moving, [x, y, k])
        elif k[1] != "prefab" then
          tile_quad(l, x, y, tile_part(l, tile_index(l, k, x, y, v)))
        end
      end
    end
  end
  end_shape()
  end_list()
  gl_ii("glNewList", c[1], 4864)
  if len_of(plain) > 0 then
    begin_shape(QUADS)
    tile_way(l)
    for p in plain then
      var c3 = tile_color(p[2])
      color(c3[0], c3[1], c3[2])
      tile_quad(l, p[0], p[1], [-1, -1, -1, -1])
    end
    end_shape()
  end
  end_list()
  gl_ii("glNewList", c[5], 4864)
  begin_shape(QUADS)
  for p in hard then
    tile_quad(l, p[0], p[1], [0, 0, 0, 0])
  end
  end_shape()
  end_list()
  draw_chunk_moving(l, c, moving)
end
fn draw_chunk_moving(l, c, moving) then
  if len_of(moving) == 0 then
    c[2] = []
    return 0
  end
  while len_of(c[2]) < l.round then
    append_list(c[2], next_list)
    next_list = next_list + 1
  end
  for i in range(0, l.round) then
    gl_ii("glNewList", c[2][i], 4864)
    begin_shape(QUADS)
    tile_way(l)
    for t in moving then
      var n = t[2][4]
      tile_quad(l, t[0], t[1], tile_part(l, to_int(t[2][2]) + i - to_int(i / n) * n))
    end
    end_shape()
    end_list()
  end
end
fn tile_color(k) then           # "0.2,0.5,1" of a plain tile
  var out = []
  for w in split_string(k[2] + ",0,0", ",") then
    append_list(out, clamp(file_number(w), 0, 1) + 0.0)
  end
  return out
end
fn tile_way(l) then
  if l.stand then
    normal(0, 0, 1)
  else
    normal(0, 1, 0)
  end
end
fn tile_quad(l, x, y, p) then
  var a = (x + 0.0) / l.w - 0.5
  var b = (x + 1.0) / l.w - 0.5
  var c = (y + 0.0) / l.h - 0.5
  var d = (y + 1.0) / l.h - 0.5
  for q in [[a, c, p[0], p[3]], [b, c, p[2], p[3]], [b, d, p[2], p[1]], [a, d, p[0], p[1]]] then
    c_run(uv_f, SIG_UV, [33985, q[2], q[3]])
    if l.stand then
      vertex(q[0], q[1], 0)
    else
      vertex(q[0], 0, 0 - q[1])
    end
  end
end
fn draw_tiles(t, m) then         # called by draw_skins
  if t.flat != null then         # it lies in a 2D layer, see flat.arc
    return 0
  end
  var l = m.own
  use_pictures([0, 3][m.pic != 0], m, m.pic)
  push()
  place_thing(t)
  scale(t.sx, t.sy, t.sz)
  color(t.r, t.g, t.b)
  material(t.glow, 0)
  draw_list(l.list)
  var all = len_of(l.moments)
  if all > 0 then
    color(t.r, t.g, t.b)
    var n = to_int(scene_time * l.speed)
    draw_list(l.moments[clamp(n - to_int(n / all) * all, 0, all - 1)])
  end
  pop()
end

# ---- places and changes ----
# The tile under a ray, in metres seen from the thing: [distance, column, row], also beside the map, or null.
fn tile_ray(t, l, o, d) then
  var a = axes(t.rx, t.ry, t.rz)
  o = [dot(o, a[0]), dot(o, a[1]), dot(o, a[2])]
  d = [dot(d, a[0]), dot(d, a[1]), dot(d, a[2])]
  var deep = [1, 2][l.stand]
  if abs(d[deep]) < 0.00001 then
    return null
  end
  var far = (0 - o[deep]) / d[deep]
  if far < 0.001 then
    return null
  end
  var x = o[0] + d[0] * far
  var y = o[3 - deep] + d[3 - deep] * far
  if l.stand then
    return [far, floor((x / t.sx + 0.5) * l.w), floor((y / t.sy + 0.5) * l.h)]
  end
  return [far, floor((x / t.sx + 0.5) * l.w), floor((0.5 - y / t.sz) * l.h)]
end
fn put_tile(l, x, y, v) then
  if x < 0 or y < 0 or x >= l.w or y >= l.h then
    return false
  end
  var i = y * l.w + x
  if l.cells[i] == v then
    return false
  end
  l.cells[i] = v
  var c = to_int(y / CHUNK) * l.wide + to_int(x / CHUNK)
  l.chunks[c][3] = true
  l.chunks[c][4] = null
  for q in [[x - 1, y], [x + 1, y], [x, y - 1], [x, y + 1]] then      # the edges of the neighbours change too
    if q[0] >= 0 and q[1] >= 0 and q[0] < l.w and q[1] < l.h then
      l.chunks[to_int(q[1] / CHUNK) * l.wide + to_int(q[0] / CHUNK)][3] = true
    end
  end
  tiles_changed(l)
  return true
end
fn tiles_stamp(l) then           # changes with the tiles, baked light looks at it
  var sum = 0.0
  for i in range(0, l.w * l.h) then
    sum = sum + l.cells[i] * (1 + i * 0.0001)
  end
  return sum
end
fn tile_number(l, name) then     # 0 for "" and for names nobody knows
  for i in range(0, len_of(l.kinds)) then
    if l.kinds[i][0] == name then
      return i + 1
    end
  end
  return 0
end

# ---- colliders: few large boxes ----
fn tile_boxes(l, i, solid) then          # of one chunk: [x, y, tiles wide, tiles high]. solid false: every painted tile
  var cy = to_int(i / l.wide)
  var x0 = (i - cy * l.wide) * CHUNK
  var y0 = cy * CHUNK
  var x1 = clamp(x0 + CHUNK, 0, l.w)
  var y1 = clamp(y0 + CHUNK, 0, l.h)
  var wide = x1 - x0
  var free = []
  for y in range(y0, y1) then
    for x in range(x0, x1) then
      var v = l.cells[y * l.w + x]
      if v > 0 and solid then
        v = l.kinds[v - 1][3]
      end
      append_list(free, v > 0)
    end
  end
  var out = []
  var high = y1 - y0
  for y in range(0, high) then
    var x = 0
    while x < wide then
      if free[y * wide + x] then
        var n = x
        while n < wide - 1 and free[y * wide + clamp(n + 1, 0, wide - 1)] then
          n = n + 1
        end
        var top = y
        var more = true
        while more and top < high - 1 then
          for q in range(x, n + 1) then
            if not free[(top + 1) * wide + q] then
              more = false
              break
            end
          end
          top = top + more
        end
        for r in range(y, top + 1) then
          for q in range(x, n + 1) then
            free[r * wide + q] = false
          end
        end
        append_list(out, [x0 + x, y0 + y, n - x + 1, top - y + 1])
        x = n
      end
      x = x + 1
    end
  end
  return out
end
# The colliders of a map: boxes like those of a Box Collider. deep: metres of a standing map. high: walls of a lying one.
fn tile_hulls(t, deep, high, ground, only) then        # only: numbers of chunks, or null for all
  var l = tiles_of(t)
  var out = []
  if l == null then
    return out
  end
  for i in range(0, len_of(l.chunks)) then
    if only != null then
      if not contains(only, i) then
        continue
      end
    end
    var c = l.chunks[i]
    if c[4] == null then
      c[4] = [tile_boxes(l, i, true), []]
      if not l.stand then
        c[4][1] = tile_boxes(l, i, false)
      end
    end
    for way in [0, 1] then
      if way == 0 or ground then
        for b in c[4][way] then
          var x = (b[0] + b[2] / 2.0) / l.w - 0.5
          var y = (b[1] + b[3] / 2.0) / l.h - 0.5
          var size = [(b[2] + 0.0) / l.w, (b[3] + 0.0) / l.h, deep / abs(t.sz)]
          var at = [x, y, 0.0]
          if not l.stand then
            var tall = [high, 0.2][way]            # the ground is 20 cm thick, its upper side is the picture
            size = [size[0], tall / abs(t.sy), size[1]]
            at = [x, [0.5, -0.5][way] * tall / t.sy, 0 - y]
          end
          var h = make_hull(t, "box_collider", at, size, 0.5, 1.0)
          place_hull(h)
          h.chunk = i
          append_list(out, h)
        end
      end
    end
  end
  return out
end
fn add_tile_hulls(t, c, only) then       # in the running game, called by add_hull
  if t.hulls == null then
    t.hulls = []
  end
  var rig = rig_above(t)
  for h in tile_hulls(t, c.deep, c.high, c.ground, only) then
    h.trigger = c.trigger
    h.grip = c.grip
    h.bounce = c.bounce
    h.one_way = c.one_way and not c.trigger
    h.rig = rig
    append_list(hulls, h)
    append_list(t.hulls, h)
    if rig == null then
      append_list(loose, h)
      if many_on then
        hull_put(h)
      end
      add_fixed(h)
    else
      append_list(rig.hulls, h)
    end
  end
  if rig != null then
    weigh(rig)
  end
end

# ---- for scripts. map: the object with the tilemap, or its name. Columns count from the left, rows from below ----
fn map_thing(map) then
  if typeof(map) == "string" then
    return find(map)
  end
  return map
end
fn map_of(map) then
  var l = tiles_of(map_thing(map))
  if l == null then
    RuntimeError("This object has no tilemap.")
  end
  return l
end
fn tile_at(map, x, y) then       # the name of the tile, "" for none
  var l = map_of(map)
  x = floor(x)
  y = floor(y)
  if x < 0 or y < 0 or x >= l.w or y >= l.h then
    return ""
  end
  var v = l.cells[y * l.w + x]
  if v == 0 then
    return ""
  end
  return l.kinds[v - 1][0]
end
var hulls_waiting = []           # [thing, chunks that changed]: their colliders are made again once per picture
fn set_tile(map, x, y, name) then        # "" takes the tile away
  var l = map_of(map)
  var v = tile_number(l, name)
  if v == 0 and name != "" then
    RuntimeError("The tilemap " + l.name + " has no tile called " + name + ".")
  end
  x = floor(x)
  y = floor(y)
  if put_tile(l, x, y, v) then
    l.used = true
    var c = to_int(y / CHUNK) * l.wide + to_int(x / CHUNK)
    for t in things then
      if t.shape == l.name and t.hulls != null then
        var known = false
        for w in hulls_waiting then
          if w[0].id == t.id then
            known = true
            if not contains(w[1], c) then
              append_list(w[1], c)
            end
          end
        end
        if not known then
          append_list(hulls_waiting, [t, [c]])
        end
      end
    end
  end
end
fn tile_of_place(map, x, y, z) then      # [column, row] of a place in the scene, or null beside the map
  var t = map_thing(map)
  var l = map_of(map)
  var a = axes(t.rx, t.ry, t.rz)
  var o = [x - t.x, y - t.y, z - t.z]
  var c = floor((dot(o, a[0]) / t.sx + 0.5) * l.w)
  var r = floor((dot(o, a[1]) / t.sy + 0.5) * l.h)
  if not l.stand then
    r = floor((0.5 - dot(o, a[2]) / t.sz) * l.h)
  end
  if c < 0 or r < 0 or c >= l.w or r >= l.h then
    return null
  end
  return [c, r]
end
fn tiles_tick() then             # once per picture of the game
  if len_of(hulls_waiting) == 0 then
    return 0
  end
  var list = hulls_waiting
  hulls_waiting = []
  for w in list then
    var t = w[0]
    if not t.gone and t.hulls != null then
      drop_tile_hulls(t, w[1])
      for p in t.parts then
        if p.brain != null and p.kind == "tile_collider" then
          add_tile_hulls(t, p.brain, w[1])
        end
      end
    end
  end
end
fn other_hulls(list, t, only) then
  var left = []
  for h in list then
    if h.chunk < 0 then
      append_list(left, h)
    elif h.t.id != t.id or not contains(only, h.chunk) then
      append_list(left, h)
    end
  end
  return left
end
fn drop_tile_hulls(t, only) then         # like drop_hulls, but only the boxes of some chunks
  var all = t.hulls
  t.hulls = []
  for h in all then
    if h.chunk >= 0 and contains(only, h.chunk) then
      append_list(t.hulls, h)
    end
  end
  wake_near(t)
  for h in t.hulls then
    h.moving = 2
    hull_take(h)
    for cx in range(floor(h.x0 / CELL), floor(h.x1 / CELL) + 1) then
      for cz in range(floor(h.z0 / CELL), floor(h.z1 / CELL) + 1) then
        var n = index_of_cell(cx, cz)
        cells[n] = other_hulls(cells[n], t, only)
      end
    end
  end
  t.hulls = other_hulls(all, t, only)
  hulls = other_hulls(hulls, t, only)
  loose = other_hulls(loose, t, only)
  movers = other_hulls(movers, t, only)
  fixed_big = other_hulls(fixed_big, t, only)
  var rig = rig_above(t)
  if rig != null then
    rig.hulls = other_hulls(rig.hulls, t, only)
  end
end
fn tiles_reset() then            # a new scene begins with the maps from the files
  hulls_waiting = []
  for m in models_ready then
    if m.own != null and ends_with(m.name, ".tiles") then
      if m.own.used then
        m.own.used = false
        read_tiles(m.own, read_text(asset_file("models", m.name)))
        fresh_tiles(m)
      end
    end
  end
end
