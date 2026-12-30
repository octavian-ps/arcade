# Shapes that are built in the editor: points, and faces with any number of corners. Kept as text in .shape files.
# Only used through render.arc. The tools that change them are in level.arc.
class Shape
  var name = ""
  var points = []                # [x, y, z] in metres from its middle
  var faces = []                 # [material, [numbers of its points, against the clock seen from outside]]
  var skins = []                 # materials 1, 2, ...: [look, r, g, b, glow, picture size]. Material 0 is the object's own.
  var soft = false               # round sides are shaded round
  var size = [1.0, 1.0, 1.0]
  var state = 0                  # which text of land_texts it is, for undo, and which one lies on the disk
  var saved = 0
  var waits = false
  var stamp = 0.0                # changes with the shape, baked light looks at it
  var groups = []                # what draw_skins draws: [material, list]
  var lists = []                 # the display lists it has, to use them again
end
var SHAPE_MOST = 20000           # faces and points a file may have

# ---- the file ----
fn shape_text(s) then
  var out = ["arcade-shape 1", "soft " + to_string(0 + (s.soft == true))]
  for k in s.skins then
    append_list(out, "skin " + num(k[1]) + " " + num(k[2]) + " " + num(k[3]) + " " + num(k[4]) + " " + num(k[5]) + " " + k[0])
  end
  for p in s.points then
    append_list(out, "p " + num(p[0]) + " " + num(p[1]) + " " + num(p[2]))
  end
  for f in s.faces then
    var one = "f " + to_string(f[0])
    for i in f[1] then
      one = one + " " + to_string(i)
    end
    append_list(out, one)
  end
  return join(out, "\n") + "\n"
end
# Fills s with what the text says. A broken line is left out; without a single good face the answer is null.
fn read_shape(s, text) then
  var lines = split_string(join(split_string(text, "\r"), ""), "\n")
  if lines[0] != "arcade-shape 1" then
    return null
  end
  s.points = []
  s.faces = []
  s.skins = []
  s.soft = false
  var broken = 0
  for l in lines then
    var w = split_string(l, " ")
    if w[0] == "soft" and len_of(w) > 1 then
      s.soft = w[1] == "1"
    elif w[0] == "skin" then
      var k = ["plain", 0.8, 0.8, 0.8, 0.0, 1.0]
      if len_of(w) > 6 then
        for i in [1, 2, 3, 4] then
          k[i] = clamp(file_number(w[i]), 0, 1) + 0.0
        end
        k[5] = clamp(file_number(w[5]), 0.01, 100) + 0.0
        k[0] = cut(l, len_of(join([w[0], w[1], w[2], w[3], w[4], w[5]], " ")) + 1, len_of(l))
      else
        broken = broken + 1
      end
      append_list(s.skins, k)
    elif w[0] == "p" and len_of(s.points) < SHAPE_MOST then
      var p = [0.0, 0.0, 0.0]            # a broken point stays in the list: the faces count them
      if len_of(w) == 4 then
        for i in [0, 1, 2] then
          p[i] = clamp(file_number(w[i + 1]), -10000, 10000) + 0.0
        end
      else
        broken = broken + 1
      end
      append_list(s.points, p)
    end
  end
  for l in lines then
    if cut(l, 0, 2) == "f " and len_of(s.faces) < SHAPE_MOST then
      var w = split_string(l, " ")
      var list = []
      var good = len_of(w) > 4 and len_of(w) < 1000
      for i in range(1, len_of(w)) then
        if not whole_number(w[i]) then
          good = false
        elif i > 1 then
          var n = to_int(w[i])
          if n >= len_of(s.points) or contains(list, n) then
            good = false
          end
          append_list(list, n)
        end
      end
      if good then
        var skin = to_int(w[1])
        append_list(s.faces, [skin * (skin <= len_of(s.skins)), list])
      else
        broken = broken + 1
      end
    end
  end
  if broken > 0 then
    print(s.name + ": " + to_string(broken) + " damaged lines were left out.")
  end
  if len_of(s.faces) == 0 then
    return null
  end
  return s
end
fn simple_box(s) then            # what a damaged file shows
  s.points = []
  for z in [-0.5, 0.5] then
    for y in [-0.5, 0.5] then
      for x in [-0.5, 0.5] then
        append_list(s.points, [x, y, z])
      end
    end
  end
  s.skins = []
  s.faces = [[0, [4, 5, 7, 6]], [0, [1, 0, 2, 3]], [0, [5, 1, 3, 7]], [0, [0, 4, 6, 2]], [0, [6, 7, 3, 2]], [0, [0, 1, 5, 4]]]
end
fn load_shape(name) then         # gives a Model like load_mesh
  var m = new_shape(name)
  end_list()
  var s = Shape()
  s.name = name
  var good = false
  if exists(asset_file("models", name)) then
    try                                 # a damaged file shows as a box and stops nothing
      good = read_shape(s, read_text(asset_file("models", name))) != null
    catch problem then
      print(name + " is damaged: " + problem)
    end
    if not good then
      print(name + " cannot be read and shows as a box.")
    end
  else
    print("Shape not found: " + name)
  end
  if not good then
    simple_box(s)
  end
  m.own = s
  build_shape(m)
  return m
end
fn own_shape(t) then              # the Shape a thing shows, or null
  if t == null then
    return null
  end
  if not ends_with(t.shape, ".shape") then
    return null
  end
  return model_of(t.shape).own
end

# ---- faces ----
fn face_normal(s, list) then     # its length is twice the area
  var x = 0.0
  var y = 0.0
  var z = 0.0
  var p = s.points[list[len_of(list) - 1]]
  for i in list then
    var q = s.points[i]
    x = x + (p[1] - q[1]) * (p[2] + q[2])
    y = y + (p[2] - q[2]) * (p[0] + q[0])
    z = z + (p[0] - q[0]) * (p[1] + q[1])
    p = q
  end
  return [x, y, z]
end
# Cuts a face into triangles, also one with a dent. Gives the numbers of points, three and three.
fn cut_face(s, list) then
  var n = len_of(list)
  if n == 3 then
    return [list]
  end
  var way = face_normal(s, list)
  # seen flat: the two directions without the one it looks at most
  var a = 0
  var b = 1
  var turn = 1.0
  if abs(way[0]) >= abs(way[1]) and abs(way[0]) >= abs(way[2]) then
    a = 1
    b = 2
    turn = way[0]
  elif abs(way[1]) >= abs(way[2]) then
    a = 2
    b = 0
    turn = way[1]
  else
    turn = way[2]
  end
  turn = [1.0, -1.0][turn < 0]
  var u = []
  var v = []
  for i in list then
    append_list(u, s.points[i][a] * turn)
    append_list(v, s.points[i][b])
  end
  var left = []
  for i in range(0, n) then
    append_list(left, i)
  end
  var out = []
  # a face without a dent is a fan
  var dent = false
  for i in range(0, n) then
    var p = [i - 1, n - 1][i == 0]
    var q = [i + 1, 0][i == n - 1]
    if (u[i] - u[p]) * (v[q] - v[i]) - (v[i] - v[p]) * (u[q] - u[i]) < -0.0000001 then
      dent = true
    end
  end
  if not dent then
    for i in range(1, n - 1) then
      append_list(out, [list[0], list[i], list[i + 1]])
    end
    return out
  end
  var tries = 0
  var k = 0
  while len_of(left) > 3 and tries < len_of(left) then      # take away one corner after another that has nothing inside
    var c = len_of(left)
    if k >= c then
      k = 0
    end
    var p = left[[k - 1, c - 1][k == 0]]
    var i = left[k]
    var q = left[[k + 1, 0][k == c - 1]]
    var area = (u[i] - u[p]) * (v[q] - v[i]) - (v[i] - v[p]) * (u[q] - u[i])
    var free = area > 0.0000001
    if free then
      for o in left then
        if o != p and o != i and o != q then
          if (u[i] - u[p]) * (v[o] - v[p]) - (v[i] - v[p]) * (u[o] - u[p]) >= -0.0000001 and (u[q] - u[i]) * (v[o] - v[i]) - (v[q] - v[i]) * (u[o] - u[i]) >= -0.0000001 and (u[p] - u[q]) * (v[o] - v[q]) - (v[p] - v[q]) * (u[o] - u[q]) >= -0.0000001 then
            free = false
            break
          end
        end
      end
    end
    if free then
      append_list(out, [list[p], list[i], list[q]])
      left = without(left, i)
      tries = 0
    else
      k = k + 1
      tries = tries + 1
    end
  end
  for i in range(1, len_of(left) - 1) then
    append_list(out, [list[left[0]], list[left[i]], list[left[i + 1]]])
  end
  return out
end
# Moves the points so that the middle is at 0 again, and gives how far the middle was away.
fn center_shape(s) then
  if len_of(s.points) == 0 then
    return [0.0, 0.0, 0.0]
  end
  var lo = copy_list(s.points[0])
  var hi = copy_list(s.points[0])
  for p in s.points then
    for i in [0, 1, 2] then
      if p[i] < lo[i] then
        lo[i] = p[i]
      elif p[i] > hi[i] then
        hi[i] = p[i]
      end
    end
  end
  var c = []
  s.size = []
  for i in [0, 1, 2] then
    append_list(c, (lo[i] + hi[i]) / 2)
    append_list(s.size, clamp(hi[i] - lo[i], 0.01, 100000) + 0.0)
  end
  if c[0] != 0 or c[1] != 0 or c[2] != 0 then
    for p in s.points then
      for i in [0, 1, 2] then
        p[i] = p[i] - c[i]
      end
    end
  end
  return c
end

# ---- what the graphics card and the physics get ----
fn build_shape(m) then
  var s = m.own
  center_shape(s)
  m.size = s.size
  var kx = 1 / s.size[0]
  var ky = 1 / s.size[1]
  var kz = 1 / s.size[2]
  var ways = []
  var cuts = []
  for f in s.faces then
    append_list(ways, unit_of(face_normal(s, f[1])))
    append_list(cuts, cut_face(s, f[1]))
  end
  var near = null
  if s.soft then                         # which faces meet at a point
    near = []
    for p in s.points then
      append_list(near, [])
    end
    for i in range(0, len_of(s.faces)) then
      for p in s.faces[i][1] then
        append_list(near[p], i)
      end
    end
  end
  var solid = []
  for c in cuts then
    for t in c then
      var one = []
      for i in t then
        var p = s.points[i]
        append_list(one, [p[0] * kx, p[1] * ky, p[2] * kz])
      end
      append_list(solid, one)
    end
  end
  m.tris = len_of(solid)
  var set = null
  for one in triangle_sets then
    if one[0] == m.name then
      set = one
    end
  end
  if set == null then
    append_list(triangle_sets, [m.name, solid])
  else
    set[1] = solid
  end
  gl_ii("glNewList", m.list, 4864)
  shape_faces(s, -1, ways, cuts, near, kx, ky, kz)
  end_list()
  s.groups = []
  for k in range(1, len_of(s.skins) + 1) then
    var used = false
    for f in s.faces then
      if f[0] == k then
        used = true
        break
      end
    end
    if used then
      append_list(s.groups, [k, shape_list(s, len_of(s.groups))])
      gl_ii("glNewList", s.groups[len_of(s.groups) - 1][1], 4864)
      shape_faces(s, k, ways, cuts, near, kx, ky, kz)
      end_list()
    end
  end
  m.skins = null
  if len_of(s.groups) > 0 then
    append_list(s.groups, [0, shape_list(s, len_of(s.groups))])
    gl_ii("glNewList", s.groups[len_of(s.groups) - 1][1], 4864)
    shape_faces(s, 0, ways, cuts, near, kx, ky, kz)
    end_list()
    m.skins = s.groups
  end
  var sum = len_of(s.faces) * 3.7
  var n = 1
  for p in s.points then
    n = n + 0.013
    sum = sum + (p[0] * 1.3 + p[1] * 2.1 + p[2] * 3.3) * n
  end
  for k in s.skins then
    sum = sum + k[1] * 5 + k[2] * 7 + k[3] * 11 + k[4] * 13 + len_of(k[0])
  end
  for f in s.faces then
    sum = sum + f[0] * 0.31
  end
  s.stamp = sum
end
fn shape_list(s, i) then
  while len_of(s.lists) <= i then
    append_list(s.lists, next_list)
    next_list = next_list + 1
  end
  return s.lists[i]
end
fn shape_faces(s, skin, ways, cuts, near, kx, ky, kz) then      # skin -1: all of them
  begin_shape(4)
  for i in range(0, len_of(s.faces)) then
    if skin < 0 or s.faces[i][0] == skin then
      var w = ways[i]
      if near == null then
        normal(w[0] * s.size[0], w[1] * s.size[1], w[2] * s.size[2])
      end
      for t in cuts[i] then
        for c in t then
          if near != null then
            var x = 0.0
            var y = 0.0
            var z = 0.0
            for o in near[c] then
              var q = ways[o]
              if q[0] * w[0] + q[1] * w[1] + q[2] * w[2] > 0.75 then      # up to 41 degrees count as round
                x = x + q[0]
                y = y + q[1]
                z = z + q[2]
              end
            end
            normal(x * s.size[0], y * s.size[1], z * s.size[2])
          end
          var p = s.points[c]
          vertex(p[0] * kx, p[1] * ky, p[2] * kz)
        end
      end
    end
  end
  end_shape()
end
# Draws a thing whose faces have materials of their own. Called with the scene shader, also into a display list.
fn draw_skins(t, m) then
  if m.mode == 3 then
    draw_tiles(t, m)             # in tiles.arc
    return 0
  end
  if m.kit != null then
    kit_dressed(t, m)            # in bones.arc
    return 0
  end
  push()
  place_thing(t)
  scale(t.sx, t.sy, t.sz)
  for g in m.skins then
    var pic = t.pic
    var times = 1.0
    if g[0] == 0 then
      color(t.r, t.g, t.b)
      material(t.glow, t.look_n)
    else
      var k = m.own.skins[g[0] - 1]
      var look = look_number(k[0])
      pic = 0
      if look == 0 and k[0] != "plain" then
        pic = picture_named(asset_file("textures", k[0]))
      end
      times = k[5]
      color(k[1], k[2], k[3])
      material(k[4], look)
    end
    use_pictures([0, 2][pic != 0], m, pic)
    if pic != 0 and times != 1 then
      var f = facts_of(pic)
      set3(u_traits, f[4] / times, f[5], f[6])
      pic_now = 0                        # the next one sends its own size again
    end
    draw_list(g[1])
  end
  pop()
end

# Where a ray meets the shape: [distance, number of the face], or null. Everything in metres of the file.
fn shape_ray(s, o, d) then
  var best = null
  for i in range(0, len_of(s.faces)) then
    var list = s.faces[i][1]
    var n = face_normal(s, list)
    var down = n[0] * d[0] + n[1] * d[1] + n[2] * d[2]
    if down != 0 then
      var a = s.points[list[0]]
      var far = ((a[0] - o[0]) * n[0] + (a[1] - o[1]) * n[1] + (a[2] - o[2]) * n[2]) / down
      var near = far > 0.00001
      if near and best != null then
        near = far < best[0]
      end
      if near then
        if in_face(s, list, n, [o[0] + d[0] * far, o[1] + d[1] * far, o[2] + d[2] * far]) then
          best = [far, i]
        end
      end
    end
  end
  return best
end
fn in_face(s, list, n, p) then           # does a point of its plane lie in the face?
  var a = 0
  var b = 1
  if abs(n[0]) >= abs(n[1]) and abs(n[0]) >= abs(n[2]) then
    a = 1
    b = 2
  elif abs(n[1]) >= abs(n[2]) then
    a = 2
    b = 0
  end
  var u = p[a]
  var v = p[b]
  var inside = false
  var q = s.points[list[len_of(list) - 1]]
  for i in list then
    var r = s.points[i]
    if (r[b] > v) != (q[b] > v) then
      if u < (q[a] - r[a]) * (v - r[b]) / (q[b] - r[b]) + r[a] then
        inside = not inside
      end
    end
    q = r
  end
  return inside
end
# ---- terrains, shapes and tilemaps all lie in the editor's undo as texts ----
fn own_text(l) then
  if ends_with(l.name, ".shape") then
    return shape_text(l)
  elif ends_with(l.name, ".tiles") then
    return tiles_text(l)
  end
  return land_text(l)
end
fn own_read(l, text) then
  if ends_with(l.name, ".shape") then
    read_shape(l, text)
    build_shape(model_of(l.name))
  elif ends_with(l.name, ".tiles") then
    read_tiles(l, text)
    fresh_tiles(model_of(l.name))
  else
    read_land(l, text)
  end
end
fn own_stamp(l) then             # changes when the shape or the map changes
  if ends_with(l.name, ".tiles") then
    return tiles_stamp(l)
  end
  return l.stamp
end
