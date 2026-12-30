# What of a terrain is drawn, and how finely. Its tiles hang in a tree: four tiles make a square, four of these a larger one ...
# One look at a square decides about everything in it. Large terrains (more than LAND_FINE squares along a side) are drawn
# coarser further away: every level has corners twice as far apart, and near the border of two levels the shader slides the
# corners of the finer one onto those of the coarser one, so there are no cracks and nothing jumps.
# Plants further away than land_board_far() are flat pictures of themselves, taken once from eight sides.

var LAND_FINE = 512
var LAND_LEVEL_FAR = 96.0        # in squares: the finest level ends here, every other one twice as far. Less than 23 would tear holes, a tile must not reach over two levels
var LAND_BOARDS = 0              # metres, from the project settings. 0 = only large terrains, from LAND_BOARDS_USUAL on
var LAND_BOARDS_USUAL = 60.0
var land_eye = null              # where the camera of this picture is. Light and shadow have to choose the same levels as it does

class LandNode
  var level = 0                  # 0 = one tile
  var i = 0                      # its first tile
  var k = 0
  var low = 0.0                  # heights in it, 0 to 1
  var top = 1.0
  var first = 0                  # plants in it stand next to each other in the texture
  var many = 0
  var kinds = null               # one tile: [[kind, first plant, how many], ...]
  var fresh = null               # while plants are sorted in
  var kids = []
end
fn land_tree(l) then
  if l.top_node != null then
    if l.top_node[1] == l.n then
      return l.top_node[0]
    end
  end
  var wide = tiles_along(l)
  l.leaves_by_tile = []
  for i in range(0, wide * wide) then
    append_list(l.leaves_by_tile, null)
  end
  var level = 0
  while 2 ^ level < wide then
    level = level + 1
  end
  l.top_node = [land_grow(l, level, 0, 0, wide), l.n]
  return l.top_node[0]
end
fn land_grow(l, level, i, k, wide) then
  var o = LandNode()
  o.level = level
  o.i = i
  o.k = k
  if level == 0 then
    o.kinds = []
    l.leaves_by_tile[k * wide + i] = o
    return o
  end
  var half = to_int(2 ^ (level - 1))
  for at in [[0, 0], [1, 0], [0, 1], [1, 1]] then
    if i + at[0] * half < wide and k + at[1] * half < wide then
      append_list(o.kids, land_grow(l, level - 1, i + at[0] * half, k + at[1] * half, wide))
    end
  end
  return o
end
# After a brush: the lowest and highest place of the tiles in these rows, and of everything above them.
fn land_measure(l, from, to) then
  var top = land_tree(l)
  var wide = tiles_along(l)
  var n = l.n
  var high = l.high
  for k in range(clamp(to_int((from - 1) / LAND_TILE), 0, wide), clamp(to_int(to / LAND_TILE) + 1, 0, wide)) then
    for i in range(0, wide) then
      var a = 1000.0
      var b = -1000.0
      for z in range(k * LAND_TILE, clamp((k + 1) * LAND_TILE, 0, n) + 1) then
        for at in range(z * (n + 1) + i * LAND_TILE, z * (n + 1) + clamp((i + 1) * LAND_TILE, 0, n) + 1) then
          var h = high[at]
          if h < a then
            a = h
          end
          if h > b then
            b = h
          end
        end
      end
      var o = l.leaves_by_tile[k * wide + i]
      o.low = a
      o.top = b
      breathe()
    end
  end
  land_sum(top)
end
fn land_sum(o) then              # heights and plants of a square from those in it
  if o.level == 0 then
    return 0
  end
  o.low = 1000.0
  o.top = -1000.0
  o.many = 0
  for c in o.kids then
    land_sum(c)
    o.low = clamp(o.low, -1000.0, c.low)
    o.top = clamp(o.top, c.top, 1000.0)
    o.many = o.many + c.many
  end
  o.first = o.kids[0].first
end
# Puts the plants into the texture. With flat pictures in the order of the tree, so that one command can draw a whole square of
# them. Else kind after kind: the place in the texture decides how the leaves lie, and they must not change in old projects.
fn sort_plants(l) then
  var top = land_tree(l)
  var wide = tiles_along(l)
  for o in l.leaves_by_tile then
    o.fresh = null
    o.kinds = []
    o.many = 0
  end
  var names = []
  for f in LAND_PLANTS then
    append_list(names, f[0])
  end
  for p in l.plants then
    var o = l.leaves_by_tile[clamp(to_int(p[2] * l.n / LAND_TILE), 0, wide - 1) * wide + clamp(to_int(p[1] * l.n / LAND_TILE), 0, wide - 1)]
    if o.fresh == null then
      o.fresh = []
    end
    append_list(o.fresh, [index_in(names, p[0]), p])
    breathe()
  end
  var rows = to_int((len_of(l.plants) + 1023) / 1024)
  if rows == 0 then
    rows = 1
  end
  var buf = alloc(rows * 1024 * 16)
  l.in_order = land_wants_order(l)
  if l.in_order then
    land_plant_all(top, buf, 0)
  else
    var at = 0
    for kind in l.kinds_here then
      for o in l.leaves_by_tile then
        if o.fresh != null then
          at = land_plant(o, kind, buf, at)
          breathe()
        end
      end
    end
  end
  for o in l.leaves_by_tile then
    o.fresh = null
  end
  land_sum(top)
  tex_image(l.tex[2], 34836, 1024, rows, 6408, 5124, null)
  call(gl, "glTexSubImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 0, 0, 1024, rows, 6408, 5124, buf])
  call(libc, "free", [V, P], [buf])
end
fn land_wants_order(l) then
  return l.n > LAND_FINE or LAND_BOARDS > 0
end
fn land_plant_all(o, buf, at) then       # gives the number of the next free place
  if o.level > 0 then
    for c in o.kids then
      at = land_plant_all(c, buf, at)
    end
    return at
  end
  o.first = at
  if o.fresh != null then
    for kind in range(0, len_of(LAND_PLANTS)) then
      at = land_plant(o, kind, buf, at)
    end
    breathe()
  end
  return at
end
fn land_plant(o, kind, buf, at) then     # the plants of one kind in one tile
  var from = at
  for f in o.fresh then
    if f[0] == kind then
      var p = f[1]
      var to = offset(buf, at * 16)
      put_int(to, to_int(p[1] * 1000000000))
      put_int(offset(to, 4), to_int(p[2] * 1000000000))
      put_int(offset(to, 8), to_int(p[3] * 50000000))
      put_int(offset(to, 12), to_int((kind + clamp(p[4], 0, 0.99999)) / 16 * 1000000000))
      at = at + 1
    end
  end
  if at > from then
    append_list(o.kinds, [kind, from, at - from])
    o.many = o.many + at - from
  end
  return at
end

# ---- what is in view ----
# 0 nothing of a ball can be seen, 1 a part, 2 all of it. land_see says who looks: ["view", directions, x, y, z, how far it opens
# to the side, upwards, how far it sees], ["sun", directions, x, y, z, half the size of its box, how far above it things count too]
# or ["flat", directions, x, y, z, half the width, half the height, how far] for a camera without perspective.
fn land_where(x, y, z, r) then
  var s = land_see
  if s == null then
    return 2
  end
  var m = s[1]
  x = x - s[2]
  y = y - s[3]
  z = z - s[4]
  var a = abs(x * m[0][0] + y * m[0][1] + z * m[0][2])
  var b = abs(x * m[1][0] + y * m[1][1] + z * m[1][2])
  var c = x * m[2][0] + y * m[2][1] + z * m[2][2]
  if s[0] == "sun" then
    if a > r + s[5] or b > r + s[5] or c > r + s[5] or c < 0 - r - s[5] - s[6] then
      return 0
    end
    return 1 + (a < s[5] - r and b < s[5] - r and c < s[5] - r and c > r - s[5] - s[6])
  end
  c = 0 - c
  if c < 0 - r or c > s[7] + r then
    return 0
  end
  if s[0] == "flat" then
    if a > r + s[5] or b > r + s[6] then
      return 0
    end
    return 1 + (a < s[5] - r and b < s[6] - r and c > r and c < s[7] - r)
  end
  var ra = r * (1 + s[5] * s[5]) ^ 0.5
  var rb = r * (1 + s[6] * s[6]) ^ 0.5
  if a > c * s[5] + ra or b > c * s[6] + rb then
    return 0
  end
  return 1 + (c > r and c < s[7] - r and a < c * s[5] - ra and b < c * s[6] - rb)
end
fn land_board_far(l) then        # from here on plants are flat pictures, 0 = never
  if land_eye == null then
    return 0.0
  end
  if LAND_BOARDS > 0 then
    return LAND_BOARDS + 0.0
  end
  return [0.0, LAND_BOARDS_USUAL][l.n > LAND_FINE]
end
# One walk through the tree: fills these for the pass that draws now.
var walk_l = null
var walk_t = null
var walk_d = null                # the terrain's directions
var walk_x = 0.0                 # the camera seen from its middle
var walk_y = 0.0
var walk_z = 0.0
var walk_tx = 0.0                # metres per tile
var walk_tz = 0.0
var walk_coarse = false          # with levels
var walk_boards = 0.0
var walk_whole = []              # ground as it is: [first tile x, z, tiles along x, z]
var walk_levels = []             # ground with levels: [first square x, z, step, squares per mesh]
var walk_plants = []             # per kind [first, how many, first, how many ...]
var walk_flat = []               # plants that are pictures: first, how many, first, how many ...
fn land_walk(l, t, d) then
  walk_l = l
  walk_t = t
  walk_d = d
  walk_tx = t.sx / l.n * LAND_TILE
  walk_tz = t.sz / l.n * LAND_TILE
  walk_coarse = l.n > LAND_FINE and land_eye != null
  walk_boards = land_board_far(l)
  if land_eye != null then
    var x = land_eye[0] - t.x
    var y = land_eye[1] - t.y
    var z = land_eye[2] - t.z
    walk_x = x * d[0][0] + y * d[0][1] + z * d[0][2]
    walk_y = clamp(abs(x * d[1][0] + y * d[1][1] + z * d[1][2]) - t.sy / 2, 0, 1000000)
    walk_z = x * d[2][0] + y * d[2][1] + z * d[2][2]
  end
  walk_whole = []
  walk_levels = []
  walk_flat = []
  walk_plants = []
  for i in range(0, len_of(LAND_PLANTS)) then
    append_list(walk_plants, [])
  end
  land_step(land_tree(l), 1, walk_coarse)
end
fn land_far_of(o, wide) then     # metres from the camera to the nearest place of a square, height does not count
  var x = clamp(walk_x, o.i * walk_tx - walk_t.sx / 2, (o.i + wide) * walk_tx - walk_t.sx / 2) - walk_x
  var z = clamp(walk_z, o.k * walk_tz - walk_t.sz / 2, (o.k + wide) * walk_tz - walk_t.sz / 2) - walk_z
  return (x * x + z * z + walk_y * walk_y) ^ 0.5
end
fn land_step(o, seen, ground) then       # ground: its ground is not drawn yet
  var t = walk_t
  var wide = to_int(2 ^ o.level)
  if seen == 1 then
    var a = (o.i + wide * 0.5) * walk_tx - t.sx / 2
    var b = (o.k + wide * 0.5) * walk_tz - t.sz / 2
    var h = ((o.low + o.top) * 0.5 - 0.5) * t.sy
    var x = wide * walk_tx
    var y = (o.top - o.low) * t.sy
    var z = wide * walk_tz
    var d = walk_d
    seen = land_where(t.x + d[0][0] * a + d[1][0] * h + d[2][0] * b, t.y + d[0][1] * a + d[1][1] * h + d[2][1] * b, t.z + d[0][2] * a + d[1][2] * h + d[2][2] * b, (x * x + y * y + z * z) ^ 0.5 / 2 + 8)
    if seen == 0 then
      return 0
    end
  end
  if ground then
    var far = land_far_of(o, wide)
    var cell = walk_tx / LAND_TILE
    if o.level == 0 or far > LAND_LEVEL_FAR * cell * 2 ^ (o.level - 1) then
      append_list(walk_levels, [o.i * LAND_TILE, o.k * LAND_TILE, wide, LAND_TILE])
      ground = false
    end
  end
  var go_on = o.many > 0 and o.level > 0
  if walk_coarse then
    if go_on and seen == 2 and walk_boards > 0 then
      go_on = land_far_of(o, wide) < walk_boards
    end
    if not go_on and not ground then
      if o.many > 0 then
        land_plants(o, wide)
      end
      return 0
    end
  elif o.level > 0 and seen == 2 and o.many == 0 or o.level == 0 then
    var n = tiles_along(walk_l)
    append_list(walk_whole, [o.i, o.k, clamp(wide, 0, n - o.i), clamp(wide, 0, n - o.k)])
    if o.many > 0 then
      land_plants(o, wide)
    end
    return 0
  end
  for c in o.kids then
    if ground then               # a part that is further away keeps the step of the whole
      if land_far_of(c, wide / 2) > LAND_LEVEL_FAR * walk_tx / LAND_TILE * 2 ^ (o.level - 1) then
        append_list(walk_levels, [c.i * LAND_TILE, c.k * LAND_TILE, wide, LAND_TILE / 2])
        land_step(c, seen, false)
        continue
      end
    end
    land_step(c, seen, ground)
  end
end
fn land_plants(o, wide) then
  if walk_boards > 0 then
    var n = len_of(walk_flat)
    var joined = false
    if n > 0 then
      joined = walk_flat[n - 2] + walk_flat[n - 1] == o.first
    end
    if joined then
      walk_flat[n - 1] = walk_flat[n - 1] + o.many
    else
      append_list(walk_flat, o.first)
      append_list(walk_flat, o.many)
    end
    if land_far_of(o, wide) >= walk_boards then
      return 0
    end
  end
  for g in o.kinds then
    var list = walk_plants[g[0]]
    append_list(list, g[1])
    append_list(list, g[2])
  end
end

# ---- drawing ----
var land_meshes = []             # [squares, vertex array, corners]
fn land_mesh(n) then
  for m in land_meshes then
    if m[0] == n then
      return m
    end
  end
  var m = Model()
  m.list = land_tile_shape()
  if n != LAND_TILE then
    m.list = new_list()
    begin_shape(4)
    for k in range(0, n) then
      for i in range(0, n) then
        for c in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]] then
          vertex(i + c[0], 0, k + c[1])
        end
      end
    end
    end_shape()
    end_list()
  end
  var b = crowd_shape(m)
  append_list(land_meshes, [n, b[0], b[1]])
  return land_meshes[len_of(land_meshes) - 1]
end
fn draw_ground(u) then
  if walk_coarse then
    var last = 0
    var mesh = null
    for w in walk_levels then
      if w[3] != last then
        last = w[3]
        mesh = land_mesh(to_int(last))
        gl_i("glBindVertexArray", mesh[1])
      end
      c_run(uniform3f_f, SIG_IFFF, [u[3], w[0], w[1], 0])
      c_run(uniform3f_f, SIG_IFFF, [u[14], w[2], LAND_LEVEL_FAR * walk_tx / LAND_TILE * w[2], last])
      c_run(instanced_f, SIG_IIII, [4, 0, mesh[2], 1])
      drawn_tris = drawn_tris + mesh[2] / 3
    end
    set3(u[14], 0, 0, 0)
  else
    var mesh = land_mesh(LAND_TILE)
    gl_i("glBindVertexArray", mesh[1])
    for w in walk_whole then
      c_run(uniform3f_f, SIG_IFFF, [u[3], w[0] * LAND_TILE, w[1] * LAND_TILE, w[2]])
      c_run(instanced_f, SIG_IIII, [4, 0, mesh[2], w[2] * w[3]])
    end
  end
  gl_i("glBindVertexArray", 0)
end
fn draw_plants(u) then
  set1(u[15], walk_boards)
  for kind in range(0, len_of(LAND_PLANTS)) then
    var list = walk_plants[kind]
    if len_of(list) > 0 then
      var mesh = plant_mesh(LAND_PLANTS[kind][0])
      gl_i("glBindVertexArray", mesh[1])
      var i = 0
      while i < len_of(list) then
        c_run(uniform3f_f, SIG_IFFF, [u[3], list[i], 0, 0])
        c_run(instanced_f, SIG_IIII, [4, 0, mesh[2], list[i + 1]])
        drawn_tris = drawn_tris + mesh[2] / 3 * list[i + 1]
        i = i + 2
      end
    end
  end
end

# ---- flat pictures of plants: eight sides in a row, one row for every kind ----
var BOARD_SIZE = 128
var board_tex = 0
var board_fb = 0
var board_prog = 0
var board_rows = [null, null, null, null, null, null, null, null, null, null, null, null, null, null, null, null]      # half width and height of every kind
var board_array = 0
fn board_ready(kind) then
  if board_rows[kind] != null then
    return 0
  end
  call(gl, "glGetIntegerv", [V, I, P], [36006, size_buf])
  var fb = int_at(size_buf)
  gl_i("glPushAttrib", 551168)     # it may be needed first while only distances are drawn, without colours
  if board_tex == 0 then
    board_tex = gen("glGenTextures")
    tex_image(board_tex, 32856, BOARD_SIZE * 8, BOARD_SIZE * 16, 6408, 5121, null)
    tex_filter(9987, 9729)
    call(gl, "glTexParameteri", [V, I, I, I], [3553, 33085, 3])      # smaller ones would melt into each other
    call(gl, "glTexParameterf", [V, I, I, F], [3553, 34049, -0.6])
    board_fb = gen("glGenFramebuffers")
    gl_ii("glBindFramebuffer", 36160, board_fb)
    attach_texture(36064, board_tex)
    var depth = gen("glGenRenderbuffers")
    gl_ii("glBindRenderbuffer", 36161, depth)
    call(gl, "glRenderbufferStorage", [V, I, I, I, I], [36161, 33190, BOARD_SIZE * 8, BOARD_SIZE * 16])
    call(gl, "glFramebufferRenderbuffer", [V, I, I, I, I], [36160, 36096, 36161, depth])
    board_prog = make_program(ROOT + "/shaders/board.vert", ROOT + "/shaders/board.frag")
    var m = Model()
    m.list = new_list()
    begin_shape(4)
    for c in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]] then
      vertex(c[0], c[1], 0)
    end
    end_shape()
    end_list()
    board_array = crowd_shape(m)[0]
  end
  var prog = prog_now
  var mesh = plant_mesh(LAND_PLANTS[kind][0])
  board_rows[kind] = [mesh[5] * 1.02, mesh[6] * 1.02]
  gl_ii("glBindFramebuffer", 36160, board_fb)
  use_program(board_prog)
  set3(uniform(board_prog, "uSize"), board_rows[kind][0], board_rows[kind][1], 0)
  gl_i("glDisable", 3042)
  gl_i("glDisable", 32926)
  gl_i("glEnable", 3089)
  gl_i("glEnable", 2929)
  gl_i("glDepthFunc", 513)
  gl_i("glDepthMask", 1)
  call(gl, "glColorMask", [V, I, I, I, I], [1, 1, 1, 1])
  gl_i("glBindVertexArray", mesh[1])
  for side in range(0, 8) then
    call(gl, "glViewport", [V, I, I, I, I], [side * BOARD_SIZE, kind * BOARD_SIZE, BOARD_SIZE, BOARD_SIZE])
    call(gl, "glScissor", [V, I, I, I, I], [side * BOARD_SIZE, kind * BOARD_SIZE, BOARD_SIZE, BOARD_SIZE])
    call(gl, "glClearColor", [V, F, F, F, F], [0.2, 0.28, 0.12, 0])
    gl_i("glClear", 16640)
    set1(uniform(board_prog, "uSide"), side / 8.0)
    call(gl, "glDrawArrays", [V, I, I, I], [4, 0, mesh[2]])
  end
  gl_i("glBindVertexArray", 0)
  gl_ii("glBindTexture", 3553, board_tex)
  gl_i("glGenerateMipmap", 3553)
  gl_ii("glBindFramebuffer", 36160, fb)
  call(gl, "glPopAttrib", SIG_V, NONE)
  use_program(prog)
end
fn draw_boards(l, u) then
  if len_of(walk_flat) == 0 then
    return 0
  end
  gl_i("glActiveTexture", 33984)
  for g in l.kinds_here then
    board_ready(g)
    var size = board_rows[g]
    set3(uniform(prog_now, "uBoards[" + to_string(g) + "]"), size[0], size[1], 0)
  end
  set1(u[0], 4)
  set3(u[14], 0, [0, LAND_LEVEL_FAR * walk_tx / LAND_TILE][walk_coarse], 0)
  use_pictures(3, null, board_tex)         # a picture with holes, as tilemaps have them
  gl_i("glBindVertexArray", board_array)
  var i = 0
  while i < len_of(walk_flat) then
    c_run(uniform3f_f, SIG_IFFF, [u[3], walk_flat[i], 0, 0])
    c_run(instanced_f, SIG_IIII, [4, 0, 6, walk_flat[i + 1]])
    drawn_tris = drawn_tris + 2 * walk_flat[i + 1]
    i = i + 2
  end
  use_pictures(0, null, 0)
  set3(u[14], 0, 0, 0)
end
