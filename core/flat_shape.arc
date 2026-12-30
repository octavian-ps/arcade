# Forms for 2D: the outline of a sprite, convex pieces of it, the hulls of a Collider 2D, and platforms that only carry from above.
# Bodies of a Collider 2D stay in the plane: they turn around Z only.

var FLAT_DEEP = 2.0               # metres to the front and to the back
# ---- the outline of a picture ----
# Points around the largest piece of a part of a picture, counterclockwise, 0 to 1 from its lower left corner.
var flat_outlines = []           # [name of the picture, cell, version, points]
fn cell_outline(pic, cell) then
  for o in flat_outlines then
    if o[0] == pic.name and o[1] == cell and o[2] == pic.version then
      return o[3]
    end
  end
  var c = pic.cells[cell]
  var out = [[0.0, 0.0], [1.0, 0.0], [1.0, 1.0], [0.0, 1.0]]
  if pic.file != "" then
    var p = picture_pixels(asset_file("textures", pic.file))
    if p[0] != null then
      var found = trace_outline(p[0], p[1], p[2], c)
      if len_of(found) > 2 then
        out = found
      end
      call(libc, "free", [V, P], [p[0]])
    end
  end
  append_list(flat_outlines, [pic.name, cell, pic.version, out])
  return out
end
fn pixel_alpha(mem, w, h, x, y) then
  if x < 0 or y < 0 or x >= w or y >= h then
    return 0
  end
  var v = int_at(offset(mem, (y * w + x) * 4))
  if v < 0 then                  # 128 and more
    return 255 - to_int((-1 - v) / 16777216)
  end
  return to_int(v / 16777216)
end
fn trace_outline(mem, w, h, c) then
  var cw = to_int(c[2])
  var ch = to_int(c[3])
  var most = [cw, ch][ch > cw]
  var step = clamp(to_int((most + 47) / 48), 1, 1000)          # shortcut: at most 48 squares along a side, finer when somebody needs it
  var nx = to_int((cw + step - 1) / step)
  var ny = to_int((ch + step - 1) / step)
  var solid = []                 # with an empty rim, row 0 is the lowest
  var wide = nx + 2
  for i in range(0, wide * (ny + 2)) then
    append_list(solid, 0)
  end
  for y in range(0, ny) then
    for x in range(0, nx) then
      if pixel_alpha(mem, w, h, to_int(c[0]) + clamp(x * step + to_int(step / 2), 0, cw - 1), to_int(c[1]) + ch - 1 - clamp(y * step + to_int(step / 2), 0, ch - 1)) > 100 then
        solid[(y + 1) * wide + x + 1] = 1
      end
    end
  end
  # every side between full and empty is one step, with the full side on its left
  var steps = []                 # per corner: where one can go from there
  for i in range(0, wide * (ny + 2)) then
    append_list(steps, [])
  end
  for y in range(1, ny + 1) then
    for x in range(1, nx + 1) then
      var i = y * wide + x
      if solid[i] then
        if not solid[i - wide] then
          append_list(steps[i], i + 1)
        end
        if not solid[i + 1] then
          append_list(steps[i + 1], i + 1 + wide)
        end
        if not solid[i + wide] then
          append_list(steps[i + 1 + wide], i + wide)
        end
        if not solid[i - 1] then
          append_list(steps[i + wide], i)
        end
      end
    end
  end
  var best = []
  var most_area = 0.0
  for i in range(0, len_of(steps)) then
    while len_of(steps[i]) > 0 then
      var ring2 = []
      var at = i
      var area = 0.0
      while len_of(steps[at]) > 0 then
        var to = steps[at][len_of(steps[at]) - 1]
        pop_list(steps[at])
        var x0 = at - to_int(at / wide) * wide
        var y0 = to_int(at / wide)
        append_list(ring2, [x0 - 1.0, y0 - 1.0])
        area = area + x0 * to_int(to / wide) - (to - to_int(to / wide) * wide) * y0
        at = to
      end
      if area > most_area then
        most_area = area
        best = ring2
      end
    end
  end
  if len_of(best) < 3 then
    return []
  end
  var fine = 1.05
  var out = simpler(best, fine)
  while len_of(out) > 24 then
    fine = fine * 1.4
    out = simpler(best, fine)
  end
  var points = []
  for p in out then
    append_list(points, [clamp(p[0] * step / (cw + 0.0), 0, 1), clamp(p[1] * step / (ch + 0.0), 0, 1)])
  end
  return points
end
# Leaves out points that are closer to the straight line than "fine". The ring is closed.
fn simpler(list, fine) then
  var n = len_of(list)
  if n < 5 then
    return list
  end
  var far = 0
  var most = 0.0
  for i in range(1, n) then
    var d = (list[i][0] - list[0][0]) ^ 2 + (list[i][1] - list[0][1]) ^ 2
    if d > most then
      most = d
      far = i
    end
  end
  var keep = []
  for i in range(0, n) then
    append_list(keep, i == 0 or i == far)
  end
  var parts = [[0, far], [far, n]]
  while len_of(parts) > 0 then
    var p = parts[len_of(parts) - 1]
    pop_list(parts)
    var a = list[p[0]]
    var b = list[[p[1], 0][p[1] == n]]
    var dx = b[0] - a[0]
    var dy = b[1] - a[1]
    var long = (dx * dx + dy * dy) ^ 0.5 + 0.000001
    most = fine
    var at = -1
    for i in range(p[0] + 1, p[1]) then
      var d = abs((list[i][0] - a[0]) * dy - (list[i][1] - a[1]) * dx) / long
      if d > most then
        most = d
        at = i
      end
    end
    if at >= 0 then
      keep[at] = true
      append_list(parts, [p[0], at])
      append_list(parts, [at, p[1]])
    end
  end
  var out = []
  for i in range(0, n) then
    if keep[i] then
      append_list(out, list[i])
    end
  end
  return out
end
fn sprite_outline(f) then        # in metres, seen from the thing without its rotation
  var size = sprite_size(f)
  var p = pivot_of(f)
  var out = []
  for q in cell_outline(f.pic, f.cell) then
    var x = (q[0] - p[0]) * size[0]
    var y = (q[1] - p[1]) * size[1]
    append_list(out, [x * [1, -1][f.s.flip_x == true], y * [1, -1][f.s.flip_y == true]])
  end
  if (f.s.flip_x == true) != (f.s.flip_y == true) then       # still counterclockwise
    var back = []
    for i in range(0, len_of(out)) then
      append_list(back, out[len_of(out) - 1 - i])
    end
    out = back
  end
  return out
end

# ---- a polygon cut into pieces without dents ----
fn corner_way(a, b, c) then        # over 0: c lies to the left of the way from a to b
  return (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
end
fn convex_parts(ring2) then
  var left = copy_list(ring2)
  var parts = []
  while len_of(left) > 3 then    # cut off one ear after the other
    var n = len_of(left)
    var cut_at = -1
    for i in range(0, n) then
      var a = left[[i - 1, n - 1][i == 0]]
      var b = left[i]
      var c = left[[i + 1, 0][i == n - 1]]
      if corner_way(a, b, c) > 0.000001 then
        var free = true
        for q in left then
          if corner_way(a, b, q) > 0.0000001 and corner_way(b, c, q) > 0.0000001 and corner_way(c, a, q) > 0.0000001 then
            free = false
            break
          end
        end
        if free then
          cut_at = i
          append_list(parts, [a, b, c])
          break
        end
      end
    end
    if cut_at < 0 then           # points on one line, or it crosses itself
      cut_at = 0
      for i in range(0, n) then
        if abs(corner_way(left[[i - 1, n - 1][i == 0]], left[i], left[[i + 1, 0][i == n - 1]])) <= 0.000001 then
          cut_at = i
        end
      end
    end
    var rest = []
    for i in range(0, n) then
      if i != cut_at then
        append_list(rest, left[i])
      end
    end
    left = rest
  end
  if corner_way(left[0], left[1], left[2]) > 0.0000001 then
    append_list(parts, left)
  end
  var again = true
  while again then               # join neighbours as long as no dent comes from it
    again = false
    for i in range(0, len_of(parts)) then
      for k in range(i + 1, len_of(parts)) then
        if not again then
          var one = joined_part(parts[i], parts[k])
          if one != null then
            again = true
            parts[i] = one
            var rest = []
            for q in range(0, len_of(parts)) then
              if q != k then
                append_list(rest, parts[q])
              end
            end
            parts = rest
          end
        end
      end
      if again then
        break
      end
    end
  end
  return parts
end
fn joined_part(a, b) then        # two pieces that share a side, or null
  var n = len_of(a)
  var m = len_of(b)
  for i in range(0, n) then
    var p = a[i]
    var q = a[[i + 1, 0][i == n - 1]]
    for k in range(0, m) then
      var r = b[k]
      var s = b[[k + 1, 0][k == m - 1]]
      if p[0] == s[0] and p[1] == s[1] and q[0] == r[0] and q[1] == r[1] then
        var out = []
        for j in range(1, n + 1) then        # from q around to p
          var at = i + j
          append_list(out, a[at - n * (at >= n)])
        end
        for j in range(2, m) then            # and on along the other one
          var at = k + j
          append_list(out, b[at - m * (at >= m)])
        end
        var all = len_of(out)
        for j in range(0, all) then
          if corner_way(out[j], out[[j + 1, j + 1 - all][j + 1 >= all]], out[[j + 2, j + 2 - all][j + 2 >= all]]) < -0.0000001 then
            return null
          end
        end
        return out
      end
    end
  end
  return null
end

# ---- Collider 2D ----
# c: the component with shape, width, height, center, one_way (in the editor a FlatShape read from the scene).
class FlatShape
  var shape = "box"
  var width = 0.0
  var height = 0.0
  var center = [0.0, 0.0, 0.0]
  var one_way = false
end
fn flat_shape_of(p) then
  var s = FlatShape()
  s.shape = flat_text(p, "shape", "box")
  s.width = flat_number(p, "width", 0.0)
  s.height = flat_number(p, "height", 0.0)
  s.center = flat_color(p, "center", [0.0, 0.0, 0.0])
  s.one_way = flat_yes(p, "one_way", false)
  return s
end
# Its form seen from the thing, in metres: ["box" or "round", x, y, half width, half height] or ["poly", points]
fn flat_form(t, c) then
  var f = flat_of(t)
  var x = 0.0
  var y = 0.0
  var w = abs(t.sx) + 0.0
  var h = abs(t.sy) + 0.0
  if f != null then              # as large as the sprite when nothing else is said
    if f.pic == null then
      flat_dress_item(f)
    end
    if c.shape == "outline" and not c.one_way then
      return ["poly", sprite_outline(f)]
    end
    var size = sprite_size(f)
    var p = pivot_of(f)
    w = size[0]
    h = size[1]
    x = (0.5 - p[0]) * w
    y = (0.5 - p[1]) * h
  end
  var foot = y - h / 2           # a smaller collider stands where the sprite stands
  if c.width > 0 then
    w = c.width * abs(t.sx)
  end
  if c.height > 0 then
    h = c.height * abs(t.sy)
    y = foot + h / 2
  end
  x = x + c.center[0] * abs(t.sx)
  y = y + c.center[1] * abs(t.sy)
  if c.shape == "slope up" then
    return ["poly", [[x - w / 2, y - h / 2], [x + w / 2, y - h / 2], [x + w / 2, y + h / 2]]]
  elif c.shape == "slope down" then
    return ["poly", [[x - w / 2, y - h / 2], [x + w / 2, y - h / 2], [x - w / 2, y + h / 2]]]
  elif c.shape == "circle" then
    w = [w, h][h > w]
    return ["round", x, y, w / 2, w / 2]
  elif c.shape == "capsule" then
    return ["round", x, y, w / 2, [h, w][w > h] / 2]
  end
  return ["box", x, y, w / 2, h / 2]
end
fn poly_shapes(t, p) then        # the outline for the shadows of lamps
  var form = flat_form(t, flat_shape_of(p))
  if form[0] == "poly" then
    return [form[1]]
  end
  var x = form[1]
  var y = form[2]
  var a = form[3]
  var b = form[4]
  if form[0] == "box" then
    return [box_corners(x - a, y - b, x + a, y + b)]
  end
  var out = []
  for i in range(0, 24) then
    var k = i * PI / 12
    append_list(out, [x + cos(k) * a, y + sin(k) * a + [0 - 1, 1][i < 12] * (b - a)])
  end
  return [out]
end
fn flat_hull(t, x, y, ex, ey) then
  var h = Hull()
  h.t = t
  h.cx = x
  h.cy = y
  h.ex = clamp(ex, 0.005, 100000)
  h.ey = clamp(ey, 0.005, 100000)
  h.ez = FLAT_DEEP
  return h
end
fn poly_hull(t, points) then     # one piece without dents
  var x0 = 1000000.0
  var y0 = 1000000.0
  var x1 = -1000000.0
  var y1 = -1000000.0
  for p in points then
    x0 = clamp(p[0], -1000000, x0)
    y0 = clamp(p[1], -1000000, y0)
    x1 = clamp(p[0], x1, 1000000)
    y1 = clamp(p[1], y1, 1000000)
  end
  var h = flat_hull(t, (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2)
  h.kind = "poly"
  var n = len_of(points)
  for i in range(0, n) then
    var a = points[i]
    var b = points[[i + 1, 0][i == n - 1]]
    var dx = b[0] - a[0]
    var dy = b[1] - a[1]
    var long = (dx * dx + dy * dy) ^ 0.5
    if long > 0.00001 then
      append_list(h.planes, [dy / long, 0 - dx / long, a[0] - h.cx, a[1] - h.cy, long])
      append_list(h.points, [a[0] - h.cx, a[1] - h.cy, 0.0, 0.0])
      if long > 0.8 then
        append_list(h.points, [(a[0] + b[0]) / 2 - h.cx, (a[1] + b[1]) / 2 - h.cy, 0.0, 0.0])
      end
    end
  end
  return h
end
fn probe_poly(h, x, y) then      # h.planes: [nx, ny, corner x, corner y, length] for every side
  var best = null
  q_d = -1000000.0
  for p in h.planes then
    var d = p[0] * (x - p[2]) + p[1] * (y - p[3])
    if d > q_d then
      q_d = d
      best = p
    end
  end
  q_x = best[0]
  q_y = best[1]
  q_z = 0.0
  if q_d > 0 then                # past the end of that side: its corner is nearest
    var along = (y - best[3]) * best[0] - (x - best[2]) * best[1]
    var over = along - clamp(along, 0, best[4])
    if over != 0 then
      var far = (q_d * q_d + over * over) ^ 0.5
      q_x = (best[0] * q_d - best[1] * over) / far
      q_y = (best[1] * q_d + best[0] * over) / far
      q_d = far
    end
  end
end
fn flat_hulls(t, c) then
  var form = flat_form(t, c)
  var out = []
  if form[0] == "poly" then
    for p in convex_parts(form[1]) then
      append_list(out, poly_hull(t, p))
    end
    return out
  end
  var h = flat_hull(t, form[1], form[2], form[3], form[4])
  if form[0] == "round" then
    h.kind = "capsule_collider"
    h.ez = h.ex
    var up = h.ey - h.ex
    var n = [clamp(to_int(up / h.ex), 1, 5), 0][up < 0.001]
    for i in range(0, n + 1) then
      append_list(h.points, [0.0, up * (i * 2.0 / clamp(n, 1, 9) - 1) * (n > 0), 0.0, h.ex])
    end
    if n == 0 then
      h.kind = "ball_collider"
      h.ey = h.ex
    end
  else
    h.kind = "box_collider"
    var r = corner_size(h.ex, h.ey, 1.0)
    var nx = clamp(to_int(h.ex / 0.4), 1, 4)
    var ny = clamp(to_int(h.ey / 0.4), 1, 4)
    for s in [-1, 1] then
      for i in range(0, nx + 1) then
        append_list(h.points, [(h.ex - r) * (i * 2.0 / nx - 1), (h.ey - r) * s, 0.0, r])
      end
      for i in range(1, ny) then
        append_list(h.points, [(h.ex - r) * s, (h.ey - r) * (i * 2.0 / ny - 1), 0.0, r])
      end
    end
  end
  append_list(out, h)
  return out
end
fn add_flat_hulls(t, c) then     # in the running game, called by add_hull
  if t.hulls == null then
    t.hulls = []
  end
  var rig = rig_above(t)
  if rig != null then
    rig.flat = 1
    rig.hold_z = 1
  end
  for h in flat_hulls(t, c) then
    h.trigger = c.trigger
    h.grip = c.grip
    h.bounce = c.bounce
    h.one_way = c.one_way and not c.trigger
    h.rig = rig
    place_hull(h)
    append_list(hulls, h)
    append_list(t.hulls, h)
    if rig == null then
      append_list(loose, h)
      add_fixed(h)
    else
      append_list(rig.hulls, h)
    end
  end
  if rig != null then
    weigh(rig)
  end
end

# ---- platforms that carry from above and let everything through from below ----
var FLAT_STEPS = 0               # counts steps of the physics
# The contacts of a (a body) with b (a platform): only the upper side of b counts.
fn one_way_contacts(a, b, slack) then
  var way = 1
  if a.one_way then
    if b.one_way then
      return []
    end
    var c = a
    a = b
    b = c
    way = -1
  end
  var up = b.m[1]
  var side = b.m[0]
  var g = a.rig
  var out = []
  var fall = 0.0
  var held_ = false
  if g != null then
    if g.drops > scene_time then
      return out
    end
    held_ = g.way_id == b.t.id and g.way_step > FLAT_STEPS - 4
    fall = g.t.speed_x * up[0] + g.t.speed_y * up[1]
    if b.moving == 1 then
      fall = fall - b.vx * up[0] - b.vy * up[1]
    end
    if fall > 0.3 and not held_ then
      return out
    end
  end
  var deep = 0.05 + clamp(0 - fall, 0, 60) / PHYSICS_RATE * 1.3
  if held_ then
    deep = clamp(deep, 0.45, 10)
  end
  # the whole body has to be above: its lowest point decides
  for p in a.points then
    var px = a.x + a.m[0][0] * p[0] + a.m[1][0] * p[1]
    var py = a.y + a.m[0][1] * p[0] + a.m[1][1] * p[1]
    var x = (px - b.x) * side[0] + (py - b.y) * side[1]
    var d = (px - b.x) * up[0] + (py - b.y) * up[1] - b.ey - p[3]
    if d < 0 - deep and abs(x) < b.ex + p[3] then
      return []
    end
    if d < slack and abs(x) < b.ex + p[3] * 0.6 then
      append_list(out, [px - up[0] * p[3], py - up[1] * p[3], a.z, up[0] * way, up[1] * way, 0.0, d])
    end
  end
  if g != null and len_of(out) > 0 then
    g.way_id = b.t.id
    g.way_step = FLAT_STEPS
  end
  return out
end
