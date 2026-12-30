# Level of detail: things that are small on the screen are drawn with fewer triangles, or not at all.
# A step of a thing is 0 (the whole model), 1 to 3 (coarser and coarser) or 4 (gone). See components/lod_group.arc.
var LOD_AUTO = 0                 # models with at least so many triangles get steps by themselves, 0 = off
var LOD_USUAL = [0.3, 0.12, 0.04, 0.0]        # the sizes for them, as parts of the height of the picture
var LOD_KEEP = [0.45, 0.15, 0.04]             # how much of the triangles each step may keep
var lod_view = true              # the Scene view may be switched off
var lod_items = []               # what is watched right now
var lod_next = 0                 # look for new ones when draw_turn gets here
var lod_count = -1
class LodItem
  var t = null
  var part = null                # its LOD Group, null when the project setting chose it
  var members = []               # itself and the children that go along
  var wide = 1.0                 # radius of all of it
  var limits = null              # below this size on the screen each step begins, 0 = never
  var models = null              # names of other models for the steps, "" = made from its own
  var size = 0.0                 # now, as a part of the height of the picture
end

# ---- fewer triangles ----
# Corners that lie in the same cell of a grid become one. The coarse model only gets new triangles between corners it
# already has, so pictures, directions and every pose of a moving model stay right.
class MeshBlock                   # a .mesh in memory, taken apart
  var data = null
  var verts = 0
  var tris = 0
  var poses = 1
  var pos = null                 # per corner [x, y, z, u, v, side it faces, x y z in a second pose]
  var tri = null
end
fn half_word(n) then             # -32768 to 32767
  return n - (n > 32767) * 65536
end
fn small_float(at) then          # the 4 bytes of a C float
  var i = int_at(at)
  if i == 0 then
    return 0.0
  end
  var way = 1.0
  if i < 0 then
    i = i + 2147483648
    way = -1.0
  end
  var e = to_int(i / 8388608)
  return way * (1 + (i - e * 8388608) / 8388608.0) * 2.0 ^ (e - 127)
end
fn read_corner(at) then
  var a = int_at(at)
  var y = floor(a / 65536.0)
  var z = int_at(offset(at, 4))
  return [half_word(a - y * 65536), y, half_word(z - floor(z / 65536.0) * 65536)]
end
fn block_of(shape) then
  var b = MeshBlock()
  if ends_with(shape, ".mesh") then
    b.data = load_bytes(asset_file("models", shape))[0]
    var head = split_string(string_at(call(libc, "strdup", [P, P], [b.data])), "|")
    b.verts = to_int(head[1])
    b.tris = to_int(head[2])
    b.poses = to_int(head[3])
  else                             # an .obj: its triangles are packed the same way
    var list = triangles_of(shape)
    b.tris = len_of(list)
    b.verts = b.tris * 3
    b.data = alloc(1024 + b.tris * 12 + b.verts * 24)
    for i in range(0, b.tris) then
      var q = list[i]
      var u = [q[1][0] - q[0][0], q[1][1] - q[0][1], q[1][2] - q[0][2]]
      var w = [q[2][0] - q[0][0], q[2][1] - q[0][1], q[2][2] - q[0][2]]
      var n = [u[1] * w[2] - u[2] * w[1], u[2] * w[0] - u[0] * w[2], u[0] * w[1] - u[1] * w[0]]
      var long = (n[0] ^ 2 + n[1] ^ 2 + n[2] ^ 2) ^ 0.5 + 0.000000001
      for k in [0, 1, 2] then
        var v = i * 3 + k
        put_int(offset(b.data, 1024 + v * 4), v)
        var at = offset(b.data, 1024 + b.tris * 12 + b.verts * 8 + v * 16)
        put_int(at, to_int(q[k][1] * 65530) * 65536 + low_word(q[k][0] * 65530))
        put_int(offset(at, 4), low_word(q[k][2] * 65530))
        put_int(offset(at, 8), to_int(n[1] / long * 32000) * 65536 + low_word(n[0] / long * 32000))
        put_int(offset(at, 12), low_word(n[2] / long * 32000))
      end
    end
  end
  b.tri = []
  for i in range(0, b.tris * 3) then
    append_list(b.tri, int_at(offset(b.data, 1024 + i * 4)))
  end
  b.pos = []
  var uv = 1024 + b.tris * 12
  var from = uv + b.verts * 8
  var other = from + to_int(b.poses / 2) * b.verts * 16
  for i in range(0, b.verts) then
    var p = read_corner(offset(b.data, from + i * 16))
    var n = read_corner(offset(b.data, from + i * 16 + 8))
    var a = [abs(n[0]), abs(n[1]), abs(n[2])]
    var side = 0
    if a[1] > a[0] then
      side = 1
    end
    if a[2] > a[side] then
      side = 2
    end
    var q = p
    if b.poses > 1 then
      q = read_corner(offset(b.data, other + i * 16))
    end
    append_list(b.pos, [p[0], p[1], p[2], small_float(offset(b.data, uv + i * 8)), small_float(offset(b.data, uv + i * 8 + 4)), side * 2 + (n[side] > 0), q[0], q[1], q[2]])
  end
  return b
end
fn low_word(v) then
  v = to_int(v)
  return v + (v < 0) * 65536
end
# The place of a number in a table of [number, value] pairs that is never full.
fn slot_of(table, size, key) then
  var i = key - to_int(key / size) * size
  while table[i] >= 0 and table[i] != key then
    i = i + 1
    if i == size then
      i = 0
    end
  end
  return i
end
fn blank_table(size) then
  var out = []
  for i in range(0, size) then
    append_list(out, -1)
  end
  return out
end
# The corners of the triangles that are left with n cells along every side.
fn cluster(b, n) then
  var size = b.verts * 2 + 7
  var keys = blank_table(size)
  var cells = blank_table(size)
  var cell_of = []
  var mid = []                     # per cell: how many corners, and the sum of their places
  var k = n / 65536.0
  for v in b.pos then
    var key = to_int((v[0] + 32768) * k) + n * (to_int((v[1] + 32768) * k) + n * to_int((v[2] + 32768) * k))
    if b.poses > 1 then            # a hand that only rests on the knee is not part of it
      key = key * n * n * n + to_int((v[6] + 32768) * k) + n * (to_int((v[7] + 32768) * k) + n * to_int((v[8] + 32768) * k))
    end
    var s = slot_of(keys, size, key)
    if keys[s] < 0 then
      keys[s] = key
      cells[s] = len_of(mid)
      append_list(mid, [0, 0.0, 0.0, 0.0, -1, 0.0, []])
    end
    var m = mid[cells[s]]
    m[0] = m[0] + 1
    m[1] = m[1] + v[0]
    m[2] = m[2] + v[1]
    m[3] = m[3] + v[2]
    append_list(cell_of, cells[s])
  end
  # the corner nearest to the middle stands for the cell
  for i in range(0, b.verts) then
    var v = b.pos[i]
    var m = mid[cell_of[i]]
    var d = (v[0] - m[1] / m[0]) ^ 2 + (v[1] - m[2] / m[0]) ^ 2 + (v[2] - m[3] / m[0]) ^ 2
    if m[4] < 0 or d < m[5] then
      m[4] = i
      m[5] = d
    end
  end
  # but at an edge, or where the picture has a seam, each side keeps a corner of its own, as near to that one as it has
  var group_of = []
  for i in range(0, b.verts) then
    var v = b.pos[i]
    var m = mid[cell_of[i]]
    var c = b.pos[m[4]]
    var d = (v[0] - c[0]) ^ 2 + (v[1] - c[1]) ^ 2 + (v[2] - c[2]) ^ 2
    var mine = null
    for g in m[6] then
      if mine == null and g[0] == v[5] and abs(g[1] - v[3]) < 0.1 and abs(g[2] - v[4]) < 0.1 then
        mine = g
      end
    end
    if mine == null then
      mine = [v[5], v[3], v[4], i, d]
      append_list(m[6], mine)
    elif d < mine[4] then
      mine[3] = i
      mine[4] = d
    end
    append_list(group_of, mine)
  end
  var out = []
  size = b.tris * 2 + 7
  var seen = blank_table(size)
  var many = len_of(mid)
  var tri = b.tri
  for i in range(0, b.tris) then
    var p = tri[i * 3]
    var q = tri[i * 3 + 1]
    var r = tri[i * 3 + 2]
    var a = cell_of[p]
    var c = cell_of[q]
    var d = cell_of[r]
    if a != c and c != d and a != d then
      var key = 0                  # the same triangle again is left out, one that faces the other way is not
      if a < c and a < d then
        key = (a * many + c) * many + d
      elif c < d then
        key = (c * many + d) * many + a
      else
        key = (d * many + a) * many + c
      end
      var s = slot_of(seen, size, key)
      if seen[s] < 0 then
        seen[s] = key
        append_list(out, group_of[p][3])
        append_list(out, group_of[q][3])
        append_list(out, group_of[r][3])
      end
    end
  end
  return out
end
# The three coarser models of a model, made when they are needed for the first time.
fn lod_models(m) then
  if m.lods != null then
    return m.lods
  end
  m.lods = [m, m, m]
  if m.land != null or m.tris < 60 then         # shortcut: ball, cylinder, cone and capsule stay whole, they are small already
    return m.lods
  end
  if m.kit != null then
    return kit_lods(m)
  end
  var b = block_of(m.name)
  var n = 96
  var step = 0
  while step < 3 then
    var list = cluster(b, n)
    while step < 3 then
      var most = b.tris * 3 * LOD_KEEP[step]
      if len_of(list) > most and n > 4 then          # half as many cells along a side leave about a quarter of them
        n = to_int(clamp(n * clamp((most / len_of(list)) ^ 0.5 * 1.05, 0.2, 0.9), 4, 96))
        break
      end
      m.lods[step] = coarse_model(m, b, list, step)
      step = step + 1
    end
  end
  call(libc, "free", [V, P], [b.data])
  return m.lods
end
fn coarse_model(base, b, list, step) then
  var m = Model()
  m.name = base.name + " step " + to_string(step + 1)
  m.tris = to_int(len_of(list) / 3)
  m.verts = b.verts
  m.poses = b.poses
  m.size = base.size
  m.pic = base.pic
  m.bump = base.bump
  m.kind = base.kind
  m.traits = base.traits
  m.moves = base.moves
  var place = alloc(len_of(list) * 4 + 4)
  for i in range(0, len_of(list)) then
    put_int(offset(place, i * 4), list[i])
  end
  m.index = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34963, m.index)
  call(gl, "glBufferData", [V, I, I, P, I], [34963, m.tris * 12, place, 35044])
  call(libc, "free", [V, P], [place])
  m.buffer = base.buffer                        # moving models share their corners
  if b.poses == 1 then
    m.buffer = gen("glGenBuffers")
    gl_ii("glBindBuffer", 34962, m.buffer)
    call(gl, "glBufferData", [V, I, I, P, I], [34962, b.verts * 24, offset(b.data, 1024 + b.tris * 12), 35044])
  end
  point_at_pose(m, 0, 0)
  m.list = new_list()
  push()
  scale(1 / 65534.0, 1 / 65534.0, 1 / 65534.0)
  call(gl, "glDrawElements", [V, I, I, I, I], [4, m.tris * 3, 5125, 0])
  pop()
  end_list()
  end_pose()
  if b.poses == 1 then
    call(gl, "glDeleteBuffers", [V, I, P], [1, one_id(m.buffer)])
    call(gl, "glDeleteBuffers", [V, I, P], [1, one_id(m.index)])
  end
  return m
end

# ---- who is drawn how ----
fn lod_part(t) then
  for p in t.parts then
    if p.kind == "lod_group" then
      if p.on then
        return p
      end
    end
  end
  return null
end
fn lod_value(p, name, usual) then           # in the game from the running component, in the editor from its text
  if p.brain == null then
    return val_of(p, name, usual)
  elif name == "step_1" then
    return p.brain.step_1
  elif name == "step_2" then
    return p.brain.step_2
  elif name == "step_3" then
    return p.brain.step_3
  elif name == "gone" then
    return p.brain.gone
  elif name == "model_1" then
    return p.brain.model_1
  elif name == "model_2" then
    return p.brain.model_2
  elif name == "model_3" then
    return p.brain.model_3
  end
  return p.brain.children
end
fn lod_find() then
  lod_next = draw_turn + 15
  lod_count = len_of(things)
  var before = lod_items
  lod_items = []
  if lod_view then
    for t in with_part("lod_group") then
      var p = null
      if len_of(t.parts) > 0 then
        p = lod_part(t)
      end
      if p != null then
        var i = LodItem()
        i.t = t
        i.part = p
        i.limits = []
        for one in [["step_1", "30.0"], ["step_2", "12.0"], ["step_3", "4.0"], ["gone", "0.0"]] then
          append_list(i.limits, to_float(to_string(lod_value(p, one[0], one[1]))) / 100)
        end
        i.models = [lod_value(p, "model_1", ""), lod_value(p, "model_2", ""), lod_value(p, "model_3", "")]
        i.members = []
        lod_family(i, t, to_string(lod_value(p, "children", "true")) != "false")
        append_list(lod_items, i)
      end
    end
  end
  if lod_view and LOD_AUTO > 0 then
    for t in things then
      if t.lod_turn != lod_next and has_mesh(t) then
        var m = model_of(t.shape)
        if m.tris >= LOD_AUTO and m.land == null then
          var i = LodItem()
          i.t = t
          i.limits = LOD_USUAL
          i.members = [t]
          i.wide = (t.sx * t.sx + t.sy * t.sy + t.sz * t.sz) ^ 0.5 * 0.5
          t.lod_turn = lod_next
          lod_models(m)
          append_list(lod_items, i)
        end
      end
    end
  end
  for i in before then                       # who is no longer watched gets the whole model back
    for t in i.members then
      if t.lod > 0 and t.lod_turn != lod_next and not t.gone then
        t.lod = 0
        dress(t)
      end
    end
  end
end
fn lod_family(i, t, all) then
  if has_mesh(t) then
    append_list(i.members, t)
    lod_models(model_of(t.shape))            # while the scene is loading, not in the middle of the game
    t.lod_turn = lod_next
    var far = ((t.x - i.t.x) ^ 2 + (t.y - i.t.y) ^ 2 + (t.z - i.t.z) ^ 2) ^ 0.5 + (t.sx * t.sx + t.sy * t.sy + t.sz * t.sz) ^ 0.5 * 0.5
    if far > i.wide or len_of(i.members) == 1 then
      i.wide = far
    end
  end
  if all then
    for k in t.kids then
      if lod_part(k) == null then
        lod_family(i, k, true)
      end
    end
  end
end
# Before a picture: which step everybody has, seen from here. open: how far the view opens per metre.
fn lod_choose(cam, open) then
  if draw_turn >= lod_next or len_of(things) != lod_count then
    lod_find()
  end
  for i in lod_items then
    var t = i.t
    var far = ((t.x - cam.x) ^ 2 + (t.y - cam.y) ^ 2 + (t.z - cam.z) ^ 2) ^ 0.5
    i.size = i.wide / (far * open + 0.001)
    var want = 0
    for s in [0, 1, 2, 3] then
      var limit = i.limits[s]
      if i.members[0].lod > s then              # going back takes a little more, or it would flicker at the border
        limit = limit * 1.1
      end
      if i.size < limit then
        want = s + 1
      end
    end
    for o in i.members then
      if o.lod != want or o.shape != o.shape_was then
        lod_dress(i, o, want)
      end
    end
  end
end
fn lod_dress(i, t, step) then
  dress(t)
  t.lod = step
  if t.model == null or step == 0 then
    return 0
  end
  if t.model.land != null then
    return 0
  end
  if step == 4 then
    t.model = null
    return 0
  end
  if i.models != null and t.id == i.t.id then
    if i.models[step - 1] != "" then
      t.model = model_of(i.models[step - 1])
      return 0
    end
  end
  t.model = lod_models(t.model)[step - 1]
end
# What the Inspector says about a thing: [how it is drawn now, triangles of every step].
fn lod_words(t) then
  var names = ["the whole model", "step 1", "step 2", "step 3", "not drawn"]
  var tris = []
  var models = ["", "", ""]
  var size = 0.0
  for i in lod_items then
    if i.t.id == t.id then
      size = i.size
      if i.models != null then
        models = i.models
      end
    end
  end
  if has_mesh(t) then
    var m = model_of(t.shape)
    append_list(tris, m.tris)
    for s in [0, 1, 2] then
      if models[s] != "" then
        append_list(tris, model_of(models[s]).tris)
      else
        append_list(tris, lod_models(m)[s].tris)
      end
    end
  end
  return [names[t.lod], tris, size]
end
