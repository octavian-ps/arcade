# Physics: bodies that fall, roll, tip over and bounce, colliders of many forms, joints and rays.
#
# Every collider can do two things: tell how far a point is from its surface (probe), and name a few points
# on its own surface. Two colliders touch when points of one are inside the other. That one rule covers all pairs.
import "./render.arc"

var COLLIDER_KINDS = ["box_collider", "ball_collider", "capsule_collider", "drum_collider", "cone_collider", "ramp_collider", "mesh_collider", "ground_collider", "terrain_collider", "tile_collider", "collider_2d"]

class Hull                       # one collider in the running game
  var t = null                   # the thing it sits on
  var rig = null                 # the body that carries it, or null when nothing moves it
  var kind = ""
  var trigger = 0
  var grip = 0.6
  var bounce = 0.0
  var cx = 0.0                   # its middle, seen from the thing
  var cy = 0.0
  var cz = 0.0
  var ex = 0.5                   # half sizes; round forms: ex = radius, ey = half height
  var ey = 0.5
  var ez = 0.5
  var points = []                # [x, y, z, radius]
  var planes = []                # ramp: [nx, ny, nz, distance]
  var tris = []                  # mesh: see make_triangles
  var land = null                # terrain: see land.arc
  var one_way = false            # carries from above only, see flat_shape.arc
  var chunk = -1                 # tilemap: the part of it, see tiles.arc
  var m = null                   # directions of its three axes
  var x = 0.0                    # its middle in the world
  var y = 0.0
  var z = 0.0
  var x0 = 0.0                   # the upright box around it
  var y0 = 0.0
  var z0 = 0.0
  var x1 = 0.0
  var y1 = 0.0
  var z1 = 0.0
  var was = null                 # where the thing was when this was worked out
  var vx = 0.0                   # how fast a lift or door moves
  var vy = 0.0
  var vz = 0.0
  var belt_x = 0.0               # a surface that runs, like a conveyor belt
  var belt_z = 0.0
  var moving = 0
  var mark = 0
  var home = null                # the squares of the grid it is in, see add_fixed()
  var gone = 0
  var place = -1                 # see many.arc
end
class Rig                        # one physics body
  var t = null
  var im = 1.0                   # 1 / mass
  var ia = 0.0                   # 1 / inertia around its three axes
  var ib = 0.0
  var ic = 0.0
  var wx = 0.0                   # spin, radians per second
  var wy = 0.0
  var wz = 0.0
  var m = null
  var pull = 1.0                 # share of the world's gravity
  var drag = 0.02
  var spin_drag = 0.05
  var frozen = 0                   # too far away to be calculated, see BODY_FAR
  var upright = 0
  var flat = 0                   # stays in the plane of X and Y, see flat_shape.arc
  var drops = 0.0                # falls through one-way platforms until this moment
  var way_id = 0                 # the one it stands on, and since which step
  var way_step = -10
  var hold_x = 0
  var hold_y = 0
  var hold_z = 0
  var hulls = []
  var size = 0.5                 # smallest half size: faster than this per step needs a closer look
  var band = null                # bodies that rest together, see ragdoll.arc
  var skips = []                 # ids of the things it does not bump into
  var asleep = 0
  var calm = 0.0                 # how long it has been still
  var was = null
  var gone = 0
  var x0 = 0.0                   # from where to where it reaches, see body_pairs
  var x1 = 0.0
end
var hulls = []
var rigs = []
var loose = []                   # colliders without a body
var fixed_big = []               # colliders that never move and cover a lot of ground
var movers = []                  # colliders without a body that a script moves
var joints = []
var cells = []                   # the ground divided into squares, each with the small fixed colliders in it
for i in range(0, 1021) then
  append_list(cells, [])
end
var CELL = 4.0
var PHYSICS_ROUNDS = 8           # these come from the project settings
var SLEEP_ON = 1
var SLEEP_AFTER = 0.6
var SLEEP_BELOW = 0.03
var GRIP_TIMES = 1.0
var BOUNCE_TIMES = 1.0
var TOP_SPEED = 0
var TOP_SPIN = 30
var AIR_DRAG = 0.0
var WIND_X = 0.0
var WIND_Z = 0.0
var PILE_FAST = 1
var BODY_FAR = 0
var rest_x = 0.0                 # the camera: bodies further than BODY_FAR from here rest
var rest_z = 0.0
var mark_count = 0

# ---- building colliders ----
# Corners are small balls just inside the surface. Points exactly on the edge could not tell above from beside.
fn corner_size(ex, ey, ez) then
  return clamp(clamp(clamp(ex, 0, ey), 0, ez) * 0.15, 0.001, 0.05)
end
fn corner_points(ex, ey, ez) then
  var out = []
  var r = corner_size(ex, ey, ez)
  ex = ex - r
  ey = ey - r
  ez = ez - r
  # long edges get points in between, or two crossed planks would fall through each other
  var small = clamp(clamp(ex, 0, ey), 0, ez) * 2 + 0.001
  var n = [clamp(to_int(ex * 1.2 / small), 1, 4), clamp(to_int(ey * 1.2 / small), 1, 4), clamp(to_int(ez * 1.2 / small), 1, 4)]
  if ex * ey * ez > 200 then
    n = [1, 1, 1]
  end
  for a in [-1, 1] then
    for b in [-1, 1] then
      for i in range(0, n[0] + 1) then
        append_list(out, [ex * (i * 2.0 / n[0] - 1), ey * a, ez * b, r])
      end
      for i in range(1, n[1]) then
        append_list(out, [ex * a, ey * (i * 2.0 / n[1] - 1), ez * b, r])
      end
      for i in range(1, n[2]) then
        append_list(out, [ex * a, ey * b, ez * (i * 2.0 / n[2] - 1), r])
      end
    end
  end
  return out
end
fn rim_points(out, r, y) then
  var small = corner_size(r, abs(y), r)
  r = r - small
  if y > 0 then
    y = y - small
  else
    y = y + small
  end
  for i in range(0, 10) then
    append_list(out, [cos(i * PI / 5) * r, y, sin(i * PI / 5) * r, small])
  end
end
# kind, middle and sizes as they stand in the inspector; the scale of the thing is added here
fn make_hull(t, kind, center, size, radius, height) then
  var h = Hull()
  h.t = t
  h.kind = kind
  var sx = abs(t.sx)
  var sy = abs(t.sy)
  var sz = abs(t.sz)
  h.cx = center[0] * sx
  h.cy = center[1] * sy
  h.cz = center[2] * sz
  var wide = clamp(sx, sz, 1000000)
  if kind == "box_collider" or kind == "ramp_collider" then
    h.ex = clamp(size[0] * sx / 2, 0.005, 100000)
    h.ey = clamp(size[1] * sy / 2, 0.005, 100000)
    h.ez = clamp(size[2] * sz / 2, 0.005, 100000)
    if kind == "box_collider" then
      h.points = corner_points(h.ex, h.ey, h.ez)
    else
      var long = (h.ey ^ 2 + h.ez ^ 2) ^ 0.5
      h.planes = [[0, -1, 0, h.ey], [0, 0, -1, h.ez], [1, 0, 0, h.ex], [-1, 0, 0, h.ex], [0, h.ez / long, h.ey / long, 0]]
      var r = corner_size(h.ex, h.ey, h.ez)
      for x in [r - h.ex, h.ex - r] then
        append_list(h.points, [x, r - h.ey, h.ez - r * 3, r])
        append_list(h.points, [x, r - h.ey, r - h.ez, r])
        append_list(h.points, [x, h.ey - r * 3, r - h.ez, r])
      end
    end
  elif kind == "ball_collider" then
    var r = clamp(radius * clamp(wide, sy, 1000000), 0.005, 100000)
    h.ex = r
    h.ey = r
    h.ez = r
    h.points = [[0.0, 0.0, 0.0, r]]
  elif kind == "capsule_collider" then
    var r = clamp(radius * wide, 0.005, 100000)
    var up = clamp(height * sy / 2, r, 100000)
    h.ex = r
    h.ey = up
    h.ez = r
    up = up - r
    var n = clamp(to_int(up / r), 1, 5)
    for i in range(0, n + 1) then
      append_list(h.points, [0.0, up * (i * 2.0 / n - 1), 0.0, r])
    end
  elif kind == "drum_collider" or kind == "cone_collider" then
    h.ex = clamp(radius * wide, 0.005, 100000)
    h.ey = clamp(height * sy / 2, 0.005, 100000)
    h.ez = h.ex
    rim_points(h.points, h.ex, -h.ey)
    if kind == "drum_collider" then
      rim_points(h.points, h.ex, h.ey)
    else
      append_list(h.points, [0.0, h.ey, 0.0, 0.0])
    end
  elif kind == "ground_collider" then
    h.ex = 100000.0
    h.ey = 100000.0
    h.ez = 100000.0
  elif kind == "terrain_collider" then
    h.land = land_of(t)
    h.ex = abs(sx) / 2
    h.ey = abs(sy) / 2
    h.ez = abs(sz) / 2
  elif kind == "mesh_collider" then
    # the simple shapes have a faster and exact form
    var same_as = [["box", "box_collider"], ["ball", "ball_collider"], ["cylinder", "drum_collider"], ["cone", "cone_collider"], ["ramp", "ramp_collider"], ["capsule", "capsule_collider"]]
    for s in same_as then
      if s[0] == t.shape then
        return make_hull(t, s[1], center, [1.0, 1.0, 1.0], 0.5, 1.0)
      end
    end
    make_triangles(h, t)
  end
  return h
end
# A triangle: [corner, normal, u, v, uu, uv, vv, 1/determinant, b, c, lowest and highest x y z]
fn make_triangles(h, t) then
  var far = [0.01, 0.01, 0.01]
  var skip = 0
  for tri in triangles_of(t.shape) then
    var p = []
    for q in tri then
      var w = [q[0] * abs(t.sx), q[1] * abs(t.sy), q[2] * abs(t.sz)]
      append_list(p, w)
      for i in [0, 1, 2] then
        far[i] = clamp(abs(w[i]), far[i], 1000000)
      end
    end
    var a = p[0]
    var u = [p[1][0] - a[0], p[1][1] - a[1], p[1][2] - a[2]]
    var v = [p[2][0] - a[0], p[2][1] - a[1], p[2][2] - a[2]]
    var n = [u[1] * v[2] - u[2] * v[1], u[2] * v[0] - u[0] * v[2], u[0] * v[1] - u[1] * v[0]]
    var long = (n[0] ^ 2 + n[1] ^ 2 + n[2] ^ 2) ^ 0.5
    if long > 0.0000001 then
      var uu = dot(u, u)
      var uv = dot(u, v)
      var vv = dot(v, v)
      var lo = []
      var hi = []
      for i in [0, 1, 2] then
        append_list(lo, clamp(clamp(p[0][i], -1000000, p[1][i]), -1000000, p[2][i]))
        append_list(hi, clamp(clamp(p[0][i], p[1][i], 1000000), p[2][i], 1000000))
      end
      append_list(h.tris, [a, [n[0] / long, n[1] / long, n[2] / long], u, v, uu, uv, vv, 1.0 / (uu * vv - uv * uv + 0.000000001), p[1], p[2], lo, hi])
      # up to 60 corners also work as points, so a model can stand on things
      if skip == 0 and len_of(h.points) < 60 then
        append_list(h.points, [a[0], a[1], a[2], 0.0])
      end
      skip = skip + 1
      if skip > len_of(triangles_of(t.shape)) / 60 then
        skip = 0
      end
    end
  end
  h.ex = far[0]
  h.ey = far[1]
  h.ez = far[2]
end
fn stamp(t) then
  return [t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx, t.sy, t.sz]
end
fn moved(t, was) then
  return t.x != was[0] or t.y != was[1] or t.z != was[2] or t.rx != was[3] or t.ry != was[4] or t.rz != was[5]
end
fn place_hull(h) then
  var t = h.t
  var m = null
  if h.rig != null then
    if h.rig.t.id == t.id then
      m = h.rig.m
    end
  end
  if m == null then
    m = axes(t.rx, t.ry, t.rz)
  end
  h.m = m
  var a = m[0]
  var b = m[1]
  var c = m[2]
  var x = t.x + a[0] * h.cx + b[0] * h.cy + c[0] * h.cz
  var y = t.y + a[1] * h.cx + b[1] * h.cy + c[1] * h.cz
  var z = t.z + a[2] * h.cx + b[2] * h.cy + c[2] * h.cz
  var gx = h.ex
  var gy = h.ex
  var gz = h.ex
  if h.kind != "ball_collider" then
    gx = abs(a[0]) * h.ex + abs(b[0]) * h.ey + abs(c[0]) * h.ez
    gy = abs(a[1]) * h.ex + abs(b[1]) * h.ey + abs(c[1]) * h.ez
    gz = abs(a[2]) * h.ex + abs(b[2]) * h.ey + abs(c[2]) * h.ez
  end
  h.x = x
  h.y = y
  h.z = z
  h.x0 = x - gx
  h.x1 = x + gx
  h.y0 = y - gy
  h.y1 = y + gy
  h.z0 = z - gz
  h.z1 = z + gz
  h.was = stamp(t)
end

# ---- how far is a point from a collider? The answer lands in these: distance and direction (local) ----
var q_d = 0.0
var q_x = 0.0
var q_y = 0.0
var q_z = 0.0
fn probe(h, x, y, z) then
  var kind = h.kind
  if kind == "box_collider" then
    var ax = abs(x) - h.ex
    var ay = abs(y) - h.ey
    var az = abs(z) - h.ez
    q_x = 0.0
    q_y = 0.0
    q_z = 0.0
    if ax <= 0 and ay <= 0 and az <= 0 then
      if ax > ay and ax > az then
        q_d = ax
        q_x = 1.0
      elif ay > az then
        q_d = ay
        q_y = 1.0
      else
        q_d = az
        q_z = 1.0
      end
    else
      if ax > 0 then
        q_x = ax
      end
      if ay > 0 then
        q_y = ay
      end
      if az > 0 then
        q_z = az
      end
      q_d = (q_x * q_x + q_y * q_y + q_z * q_z) ^ 0.5
      q_x = q_x / q_d
      q_y = q_y / q_d
      q_z = q_z / q_d
    end
    if x < 0 then
      q_x = -q_x
    end
    if y < 0 then
      q_y = -q_y
    end
    if z < 0 then
      q_z = -q_z
    end
  elif kind == "ball_collider" or kind == "capsule_collider" then
    var r = h.ex
    var s = h.ey - r
    if y > s then
      y = y - s
    elif y < -s then
      y = y + s
    else
      y = 0.0
    end
    var long = (x * x + y * y + z * z) ^ 0.5
    if long < 0.00001 then
      q_d = -r
      q_x = 0.0
      q_y = 1.0
      q_z = 0.0
    else
      q_d = long - r
      q_x = x / long
      q_y = y / long
      q_z = z / long
    end
  elif kind == "drum_collider" then
    var out = (x * x + z * z) ^ 0.5 + 0.0000001
    var a = out - h.ex
    var b = abs(y) - h.ey
    var up = 1.0
    if y < 0 then
      up = -1.0
    end
    if a > 0 and b > 0 then
      q_d = (a * a + b * b) ^ 0.5
      q_x = x / out * a / q_d
      q_y = up * b / q_d
      q_z = z / out * a / q_d
    elif a > b then
      q_d = a
      q_x = x / out
      q_y = 0.0
      q_z = z / out
    else
      q_d = b
      q_x = 0.0
      q_y = up
      q_z = 0.0
    end
  elif kind == "cone_collider" then
    var out = (x * x + z * z) ^ 0.5 + 0.0000001
    var tall = h.ey * 2
    var long = (tall * tall + h.ex * h.ex) ^ 0.5
    var a = ((out - h.ex) * tall + (y + h.ey) * h.ex) / long
    var b = -h.ey - y
    if a > b then
      q_d = a
      q_x = x / out * tall / long
      q_y = h.ex / long
      q_z = z / out * tall / long
    else
      q_d = b
      q_x = 0.0
      q_y = -1.0
      q_z = 0.0
    end
  elif kind == "ramp_collider" then
    q_d = -1000000.0
    for p in h.planes then
      var d = p[0] * x + p[1] * y + p[2] * z - p[3]
      if d > q_d then
        q_d = d
        q_x = p[0]
        q_y = p[1]
        q_z = p[2]
      end
    end
  elif kind == "poly" then       # in flat_shape.arc
    probe_poly(h, x, y)
  elif kind == "ground_collider" then
    q_d = y
    q_x = 0.0
    q_y = 1.0
    q_z = 0.0
  elif h.land != null and abs(x) <= h.ex and abs(z) <= h.ez then
    q_d = y - land_high(h.land, x, z, h.ex * 2, h.ey * 2, h.ez * 2)
    q_y = 1.0 / (1 + slope_x * slope_x + slope_z * slope_z) ^ 0.5
    q_x = 0 - slope_x * q_y
    q_z = 0 - slope_z * q_y
    q_d = q_d * q_y
    if q_d < -4 then             # so deep below: a cellar, not somebody who fell through
      q_d = 1000000.0
    end
  else
    q_d = 1000000.0
  end
end
# The same for a model made of triangles: true when a ball of radius r around the point touches it.
fn probe_triangles(h, x, y, z, r) then
  q_d = 1000000.0
  var reach = r + 0.03
  var deep = clamp(r, 0.3, 1.0)
  for t in h.tris then
    var lo = t[10]
    var hi = t[11]
    if x > lo[0] - reach and x < hi[0] + reach and z > lo[2] - reach and z < hi[2] + reach and y > lo[1] - reach - deep and y < hi[1] + reach + deep then
      var a = t[0]
      var n = t[1]
      var px = x - a[0]
      var py = y - a[1]
      var pz = z - a[2]
      var d = n[0] * px + n[1] * py + n[2] * pz
      if d < reach and d > -deep then
        var u = t[2]
        var v = t[3]
        var pu = u[0] * px + u[1] * py + u[2] * pz
        var pv = v[0] * px + v[1] * py + v[2] * pz
        var s = (t[6] * pu - t[5] * pv) * t[7]
        var w = (t[4] * pv - t[5] * pu) * t[7]
        if s >= 0 and w >= 0 and s + w <= 1 then
          # of several triangles the one with the least depth pushes
          if d > -deep and (q_d > 999999 or d > q_d) then
            q_d = d
            q_x = n[0]
            q_y = n[1]
            q_z = n[2]
          end
        elif r > 0 and q_d > 999999 then
          var e = near_edge(t, x, y, z)
          if e[0] < reach and d > -0.02 then
            q_d = e[0]
            q_x = e[1]
            q_y = e[2]
            q_z = e[3]
          end
        end
      end
    end
  end
end
fn near_edge(t, x, y, z) then
  var best = [1000000.0, 0.0, 1.0, 0.0]
  for pair in [[t[0], t[8]], [t[8], t[9]], [t[9], t[0]]] then
    var a = pair[0]
    var b = pair[1]
    var ex = b[0] - a[0]
    var ey = b[1] - a[1]
    var ez = b[2] - a[2]
    var s = clamp(((x - a[0]) * ex + (y - a[1]) * ey + (z - a[2]) * ez) / (ex * ex + ey * ey + ez * ez + 0.0000001), 0, 1)
    var dx = x - a[0] - ex * s
    var dy = y - a[1] - ey * s
    var dz = z - a[2] - ez * s
    var d = (dx * dx + dy * dy + dz * dz) ^ 0.5
    if d < best[0] and d > 0.00001 then
      best = [d, dx / d, dy / d, dz / d]
    end
  end
  return best
end

# ---- where do two colliders touch? Contacts: [x, y, z, nx, ny, nz, distance], the direction points from b to a ----
fn contacts_of(a, b, slack) then
  var out = []
  if a.x0 > b.x1 + slack or a.x1 < b.x0 - slack or a.y0 > b.y1 + slack or a.y1 < b.y0 - slack or a.z0 > b.z1 + slack or a.z1 < b.z0 - slack then
    return out
  end
  if a.one_way or b.one_way then
    return one_way_contacts(a, b, slack)
  end
  points_in(a, b, slack, 1, out)
  if len_of(out) < 4 and b.kind != "ground_collider" and b.kind != "terrain_collider" and a.kind != "mesh_collider" then
    points_in(b, a, slack, -1, out)
  end
  return out
end
fn points_in(a, b, slack, way, out) then
  var am = a.m
  var ax = am[0]
  var ay = am[1]
  var az = am[2]
  var bx = b.m[0]
  var by = b.m[1]
  var bz = b.m[2]
  var mesh = b.kind == "mesh_collider"
  var mx = a.x
  var my = a.y
  var mz = a.z
  var x0 = b.x0 - slack
  var y0 = b.y0 - slack
  var z0 = b.z0 - slack
  var x1 = b.x1 + slack
  var y1 = b.y1 + slack
  var z1 = b.z1 + slack
  for p in a.points then
    var u = p[0]
    var v = p[1]
    var w = p[2]
    var py = my + ax[1] * u + ay[1] * v + az[1] * w
    var r = p[3]
    var px = 0.0
    var pz = 0.0
    var inside = py > y0 - r and py < y1 + r         # most points fail here already
    if inside then
      px = mx + ax[0] * u + ay[0] * v + az[0] * w
      pz = mz + ax[2] * u + ay[2] * v + az[2] * w
      inside = px > x0 - r and px < x1 + r and pz > z0 - r and pz < z1 + r
    end
    if inside then
      var x = px - b.x
      var y = py - b.y
      var z = pz - b.z
      var lx = x * bx[0] + y * bx[1] + z * bx[2]
      var ly = x * by[0] + y * by[1] + z * by[2]
      var lz = x * bz[0] + y * bz[1] + z * bz[2]
      if mesh then
        probe_triangles(b, lx, ly, lz, r)
      else
        probe(b, lx, ly, lz)
      end
      var d = q_d - r
      if d < slack then
        var nx = q_x * bx[0] + q_y * by[0] + q_z * bz[0]
        var ny = q_x * bx[1] + q_y * by[1] + q_z * bz[1]
        var nz = q_x * bx[2] + q_y * by[2] + q_z * bz[2]
        append_list(out, [px - nx * r, py - ny * r, pz - nz * r, nx * way, ny * way, nz * way, d])
      end
    end
  end
end

# ---- which colliders are near? ----
fn index_of_cell(cx, cz) then
  var n = cx * 73 + cz * 179
  n = n - to_int(n / 1021) * 1021
  if n < 0 then
    n = n + 1021
  end
  return n
end
fn cell_of(cx, cz) then
  return cells[index_of_cell(cx, cz)]
end
fn add_fixed(h) then
  var wide = (h.x1 - h.x0) * (h.z1 - h.z0)
  if wide > CELL * CELL * 12 then
    append_list(fixed_big, h)
    return 0
  end
  h.home = [floor(h.x0 / CELL), floor(h.x1 / CELL), floor(h.z0 / CELL), floor(h.z1 / CELL)]
  for cx in range(h.home[0], h.home[1] + 1) then
    for cz in range(h.home[2], h.home[3] + 1) then
      append_list(cell_of(cx, cz), h)
    end
  end
end
fn leave_cells(h) then           # it is no longer in the game
  h.gone = 1
  if h.home != null then
    for cx in range(h.home[0], h.home[1] + 1) then
      for cz in range(h.home[2], h.home[3] + 1) then
        var n = index_of_cell(cx, cz)
        cells[n] = not_gone(cells[n])
      end
    end
  elif h.rig == null then
    fixed_big = not_gone(fixed_big)
  end
end
fn not_gone(list) then
  var out = []
  for o in list then
    if not o.gone then
      append_list(out, o)
    end
  end
  return out
end
# All colliders without a body that come near the box, each once.
fn fixed_near(x0, z0, x1, z1, out) then
  mark_count = mark_count + 1
  for h in fixed_big then
    if h.moving == 0 then
      append_list(out, h)
    end
  end
  for h in movers then
    append_list(out, h)
  end
  var cx0 = floor(x0 / CELL)
  var cx1 = floor(x1 / CELL)
  var cz0 = floor(z0 / CELL)
  var cz1 = floor(z1 / CELL)
  if (cx1 - cx0 + 1) * (cz1 - cz0 + 1) > 1021 then       # a huge body: walking its squares would take for ever, so everything is taken
    for list in cells then
      near_from(list, out)
    end
    return out
  end
  for cx in range(cx0, cx1 + 1) then
    for cz in range(cz0, cz1 + 1) then
      for h in cell_of(cx, cz) then
        if h.mark != mark_count then
          h.mark = mark_count
          if h.moving == 0 then
            append_list(out, h)
          end
        end
      end
    end
  end
  return out
end
fn near_from(list, out) then
  for h in list then
    if h.mark != mark_count then
      h.mark = mark_count
      if h.moving == 0 then
        append_list(out, h)
      end
    end
  end
end

# ---- setting up ----
fn clear_physics() then
  hulls = []
  loose = []
  plant_hulls = []
  rigs = []
  fixed_big = []
  movers = []
  joints = []
  forget_dolls()
  for i in range(0, 1021) then
    cells[i] = []
  end
end
# Gives a thing its body. Runs before make_hulls of its children, so parents first.
fn make_rig(t, b) then
  var g = Rig()
  g.t = t
  g.m = axes(t.rx, t.ry, t.rz)
  g.im = 1.0 / clamp(b.mass, 0.001, 1000000)
  g.pull = b.gravity
  g.drag = b.drag
  g.spin_drag = b.spin_drag
  g.upright = b.stay_upright
  g.hold_x = b.hold_x
  g.hold_y = b.hold_y
  g.hold_z = b.hold_z
  g.asleep = b.start_asleep
  g.was = stamp(t)
  t.rig = g
  append_list(rigs, g)
end
fn rig_above(t) then
  while t != null then
    if t.rig != null then
      return t.rig
    end
    if t.parent == 0 then
      return null
    end
    t = thing_by_id(t.parent)
  end
  return null
end
fn add_hull(t, kind, c) then
  if kind == "tile_collider" then
    add_tile_hulls(t, c, null)           # in tiles.arc
    return 0
  elif kind == "collider_2d" then
    add_flat_hulls(t, c)                 # in flat_shape.arc
    return 0
  end
  var size = [1.0, 1.0, 1.0]
  var radius = 0.5
  var height = 1.0
  if kind == "box_collider" or kind == "ramp_collider" then
    size = c.size
  elif kind != "mesh_collider" and kind != "ground_collider" and kind != "terrain_collider" then
    radius = c.radius
    if kind != "ball_collider" then
      height = c.height
    end
  end
  var h = make_hull(t, kind, c.center, size, radius, height)
  h.trigger = c.trigger
  h.grip = c.grip
  h.bounce = c.bounce
  h.rig = rig_above(t)
  place_hull(h)
  append_list(hulls, h)
  if t.hulls == null then
    t.hulls = []
  end
  append_list(t.hulls, h)
  if h.rig == null then
    append_list(loose, h)
    if many_on then
      hull_put(h)
    end
    add_fixed(h)
    if h.land != null then
      if c.solid_plants then
        add_plants(h)
      end
    end
  else
    append_list(h.rig.hulls, h)
    weigh(h.rig)
  end
end
# Trunks and boulders of a terrain: colliders that never move and cost nothing until somebody comes near.
var plant_hulls = []
fn add_plants(ground) then
  var t = ground.t
  var l = ground.land
  for p in l.plants then
    var f = plant_facts(p[0])
    if f[3] > 0 then
      var h = Hull()
      h.t = t
      h.grip = ground.grip
      var r = f[3] * p[3]
      var x = (p[1] - 0.5) * t.sx
      var z = (p[2] - 0.5) * t.sz
      var y = land_high(l, x, z, t.sx, t.sy, t.sz)
      h.ex = r
      h.ez = r
      h.cx = x
      h.cz = z
      if f[4] > 0 then
        h.kind = "capsule_collider"
        h.ey = f[4] * p[3] / 2
        h.cy = y + h.ey - r
        for i in range(0, 6) then
          append_list(h.points, [0.0, (h.ey - r) * (i / 2.5 - 1), 0.0, r])
        end
      else
        h.kind = "ball_collider"
        h.ey = r
        h.cy = y + r * 0.35
        h.points = [[0.0, 0.0, 0.0, r]]
      end
      place_hull(h)
      append_list(hulls, h)
      append_list(plant_hulls, h)
      add_fixed(h)
    end
  end
end
# How hard a body is to turn follows from the size of its colliders.
fn weigh(g) then
  g.ia = 0.0
  g.ib = 0.0
  g.ic = 0.0
  if g.upright or len_of(g.hulls) == 0 then
    return 0
  end
  var a = 0.0
  var b = 0.0
  var c = 0.0
  g.size = 1000.0
  for h in g.hulls then
    # half sizes seen along the axes of the body
    var x = dot([h.x - g.t.x, h.y - g.t.y, h.z - g.t.z], g.m[0])
    var y = dot([h.x - g.t.x, h.y - g.t.y, h.z - g.t.z], g.m[1])
    var z = dot([h.x - g.t.x, h.y - g.t.y, h.z - g.t.z], g.m[2])
    a = clamp(abs(x) + h.ex, a, 1000)
    b = clamp(abs(y) + h.ey, b, 1000)
    c = clamp(abs(z) + h.ez, c, 1000)
    g.size = clamp(clamp(clamp(h.ex, 0, h.ey), 0, h.ez), 0, g.size)
  end
  var k = 3.0
  if g.hulls[0].kind == "ball_collider" and len_of(g.hulls) == 1 then
    k = 5.0
  end
  g.ia = g.im * k / (b * b + c * c)
  g.ib = g.im * k / (a * a + c * c)
  g.ic = g.im * k / (a * a + b * b)
  if g.flat then
    g.ia = 0.0
    g.ib = 0.0
  end
end
fn drop_hulls(t) then             # the thing leaves the game or its colliders change
  if t.hulls == null then
    return 0
  end
  wake_near(t)
  if many_on then
    return many_drop(t)
  end
  var left = []
  for h in hulls then
    if h.t.id == t.id then
      h.moving = 2                # the grid ignores it from now on
      leave_cells(h)
      if h.rig != null then
        var keep = []
        for o in h.rig.hulls then
          if o.t.id != t.id then
            append_list(keep, o)
          end
        end
        h.rig.hulls = keep
        weigh(h.rig)
      end
    else
      append_list(left, h)
    end
  end
  hulls = left
  left = []
  for h in loose then
    if h.t.id != t.id then
      append_list(left, h)
    end
  end
  loose = left
  left = []
  for h in movers then
    if h.t.id != t.id then
      append_list(left, h)
    end
  end
  movers = left
  t.hulls = null
end
fn drop_rig(t) then
  if t.rig != null then
    t.rig.gone = 1
    var left = []
    for g in rigs then
      if g.t.id != t.id then
        append_list(left, g)
      end
    end
    rigs = left
    t.rig = null
  end
end

# ---- sleeping: what lies still costs nothing until something touches it ----
fn wake_rig(g) then
  if g != null then
    g.calm = 0.0
    if g.asleep then
      g.asleep = 0
      wake_near(g.t)
    end
  end
end
fn wake_near(t) then
  if t.hulls != null then
    for a in t.hulls then
      for g in rigs then
        if g.asleep then
          for h in g.hulls then
            if a.x0 < h.x1 + 0.05 and a.x1 > h.x0 - 0.05 and a.y0 < h.y1 + 0.05 and a.y1 > h.y0 - 0.05 and a.z0 < h.z1 + 0.05 and a.z1 > h.z0 - 0.05 then
              g.calm = 0.0
              g.asleep = 2           # wakes at the next step, so a big pile does not wake itself in one long chain of calls
            end
          end
        end
      end
    end
  end
end

# ---- one line of the calculation: two bodies must not come closer (or must not slide) along one direction ----
class Row
  var a = null
  var b = null
  var nx = 0.0
  var ny = 0.0
  var nz = 0.0
  var ax = 0.0                     # lever arm x direction, for a and b
  var ay = 0.0
  var az = 0.0
  var bx = 0.0
  var by = 0.0
  var bz = 0.0
  var iax = 0.0                    # the same through the inertia
  var iay = 0.0
  var iaz = 0.0
  var ibx = 0.0
  var iby = 0.0
  var ibz = 0.0
  var heavy = 0.0
  var goal = 0.0
  var sum = 0.0
  var low = 0.0
  var high = 1000000.0
  var grip = 0.0                   # friction: how much of the pushing row's force it may use
  var main = null
end
fn turn_part(g, x, y, z) then       # inertia times a vector
  var ia = g.ia
  if ia == g.ib and ia == g.ic then     # cubes and balls: the same in every direction
    return [x * ia, y * ia, z * ia]
  end
  var m = g.m
  var i = m[0]
  var j = m[1]
  var k = m[2]
  var a = (i[0] * x + i[1] * y + i[2] * z) * ia
  var b = (j[0] * x + j[1] * y + j[2] * z) * g.ib
  var c = (k[0] * x + k[1] * y + k[2] * z) * g.ic
  return [i[0] * a + j[0] * b + k[0] * c, i[1] * a + j[1] * b + k[1] * c, i[2] * a + j[2] * b + k[2] * c]
end
# a and b are bodies or null; the point is where they meet, the direction points towards a
fn make_row(a, b, px, py, pz, nx, ny, nz) then
  var r = Row()
  r.a = a
  r.b = b
  r.nx = nx
  r.ny = ny
  r.nz = nz
  var sum = 0.0000001
  if a != null then
    var x = px - a.t.x
    var y = py - a.t.y
    var z = pz - a.t.z
    r.ax = y * nz - z * ny
    r.ay = z * nx - x * nz
    r.az = x * ny - y * nx
    sum = sum + a.im
    if a.ic > 0 then
      var i = turn_part(a, r.ax, r.ay, r.az)
      r.iax = i[0]
      r.iay = i[1]
      r.iaz = i[2]
      sum = sum + r.ax * i[0] + r.ay * i[1] + r.az * i[2]
    end
  end
  if b != null then
    var x = px - b.t.x
    var y = py - b.t.y
    var z = pz - b.t.z
    r.bx = y * nz - z * ny
    r.by = z * nx - x * nz
    r.bz = x * ny - y * nx
    sum = sum + b.im
    if b.ic > 0 then
      var i = turn_part(b, r.bx, r.by, r.bz)
      r.ibx = i[0]
      r.iby = i[1]
      r.ibz = i[2]
      sum = sum + r.bx * i[0] + r.by * i[1] + r.bz * i[2]
    end
  end
  r.heavy = 1.0 / sum
  return r
end
fn row_speed(r) then
  var v = 0.0
  var a = r.a
  if a != null then
    var t = a.t
    v = r.nx * t.speed_x + r.ny * t.speed_y + r.nz * t.speed_z + r.ax * a.wx + r.ay * a.wy + r.az * a.wz
  end
  var b = r.b
  if b != null then
    var t = b.t
    v = v - r.nx * t.speed_x - r.ny * t.speed_y - r.nz * t.speed_z - r.bx * b.wx - r.by * b.wy - r.bz * b.wz
  end
  return v
end
fn solve_row(r) then
  var high = r.high
  var low = r.low
  if r.main != null then
    high = r.main.sum * r.grip
    low = -high
  end
  var old = r.sum
  if high == 0 and low == 0 and old == 0 then        # friction of a contact that presses on nothing
    return 0
  end
  var a = r.a
  var b = r.b
  var v = 0.0
  var t = null
  if a != null then
    t = a.t
    v = r.nx * t.speed_x + r.ny * t.speed_y + r.nz * t.speed_z + r.ax * a.wx + r.ay * a.wy + r.az * a.wz
  end
  if b != null then
    t = b.t
    v = v - r.nx * t.speed_x - r.ny * t.speed_y - r.nz * t.speed_z - r.bx * b.wx - r.by * b.wy - r.bz * b.wz
  end
  var new = old + (r.goal - v) * r.heavy
  if new < low then
    new = low
  elif new > high then
    new = high
  end
  var j = new - old
  if j == 0 then
    return 0
  end
  r.sum = new
  if a != null then
    t = a.t
    var k = j * a.im
    t.speed_x = t.speed_x + r.nx * k
    t.speed_y = t.speed_y + r.ny * k
    t.speed_z = t.speed_z + r.nz * k
    if a.ic > 0 then
      a.wx = a.wx + r.iax * j
      a.wy = a.wy + r.iay * j
      a.wz = a.wz + r.iaz * j
    end
  end
  if b != null then
    t = b.t
    var k = j * b.im
    t.speed_x = t.speed_x - r.nx * k
    t.speed_y = t.speed_y - r.ny * k
    t.speed_z = t.speed_z - r.nz * k
    if b.ic > 0 then
      b.wx = b.wx - r.ibx * j
      b.wy = b.wy - r.iby * j
      b.wz = b.wz - r.ibz * j
    end
  end
end

# ---- one step ----
fn actor(h) then                    # who a script hears about: the whole body, or the thing itself
  if h.rig != null then
    return h.rig.t
  end
  return h.t
end
fn note_touch(a, b) then
  if a.feels then
    if not contains_thing(a.near, b) then
      append_list(a.near, b)
    end
  end
end
fn contains_thing(list, t) then
  for o in list then
    if o.id == t.id then
      return 1
    end
  end
  return 0
end
fn both_touch(a, b) then
  note_touch(actor(a), actor(b))
  note_touch(actor(b), actor(a))
  if a.rig != null then             # a trigger or collider on a child tells the child too
    if a.t.id != a.rig.t.id then
      note_touch(a.t, actor(b))
    end
  end
  if b.rig != null then
    if b.t.id != b.rig.t.id then
      note_touch(b.t, actor(a))
    end
  end
end
fn apart(a, b, slack) then
  return a.x0 > b.x1 + slack or a.x1 < b.x0 - slack or a.y0 > b.y1 + slack or a.y1 < b.y0 - slack or a.z0 > b.z1 + slack or a.z1 < b.z0 - slack
end
# Turns the contacts between two colliders into rows.
fn meet(a, b, h, rows, grips) then
  if apart(a, b, 0.02) then
    return 0
  end
  var list = contacts_of(a, b, 0.02)
  if len_of(list) == 0 then
    return 0
  end
  if a.trigger or b.trigger then
    for c in list then
      if c[6] < 0 then
        both_touch(a, b)
        return 0
      end
    end
    return 0
  end
  both_touch(a, b)
  var ga = a.rig
  var gb = b.rig
  # a sleeper wakes when it is hit, not when something merely lies on it
  if gb != null then
    if gb.asleep then
      var t = ga.t
      if t.speed_x ^ 2 + t.speed_y ^ 2 + t.speed_z ^ 2 + (ga.wx ^ 2 + ga.wy ^ 2 + ga.wz ^ 2) * 0.2 > 0.12 then
        wake_rig(gb)
      else
        gb = null
      end
    end
  end
  var grip = (a.grip * b.grip) ^ 0.5 * GRIP_TIMES
  var bounce = clamp(a.bounce, b.bounce, 10) * BOUNCE_TIMES
  for c in list then
    var r = make_row(ga, gb, c[0], c[1], c[2], c[3], c[4], c[5])
    var v = row_speed(r)
    var drift = 0.0
    if b.rig == null and b.moving == 1 then
      drift = b.vx * c[3] + b.vy * c[4] + b.vz * c[5]
    end
    if c[6] > 0 then
      r.goal = drift - c[6] / h
    else
      r.goal = drift + clamp((-c[6] - 0.004) * 0.2 / h, 0, 3)
    end
    if bounce > 0 and v - drift < -1 then
      r.goal = clamp(r.goal, -v * bounce, 1000)
    end
    append_list(rows, r)
    # friction works against the direction it slides in
    var sx = 0.0
    var sy = 0.0
    var sz = 0.0
    if ga != null then
      var t = ga.t
      var x = c[0] - t.x
      var y = c[1] - t.y
      var z = c[2] - t.z
      sx = t.speed_x + ga.wy * z - ga.wz * y
      sy = t.speed_y + ga.wz * x - ga.wx * z
      sz = t.speed_z + ga.wx * y - ga.wy * x
    end
    if gb != null then
      var t = gb.t
      var x = c[0] - t.x
      var y = c[1] - t.y
      var z = c[2] - t.z
      sx = sx - t.speed_x - gb.wy * z + gb.wz * y
      sy = sy - t.speed_y - gb.wz * x + gb.wx * z
      sz = sz - t.speed_z - gb.wx * y + gb.wy * x
    end
    var run_x = b.belt_x - a.belt_x
    var run_z = b.belt_z - a.belt_z
    if b.moving == 1 then
      run_x = run_x + b.vx
      run_z = run_z + b.vz
      sy = sy - b.vy
    end
    sx = sx - run_x
    sz = sz - run_z
    var into = sx * c[3] + sy * c[4] + sz * c[5]
    sx = sx - into * c[3]
    sy = sy - into * c[4]
    sz = sz - into * c[5]
    var long = (sx * sx + sy * sy + sz * sz) ^ 0.5
    var ways = []
    if long > 0.2 then
      ways = [[sx / long, sy / long, sz / long]]
    else                                   # nearly at rest: hold it in both directions, or towers creep
      var u = [1 - c[3] * c[3], -c[3] * c[4], -c[3] * c[5]]
      if abs(c[3]) > 0.7 then
        u = [-c[4] * c[3], 1 - c[4] * c[4], -c[4] * c[5]]
      end
      var k = 1.0 / dot(u, u) ^ 0.5
      u = [u[0] * k, u[1] * k, u[2] * k]
      ways = [u, [c[4] * u[2] - c[5] * u[1], c[5] * u[0] - c[3] * u[2], c[3] * u[1] - c[4] * u[0]]]
    end
    if grip > 0 then
      for w in ways then
        var f = make_row(ga, gb, c[0], c[1], c[2], w[0], w[1], w[2])
        f.main = r
        f.grip = grip
        f.goal = run_x * w[0] + run_z * w[2]
        if b.moving == 1 then
          f.goal = f.goal + b.vy * w[1]
        end
        append_list(grips, f)
      end
    end
    if c[4] > 0.5 then
      ga.t.on_ground = 1
    elif c[4] < -0.5 and gb != null then
      gb.t.on_ground = 1
    end
  end
end
fn step_physics(h, first) then
  FLAT_STEPS = FLAT_STEPS + 1
  follow_movers(h, first)
  var awake = []
  for g in rigs then
    var t = g.t
    if t.on == 0 then
      g.asleep = 1
    end
    if BODY_FAR > 0 then
      if (t.x - rest_x) ^ 2 + (t.z - rest_z) ^ 2 > BODY_FAR * BODY_FAR then
        g.frozen = 1
        continue
      elif g.frozen then
        g.frozen = 0
        g.asleep = 0
      end
    end
    # a script moved, turned or pushed it
    if moved(t, g.was) then
      if t.rx != g.was[3] or t.ry != g.was[4] or t.rz != g.was[5] then
        g.m = axes(t.rx, t.ry, t.rz)
      end
      if g.asleep then
        wake_rig(g)
      end
      g.calm = 0.0
      for o in g.hulls then
        place_hull(o)
      end
      g.was = stamp(t)
    elif g.asleep then
      if t.speed_x != 0 or t.speed_y != 0 or t.speed_z != 0 or g.asleep == 2 then
        g.asleep = 0
      end
    end
    if g.asleep == 0 and t.on then
      append_list(awake, g)
      t.on_ground = 0
      t.speed_y = t.speed_y - world.gravity * g.pull * h
      if g.upright == 0 then
        t.speed_x = t.speed_x + WIND_X * h
        t.speed_z = t.speed_z + WIND_Z * h
      end
      var slow = 1 - clamp((g.drag + AIR_DRAG) * h, 0, 1)
      t.speed_x = t.speed_x * slow
      t.speed_y = t.speed_y * slow
      t.speed_z = t.speed_z * slow
      slow = 1 - clamp(g.spin_drag * h, 0, 1)
      g.wx = g.wx * slow
      g.wy = g.wy * slow
      g.wz = g.wz * slow
      hold_axes(g)
    end
  end
  var rows = []
  var grips = []
  for i in range(0, len_of(awake)) then
    var g = awake[i]
    for a in g.hulls then
      if a.t.on then
        for b in fixed_near(a.x0, a.z0, a.x1, a.z1, []) then
          if b.t.on then
            meet(a, b, h, rows, grips)
          end
        end
      end
    end
  end
  body_pairs(h, rows, grips)
  for j in joints then
    joint_rows(j, h, rows)
  end
  var rounds = PHYSICS_ROUNDS
  if len_of(rows) > 150 and PILE_FAST then         # shortcut: a big collapse is calculated less exactly to stay smooth
    rounds = clamp(to_int(rounds * 0.63), 1, 100)
  end
  for i in range(0, rounds) then
    for r in grips then
      solve_row(r)
    end
    if i - to_int(i / 2) * 2 == 0 then
      for r in rows then
        solve_row(r)
      end
    else                                   # and backwards, so no side is preferred
      for k in range(1, len_of(rows) + 1) then
        solve_row(rows[len_of(rows) - k])
      end
    end
  end
  for g in awake then
    advance(g, h)
  end
  if len_of(bands) > 0 then
    rest_bands()
  end
end
# Bodies are kept in order from left to right, so each one only looks at the few that begin before it ends.
fn body_pairs(h, rows, grips) then
  var n = len_of(rigs)
  for i in range(0, n) then
    var g = rigs[i]
    g.x0 = 1000000.0
    g.x1 = -1000000.0
    if g.t.on then
      for a in g.hulls then
        if a.x0 < g.x0 then
          g.x0 = a.x0
        end
        if a.x1 > g.x1 then
          g.x1 = a.x1
        end
      end
    end
    var k = i
    while k > 0 then
      if rigs[k - 1].x0 <= g.x0 then
        break
      end
      rigs[k] = rigs[k - 1]
      k = k - 1
    end
    if k < i then
      rigs[k] = g
    end
  end
  for i in range(0, n) then
    var g = rigs[i]
    var end_x = g.x1 + 0.02
    for k in range(i + 1, n) then
      var o = rigs[k]
      if o.x0 > end_x then
        break
      end
      if g.asleep != 1 or o.asleep != 1 then
        if len_of(g.skips) > 0 then
          if contains(g.skips, o.t.id) then
            continue
          end
        end
        var a = g
        var b = o
        if a.asleep or (b.asleep == 0 and b.t.id < a.t.id) then
          a = o
          b = g
        end
        for p in a.hulls then
          for q in b.hulls then
            if p.z0 < q.z1 + 0.02 and p.z1 > q.z0 - 0.02 and p.y0 < q.y1 + 0.02 and p.y1 > q.y0 - 0.02 then
              if p.t.on and q.t.on then
                meet(p, q, h, rows, grips)
              end
            end
          end
        end
      end
    end
  end
end
fn hold_axes(g) then
  if g.flat then
    g.wx = 0.0
    g.wy = 0.0
  end
  if g.hold_x then
    g.t.speed_x = 0.0
  end
  if g.hold_y then
    g.t.speed_y = 0.0
  end
  if g.hold_z then
    g.t.speed_z = 0.0
  end
end
fn advance(g, h) then
  var t = g.t
  hold_axes(g)
  if TOP_SPEED > 0 then
    var fast = (t.speed_x * t.speed_x + t.speed_y * t.speed_y + t.speed_z * t.speed_z) ^ 0.5
    if fast > TOP_SPEED then
      t.speed_x = t.speed_x * TOP_SPEED / fast
      t.speed_y = t.speed_y * TOP_SPEED / fast
      t.speed_z = t.speed_z * TOP_SPEED / fast
    end
  end
  var vx = clamp(t.speed_x, -200, 200)
  var vy = clamp(t.speed_y, -200, 200)
  var vz = clamp(t.speed_z, -200, 200)
  var energy = vx * vx + vy * vy + vz * vz
  # so fast that it could skip a thin wall: look ahead first
  var part = 1.0
  var way = energy ^ 0.5 * h
  if way > g.size and len_of(g.hulls) > 0 then
    if g.hulls[0].trigger == 0 then
      var from = t
      if g.flat then             # the place of a sprite can be at its feet: look from the middle of its collider
        from = g.hulls[0]
      end
      var hit = ray_from(from.x, from.y, from.z, vx, vy, vz, way + g.size, t)
      if hit != null and g.band != null then
        if rig_above(hit.thing) != null then
          if band_has(g.band, rig_above(hit.thing)) then      # an arm of its own body is no wall
            hit = null
          end
        end
      end
      if hit != null then
        part = clamp((hit.far - g.size * 0.8) / way, 0, 1)
      end
    end
  end
  t.x = t.x + vx * h * part
  t.y = t.y + vy * h * part
  t.z = t.z + vz * h * part
  if g.ia + g.ic > 0 then
    var spin = g.wx * g.wx + g.wy * g.wy + g.wz * g.wz
    energy = energy + spin * 0.2
    if spin > 0.0000001 then
      if spin > TOP_SPIN * TOP_SPIN then
        var k = TOP_SPIN / spin ^ 0.5
        g.wx = g.wx * k
        g.wy = g.wy * k
        g.wz = g.wz * k
      end
      turn_rig(g, g.wx * h, g.wy * h, g.wz * h)
      set_axes(t, g.m)
    end
  end
  for o in g.hulls then
    if o.t.id == t.id then
      place_hull(o)
    end
  end
  g.was = stamp(t)
  if energy < SLEEP_BELOW then
    g.calm = g.calm + h
    if g.calm > SLEEP_AFTER and SLEEP_ON and joined(g) == 0 then
      g.asleep = 1
      t.speed_x = 0.0
      t.speed_y = 0.0
      t.speed_z = 0.0
      g.wx = 0.0
      g.wy = 0.0
      g.wz = 0.0
    end
  else
    g.calm = 0.0
  end
end
fn turn_rig(g, x, y, z) then
  var a = g.m[0]
  var b = g.m[1]
  a = [a[0] + y * a[2] - z * a[1], a[1] + z * a[0] - x * a[2], a[2] + x * a[1] - y * a[0]]
  b = [b[0] + y * b[2] - z * b[1], b[1] + z * b[0] - x * b[2], b[2] + x * b[1] - y * b[0]]
  var long = dot(a, a) ^ 0.5
  a = [a[0] / long, a[1] / long, a[2] / long]
  var k = dot(a, b)
  b = [b[0] - a[0] * k, b[1] - a[1] * k, b[2] - a[2] * k]
  long = dot(b, b) ^ 0.5
  b = [b[0] / long, b[1] / long, b[2] / long]
  g.m = [a, b, [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]]
end
# Things without a body that a script moves: lifts, doors, sparks.
fn follow_movers(h, first) then
  var list = movers                 # scripts only run between frames, so one look at all of them is enough
  if first then
    if many_on then
      list = hull_moved()
    else
      list = loose
    end
  end
  for o in list then
    if o.rig == null then
      var t = o.t
      if moved(t, o.was) then
        var x = o.x
        var y = o.y
        var z = o.z
        place_hull(o)
        o.vx = (o.x - x) / h
        o.vy = (o.y - y) / h
        o.vz = (o.z - z) / h
        if o.vx ^ 2 + o.vy ^ 2 + o.vz ^ 2 > 2500 then     # it was put somewhere else, not moved
          o.vx = 0.0
          o.vy = 0.0
          o.vz = 0.0
        end
        if o.moving == 0 then
          o.moving = 1
          append_list(movers, o)
        end
        if o.trigger == 0 and t.on then
          wake_near(t)
        end
      elif o.moving == 1 then
        o.vx = 0.0
        o.vy = 0.0
        o.vz = 0.0
      end
    end
  end
  # moving triggers and lifts also meet things that have no body, and sleepers
  for a in movers then
    if a.t.on and a.trigger then
      for g in rigs then
        if g.asleep and g.t.on then
          for b in g.hulls then
            if not apart(a, b, 0) then
              if len_of(contacts_of(a, b, 0.001)) > 0 then
                both_touch(a, b)
              end
            end
          end
        end
      end
    end
    if a.t.on and (a.t.feels or a.trigger) then
      for b in fixed_near(a.x0, a.z0, a.x1, a.z1, []) then
        if b.t.id != a.t.id and b.t.on and (a.trigger or b.trigger) then
          if not apart(a, b, 0) then
            for c in contacts_of(a, b, 0.001) then
              both_touch(a, b)
              break
            end
          end
        end
      end
    end
  end
end

# ---- joints: [kind, body or null, body or null, point seen from a, point seen from b, length, axis] ----
fn joined(g) then
  for j in joints then
    if j[1] != null then
      if j[1].t.id == g.t.id then
        return 1
      end
    end
    if j[2] != null then
      if j[2].t.id == g.t.id then
        return 1
      end
    end
  end
  return 0
end
fn seen_from(g, x, y, z) then
  if g == null then
    return [x, y, z]
  end
  var d = [x - g.t.x, y - g.t.y, z - g.t.z]
  return [dot(d, g.m[0]), dot(d, g.m[1]), dot(d, g.m[2])]
end
fn out_of(g, p) then
  if g == null then
    return p
  end
  var m = g.m
  return [g.t.x + m[0][0] * p[0] + m[1][0] * p[1] + m[2][0] * p[2], g.t.y + m[0][1] * p[0] + m[1][1] * p[1] + m[2][1] * p[2], g.t.z + m[0][2] * p[0] + m[1][2] * p[1] + m[2][2] * p[2]]
end
# kind "pin": the point stays together. "rope": never further apart than long.
fn add_joint(kind, a, b, p, q, long) then
  if a == null then                # b may be null: then it hangs on the world
    print("A joint needs a Physics Body on its own object.")
    return 0
  end
  append_list(joints, [kind, a, b, seen_from(a, p[0], p[1], p[2]), seen_from(b, q[0], q[1], q[2]), long])
end
fn joint_rows(j, h, rows) then
  if j[0] == "ball" then
    ball_rows(j, h, rows)            # in ragdoll.arc
    return 0
  end
  var a = j[1]
  var b = j[2]
  if a.gone or a.t.on == 0 then
    return 0
  end
  if b != null then
    if b.gone or b.t.on == 0 then
      return 0
    end
    b.asleep = 0
  end
  var p = out_of(a, j[3])
  var q = out_of(b, j[4])
  var d = [p[0] - q[0], p[1] - q[1], p[2] - q[2]]
  if j[0] == "rope" then
    var long = dot(d, d) ^ 0.5
    if long > j[5] * 0.98 then
      var r = make_row(a, b, p[0], p[1], p[2], d[0] / long, d[1] / long, d[2] / long)
      r.goal = (j[5] - long) * 0.2 / h
      r.low = -1000000.0
      r.high = 0.0
      append_list(rows, r)
    end
  else
    for n in [[1, 0, 0], [0, 1, 0], [0, 0, 1]] then
      var r = make_row(a, b, p[0], p[1], p[2], n[0], n[1], n[2])
      r.goal = -dot(d, n) * 0.25 / h
      r.low = -1000000.0
      append_list(rows, r)
    end
  end
end

# ---- rays: what is the first thing in this direction? ----
class Hit
  var thing = null
  var far = 0.0
  var x = 0.0
  var y = 0.0
  var z = 0.0
  var nx = 0.0                      # the direction the surface faces
  var ny = 1.0
  var nz = 0.0
end
fn ray_from(x, y, z, dx, dy, dz, far, skip) then
  var long = (dx * dx + dy * dy + dz * dz) ^ 0.5
  if long == 0 then
    return null
  end
  dx = dx / long
  dy = dy / long
  dz = dz / long
  var best = null
  # bodies, big ground and moving things first
  for list in [fixed_big, movers] then
    for h in list then
      best = ray_try(h, x, y, z, dx, dy, dz, far, skip, best)
      if best != null then
        far = best.far
      end
    end
  end
  var x0 = clamp(x + dx * far, -1000000000, x) - 0.01        # the box around the ray: with hundreds of bodies most are nowhere near
  var x1 = clamp(x + dx * far, x, 1000000000) + 0.01
  var z0 = clamp(z + dz * far, -1000000000, z) - 0.01
  var z1 = clamp(z + dz * far, z, 1000000000) + 0.01
  for g in rigs then
    for h in g.hulls then
      if h.x1 > x0 then
        if h.x0 < x1 then
          if h.z1 > z0 then
            if h.z0 < z1 then
              best = ray_try(h, x, y, z, dx, dy, dz, far, skip, best)
              if best != null then
                far = best.far
              end
            end
          end
        end
      end
    end
  end
  # then square by square along the way, until something was hit before the next square begins
  mark_count = mark_count + 1
  var cx = floor(x / CELL)
  var cz = floor(z / CELL)
  var way_x = 1
  var way_z = 1
  var next_x = 1000000.0
  var next_z = 1000000.0
  var step_x = 1000000.0
  var step_z = 1000000.0
  if dx < 0 then
    way_x = -1
  end
  if dz < 0 then
    way_z = -1
  end
  if abs(dx) > 0.000001 then
    step_x = CELL / abs(dx)
    next_x = ((cx + (way_x > 0)) * CELL - x) / dx
  end
  if abs(dz) > 0.000001 then
    step_z = CELL / abs(dz)
    next_z = ((cz + (way_z > 0)) * CELL - z) / dz
  end
  var at = 0.0
  while at <= far then
    for h in cell_of(cx, cz) then
      if h.mark != mark_count then
        h.mark = mark_count
        if h.moving == 0 then
          best = ray_try(h, x, y, z, dx, dy, dz, far, skip, best)
          if best != null then
            far = best.far
          end
        end
      end
    end
    if next_x < next_z then
      at = next_x
      next_x = next_x + step_x
      cx = cx + way_x
    else
      at = next_z
      next_z = next_z + step_z
      cz = cz + way_z
    end
  end
  return best
end
fn ray_try(h, x, y, z, dx, dy, dz, far, skip, best) then
  if h.trigger == 0 and h.t.on and h.moving != 2 then
    if h.one_way and dx * h.m[1][0] + dy * h.m[1][1] >= -0.0001 then
      return best
    end
    if not is_part_of(h, skip) then
      var near = box_enter(h, x, y, z, dx, dy, dz, far)
      if near >= 0 then
        var hit = ray_hull(h, x, y, z, dx, dy, dz, near, far)
        if hit != null then
          return hit
        end
      end
    end
  end
  return best
end
fn is_part_of(h, t) then
  if t == null then
    return 0
  end
  if h.t.id == t.id then
    return 1
  end
  if h.rig != null then
    return h.rig.t.id == t.id
  end
  return 0
end
# Where the ray enters the box around a collider, or -1.
fn box_enter(h, x, y, z, dx, dy, dz, far) then
  var near = 0.0
  for s in [[x, dx, h.x0, h.x1], [y, dy, h.y0, h.y1], [z, dz, h.z0, h.z1]] then
    if abs(s[1]) < 0.0000001 then
      if s[0] < s[2] or s[0] > s[3] then
        return -1
      end
    else
      var a = (s[2] - s[0]) / s[1]
      var b = (s[3] - s[0]) / s[1]
      if a > b then
        var c = a
        a = b
        b = c
      end
      if a > near then
        near = a
      end
      if b < far then
        far = b
      end
      if near > far then
        return -1
      end
    end
  end
  return near
end
fn ray_hull(h, x, y, z, dx, dy, dz, near, far) then
  var m = h.m
  var o = [x - h.x, y - h.y, z - h.z]
  var d = [dx, dy, dz]
  o = [dot(o, m[0]), dot(o, m[1]), dot(o, m[2])]
  d = [dot(d, m[0]), dot(d, m[1]), dot(d, m[2])]
  var at = near
  if h.kind == "mesh_collider" then
    at = far
    var found = false
    for t in h.tris then
      var n = t[1]
      var down = dot(d, n)
      if down < -0.000001 then
        var a = t[0]
        var s = ((a[0] - o[0]) * n[0] + (a[1] - o[1]) * n[1] + (a[2] - o[2]) * n[2]) / down
        if s >= 0 and s < at then
          var p = [o[0] + d[0] * s - a[0], o[1] + d[1] * s - a[1], o[2] + d[2] * s - a[2]]
          var pu = dot(p, t[2])
          var pv = dot(p, t[3])
          var u = (t[6] * pu - t[5] * pv) * t[7]
          var v = (t[4] * pv - t[5] * pu) * t[7]
          if u >= -0.0001 and v >= -0.0001 and u + v <= 1.0002 then
            at = s
            found = true
            q_x = n[0]
            q_y = n[1]
            q_z = n[2]
          end
        end
      end
    end
    if not found then
      return null
    end
  elif h.land != null then
    at = land_ray(h.land, o[0], o[1], o[2], d[0], d[1], d[2], far, h.ex * 2, h.ey * 2, h.ez * 2)
    if at < 0 then
      return null
    end
    probe(h, o[0] + d[0] * at, o[1] + d[1] * at, o[2] + d[2] * at)
  else
    # step forward by the distance to the surface until it is reached
    var done = false
    for i in range(0, 48) then
      probe(h, o[0] + d[0] * at, o[1] + d[1] * at, o[2] + d[2] * at)
      if q_d < 0.002 then
        done = true
        break
      end
      at = at + q_d
      if at > far then
        return null
      end
    end
    if not done and q_d > 0.05 then
      return null
    end
  end
  var hit = Hit()
  hit.thing = actor(h)
  hit.hull = h
  hit.far = at
  hit.x = x + dx * at
  hit.y = y + dy * at
  hit.z = z + dz * at
  hit.nx = q_x * m[0][0] + q_y * m[1][0] + q_z * m[2][0]
  hit.ny = q_x * m[0][1] + q_y * m[1][1] + q_z * m[2][1]
  hit.nz = q_x * m[0][2] + q_y * m[1][2] + q_z * m[2][2]
  return hit
end

# ---- moving by hand: slides along walls and up slopes, pushes loose things ----
fn move(t, dx, dy, dz) then
  if t.hulls == null then
    t.x = t.x + dx
    t.y = t.y + dy
    t.z = t.z + dz
    return 0
  end
  var far = abs(dx)
  if abs(dy) > far then
    far = abs(dy)
  end
  if abs(dz) > far then
    far = abs(dz)
  end
  if far == 0 then
    return 0
  end
  var steps = clamp(to_int(far / 0.12) + 1, 1, 80)
  for i in range(0, steps) then
    t.x = t.x + dx / (steps + 0.0)
    t.y = t.y + dy / (steps + 0.0)
    t.z = t.z + dz / (steps + 0.0)
    push_out(t, dx, dz)
  end
  if t.rig != null then
    t.rig.calm = 0.0
    t.rig.asleep = 0
    t.rig.was = stamp(t)
  end
end
fn push_out(t, dx, dz) then
  for round in [0, 1, 2] then
    var worst = null
    var other = null
    for a in t.hulls then
      if a.trigger == 0 then
        place_hull(a)
        var list = fixed_near(a.x0, a.z0, a.x1, a.z1, [])
        for g in rigs then
          if g.t.id != t.id and g.t.on then
            for b in g.hulls then
              append_list(list, b)
            end
          end
        end
        for b in list then
          if b.trigger == 0 and b.t.id != t.id and b.t.on then
            if not apart(a, b, 0) then
              for c in contacts_of(a, b, 0) then
                if worst == null then
                  worst = c
                  other = b
                elif c[6] < worst[6] then
                  worst = c
                  other = b
                end
              end
            end
          end
        end
      end
    end
    if worst == null then
      return 0
    end
    var deep = clamp(-worst[6], 0, 0.3)
    if worst[4] > 0.5 then
      t.on_ground = 1
    end
    var g = other.rig
    if g != null then                   # a loose thing gives way, a heavy one less
      if g.upright == 0 and abs(worst[4]) < 0.7 then
        wake_rig(g)
        var soft = clamp(g.im, 0.02, 1)
        g.t.speed_x = clamp(g.t.speed_x - worst[3] * soft * 0.9, -4, 4)
        g.t.speed_z = clamp(g.t.speed_z - worst[5] * soft * 0.9, -4, 4)
      end
    end
    t.x = t.x + worst[3] * deep
    t.y = t.y + worst[4] * deep
    t.z = t.z + worst[5] * deep
  end
  for a in t.hulls then
    place_hull(a)
  end
end
