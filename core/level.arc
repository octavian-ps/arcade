# Building levels in the Scene view: ready shapes, drawing rooms, and the tools that change points, edges and faces.
# The shapes themselves are in shapes.arc.
import "./ground.arc"

var SHAPE_KINDS = [["box", "Box"], ["room", "Room"], ["open room", "Room without Roof"], ["wall", "Wall"], ["door", "Wall with Door"], ["window", "Wall with Window"], ["arch", "Arch"], ["stairs", "Stairs"], ["prism", "Prism"], ["cylinder", "Cylinder"], ["pipe", "Pipe"], ["plane", "Plane"]]
var SHAPE_SIZES = [["box", 2, 2, 2], ["room", 8, 3, 6], ["open room", 8, 3, 6], ["wall", 4, 3, 0.25], ["door", 4, 3, 0.25], ["window", 4, 3, 0.25], ["arch", 4, 3, 0.5], ["stairs", 2, 2, 4], ["prism", 2, 2, 2], ["cylinder", 1, 3, 1], ["pipe", 2, 3, 2], ["plane", 4, 0, 4]]
var LEVEL_MODES = [["", "Object", "cube", "esc"], ["point", "Points", "corners", "4"], ["edge", "Edges", "line", "5"], ["face", "Faces", "square", "6"]]
var lvl_mode = ""                # "" = the whole object, or point, edge, face
var lvl_picks = []               # numbers of faces or points, or edges as [point, point]
var lvl_for = 0                  # the thing they belong to
var lvl_hover = null
var lvl_grip = null              # stands in the middle of what is chosen, the usual arrows move it
var lvl_grab = null
var lvl_hot = -1
var lvl_start = null             # how everything was when the drag began
var lvl_wide = 0.5               # metres for Extrude, Inset and Bevel
var door_size = [1.0, 2.1]
var window_size = [1.2, 1.0, 0.9]      # wide, high, above the floor
var hole_kind = ""               # "door" or "window" while the mouse chooses the wall
var hole_at = null               # and what it would cut: [frame, corners]
var wall_thick = 0.25
var block_kind = ""              # the shape that is drawn with the mouse
var block_at = null              # [x, z, x, z, floor, height, "floor" or "up", mouse y]

# ---- building blocks: faces from places ----
fn point_at(s, x, y, z) then     # the number of the point at this place, a new one when there is none
  # shortcut: looks at every point, sort them when shapes with thousands of points feel slow
  var i = len_of(s.points) - 1
  while i >= 0 then
    var p = s.points[i]
    if abs(p[0] - x) < 0.0005 then
      if abs(p[1] - y) < 0.0005 and abs(p[2] - z) < 0.0005 then
        return i
      end
    end
    i = i - 1
  end
  append_list(s.points, [x + 0.0, y + 0.0, z + 0.0])
  return len_of(s.points) - 1
end
fn add_face(s, skin, places) then
  var list = []
  for p in places then
    var i = point_at(s, p[0], p[1], p[2])
    if not contains(list, i) then
      append_list(list, i)
    end
  end
  if len_of(list) > 2 then
    append_list(s.faces, [skin, list])
  end
end
fn block_faces(a, b) then        # six faces of a box from its lowest and highest corner
  var x = a[0]
  var y = a[1]
  var z = a[2]
  var u = b[0]
  var v = b[1]
  var w = b[2]
  return [[[u, y, w], [u, y, z], [u, v, z], [u, v, w]], [[x, y, z], [x, y, w], [x, v, w], [x, v, z]], [[x, y, w], [u, y, w], [u, v, w], [x, v, w]], [[u, y, z], [x, y, z], [x, v, z], [u, v, z]], [[x, v, w], [u, v, w], [u, v, z], [x, v, z]], [[x, y, z], [u, y, z], [u, y, w], [x, y, w]]]
end
fn turned(list) then
  var out = []
  var i = len_of(list) - 1
  while i >= 0 then
    append_list(out, list[i])
    i = i - 1
  end
  return out
end
fn add_block(s, a, b, inward) then
  for f in block_faces(a, b) then
    if inward then
      f = turned(f)
    end
    add_face(s, 0, f)
  end
end
# An outline [[u, v], ...] against the clock, pulled through the room. way 1: from the ground up, 0: along x, 2: along z
fn add_pulled(s, outline, way, from, to) then
  var low = []
  var high = []
  for p in outline then
    append_list(low, pulled_place(p, way, from))
    append_list(high, pulled_place(p, way, to))
  end
  add_face(s, 0, high)
  add_face(s, 0, turned(low))
  var n = len_of(outline)
  for i in range(0, n) then
    var k = [i + 1, 0][i == n - 1]
    add_face(s, 0, [low[i], low[k], high[k], high[i]])
  end
end
fn pulled_place(p, way, at) then
  if way == 1 then
    return [p[1], at, p[0]]
  elif way == 0 then
    return [at, p[0], p[1]]
  end
  return [p[0], p[1], at]
end
fn circle(r, q, n) then
  var out = []
  for i in range(0, n) then
    append_list(out, [cos(i * 2 * PI / n) * r, sin(i * 2 * PI / n) * q])
  end
  return out
end
fn start_shape(kind, w, h, d) then     # stands on 0, its middle is above 0, 0
  var s = Shape()
  var x = w / 2.0
  var z = d / 2.0
  h = h + 0.0
  if kind == "plane" then
    add_face(s, 0, [[0 - x, 0, z], [x, 0, z], [x, 0, 0 - z], [0 - x, 0, 0 - z]])
  elif kind == "room" or kind == "open room" then
    var t = clamp(wall_thick, 0.02, clamp(clamp(x, 0, z), 0, h / 2) * 0.8)
    add_block(s, [0 - x, 0, 0 - z], [x, h, z], false)
    add_block(s, [t - x, t, t - z], [x - t, h - t, z - t], true)
    if kind == "open room" then
      cut_out(s, box_cutter([t - x, h / 2, t - z], [x - t, h + 1, z - t]))
    end
  elif kind == "stairs" then
    var n = clamp(to_int(h / 0.2 + 0.5), 2, 60)
    var outline = [[0, z], [0, 0 - z]]                  # [height, z], seen from +x
    for i in range(0, n) then
      var k = n - i
      append_list(outline, [h * k / n, z - d * (k + 0.0) / n])
      append_list(outline, [h * k / n, z - d * (k - 1.0) / n])
    end
    var clean = []                                       # the first step begins where the floor ends
    for p in outline then
      var free = true
      for q in clean then
        if abs(p[0] - q[0]) + abs(p[1] - q[1]) < 0.0001 then
          free = false
        end
      end
      if free then
        append_list(clean, p)
      end
    end
    add_pulled(s, clean, 0, 0 - x, x)
  elif kind == "prism" then
    add_pulled(s, [[0 - x, 0], [x, 0], [0, h]], 2, 0 - z, z)
  elif kind == "cylinder" then
    add_pulled(s, circle(z, x, 20), 1, 0, h)
    s.soft = true
  elif kind == "pipe" then
    var n = 20
    var t = clamp(wall_thick, 0.02, clamp(x, 0, z) * 0.8)
    var out = circle(z, x, n)
    var inn = circle(z - t, x - t, n)
    for i in range(0, n) then
      var k = [i + 1, 0][i == n - 1]
      var a = [out[i][1], 0, out[i][0]]
      var b = [out[k][1], 0, out[k][0]]
      var c = [inn[i][1], 0, inn[i][0]]
      var e = [inn[k][1], 0, inn[k][0]]
      var up = []
      for p in [a, b, c, e] then
        append_list(up, [p[0], h, p[2]])
      end
      add_face(s, 0, [a, b, up[1], up[0]])
      add_face(s, 0, [e, c, up[2], up[3]])
      add_face(s, 0, [up[0], up[1], up[3], up[2]])
      add_face(s, 0, [b, a, c, e])
    end
    s.soft = true
  elif kind == "arch" then
    var r = x * 0.7
    var high = clamp(h * 0.9, 0.1, h) - 0.0
    var rise = clamp(r, 0, high * 0.6)
    var outline = [[0 - x, 0], [0 - r, 0]]
    for i in range(0, 13) then
      append_list(outline, [0 - cos(i * PI / 12) * r, high - rise + sin(i * PI / 12) * rise])
    end
    outline = with_all(outline, [[r, 0], [x, 0], [x, h], [0 - x, h]])
    add_pulled(s, outline, 2, 0 - z, z)
  else
    add_block(s, [0 - x, 0, 0 - z], [x, h, z], false)
    if kind == "door" then
      var a = clamp(door_size[0], 0.05, w * 0.9) / 2
      cut_out(s, box_cutter([0 - a, -1, -1 - z], [a, clamp(door_size[1], 0.05, h * 0.95), z + 1]))
    elif kind == "window" then
      var a = clamp(window_size[0], 0.05, w * 0.9) / 2
      var low = clamp(window_size[2], h * 0.05, h * 0.8)
      cut_out(s, box_cutter([0 - a, low, -1 - z], [a, clamp(low + window_size[1], low + 0.05, h * 0.95), z + 1]))
    end
  end
  return s
end

# ---- edges ----
var edge_of = []                 # for every point: [[next point, face], ...] in the direction the faces run
fn read_edges(s) then
  edge_of = []
  for p in s.points then
    append_list(edge_of, [])
  end
  for i in range(0, len_of(s.faces)) then
    var list = s.faces[i][1]
    var a = list[len_of(list) - 1]
    for b in list then
      append_list(edge_of[a], [b, i])
      a = b
    end
  end
end
fn face_beside(a, b) then        # the face that runs from a to b, or -1
  for e in edge_of[a] then
    if e[0] == b then
      return e[1]
    end
  end
  return -1
end
fn all_edges(s) then             # every one once
  read_edges(s)
  var out = []
  for a in range(0, len_of(edge_of)) then
    for e in edge_of[a] then
      if a < e[0] or face_beside(e[0], a) < 0 then
        append_list(out, [a, e[0]])
      end
    end
  end
  return out
end
fn same_edge(a, b) then
  return (a[0] == b[0] and a[1] == b[1]) or (a[0] == b[1] and a[1] == b[0])
end
fn from_corner(list, a) then     # the same face, beginning at this point
  var n = len_of(list)
  var k = index_in(list, a)
  var out = []
  for i in range(0, n) then
    append_list(out, list[k + i - n * (k + i >= n)])
  end
  return out
end
fn put_between(list, a, b, new) then     # new behind a, when b follows it
  var out = []
  var n = len_of(list)
  for i in range(0, n) then
    append_list(out, list[i])
    if list[i] == a and list[[i + 1, 0][i == n - 1]] == b then
      append_list(out, new)
    end
  end
  return out
end
fn put_for(list, a, news) then   # these points in the place of a
  var out = []
  for i in list then
    if i == a then
      for x in news then
        append_list(out, x)
      end
    else
      append_list(out, i)
    end
  end
  return out
end
fn new_point(s, p) then
  append_list(s.points, [p[0] + 0.0, p[1] + 0.0, p[2] + 0.0])
  return len_of(s.points) - 1
end
fn part_way(a, b, k) then
  return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]
end
fn less(a, b) then
  return [a[0] - b[0], a[1] - b[1], a[2] - b[2]]
end
fn cross_of(a, b) then
  return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
end
# Throws away what is left over: faces with less than three corners, points and materials nobody uses.
fn tidy(s) then
  var kept = []
  var moved = []
  for f in s.faces then
    var list = []
    for i in f[1] then
      if not contains(list, i) then
        append_list(list, i)
      end
    end
    if len_of(list) > 2 then
      append_list(moved, len_of(kept))
      append_list(kept, [f[0], list])
    else
      append_list(moved, -1)
    end
  end
  s.faces = kept
  var place = []
  for p in s.points then
    append_list(place, -1)
  end
  var points = []
  var skins = []
  for k in s.skins then
    append_list(skins, 0)
  end
  var left = []
  for f in s.faces then
    for i in range(0, len_of(f[1])) then
      var p = f[1][i]
      if place[p] < 0 then
        place[p] = len_of(points)
        append_list(points, s.points[p])
      end
      f[1][i] = place[p]
    end
    if f[0] > 0 then
      if skins[f[0] - 1] == 0 then
        append_list(left, s.skins[f[0] - 1])
        skins[f[0] - 1] = len_of(left)
      end
      f[0] = skins[f[0] - 1]
    end
  end
  s.points = points
  s.skins = left
  var picks = []
  for p in lvl_picks then
    if lvl_mode == "edge" then
      if p[0] < len_of(place) and p[1] < len_of(place) then
        if place[p[0]] >= 0 and place[p[1]] >= 0 then
          append_list(picks, [place[p[0]], place[p[1]]])
        end
      end
    else
      var from = [place, moved][lvl_mode == "face"]
      if p < len_of(from) then
        if from[p] >= 0 then
          append_list(picks, from[p])
        end
      end
    end
  end
  lvl_picks = picks
end

# ---- the tools. They change the Shape s, picks is what they work on ----
fn extrude_faces(s, picks, far) then
  read_edges(s)
  var n = len_of(s.points)
  var ways = []
  var copy = []
  for i in range(0, n) then
    append_list(ways, null)
    append_list(copy, -1)
  end
  var rim = []
  for f in picks then
    var list = s.faces[f][1]
    var w = unit_of(face_normal(s, list))
    var a = list[len_of(list) - 1]
    for b in list then
      if ways[b] == null then
        ways[b] = [0.0, 0.0, 0.0, []]
      end
      for i in [0, 1, 2] then
        ways[b][i] = ways[b][i] + w[i]
      end
      append_list(ways[b][3], w)
      var other = face_beside(b, a)
      if other < 0 or not contains(picks, other) then
        append_list(rim, [a, b, f])
      end
      a = b
    end
  end
  for e in rim then
    for p in [e[0], e[1]] then
      if copy[p] < 0 then
        copy[p] = new_point(s, s.points[p])
      end
    end
  end
  for i in range(0, n) then
    if ways[i] != null then
      var way = unit_of(ways[i])
      var k = 0.0
      for w in ways[i][3] then
        k = k + dot(way, w)
      end
      k = far / clamp(k / len_of(ways[i][3]), 0.3, 1)      # slanted neighbours keep their distance
      var p = s.points[[i, copy[i]][copy[i] >= 0]]
      for q in [0, 1, 2] then
        p[q] = p[q] + way[q] * k
      end
    end
  end
  for f in picks then
    var list = s.faces[f][1]
    for i in range(0, len_of(list)) then
      if copy[list[i]] >= 0 then
        list[i] = copy[list[i]]
      end
    end
  end
  for e in rim then
    append_list(s.faces, [s.faces[e[2]][0], [e[0], e[1], copy[e[1]], copy[e[0]]]])
  end
end
fn inset_faces(s, picks, wide) then      # a smaller face inside each one
  for f in picks then
    var list = s.faces[f][1]
    var n = len_of(list)
    var w = unit_of(face_normal(s, list))
    var small = wide
    for i in range(0, n) then              # never more than fits
      var a = s.points[list[i]]
      var b = s.points[list[[i + 1, 0][i == n - 1]]]
      var inward = unit_of(cross_of(w, less(b, a)))
      var most = 0.0
      for q in list then
        most = clamp(dot(less(s.points[q], a), inward), most, 100000)
      end
      small = clamp(small, 0.001, most * 0.45)
    end
    var new = []
    for i in range(0, n) then
      var p = s.points[list[i]]
      var u = unit_of(cross_of(w, less(p, s.points[list[[i - 1, n - 1][i == 0]]])))
      var v = unit_of(cross_of(w, less(s.points[list[[i + 1, 0][i == n - 1]]], p)))
      var k = small / clamp(1 + dot(u, v), 0.2, 2)
      append_list(new, new_point(s, [p[0] + (u[0] + v[0]) * k, p[1] + (u[1] + v[1]) * k, p[2] + (u[2] + v[2]) * k]))
    end
    for i in range(0, n) then
      var k = [i + 1, 0][i == n - 1]
      append_list(s.faces, [s.faces[f][0], [list[i], list[k], new[k], new[i]]])
    end
    s.faces[f][1] = new
  end
end
fn slide(s, a, to, along, wide) then     # a place beside a sharp edge: from a towards the point to
  var way = less(s.points[to], s.points[a])
  var long = dot(way, way) ^ 0.5
  var side = cross_of(unit_of(way), unit_of(along))
  var k = clamp(wide / clamp(dot(side, side) ^ 0.5, 0.2, 1) / (long + 0.0000001), 0, 0.48)
  return new_point(s, part_way(s.points[a], s.points[to], k))
end
fn bevel_edges(s, picks, wide) then      # one slanted face in the place of each sharp edge
  read_edges(s)
  var pairs = []
  for e in picks then
    var f = face_beside(e[0], e[1])
    var g = face_beside(e[1], e[0])
    if f >= 0 and g >= 0 then
      if dot(unit_of(face_normal(s, s.faces[f][1])), unit_of(face_normal(s, s.faces[g][1]))) < 0.999 then
        append_list(pairs, [f, g])
      end
    end
  end
  var made = []
  for pair in pairs then
    var f = pair[0]
    var g = pair[1]
    read_edges(s)
    var a = -1
    var b = -1
    for q in s.faces[f][1] then          # the edges before may have moved this one
      for e in edge_of[q] then
        if e[1] == f and face_beside(e[0], q) == g then
          a = q
          b = e[0]
        end
      end
    end
    if a >= 0 then
      var lf = from_corner(s.faces[f][1], a)
      var lg = from_corner(s.faces[g][1], b)
      var along = less(s.points[b], s.points[a])
      var before = lf[len_of(lf) - 1]
      var after = lf[2]
      var before2 = lg[len_of(lg) - 1]
      var after2 = lg[2]
      var af = slide(s, a, before, along, wide)
      var bf = slide(s, b, after, along, wide)
      var bg = slide(s, b, before2, along, wide)
      var ag = slide(s, a, after2, along, wide)
      s.faces[f][1] = put_for(put_for(lf, a, [af]), b, [bf])
      s.faces[g][1] = put_for(put_for(lg, a, [ag]), b, [bg])
      append_list(made, len_of(s.faces))
      append_list(s.faces, [s.faces[f][0], [bf, af, ag, bg]])
      for one in [[a, ag, af, before, after2], [b, bf, bg, before2, after]] then
        var others = []
        for i in range(0, len_of(s.faces)) then
          if contains(s.faces[i][1], one[0]) then
            append_list(others, i)
          end
        end
        if len_of(others) == 1 then
          s.faces[others[0]][1] = put_for(s.faces[others[0]][1], one[0], [one[1], one[2]])
        elif len_of(others) > 1 then       # more edges meet here: they keep their corner, a small face closes the gap
          for i in others then
            s.faces[i][1] = put_between(put_between(s.faces[i][1], one[0], one[3], one[2]), one[4], one[0], one[1])
          end
          append_list(s.faces, [s.faces[f][0], [one[0], one[1], one[2]]])
        end
      end
    end
  end
  return made
end
# Cuts once around: through every face with four corners that follows. Gives the new edges.
fn cut_loop(s, a, b, k) then
  read_edges(s)
  var cuts = []                            # [face, a, b, c, d] with the cut from ab to dc, or [face, a, b] at an end
  var seen = []
  var mids = []                            # [a, b, new point]
  for start in [[a, b, k], [b, a, 1 - k]] then
    var p = start[0]
    var q = start[1]
    var f = face_beside(p, q)
    while f >= 0 and not contains(seen, f) then
      loop_mid(s, mids, p, q, start[2])
      if len_of(s.faces[f][1]) == 4 then
        append_list(seen, f)
        var l = from_corner(s.faces[f][1], p)
        append_list(cuts, [f, l[0], l[1], l[2], l[3]])
        loop_mid(s, mids, l[3], l[2], start[2])
        p = l[3]
        q = l[2]
        f = face_beside(p, q)
      else
        append_list(cuts, [f, p, q])
        f = -1
      end
    end
  end
  var made = []
  for c in cuts then
    var m = loop_mid(s, mids, c[1], c[2], k)
    if len_of(c) == 3 then
      s.faces[c[0]][1] = put_between(s.faces[c[0]][1], c[1], c[2], m)
    else
      var o = loop_mid(s, mids, c[4], c[3], k)
      s.faces[c[0]][1] = [c[1], m, o, c[4]]
      append_list(s.faces, [s.faces[c[0]][0], [m, c[2], c[3], o]])
      append_list(made, [m, o])
    end
  end
  return made
end
fn loop_mid(s, mids, a, b, k) then       # the one new point of an edge
  for m in mids then
    if (m[0] == a and m[1] == b) or (m[0] == b and m[1] == a) then
      return m[2]
    end
  end
  append_list(mids, [a, b, new_point(s, part_way(s.points[a], s.points[b], k))])
  return mids[len_of(mids) - 1][2]
end
fn fill_hole(s, a, b) then               # closes the opening this edge lies at. Gives the new face, or -1
  read_edges(s)
  if face_beside(a, b) < 0 then
    var c = a
    a = b
    b = c
  end
  if face_beside(a, b) < 0 or face_beside(b, a) >= 0 then
    return -1
  end
  var list = [b, a]
  var at = a
  var going = true
  while going then
    going = false
    for p in range(0, len_of(edge_of)) then
      if not going and p != at then
        if face_beside(p, at) >= 0 then
          if face_beside(at, p) < 0 and (not contains(list, p) or p == b) then
            going = true
            if p == b then
              append_list(s.faces, [s.faces[face_beside(a, b)][0], list])
              return len_of(s.faces) - 1
            end
            append_list(list, p)
            at = p
          end
        end
      end
    end
  end
  return -1
end
fn merge_points(s, picks) then           # all into their middle
  var c = shape_middle(s, picks)
  s.points[picks[0]] = c
  for f in s.faces then
    for i in range(0, len_of(f[1])) then
      if contains(picks, f[1][i]) then
        f[1][i] = picks[0]
      end
    end
  end
end
fn shape_middle(s, numbers) then
  var c = [0.0, 0.0, 0.0]
  for i in numbers then
    for q in [0, 1, 2] then
      c[q] = c[q] + s.points[i][q] / len_of(numbers)
    end
  end
  return c
end
fn split_faces(s, picks) then            # every face into one piece per corner. Gives the new faces.
  var mids = []
  var made = copy_list(picks)
  for f in picks then
    var list = s.faces[f][1]
    var n = len_of(list)
    var c = new_point(s, shape_middle(s, list))
    var m = []
    for i in range(0, n) then
      append_list(m, loop_mid(s, mids, list[i], list[[i + 1, 0][i == n - 1]], 0.5))
    end
    for i in range(0, n) then
      var one = [list[i], m[i], c, m[[i - 1, n - 1][i == 0]]]
      if i == 0 then
        s.faces[f][1] = one
      else
        append_list(made, len_of(s.faces))
        append_list(s.faces, [s.faces[f][0], one])
      end
    end
  end
  for f in s.faces then                  # the neighbours get the new points too, so nothing gapes
    for m in mids then
      f[1] = put_between(put_between(f[1], m[0], m[1], m[2]), m[1], m[0], m[2])
    end
  end
  return made
end
fn mirror_shape(s, way, both) then       # both: the old half stays, the new one grows on its high side
  center_shape(s)
  var side = [0.0, s.size[way] / 2][both]
  if both then
    var keep = []
    for f in s.faces then                # what would lie between the halves goes away
      var inner = true
      for i in f[1] then
        if s.points[i][way] < side - 0.0005 then
          inner = false
        end
      end
      if not inner then
        append_list(keep, f)
      end
    end
    s.faces = keep
    for f in copy_list(keep) then
      var places = []
      for i in turned(f[1]) then
        var p = copy_list(s.points[i])
        p[way] = 2 * side - p[way]
        append_list(places, p)
      end
      add_face(s, f[0], places)
    end
  else
    for p in s.points then
      p[way] = 0 - p[way]
    end
    for f in s.faces then
      f[1] = turned(f[1])
    end
  end
end

# ---- cutting a box out of a shape ----
fn box_cutter(a, b) then                 # its six faces, the sides first: so a door leaves long strips beside it
  return block_faces(a, b)
end
fn plane_of(places) then                 # [x, y, z, distance], looks outward
  var w = [0.0, 0.0, 0.0]
  var p = places[len_of(places) - 1]
  for q in places then
    w = [w[0] + (p[1] - q[1]) * (p[2] + q[2]), w[1] + (p[2] - q[2]) * (p[0] + q[0]), w[2] + (p[0] - q[0]) * (p[1] + q[1])]
    p = q
  end
  w = unit_of(w)
  return [w[0], w[1], w[2], dot(w, places[0])]
end
fn area_of(places) then
  if len_of(places) < 3 then
    return 0.0
  end
  var sum = [0.0, 0.0, 0.0]
  for i in range(1, len_of(places) - 1) then
    var c = cross_of(less(places[i], places[0]), less(places[i + 1], places[0]))
    sum = [sum[0] + c[0], sum[1] + c[1], sum[2] + c[2]]
  end
  return dot(sum, sum) ^ 0.5 / 2
end
fn split_places(places, w) then          # [the part behind the plane, the part in front of it]
  var out = [[], []]
  var p = places[len_of(places) - 1]
  var a = dot(p, w) - w[3]
  for q in places then
    var b = dot(q, w) - w[3]
    if (a > 0.0002 and b < -0.0002) or (a < -0.0002 and b > 0.0002) then
      var c = part_way(p, q, a / (a - b))
      append_list(out[0], c)
      append_list(out[1], c)
    end
    if b < 0.0002 then
      append_list(out[0], q)
    end
    if b > -0.0002 then
      append_list(out[1], q)
    end
    p = q
    a = b
  end
  for i in [0, 1] then
    if area_of(out[i]) < 0.000002 then
      out[i] = []
    end
  end
  return out
end
fn middle_place(places) then
  var c = [0.0, 0.0, 0.0]
  for p in places then
    for q in [0, 1, 2] then
      c[q] = c[q] + p[q] / len_of(places)
    end
  end
  return c
end
fn is_solid(s, p) then                   # is there matter at this place? Counts the faces on the way out.
  var d = [0.5377, 0.7841, 0.3101]
  var inside = false
  for f in s.faces then
    var n = face_normal(s, f[1])
    var down = dot(n, d)
    if down != 0 then
      var a = s.points[f[1][0]]
      var far = dot(less(a, p), n) / down
      if far > 0 then
        if in_face(s, f[1], n, [p[0] + d[0] * far, p[1] + d[1] * far, p[2] + d[2] * far]) then
          inside = not inside
        end
      end
    end
  end
  return inside
end
# Takes a convex body (its faces as lists of places) out of the shape. True when something was cut.
fn cut_out(s, cutter) then
  var planes = []
  for c in cutter then
    append_list(planes, plane_of(c))
  end
  var old = Shape()
  old.points = copy_list(s.points)
  old.faces = s.faces
  s.faces = []
  var walls = []
  var skin = 0
  for f in old.faces then
    var pieces = []
    var tris = cut_face(old, f[1])
    var dent = len_of(tris) > 1
    if dent then                           # a fan from its first corner means there is no dent
      dent = false
      for t in tris then
        if t[0] != f[1][0] then
          dent = true
        end
      end
    end
    if not dent then
      tris = [f[1]]
    end
    for t in tris then
      var one = []
      for i in t then
        append_list(one, old.points[i])
      end
      append_list(pieces, one)
    end
    var w = unit_of(face_normal(old, f[1]))
    var outside = []
    var hit = false
    for one in pieces then
      var rest = one
      var outer = []
      for p in planes then
        if len_of(rest) > 0 then
          var two = split_places(rest, p)
          if len_of(two[0]) == 0 then
            rest = []
          elif len_of(two[1]) > 0 then
            append_list(outer, two[1])
            rest = two[0]
          end
        end
      end
      if len_of(rest) > 0 then             # only what has matter behind it inside the cutter goes away
        var c = middle_place(rest)
        c = [c[0] - w[0] * 0.001, c[1] - w[1] * 0.001, c[2] - w[2] * 0.001]
        for p in planes then
          if dot(c, p) > p[3] - 0.0003 then
            rest = []
          end
        end
      end
      if len_of(rest) > 0 then
        hit = true
        for o in outer then
          append_list(outside, o)
        end
      else
        append_list(outside, one)
      end
    end
    if hit then
      skin = f[0]
      append_list(walls, plane_of(pieces[0]))
      for o in outside then
        add_face(s, f[0], o)
      end
    else
      append_list(s.faces, f)
    end
  end
  if len_of(walls) == 0 then
    return false
  end
  for c in range(0, len_of(cutter)) then
    var pieces = [cutter[c]]
    for w in walls then
      var next = []
      for one in pieces then
        for half in split_places(one, w) then
          if len_of(half) > 0 then
            append_list(next, half)
          end
        end
      end
      # a face in the plane of the wall comes back twice
      if abs(dot(w, planes[c])) < 0.9999 then
        pieces = next
      end
    end
    for one in pieces then
      var m = middle_place(one)
      var w = planes[c]
      if is_solid(old, [m[0] + w[0] * 0.001, m[1] + w[1] * 0.001, m[2] + w[2] * 0.001]) and is_solid(old, [m[0] - w[0] * 0.001, m[1] - w[1] * 0.001, m[2] - w[2] * 0.001]) then
        add_face(s, skin, turned(one))
      end
    end
  end
  close_seams(s)
  return true
end
# Where a corner lies in the middle of another face's edge, that face gets the corner too: no gaps, and edges know their neighbours.
fn close_seams(s) then
  # shortcut: compares every edge with every point; sort by place when shapes get thousands of faces
  for f in s.faces then
    var list = f[1]
    var out = []
    var n = len_of(list)
    for i in range(0, n) then
      var a = list[i]
      var b = list[[i + 1, 0][i == n - 1]]
      append_list(out, a)
      var p = s.points[a]
      var way = less(s.points[b], p)
      var long = dot(way, way)
      var on = []
      for k in range(0, len_of(s.points)) then
        var q = s.points[k]
        var x = q[0] - p[0]
        var y = q[1] - p[1]
        var z = q[2] - p[2]
        var at = x * way[0] + y * way[1] + z * way[2]
        if at > 0 and at < long then
          at = at / long
          if abs(x - way[0] * at) + abs(y - way[1] * at) + abs(z - way[2] * at) < 0.0008 and k != a and k != b then
            var row_n = 0
            for o in on then
              row_n = row_n + (o[0] < at)
            end
            on = put_at(on, row_n, [at, k])
          end
        end
      end
      for o in on then
        if not contains(list, o[1]) then
          append_list(out, o[1])
        end
      end
    end
    f[1] = out
  end
end
fn put_at(list, n, x) then
  var out = []
  for i in range(0, len_of(list)) then
    if i == n then
      append_list(out, x)
    end
    append_list(out, list[i])
  end
  if n >= len_of(list) then
    append_list(out, x)
  end
  return out
end
fn without_at(list, n) then
  var out = []
  for i in range(0, len_of(list)) then
    if i != n then
      append_list(out, list[i])
    end
  end
  return out
end

# ---- changing a shape in the scene ----
for i in [["corners", ["f 1.5,1.5 5,1.5 5,5 1.5,5", "f 11,1.5 14.5,1.5 14.5,5 11,5", "f 1.5,11 5,11 5,14.5 1.5,14.5", "f 11,11 14.5,11 14.5,14.5 11,14.5"]], ["line", ["l 2.5,2.5 13.5,2.5 13.5,13.5 2.5,13.5 2.5,2.5", "f 1,1 4,1 4,15 1,15"]], ["square", ["f 2,2 14,2 14,14 2,14"]]] then
  append_list(ICONS, i)
end
fn shape_scale(t, s) then        # one metre of the file in metres of the scene
  return [t.sx / s.size[0], t.sy / s.size[1], t.sz / s.size[2]]
end
fn to_world(t, k, p) then
  var a = axes(t.rx, t.ry, t.rz)
  var q = [p[0] * k[0], p[1] * k[1], p[2] * k[2]]
  return [t.x + a[0][0] * q[0] + a[1][0] * q[1] + a[2][0] * q[2], t.y + a[0][1] * q[0] + a[1][1] * q[1] + a[2][1] * q[2], t.z + a[0][2] * q[0] + a[1][2] * q[1] + a[2][2] * q[2]]
end
fn to_file(t, k, w) then         # also for directions, with the place of the thing taken off before
  var a = axes(t.rx, t.ry, t.rz)
  return [dot(w, a[0]) / k[0], dot(w, a[1]) / k[1], dot(w, a[2]) / k[2]]
end
fn own_ray(t, o, d) then         # for ray_hits in view.arc: how far away a shape or a painted tile is hit, or -1
  var l = tiles_of(t)
  if l != null then
    var tile = tile_ray(t, l, less(o, [t.x, t.y, t.z]), d)
    if tile != null then
      if tile_at(t, tile[1], tile[2]) != "" then
        return tile[0]
      end
    end
    return -1
  end
  var s = own_shape(t)
  var k = shape_scale(t, s)
  var hit = shape_ray(s, to_file(t, k, less(o, [t.x, t.y, t.z])), to_file(t, k, d))
  if hit == null then
    return -1
  end
  return hit[0]
end
fn shape_users(name) then
  var out = []
  for t in things then
    if t.shape == name then
      append_list(out, t)
    end
  end
  return out
end
# After the points moved: a new middle and size. Every thing with this shape follows, so that nothing else moves.
# shortcut: only the open scene follows. The same file used in another scene keeps its old Scale there
fn shape_changed(s) then
  var old = s.size
  var c = center_shape(s)
  for t in shape_users(s.name) then
    var k = [t.sx / old[0], t.sy / old[1], t.sz / old[2]]
    var w = to_world(t, k, c)
    t.x = w[0]
    t.y = w[1]
    t.z = w[2]
    t.sx = s.size[0] * k[0]
    t.sy = s.size[1] * k[1]
    t.sz = s.size[2] * k[2]
  end
  build_shape(model_of(s.name))
end
fn level_done(s) then            # one finished step, for undo
  tidy(s)
  shape_changed(s)
  s.waits = false
  keep_land(s)
end
fn picked_points(s) then         # numbers of all points that belong to what is chosen
  var out = []
  for p in lvl_picks then
    var list = [p]
    if lvl_mode == "edge" then
      list = p
    elif lvl_mode == "face" then
      list = s.faces[p][1]
    end
    for i in list then
      if not contains(out, i) then
        append_list(out, i)
      end
    end
  end
  return out
end
fn clean_picks(s) then           # undo may have taken away what was chosen
  var out = []
  for p in lvl_picks then
    var ok = true
    if lvl_mode == "edge" then
      ok = p[0] < len_of(s.points) and p[1] < len_of(s.points)
    elif lvl_mode == "face" then
      ok = p < len_of(s.faces)
    else
      ok = p < len_of(s.points)
    end
    if ok then
      append_list(out, p)
    end
  end
  if len_of(out) != len_of(lvl_picks) then
    lvl_picks = out
  end
end
fn is_chosen(p) then
  for q in lvl_picks then
    if lvl_mode == "edge" then
      if same_edge(p, q) then
        return true
      end
    elif p == q then
      return true
    end
  end
  return false
end
fn set_mode(mode) then
  lvl_mode = mode
  lvl_picks = []
  lvl_hover = null
  hole_kind = ""
  hole_at = null
  if mode != "" then
    lvl_for = sel
    land_brush = ""
    edit_shape = -1
    show_tab("Scene")
  end
end
# What is under the mouse: the number of a face or point, an edge, or null.
fn find_part(m, t, s, k, hit) then
  if lvl_mode == "face" then
    if hit == null then
      return null
    end
    return hit[1]
  end
  var deep = 100000.0
  if hit != null then
    deep = hit[0] * 1.02 + 0.05          # what lies behind the surface cannot be taken
  end
  var spots = []
  for p in s.points then
    var w = to_world(t, k, p)
    append_list(spots, on_screen(m, w[0], w[1], w[2]))
  end
  var best = 11.0
  var found = null
  var d = mouse_ray(m)
  var long = dot(d, d) ^ 0.5
  if lvl_mode == "point" then
    for i in range(0, len_of(spots)) then
      var q = spots[i]
      if q[2] > 0 and q[2] < deep then
        var far = ((mouse_x - q[0]) ^ 2 + (mouse_y - q[1]) ^ 2) ^ 0.5
        if far < best then
          best = far
          found = i
        end
      end
    end
    return found
  end
  for e in all_edges(s) then
    var a = spots[e[0]]
    var b = spots[e[1]]
    if a[2] > 0 and b[2] > 0 then
      var bx = b[0] - a[0]
      var by = b[1] - a[1]
      var part = clamp(((mouse_x - a[0]) * bx + (mouse_y - a[1]) * by) / (bx * bx + by * by + 0.001), 0, 1)
      var far = ((mouse_x - a[0] - bx * part) ^ 2 + (mouse_y - a[1] - by * part) ^ 2) ^ 0.5
      if far < best and 1 / (1 / a[2] + (1 / b[2] - 1 / a[2]) * part) < deep then
        best = far
        found = e
      end
    end
  end
  return found
end
# Called by the Scene view before anything else gets the mouse. Gives true when the tools here keep it.
fn level_scene(m, t, inside, dt) then
  if block_kind != "" then
    return block_scene(m, inside)
  end
  if tiles_of(t) != null then
    lvl_mode = ""
    return tile_scene(m, t, inside)        # in tile_panel.arc
  end
  var s = own_shape(t)
  if s == null then
    lvl_mode = ""
    lvl_picks = []
    hole_kind = ""
    lvl_grab = null
    return false
  end
  if t.id != lvl_for then
    lvl_for = t.id
    set_mode("")
  end
  lvl_hover = null
  hole_at = null
  if lvl_mode == "" and hole_kind == "" then
    return false
  end
  var k = shape_scale(t, s)
  var mine = inside and steer == "" and not flying and not held[354]
  if lvl_grab != null then
    pull_parts(m, t, s)
    return true
  end
  clean_picks(s)
  var hit = null
  if mine then
    hit = shape_ray(s, to_file(t, k, [cam.x - t.x, cam.y - t.y, cam.z - t.z]), to_file(t, k, mouse_ray(m)))
  end
  if hole_kind != "" then
    if hit != null then
      hole_at = hole_place(t, s, k, hit, m)
      if clicked[1] and hole_at != null then
        first_state(s)
        if cut_out(s, hole_at) then
          level_done(s)
          if not held[353] then
            hole_kind = ""
          end
        else
          complain("There is nothing to cut here.")
        end
        hole_at = null
      end
    end
    return true
  end
  lvl_hot = -1
  lvl_grip = null
  var ring_at = null
  if len_of(lvl_picks) > 0 then
    lvl_grip = Thing()
    var w = to_world(t, k, shape_middle(s, picked_points(s)))
    lvl_grip.x = w[0]
    lvl_grip.y = w[1]
    lvl_grip.z = w[2]
    lvl_grip.rx = t.rx
    lvl_grip.ry = t.ry
    lvl_grip.rz = t.rz
    if lvl_mode == "face" and local_axes then          # one arrow looks straight out of the face
      var a = axes(t.rx, t.ry, t.rz)
      var n = face_normal(s, s.faces[lvl_picks[0]][1])
      n = [n[0] / k[0], n[1] / k[1], n[2] / k[2]]
      n = unit_of([a[0][0] * n[0] + a[1][0] * n[1] + a[2][0] * n[2], a[0][1] * n[0] + a[1][1] * n[1] + a[2][1] * n[2], a[0][2] * n[0] + a[1][2] * n[1] + a[2][2] * n[2]])
      var up = [[0, 1, 0], [0, 0, 1]][abs(n[1]) > 0.9]
      var right = unit_of(cross_of(up, n))
      set_axes(lvl_grip, [right, cross_of(n, right), n])
    end
    if mine then
      if tool == "rotate" then
        var closest = 9.0
        for i in [0, 1, 2] then
          var r = near_ring(ring(m, lvl_grip, i))
          if r[0] < closest then
            closest = r[0]
            ring_at = r
            lvl_hot = i
          end
        end
      elif tool != "hand" then
        for a in handles(m, lvl_grip) then
          if near_line(a) < 8 then
            lvl_hot = a[0]
          end
        end
      end
    end
  end
  if mine and lvl_hot < 0 then
    lvl_hover = find_part(m, t, s, k, hit)
  end
  if mine and clicked[1] then
    if lvl_hot >= 0 then
      start_pull(m, t, s, k, ring_at)
    elif lvl_hover != null then
      if held[353] then                                  # Shift adds and takes away
        if is_chosen(lvl_hover) then
          var left = []
          for p in lvl_picks then
            var same = false
            if lvl_mode == "edge" then
              same = same_edge(p, lvl_hover)
            else
              same = p == lvl_hover
            end
            if not same then
              append_list(left, p)
            end
          end
          lvl_picks = left
        else
          append_list(lvl_picks, lvl_hover)
        end
      else
        lvl_picks = [lvl_hover]
      end
    elif len_of(lvl_picks) > 0 or hit != null then
      if not held[353] then
        lvl_picks = []
      end
    else
      return false                                       # a click beside the shape chooses another object
    end
  end
  return true
end
fn start_pull(m, t, s, k, ring_at) then
  first_state(s)
  if held[353] and lvl_mode == "face" and tool == "move" then      # Shift pulls new walls out of the face
    extrude_faces(s, lvl_picks, 0.0)
  end
  var points = []
  for p in s.points then
    append_list(points, copy_list(p))
  end
  var users = []
  for o in shape_users(s.name) then
    append_list(users, [o, o.x, o.y, o.z, o.sx, o.sy, o.sz])
  end
  var g = lvl_grip
  lvl_start = [points, copy_list(s.size), users, [g.x, g.y, g.z], axes(g.rx, g.ry, g.rz), k, picked_points(s), [g.rx, g.ry, g.rz]]
  if tool == "rotate" then
    lvl_grab = ["ring", lvl_hot, [g.rx, g.ry, g.rz], mouse_x, mouse_y, ring_at, tool_axes(g)[lvl_hot]]
  else
    for a in handles(m, g) then
      if a[0] == lvl_hot then
        lvl_grab = ["axis", a, [[g.x, g.y, g.z], [1.0, 1.0, 1.0]][tool == "scale"], mouse_x, mouse_y]
      end
    end
  end
end
fn pull_parts(m, t, s) then
  var g = lvl_grip
  var was = lvl_start
  if not button[1] then
    lvl_grab = null
    var at = [g.x, g.y, g.z, g.rx, g.ry, g.rz, g.sx, g.sy, g.sz]
    var from = [was[3][0], was[3][1], was[3][2], was[7][0], was[7][1], was[7][2], 1, 1, 1]
    var moved = false
    for i in range(0, 9) then
      if abs(at[i] - from[i]) > 0.00001 then
        moved = true
      end
    end
    if moved then
      level_done(s)
    else
      put_back(s, was)
      own_read(s, land_texts[s.state - 1])
    end
    return 0
  end
  var keep = grab
  grab = lvl_grab
  drag_thing(m, g)
  grab = keep
  put_back(s, was)
  var a = was[4]
  var b = axes(g.rx, g.ry, g.rz)
  for i in was[6] then
    var w = less(to_world(t, was[5], was[0][i]), was[3])
    w = [dot(w, a[0]) * g.sx, dot(w, a[1]) * g.sy, dot(w, a[2]) * g.sz]
    w = [g.x - t.x + b[0][0] * w[0] + b[1][0] * w[1] + b[2][0] * w[2], g.y - t.y + b[0][1] * w[0] + b[1][1] * w[1] + b[2][1] * w[2], g.z - t.z + b[0][2] * w[0] + b[1][2] * w[1] + b[2][2] * w[2]]
    w = to_file(t, was[5], w)
    s.points[i] = [round_to(w[0], 0.0001), round_to(w[1], 0.0001), round_to(w[2], 0.0001)]
  end
  shape_changed(s)
end
fn put_back(s, was) then
  s.points = []
  for p in was[0] then
    append_list(s.points, copy_list(p))
  end
  s.size = copy_list(was[1])
  for u in was[2] then
    var o = u[0]
    o.x = u[1]
    o.y = u[2]
    o.z = u[3]
    o.sx = u[4]
    o.sy = u[5]
    o.sz = u[6]
  end
end

# ---- doors and windows ----
# The body that would be cut out of the wall under the mouse, as faces, or null.
fn hole_place(t, s, k, hit, m) then
  var o = to_file(t, k, [cam.x - t.x, cam.y - t.y, cam.z - t.z])
  var d = to_file(t, k, mouse_ray(m))
  var p = [o[0] + d[0] * hit[0], o[1] + d[1] * hit[0], o[2] + d[2] * hit[0]]
  var list = s.faces[hit[1]][1]
  var n = unit_of(face_normal(s, list))
  if dot(n, d) > 0 then                    # seen from behind
    return null
  end
  var v = [[0.0, 1.0, 0.0], [0.0, 0.0, -1.0]][abs(n[1]) > 0.7]
  v = unit_of(less(v, [n[0] * dot(v, n), n[1] * dot(v, n), n[2] * dot(v, n)]))
  var u = cross_of(v, n)
  var inner = [p[0] - n[0] * 0.002, p[1] - n[1] * 0.002, p[2] - n[2] * 0.002]
  var back = shape_ray(s, inner, [0 - n[0], 0 - n[1], 0 - n[2]])
  if back == null then
    return null
  end
  var low = -100000.0                      # a door stands on the higher one of the two floors
  for f in [list, s.faces[back[1]][1]] then
    var here = 100000.0
    for i in f then
      here = clamp(dot(s.points[i], v), -100000.0, here)
    end
    low = clamp(low, here, 100000)
  end
  var side = dot(p, u)
  side = round_to(side, [0.05, clamp(snap_size, 0.01, 10)][snap_on or held[352]])
  var size = [door_size, window_size][hole_kind == "window"]
  var from = low - 0.0
  if hole_kind == "window" then
    from = low + window_size[2]
    if abs(n[1]) > 0.7 then                # in a floor or a roof the mouse is the middle
      from = dot(p, v) - size[1] / 2
    end
  elif abs(n[1]) > 0.7 then
    from = dot(p, v) - size[1] / 2
  end
  var out = dot(p, n)
  var body = []
  for f in block_faces([side - size[0] / 2, from, out - back[0] - 0.01], [side + size[0] / 2, from + size[1], out + 0.01]) then
    var face = []
    for q in f then
      append_list(face, [u[0] * q[0] + v[0] * q[1] + n[0] * q[2], u[1] * q[0] + v[1] * q[1] + n[1] * q[2], u[2] * q[0] + v[2] * q[1] + n[2] * q[2]])
    end
    append_list(body, face)
  end
  return body
end
fn cut_with_other(t) then                  # the second chosen object cuts its box out of this one
  var s = own_shape(t)
  var o = null
  for id in also then
    if id != t.id then
      o = thing_by_id(id)
    end
  end
  if o == null then
    say("Hold Shift and click a second object, for example a cube that sticks through the wall. Then press this again.")
    return 0
  end
  var k = shape_scale(t, s)
  var body = []
  for f in block_faces([-0.5, -0.5, -0.5], [0.5, 0.5, 0.5]) then
    var face = []
    for p in f then
      append_list(face, to_file(t, k, less(to_world(o, [o.sx, o.sy, o.sz], p), [t.x, t.y, t.z])))
    end
    append_list(body, face)
  end
  first_state(s)
  if cut_out(s, body) then
    level_done(s)
    say("Cut the box of " + o.name + " out of " + t.name + ". Move or delete " + o.name + " to see it.")
  else
    say(o.name + " does not touch " + t.name + ".")
  end
end

# ---- drawing a shape with the mouse: a rectangle on the floor, then up ----
fn start_block(kind) then
  block_kind = kind
  block_at = null
  land_brush = ""
  show_tab("Scene")
  say("Press the mouse on the floor and drag a rectangle, let go, move up, and click. Esc stops. A single click makes the usual size.")
end
fn floor_place(m, y) then                  # where the mouse points at this height: [x, z], or null
  var d = mouse_ray(m)
  if abs(d[1]) < 0.001 then
    return null
  end
  var far = (y - cam.y) / d[1]
  if far < 0 or far > 500 then
    return null
  end
  return [round_to(cam.x + d[0] * far, snap_size), round_to(cam.z + d[2] * far, snap_size)]
end
fn block_scene(m, inside) then
  if steer != "" or flying or held[354] then
    return true
  end
  if block_at == null then
    if inside and clicked[1] then
      var hit = thing_under_mouse(m)
      var y = 0.0
      if hit[0] != null then
        y = round_to(cam.y + mouse_ray(m)[1] * hit[1], 0.01)
      end
      var p = floor_place(m, y)
      if p == null then
        say("Look down at the floor and press there.")
      else
        block_at = [p[0], p[1], p[0], p[1], y, 0.0, "floor", 0]
      end
    end
  elif block_at[6] == "floor" then
    var p = floor_place(m, block_at[4])
    if p != null then
      block_at[2] = p[0]
      block_at[3] = p[1]
    end
    if not button[1] then
      var usual = shape_facts(block_kind)
      if block_at[0] == block_at[2] and block_at[1] == block_at[3] then
        finish_block(usual[1], usual[2], usual[3], block_at[0], block_at[1], 0)
      elif block_kind == "plane" then
        block_done(0)
      else
        block_at[6] = "up"
        block_at[7] = mouse_y
      end
    end
  else
    var c = [(block_at[0] + block_at[2]) / 2.0, (block_at[1] + block_at[3]) / 2.0]
    var deep = on_screen(m, c[0], block_at[4], c[1])[2]
    var one = clamp(deep, 0.5, 500) * VIEW_TAN / (view[3] / 2)       # metres of one pixel at this distance
    block_at[5] = clamp(round_to((block_at[7] - mouse_y) * one / clamp(m[1][1], 0.3, 1), snap_size), 0, 1000)
    if inside and clicked[1] then
      var high = block_at[5]
      if high == 0 then
        high = shape_facts(block_kind)[2]
      end
      block_done(high)
    end
  end
  return true
end
fn shape_facts(kind) then
  for k in SHAPE_SIZES then
    if k[0] == kind then
      return k
    end
  end
  return SHAPE_SIZES[0]
end
fn block_done(high) then
  var dx = block_at[2] - block_at[0]
  var dz = block_at[3] - block_at[1]
  var w = clamp(abs(dx), 0, 100000)
  var d = clamp(abs(dz), 0, 100000)
  var thin = clamp(wall_thick, 0.02, 10)
  if contains(["wall", "door", "window", "arch"], block_kind) == 0 then
    thin = snap_size
  end
  if w == 0 then
    w = thin
  end
  if d == 0 then
    d = thin
  end
  var x = (block_at[0] + block_at[2]) / 2.0
  var z = (block_at[1] + block_at[3]) / 2.0
  var turn = 0
  if contains(["wall", "door", "window", "arch"], block_kind) then      # they run along the longer side
    if d > w then
      turn = 90
    end
  elif block_kind == "stairs" then                                      # they climb the way the mouse went
    if abs(dx) > abs(dz) then
      turn = [90, -90][dx > 0]
    elif dz > 0 then
      turn = 180
    end
  end
  if abs(turn) == 90 then
    finish_block(d, high, w, x, z, turn)
  else
    finish_block(w, high, d, x, z, turn)
  end
end
fn finish_block(w, h, d, x, z, turn) then
  var kind = block_kind
  var y = block_at[4]
  block_at = null
  if not held[353] then                    # Shift draws one after the other
    block_kind = ""
  end
  clicked[1] = 0
  return add_shape(kind, w, h, d, x, y, z, turn)
end
fn free_file(word, ending) then
  var name = word
  var k = 1
  while exists(asset_file("models", name + ending)) then
    k = k + 1
    name = word + "_" + to_string(k)
  end
  return name + ending
end
fn add_shape(kind, w, h, d, x, y, z, turn) then
  var s = start_shape(kind, w, h, d)
  tidy(s)
  var c = center_shape(s)
  s.name = free_file(join(split_string(kind, " "), "_"), ".shape")
  write_text(asset_file("models", s.name), shape_text(s))
  refresh_files()
  var t = new_thing(free_name(word_for(SHAPE_KINDS, kind)), s.name)
  t.ry = turn + 0.0
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  var at = to_world(t, [1, 1, 1], c)
  t.x = at[0]
  t.y = at[1]
  t.z = at[2]
  t.sx = s.size[0]
  t.sy = s.size[1]
  t.sz = s.size[2]
  t.look = setting("new_look")
  if setting("new_collider") then
    add_part(t, "mesh_collider")
  end
  link_things()
  sel = t.id
  also = []
  edit_shape = -1
  show_tab("Inspector")
  show_tab("Scene")
  return t
end

# ---- buttons and keys ----
fn level_action(what) then
  var t = thing_by_id(sel)
  var s = own_shape(t)
  if s == null then
    return 0
  end
  if what == "all" then
    lvl_picks = []
    if lvl_mode == "edge" then
      lvl_picks = all_edges(s)
    else
      for i in range(0, len_of([s.points, s.faces][lvl_mode == "face"])) then
        append_list(lvl_picks, i)
      end
    end
    return 0
  end
  if len_of(lvl_picks) == 0 then
    say("Choose some " + ["points", ["edges", "faces"][lvl_mode == "face"]][lvl_mode != "point"] + " in the Scene first. Shift adds more.")
    return 0
  end
  first_state(s)
  var faces = lvl_mode == "face"
  var edges = lvl_mode == "edge"
  if what == "extrude" and faces then
    extrude_faces(s, lvl_picks, lvl_wide)
  elif what == "inset" and faces then
    inset_faces(s, lvl_picks, lvl_wide)
  elif what == "split" and faces then
    lvl_picks = split_faces(s, lvl_picks)
  elif what == "flip" and faces then
    for f in lvl_picks then
      s.faces[f][1] = turned(s.faces[f][1])
    end
  elif what == "delete" and faces then
    if len_of(lvl_picks) == len_of(s.faces) then
      say("At least one face has to stay. Delete the object instead.")
      return 0
    end
    for f in lvl_picks then
      s.faces[f][1] = []
    end
    lvl_picks = []
  elif what == "bevel" and edges then
    var made = bevel_edges(s, lvl_picks, lvl_wide)
    if len_of(made) == 0 then
      say("Only an edge between two faces that meet at an angle can be beveled.")
      return 0
    end
    lvl_picks = []
  elif what == "loop" and edges then
    lvl_picks = cut_loop(s, lvl_picks[0][0], lvl_picks[0][1], 0.5)
  elif what == "fill" and edges then
    var f = fill_hole(s, lvl_picks[0][0], lvl_picks[0][1])
    if f < 0 then
      say("Choose an edge at an opening, where a face is missing.")
      return 0
    end
    lvl_mode = "face"
    lvl_picks = [f]
  elif what == "merge" and lvl_mode == "point" then
    if len_of(lvl_picks) < 2 then
      say("Choose two or more points. Shift adds more.")
      return 0
    end
    merge_points(s, lvl_picks)
    lvl_picks = [lvl_picks[0]]
  else
    return 0
  end
  tidy(s)
  if len_of(s.faces) == 0 then
    lvl_picks = []
    own_read(s, land_texts[s.state - 1])
    say("At least one face has to stay.")
    return 0
  end
  level_done(s)
end
var LEVEL_KEYS = [["u", "extrude"], ["i", "inset"], ["t", "split"], ["y", "flip"], ["delete", "delete"], ["b", "bevel"], ["k", "loop"], ["j", "fill"], ["m", "merge"]]
fn level_keys() then             # before the usual shortcuts. True when a key was for the tools here
  if block_kind != "" then
    if was_hit(fresh, "esc") then
      block_kind = ""
      block_at = null
      return true
    end
    return false
  end
  if tiles_of(thing_by_id(sel)) != null then
    return tile_keys()
  end
  var s = own_shape(thing_by_id(sel))
  if s == null or held[352] == 1 and not was_hit(fresh, "a") then
    return false
  end
  if held[352] then
    if lvl_mode != "" then
      level_action("all")
      return true
    end
    return false
  end
  if held[354] or held[353] then
    return false
  end
  for m in LEVEL_MODES then
    if m[0] != "" and was_hit(fresh, m[3]) then
      set_mode(m[0])
      return true
    end
  end
  if was_hit(fresh, "esc") and (lvl_mode != "" or hole_kind != "") then
    if hole_kind != "" then
      hole_kind = ""
    elif len_of(lvl_picks) > 0 then
      lvl_picks = []
    else
      set_mode("")
    end
    return true
  end
  if lvl_mode != "" and active_tab != "Project" and lvl_grab == null then
    for k in LEVEL_KEYS then
      if was_hit(fresh, k[0]) then
        level_action(k[1])
        return true
      end
    end
  end
  return false
end

# ---- what is seen of all this ----
fn face_fill(s, k, f, c, a) then
  ink(c, a)
  begin_shape(4)
  for t in cut_face(s, s.faces[f][1]) then
    for i in t then
      var p = s.points[i]
      vertex(p[0] * k[0], p[1] * k[1], p[2] * k[2])
    end
  end
  end_shape()
end
fn edge_line(s, k, e) then
  for i in e then
    var p = s.points[i]
    vertex(p[0] * k[0], p[1] * k[1], p[2] * k[2])
  end
end
fn wide_line(w) then
  call(gl, "glLineWidth", SIG_F, [w * win_w / (ui_w + 0.0)])
end
fn draw_level(t) then            # in the scene, called next to draw_brush
  if block_at != null then
    draw_block()
  end
  if tiles_of(t) != null then
    draw_tile_tools(t)
    return 0
  end
  var s = own_shape(t)
  if s == null or (lvl_mode == "" and hole_at == null) then
    return 0
  end
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 2884)
  var k = shape_scale(t, s)
  push()
  place_thing(t)
  if lvl_mode != "" then
    var edges = all_edges(s)
    gl_i("glEnable", 2929)
    call(gl, "glDepthRange", [V, D, D], [0.0, 0.9999])        # the lines win against the faces they lie on
    ink([0.05, 0.05, 0.06], 0.8)
    wide_line(1.6)
    begin_shape(LINES)
    for e in edges then
      edge_line(s, k, e)
    end
    end_shape()
    if lvl_mode == "point" then
      call(gl, "glPointSize", SIG_F, [7.0 * win_w / (ui_w + 0.0)])
      ink([0.35, 0.75, 1.0], 1)
      begin_shape(0)
      for p in s.points then
        vertex(p[0] * k[0], p[1] * k[1], p[2] * k[2])
      end
      end_shape()
    end
    call(gl, "glDepthRange", [V, D, D], [0.0, 1.0])
    gl_i("glDisable", 2929)
    if lvl_mode == "face" then
      for f in lvl_picks then
        if f < len_of(s.faces) then
          face_fill(s, k, f, C_ORANGE, 0.42)
        end
      end
      if lvl_hover != null then
        face_fill(s, k, lvl_hover, [1, 1, 1], 0.22)
      end
    elif lvl_mode == "edge" then
      wide_line(3.4)
      begin_shape(LINES)
      if lvl_hover != null then
        ink([1, 1, 1], 0.9)
        edge_line(s, k, lvl_hover)
      end
      ink(C_ORANGE, 1)
      for e in lvl_picks then
        if e[0] < len_of(s.points) and e[1] < len_of(s.points) then
          edge_line(s, k, e)
        end
      end
      end_shape()
    else
      call(gl, "glPointSize", SIG_F, [10.0 * win_w / (ui_w + 0.0)])
      begin_shape(0)
      if lvl_hover != null then
        ink([1, 1, 1], 1)
        edge_line(s, k, [lvl_hover])
      end
      ink(C_ORANGE, 1)
      for p in lvl_picks then
        if p < len_of(s.points) then
          edge_line(s, k, [p])
        end
      end
      end_shape()
    end
  end
  if hole_at != null then
    gl_i("glDisable", 2929)
    for f in hole_at then
      ink([1, 0.35, 0.25], 0.12)
      begin_shape(QUADS)
      for p in f then
        vertex(p[0] * k[0], p[1] * k[1], p[2] * k[2])
      end
      end_shape()
      ink([1, 0.55, 0.35], 0.95)
      wide_line(2)
      begin_shape(2)
      for p in f then
        vertex(p[0] * k[0], p[1] * k[1], p[2] * k[2])
      end
      end_shape()
    end
  end
  pop()
  gl_i("glEnable", 2929)
end
fn draw_block() then             # the rectangle on the floor, and how high it goes
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 2929)
  var b = block_at
  for f in block_faces([clamp(b[0], -100000, b[2]), b[4], clamp(b[1], -100000, b[3])], [clamp(b[0], b[2], 100000), b[4] + b[5], clamp(b[1], b[3], 100000)]) then
    ink([0.35, 0.75, 1.0], 0.14)
    begin_shape(QUADS)
    for p in f then
      vertex(p[0], p[1], p[2])
    end
    end_shape()
    ink([0.6, 0.88, 1.0], 0.95)
    wide_line(2)
    begin_shape(2)
    for p in f then
      vertex(p[0], p[1], p[2])
    end
    end_shape()
  end
  gl_i("glEnable", 2929)
end
fn level_over(m) then            # flat on top of the scene: the arrows and sizes
  if lvl_grip != null and block_kind == "" and lvl_mode != "" and own_shape(thing_by_id(sel)) != null then
    if len_of(lvl_picks) > 0 then
      var hot = lvl_hot
      draw_handles(m, lvl_grip, hot)
    end
  end
  if block_kind != "" then
    var words = "Draw: " + word_for(SHAPE_KINDS, block_kind)
    if block_at != null then
      words = num(round_to(abs(block_at[2] - block_at[0]), 0.01)) + " x " + num(round_to(abs(block_at[3] - block_at[1]), 0.01)) + " m"
      if block_at[6] == "up" then
        words = words + ", " + num(round_to(block_at[5], 0.01)) + " m high"
      end
    end
    var w = text_width(f_ui, words)
    ink([0, 0, 0], 0.7)
    rect(mouse_x + 16, mouse_y + 10, w + 14, 20)
    label(words, mouse_x + 23, mouse_y + 24, C_OVER)
  end
end

# ---- the cards in the Inspector ----
fn key_button(words, key, x, y, w) then
  plate(C_LINE, x, y, w, 23)
  plate([C_BUTTON, C_HOVER][over(x, y, w, 22)], x, y, w, 22)
  label(fit(words, w - 14 - text_width(f_ui, key)), x + 7, y + 15, C_TEXT)
  label(key, x + w - 7 - text_width(f_ui, key), y + 15, C_DIM)
  return over(x, y, w, 22) and clicked[1]
end
var LEVEL_TOOLS = [["face", "extrude", "Extrude", "U"], ["face", "inset", "Inset", "I"], ["face", "split", "Subdivide", "T"], ["face", "flip", "Flip", "Y"], ["face", "delete", "Delete Faces", "Del"], ["edge", "bevel", "Bevel", "B"], ["edge", "loop", "Cut Around", "K"], ["edge", "fill", "Fill Opening", "J"], ["point", "merge", "Merge Points", "M"]]
var mirror_both = false
fn shape_cards(t) then
  var s = own_shape(t)
  if card("Shape", "mesh", null, null, "Change points, edges and faces in the Scene. Shift adds to the choice.") then
    var w = floor((ins_w - 30) / 4)
    for i in range(0, 4) then
      var b = LEVEL_MODES[i]
      var x = ins_x + 12 + i * (w + 2)
      plate(C_LINE, x, ins_y, w, 42)
      plate([C_BUTTON, C_ON][lvl_mode == b[0]], x, ins_y, w, 41)
      icon(b[2], x + w / 2 - 8, ins_y + 5, 16, C_WHITE)
      label(fit(b[1], w - 4), x + (w - text_width(f_ui, fit(b[1], w - 4))) / 2, ins_y + 34, C_TEXT)
      if over(x, ins_y, w, 41) then
        hint("mode" + b[1], ["Key " + b[3], "Esc goes back to the whole object"][i == 0])
        if clicked[1] then
          set_mode(b[0])
        end
      end
    end
    ins_y = ins_y + 48
    if lvl_mode == "" then
      ins_y = ins_y + 2 + paragraph("Choose what the mouse takes: points, edges or faces.", ins_x + 14, ins_y, ins_w - 28, C_DIM)
    else
      var half = floor((ins_w - 26) / 2)
      var n = 0
      for b in LEVEL_TOOLS then
        if b[0] == lvl_mode then
          if key_button(b[2], b[3], ins_x + 12 + (n - to_int(n / 2) * 2) * (half + 2), ins_y + to_int(n / 2) * 25, half) then
            level_action(b[1])
          end
          n = n + 1
        end
      end
      if key_button("Select All", "Ctrl+A", ins_x + 12 + (n - to_int(n / 2) * 2) * (half + 2), ins_y + to_int(n / 2) * 25, half) then
        level_action("all")
      end
      ins_y = ins_y + (to_int(n / 2) + 1) * 25 + 3
      if lvl_mode != "point" then
        var p = row("Distance", "Metres for " + ["Extrude and Inset.", "Bevel."][lvl_mode == "edge"])
        lvl_wide = clamp(ui_slider("lvl wide", lvl_wide, 0.05, 4, p[0], p[1], p[2], 19), 0.01, 1000)
      end
      ins_y = ins_y + 2 + paragraph(to_string(len_of(lvl_picks)) + " chosen. Pull the arrows to move them." + ["", " With Shift the arrows pull new walls out of the face."][lvl_mode == "face"], ins_x + 14, ins_y, ins_w - 28, C_DIM)
    end
  end
  shape_material(t, s)
  if card("Doors and Windows", "door", null, null, "Cuts openings through a wall.") then
    var half = floor((ins_w - 26) / 2)
    for i in [0, 1] then
      var kind = ["door", "window"][i]
      if toggle_plate(["Cut a Door", "Cut a Window"][i], hole_kind == kind, ins_x + 12 + i * (half + 2), ins_y, half) then
        var on = hole_kind != kind
        set_mode("")
        hole_kind = ["", kind][on]
        if on then
          show_tab("Scene")
          say("Point at the wall and click. Shift cuts several, Esc stops.")
        end
      end
    end
    ins_y = ins_y + 27
    var size = [door_size, window_size][hole_kind == "window"]
    var p = row("Wide", "Metres.")
    size[0] = clamp(ui_slider("hole wide", size[0], 0.2, 5, p[0], p[1], p[2], 19), 0.05, 100)
    p = row("High", "Metres.")
    size[1] = clamp(ui_slider("hole high", size[1], 0.2, 5, p[0], p[1], p[2], 19), 0.05, 100)
    if hole_kind == "window" then
      p = row("From Floor", "Metres between the floor and the window.")
      size[2] = clamp(ui_slider("hole low", size[2], 0, 5, p[0], p[1], p[2], 19), 0, 100)
    end
    if ui_button("Cut Out the Second Object", ins_x + 12, ins_y + 2, ins_w - 24, 22) then
      cut_with_other(t)
    end
    ins_y = ins_y + 30
  end
  if card("Whole Shape", "gear", null, null, "") then
    var p = row("Round Shading", "Slightly bent sides look round. Sharp edges stay sharp.")
    var soft = ui_check(s.soft, p[0], p[1] + 2)
    if soft != s.soft then
      first_state(s)
      s.soft = soft
      level_done(s)
    end
    p = row("Mirror", "Along the red, green or blue direction of the object.")
    for i in [0, 1, 2] then
      if ui_button(["X", "Y", "Z"][i], p[0] + i * 34, p[1], 31, 20) then
        first_state(s)
        var low = s.size[i] / 2
        lvl_picks = []
        mirror_shape(s, i, mirror_both)
        level_done(s)
      end
    end
    p = row("Keep Both", "The mirrored copy grows beside the old one.")
    mirror_both = ui_check(mirror_both, p[0], p[1] + 2)
    var n = len_of(shape_users(t.shape))
    if n > 1 then
      ins_y = ins_y + 2 + paragraph(to_string(n) + " objects show this shape. Changes appear on all of them.", ins_x + 14, ins_y, ins_w - 28, C_DIM)
      if ui_button("Make an Own Copy", ins_x + 12, ins_y + 2, ins_w - 24, 22) then
        own_copy(t)
      end
      ins_y = ins_y + 30
    end
    ins_y = ins_y + 2 + paragraph(to_string(len_of(s.points)) + " points, " + to_string(len_of(s.faces)) + " faces. File: " + s.name, ins_x + 14, ins_y, ins_w - 28, C_DIM)
  end
  if s.waits and not button[1] and color_id == "" and focus == "" then      # one undo step per change, not one per picture
    level_done(s)
  end
end
fn own_copy(t) then
  var from = model_of(t.shape).own
  var w = split_string(t.shape, ".")
  var name = free_file(split_string(w[0], "_2")[0], "." + w[1])
  write_text(asset_file("models", name), own_text(from))
  refresh_files()
  t.shape = name
  say(t.name + " now has its own file: " + name)
end
# One card for the look of the whole object, or of the chosen faces.
fn shape_material(t, s) then
  var some = lvl_mode == "face" and len_of(lvl_picks) > 0
  if not card(["Material", "Material of the Faces"][some], "brush", null, null, "Choose faces to give them their own material.") then
    return 0
  end
  var now = [t.look, t.r, t.g, t.b, t.glow, 1.0]
  var skin = 0
  if some then
    if lvl_picks[0] < len_of(s.faces) then
      skin = s.faces[lvl_picks[0]][0]
    end
    if skin > 0 then
      now = copy_list(s.skins[skin - 1])
    end
  end
  var new = copy_list(now)
  var looks = []
  for l in LOOK_WORDS then
    if not some or (l[0] != "glass" and l[0] != "water") then       # shortcut: glass is sorted by object, so single faces cannot be glass
      append_list(looks, l)
    end
  end
  if len_of(texture_files) > 0 then
    append_list(looks, ["-", ""])
  end
  for f in texture_files then
    append_list(looks, [f, f])
  end
  var p = row("Material", "Pictures keep their size in metres, however large the face is.")
  new[0] = ui_choice("shape look", now[0], word_for(LOOK_WORDS, now[0]), looks, p[0], p[1], p[2], 18)
  p = row("Color", "")
  var c = ui_color("shape color", [now[1], now[2], now[3]], p[0], p[1], p[2], 19)
  new[1] = c[0]
  new[2] = c[1]
  new[3] = c[2]
  p = row("Emission", "Shines by itself, also in the dark.")
  new[4] = clamp(ui_slider("shape glow", now[4], 0, 1, p[0], p[1], p[2], 19), 0, 1)
  if some and look_number(now[0]) == 0 and now[0] != "plain" then
    p = row("Picture Size", "2 shows the picture twice as large.")
    new[5] = clamp(ui_slider("shape times", now[5], 0.1, 8, p[0], p[1], p[2], 19), 0.05, 100)
  end
  var other = false
  for i in range(0, 6) then
    if new[i] != now[i] then
      other = true
    end
  end
  if other and not some then
    t.look = new[0]
    take_color(t, c)
    t.glow = new[4]
  elif other then
    first_state(s)
    give_skin(s, lvl_picks, new)
    s.waits = true
    build_shape(model_of(s.name))
  end
  if skin > 0 then
    if ui_button("Same as the Object", ins_x + 12, ins_y + 2, ins_w - 24, 22) then
      first_state(s)
      for f in lvl_picks then
        s.faces[f][0] = 0
      end
      level_done(s)
    end
    ins_y = ins_y + 30
  end
end
fn give_skin(s, picks, new) then
  var skin = s.faces[picks[0]][0]
  var alone = skin > 0
  for i in range(0, len_of(s.faces)) then
    if (s.faces[i][0] == skin) != (contains(picks, i) == 1) then
      alone = false
    end
  end
  if alone then
    s.skins[skin - 1] = new
    return 0
  end
  append_list(s.skins, new)
  for f in picks then
    s.faces[f][0] = len_of(s.skins)
  end
end
fn level_rule(name, rule) then   # which collider a file from the Project panel gets
  if ends_with(name, ".shape") then
    return "exact"
  elif ends_with(name, ".tiles") then
    return "tiles"
  end
  return rule
end
fn level_menu() then             # GameObject > Build a Level...
  var list = [["", "Draw with the Mouse"]]
  for k in SHAPE_KINDS then
    append_list(list, ["draw " + k[0], k[1]])
  end
  list = with_all(list, [["-", ""], ["", "Paint with Tiles"], ["kit tilemap", "Tilemap, Standing (2D)"], ["kit tilefloor", "Tilemap, Lying (Floor)"]])
  open_menu("action", list, mouse_x, mouse_y, 190)
end
fn shape_floor(o, t) then        # how high the shape o is under the thing t
  var far = own_ray(o, [t.x, t.y + 0.01, t.z], [0.0, -1.0, 0.0])
  if far < 0 then
    return -200000.0
  end
  return t.y + 0.01 - far
end
fn picture_renamed(old, new) then        # shapes and tilemaps name their pictures
  for f in project_files then
    if ends_with(f, ".shape") or ends_with(f, ".tiles") then
      var text = read_text(PROJECT + "/" + f)
      var now = join(split_string(text, " " + old + "\n"), " " + new + "\n")
      if now != text then
        write_text(PROJECT + "/" + f, now)
        for l in lands_here() then
          if l.name == last_name(f) then
            own_read(l, now)
            keep_land(l)
            l.saved = l.state
          end
        end
      end
    end
  end
end
