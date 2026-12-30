# Character joints (a ball joint with limits) and ragdolls: a figure that goes limp.
# Models with bones fall as they are, see limp.arc. Older ones have only poses. So such a figure is cut once into head, chest, hips, arms and legs, by looking at its triangles.
# Every piece shows its part of the model in the pose of that moment, and is a body of its own from then on.
import "./physics.arc"
import "./limp.arc"

# ---- the ball joint with limits ----
class Ball
  var way_a = null                 # where the limb points, seen from a
  var way_b = null                 # where it points when it hangs freely, seen from b
  var side_a = null                # a direction across the limb, to measure how far it is twisted
  var side_b = null
  var swing = 1.0                  # how far it may get away from there, radians
  var twist = 0.5
  var stiff = 0.0                  # how much it brakes
  var knee = false                 # knees and elbows bend around one axis only
  var axis_a = null
  var axis_b = null
  var low = 0.0
  var high = 2.3
end
var bands = []                     # bodies that hang together by such joints: they fall asleep together
fn forget_dolls() then             # clear_physics calls this
  bands = []
  dolls = []
end
fn from_cos(c) then                # the angle with this cosine
  return PI / 2 - asin(c)
end
fn crossed(a, b) then
  return [a[1] * b[2] - a[2] * b[1], a[2] * b[0] - a[0] * b[2], a[0] * b[1] - a[1] * b[0]]
end
fn as_way(v) then                  # the same direction, one metre long
  var long = dot(v, v) ^ 0.5
  if long < 0.000001 then
    return [0.0, 1.0, 0.0]
  end
  return [v[0] / long, v[1] / long, v[2] / long]
end
fn across(v, n) then               # what is left of v at a right angle to n
  var k = dot(v, n)
  var out = [v[0] - n[0] * k, v[1] - n[1] * k, v[2] - n[2] * k]
  if dot(out, out) < 0.0001 then
    out = [n[1], n[2], n[0]]
    k = dot(out, n)
    out = [out[0] - n[0] * k, out[1] - n[1] * k, out[2] - n[2] * k]
  end
  return as_way(out)
end
fn seen_way(g, v) then
  if g == null then
    return v
  end
  return [dot(v, g.m[0]), dot(v, g.m[1]), dot(v, g.m[2])]
end
fn out_way(g, p) then
  if g == null then
    return p
  end
  var m = g.m
  return [m[0][0] * p[0] + m[1][0] * p[1] + m[2][0] * p[2], m[0][1] * p[0] + m[1][1] * p[1] + m[2][1] * p[2], m[0][2] * p[0] + m[1][2] * p[1] + m[2][2] * p[2]]
end
fn turned_like(v, u, w) then       # v, turned the way that takes u to w
  var c = dot(u, w)
  if c < -0.99 then
    return v
  end
  var n = crossed(u, w)
  var a = crossed(n, v)
  var b = crossed(n, a)
  var k = 1.0 / (1 + c)
  return [v[0] + a[0] + b[0] * k, v[1] + a[1] + b[1] * k, v[2] + a[2] + b[2] * k]
end
# way: where the limb a points now, rest: where it points in the middle of its freedom. b may be null: then it hangs on the world.
fn add_ball(a, b, p, way, rest, swing, twist, stiff) then
  if a == null then
    print("A joint needs a Physics Body on its own object.")
    return null
  end
  way = as_way(way)
  rest = as_way(rest)
  add_joint("ball", a, b, p, p, 0)
  var o = Ball()
  o.way_a = seen_way(a, way)
  o.way_b = seen_way(b, rest)
  var side = across(a.m[0], way)
  o.side_a = seen_way(a, side)
  o.side_b = seen_way(b, turned_like(side, way, rest))
  o.swing = swing
  o.twist = twist
  o.stiff = stiff
  append_list(joints[len_of(joints) - 1], o)
  tie(a, b)
  return o
end
fn add_knee(a, b, p, axis, low, high, stiff) then      # axis: the limb bends around it towards higher angles
  var o = add_ball(a, b, p, a.m[1], a.m[1], 3, 3, stiff)
  o.knee = true
  o.axis_a = seen_way(a, axis)
  o.axis_b = seen_way(b, axis)
  o.low = low
  o.high = high
  return o
end
fn tie(a, b) then                  # both rest together, and do not push each other
  if a.band == null then
    a.band = [a]
    append_list(bands, a.band)
  end
  if b == null then
    return 0
  end
  append_list(a.skips, b.t.id)
  append_list(b.skips, a.t.id)
  if b.band == null then
    append_list(a.band, b)
    b.band = a.band
  elif not band_has(a.band, b) then
    var gone = b.band
    for g in gone then
      append_list(a.band, g)
      g.band = a.band
    end
    while len_of(gone) > 0 then
      pop_list(gone)
    end
    var left = []
    for o in bands then
      if len_of(o) > 0 then
        append_list(left, o)
      end
    end
    bands = left
  end
end
fn band_has(band, b) then
  for g in band then
    if g.t.id == b.t.id then
      return true
    end
  end
  return false
end
# A row that only turns: a must not spin against b around n.
fn turn_row(a, b, n, goal, low, high) then
  var r = Row()
  r.a = a
  r.b = b
  r.ax = n[0]
  r.ay = n[1]
  r.az = n[2]
  r.bx = n[0]
  r.by = n[1]
  r.bz = n[2]
  var sum = 0.0000001
  if a.ia > 0 then
    var i = turn_part(a, n[0], n[1], n[2])
    r.iax = i[0]
    r.iay = i[1]
    r.iaz = i[2]
    sum = sum + dot(n, i)
  end
  if b != null then
    if b.ia > 0 then
      var i = turn_part(b, n[0], n[1], n[2])
      r.ibx = i[0]
      r.iby = i[1]
      r.ibz = i[2]
      sum = sum + dot(n, i)
    end
  end
  r.heavy = 1.0 / sum
  r.goal = goal
  r.low = low
  r.high = high
  return r
end
# The same for a limb that hangs at p and points along way. It pushes at the one place where the joint does not feel it
# (like a door that is stopped at the right spot), or the joint and the limit would work against each other.
fn swing_row(a, b, p, way, n, goal, low, high) then
  var d = (a.t.x - p[0]) * way[0] + (a.t.y - p[1]) * way[1] + (a.t.z - p[2]) * way[2]
  if abs(d) < 0.01 then
    return turn_row(a, b, n, goal, low, high)
  end
  var far = (a.im / clamp(a.ia, 0, a.ic) + d * d) / d
  var s = crossed(n, way)
  var r = make_row(a, b, p[0] + way[0] * far, p[1] + way[1] * far, p[2] + way[2] * far, s[0], s[1], s[2])
  r.goal = goal * far
  r.low = low
  r.high = high
  if far < 0 then
    r.low = 0 - high
    r.high = 0 - low
  end
  return r
end
fn limit_goal(left, h) then        # left: how far it is to the limit, below 0 when it is past it
  if left > 0 then
    return left / h
  end
  return clamp(left * 0.2 / h, -6, 0)
end
fn ball_rows(j, h, rows) then
  var a = j[1]
  var b = j[2]
  var o = j[6]
  if a.gone or a.t.on == 0 or a.frozen then
    return 0
  end
  if b != null then
    if b.gone or b.t.on == 0 or b.frozen then
      return 0
    end
    if a.asleep != 0 and b.asleep != 0 then
      return 0
    end
    if a.asleep != 0 then
      a.asleep = 0
      a.calm = 0.0
    elif b.asleep != 0 then
      b.asleep = 0
      b.calm = 0.0
    end
  elif a.asleep != 0 then
    return 0
  end
  var p = out_of(a, j[3])
  var q = out_of(b, j[4])
  var d = [p[0] - q[0], p[1] - q[1], p[2] - q[2]]
  for n in [[1, 0, 0], [0, 1, 0], [0, 0, 1]] then
    var r = make_row(a, b, p[0], p[1], p[2], n[0], n[1], n[2])
    r.goal = clamp(-dot(d, n) * 0.25 / h, -8, 8)
    r.low = -1000000.0
    append_list(rows, r)
  end
  if a.ia == 0 then                # it stays upright
    return 0
  end
  if o.stiff > 0 then              # brakes the turning of one against the other
    var k = clamp(o.stiff * h, 0, 0.5)
    if b == null then
      a.wx = a.wx * (1 - k)
      a.wy = a.wy * (1 - k)
      a.wz = a.wz * (1 - k)
    elif b.ia > 0 then
      var ia = a.ia + a.ib + a.ic
      var share = ia / (ia + b.ia + b.ib + b.ic) * k
      var x = a.wx - b.wx
      var y = a.wy - b.wy
      var z = a.wz - b.wz
      a.wx = a.wx - x * share
      a.wy = a.wy - y * share
      a.wz = a.wz - z * share
      share = k - share
      b.wx = b.wx + x * share
      b.wy = b.wy + y * share
      b.wz = b.wz + z * share
    end
  end
  var ua = out_way(a, o.way_a)
  var ub = out_way(b, o.way_b)
  var big = 1000000.0
  if o.knee then
    var e = out_way(b, o.axis_b)
    var off = crossed(out_way(a, o.axis_a), e)
    var u = across(ub, e)
    append_list(rows, turn_row(a, b, u, clamp(dot(off, u) * 0.2 / h, -6, 6), 0 - big, big))
    u = crossed(e, u)
    append_list(rows, swing_row(a, b, p, ua, u, clamp(dot(off, u) * 0.2 / h, -6, 6), 0 - big, big))
    var bent = atan2(dot(e, crossed(ub, ua)), dot(ub, ua))
    if bent > o.high - 0.4 then
      append_list(rows, swing_row(a, b, p, ua, e, limit_goal(o.high - bent, h), 0 - big, 0))
    elif bent < o.low + 0.4 then
      append_list(rows, swing_row(a, b, p, ua, e, 0 - limit_goal(bent - o.low, h), 0, big))
    end
    return 0
  end
  var far = from_cos(clamp(dot(ua, ub), -1, 1))
  if far > o.swing - 0.4 and far > 0.01 then
    append_list(rows, swing_row(a, b, p, ua, as_way(crossed(ub, ua)), limit_goal(o.swing - far, h), 0 - big, 0))
  end
  var sa = out_way(a, o.side_a)
  var sb = turned_like(out_way(b, o.side_b), ub, ua)
  var round = atan2(dot(ua, crossed(sb, sa)), dot(sb, sa))
  if round > o.twist - 0.3 then
    append_list(rows, turn_row(a, b, ua, limit_goal(o.twist - round, h), 0 - big, 0))
  end
  if round < 0.3 - o.twist then
    append_list(rows, turn_row(a, b, ua, 0 - limit_goal(o.twist + round, h), 0, big))
  end
end
# Called at the end of every step: a band rests when all of it has been still for a while.
fn rest_bands() then
  if not SLEEP_ON then
    return 0
  end
  for band in bands then
    var still = true
    var one_up = false
    for g in band then
      if g.asleep == 0 and not g.gone and g.t.on then
        one_up = true
        if g.calm <= SLEEP_AFTER then
          still = false
          break
        end
      end
    end
    if one_up and still then
      for g in band then
        g.asleep = 1
        g.t.speed_x = 0.0
        g.t.speed_y = 0.0
        g.t.speed_z = 0.0
        g.wx = 0.0
        g.wy = 0.0
        g.wz = 0.0
      end
    end
  end
end

# ---- cutting a model into pieces ----
var HIPS = 0
var CHEST = 1
var HEAD = 2                       # then: upper arm, lower arm (left, right), thigh, shin (left, right)
var LIMB_OF = [-1, 0, 1, 1, 3, 1, 5, 0, 7, 0, 9]      # the piece each one hangs on
var PIECE_NAMES = ["Hips", "Chest", "Head", "Upper Arm L", "Lower Arm L", "Upper Arm R", "Lower Arm R", "Thigh L", "Shin L", "Thigh R", "Shin R"]
var PIECE_WEIGHT = [0.17, 0.3, 0.09, 0.035, 0.03, 0.035, 0.03, 0.095, 0.06, 0.095, 0.06]
class DollModel
  var key = ""
  var name = ""
  var data = null                  # the file, for the places of its corners in every pose
  var from = 0
  var verts = 0
  var poses = 1
  var models = []                  # what the card draws for every piece, or null
  var some = []                    # a few corners of every piece
  var tips = []                    # and of its far end
  var rings = []                   # and of where it hangs on the next one
  var legs = null                  # the corners of both, when they only meet at the hips
  var weld = null                  # for every corner the first one at the same place
end
var doll_models = []
fn some_of(list, most) then        # evenly picked
  var n = len_of(list)
  if n <= most then
    return list
  end
  var out = []
  for i in range(0, most) then
    append_list(out, list[to_int(i * n / most)])
  end
  return out
end
fn short_part(v, high) then        # two short numbers live in one
  if high then
    return floor(v / 65536.0)
  end
  v = v - floor(v / 65536.0) * 65536
  if v > 32767 then
    v = v - 65536
  end
  return v
end
fn rest_pose(m, wish) then         # the pose in which it stands with its arms down
  for word in [wish, "stand", "idle", "Idle", "Stand"] then
    if word != "" then
      for one in m.moves then
        if find_in(one[0], word) >= 0 then
          return one[1]
        end
      end
    end
  end
  return 0
end
# neck, hips, knees: heights of the cuts as a part of the whole height, 0 = found by itself. Gives a DollModel, or null.
fn doll_model(shape, neck, hips, knees, rest) then
  var key = shape + " " + to_string(neck) + " " + to_string(hips) + " " + to_string(knees) + " " + rest
  for d in doll_models then
    if d.key == key then
      return d
    end
  end
  var m = model_of(shape)
  if m.size == null or m.land != null or m.kit != null then
    return null
  end
  var d = DollModel()
  d.key = key
  d.name = shape
  d.data = load_bytes(asset_file("models", shape))[0]
  d.from = 1024 + m.tris * 12 + m.verts * 8
  d.verts = m.verts
  d.poses = m.poses
  append_list(doll_models, d)
  # every corner in the resting pose, in metres
  var xs = []
  var ys = []
  var zs = []
  var kx = m.size[0] / 65534.0
  var ky = m.size[1] / 65534.0
  var kz = m.size[2] / 65534.0
  var at = d.from + rest_pose(m, rest) * m.verts * 16
  var low = 1000000.0
  var high = -1000000.0
  for i in range(0, m.verts) then
    var xy = int_at(offset(d.data, at + i * 16))
    var y = floor(xy / 65536.0)
    var x = xy - y * 65536
    if x > 32767 then
      x = x - 65536
    end
    var z = int_at(offset(d.data, at + i * 16 + 4))
    z = z - floor(z / 65536.0) * 65536
    if z > 32767 then
      z = z - 65536
    end
    y = y * ky
    append_list(xs, x * kx)
    append_list(ys, y)
    append_list(zs, z * kz)
    if y < low then
      low = y
    end
    if y > high then
      high = y
    end
  end
  var tall = high - low + 0.000001
  # from here on everything is measured in parts of its height: up from the feet, dx from the middle
  var mid = 0.0
  var n = 0
  for i in range(0, m.verts) then
    ys[i] = (ys[i] - low) / tall
    if ys[i] > 0.45 and ys[i] < 0.75 then
      mid = mid + xs[i]
      n = n + 1
    end
  end
  mid = mid / (n + 0.000001)
  # 40 slices, and how wide it is in each: 60 squares to the left and to the right
  var seen = []
  for i in range(0, 4800) then
    append_list(seen, 0)
  end
  var wide = []
  for i in range(0, 41) then
    append_list(wide, [9.0, -9.0, 9.0, -9.0])
  end
  for i in range(0, m.verts) then
    var dx = (xs[i] - mid) / tall
    xs[i] = dx
    zs[i] = zs[i] / tall
    var s = clamp(to_int(ys[i] * 40), 0, 39)
    var w = wide[s]
    if dx < w[0] then
      w[0] = dx
    end
    if dx > w[1] then
      w[1] = dx
    end
    if zs[i] < w[2] then
      w[2] = zs[i]
    end
    if zs[i] > w[3] then
      w[3] = zs[i]
    end
    seen[s * 120 + (dx > 0) * 60 + clamp(to_int(abs(dx) * 80), 0, 59)] = 1
  end
  # the neck is where it gets narrow above the shoulders
  if neck <= 0 then
    neck = 0.85
    var most = 0.0
    for s in [30, 31, 32] then
      most = clamp(wide[s][1] - wide[s][0] + wide[s][3] - wide[s][2], most, 100)
    end
    for s in range(30, 37) then
      if wide[s][1] - wide[s][0] + wide[s][3] - wide[s][2] < most * 0.77 then
        neck = s / 40.0
        break
      end
    end
  end
  if hips <= 0 then
    hips = 0.5
  end
  if knees <= 0 then
    knees = hips * 0.54
  end
  # first try: there is air between the arms and the body
  var ends = []
  var middle = []
  for s in range(0, 40) then
    for k in [0, 60] then
      var i = 0
      while i < 59 and seen[s * 120 + k + clamp(i, 0, 59)] == 0 then
        i = i + 1
      end
      while i < 59 and (seen[s * 120 + k + clamp(i, 0, 59)] or seen[s * 120 + k + clamp(i + 1, 0, 59)]) then
        i = i + 1
      end
      append_list(ends, i / 80.0)
      if s >= 20 and s < 29 then
        append_list(middle, i / 80.0)
      end
    end
  end
  for i in range(1, len_of(middle)) then            # the one in the middle, when they are sorted
    var k = i
    while k > 0 then
      if middle[k - 1] <= middle[k] then
        break
      end
      var v = middle[k]
      middle[k] = middle[k - 1]
      middle[k - 1] = v
      k = k - 1
    end
  end
  var caps = [middle[9] * 1.1, middle[9] * 1.1]     # half as wide as the chest without arms
  var arm = []                     # -1 or the side it belongs to
  var box = [[9.0, -9.0, 9.0, -9.0], [9.0, -9.0, 9.0, -9.0]]
  for i in range(0, m.verts) then
    var side = xs[i] > 0
    var s = clamp(to_int(ys[i] * 40), 0, 39)
    var far = abs(xs[i])
    if far > clamp(ends[s * 2 + side], 0, caps[side]) and ys[i] > 0.2 and ys[i] < neck then
      append_list(arm, to_int(side))
      var b = box[side]
      b[0] = clamp(far, 0, b[0])
      b[1] = clamp(far, b[1], 9)
      b[2] = clamp(ys[i], 0, b[2])
      b[3] = clamp(ys[i], b[3], 9)
    else
      append_list(arm, -1)
    end
  end
  for i in range(0, m.verts) then                  # long arms: the fingers hang next to the knees or below
    var side = xs[i] > 0
    if box[side][2] < 0.23 and ys[i] > 0.1 and ys[i] <= 0.2 then
      if abs(xs[i]) > ends[to_int(ys[i] * 40) * 2 + side] then
        arm[i] = to_int(side)
      end
    end
  end
  var ok = true
  for b in box then
    ok = ok and (b[1] - b[0] > 0.25 or b[3] - b[2] > 0.25)
  end
  # second try: arms that touch the body still only grow out of it at the shoulder
  var shells = doll_limbs(d, m, xs, ys, arm, caps, neck, rest_pose(m, rest), ok)
  # shoulders, and how long the arms are
  var tops = [0.0, 0.0]
  for i in range(0, m.verts) then
    if arm[i] >= 0 then
      if abs(xs[i]) < caps[arm[i]] * 1.35 and ys[i] > tops[arm[i]] then
        tops[arm[i]] = ys[i]
      end
    end
  end
  var ball = []
  for k in [0, 1] then
    var z = 0.0
    n = 0
    for i in range(0, m.verts) then
      if arm[i] == k then
        if abs(xs[i]) < caps[k] * 1.35 and ys[i] > tops[k] - 0.08 then
          z = z + zs[i]
          n = n + 1
        end
      end
    end
    append_list(ball, [caps[k] * (k * 2 - 1), tops[k] - 0.03, z / (n + 0.000001)])
  end
  var away = []
  var long = [0.0, 0.0]
  for i in range(0, m.verts) then
    var k = arm[i]
    var v = 0.0
    if k >= 0 then
      v = ((xs[i] - ball[k][0]) ^ 2 + (ys[i] - ball[k][1]) ^ 2 + (zs[i] - ball[k][2]) ^ 2) ^ 0.5
      if v > long[k] then
        long[k] = v
      end
    end
    append_list(away, v)
  end
  var legs = []                    # the middle between the legs, slice by slice
  for s in range(0, 41) then
    append_list(legs, [9.0, -9.0])
  end
  for i in range(0, m.verts) then
    if arm[i] < 0 and ys[i] < hips then
      var w = legs[to_int(clamp(ys[i], 0, 1) * 40)]
      w[0] = clamp(xs[i], -9, w[0])
      w[1] = clamp(xs[i], w[1], 9)
    end
  end
  var leg = []                     # -1 or the side
  for i in range(0, m.verts) then
    append_list(leg, -1)
  end
  if d.legs != null then
    var x = [0.0, 0.0]
    for k in [0, 1] then
      for i in d.legs[k] then
        x[k] = x[k] + xs[i] / len_of(d.legs[k])
      end
    end
    for k in [0, 1] then
      for i in d.legs[k] then
        leg[i] = to_int(x[k] > x[1 - k])
      end
    end
    d.legs = null
  end
  # every corner gets its piece, and near a cut also the piece on the other side: there the pieces overlap, so a bent knee has no hole
  var BAND = 0.024
  var waist = hips + (neck - hips) * 0.33
  var one = []
  var two = []
  var all_of = []
  for i in range(0, m.verts) then
    append_list(all_of, -1)
  end
  var all = []
  d.tips = []
  d.rings = []
  for r in range(0, 11) then
    append_list(all, [])
    append_list(d.tips, [])
    append_list(d.rings, [])
  end
  for i in range(0, m.verts) then
    var y = ys[i]
    var side = to_int(xs[i] > 0)
    var a = HIPS
    var b = -1
    if arm[i] >= 0 then
      side = arm[i]
      var cutting = long[side] * 0.45
      a = 3 + side * 2 + (away[i] > cutting)
      if abs(away[i] - cutting) < BAND then
        b = 7 + side * 4 - a
      elif abs(xs[i]) < caps[side] + BAND and y > ball[side][1] - 0.1 then
        b = CHEST
      end
      if away[i] > long[side] * 0.9 then
        append_list(d.tips[a], i)
      end
    elif y < hips then
      var w = legs[to_int(clamp(y, 0, 1) * 40)]
      side = to_int(xs[i] > (w[0] + w[1]) / 2)
      if leg[i] >= 0 then
        side = leg[i]
      end
      a = 7 + side * 2 + (y < knees)
      if abs(y - knees) < BAND then
        b = 15 + side * 4 - a
      elif y > hips - BAND then
        b = HIPS
      end
      if y < 0.035 then
        append_list(d.tips[a], i)
      end
    else
      a = HIPS + (y > waist) + (y > neck)
      if y < hips + BAND then
        b = 7 + side * 2
      elif abs(y - waist) < BAND then
        b = 1 - a
      elif abs(y - neck) < BAND then
        b = 3 - a
      elif a == CHEST and abs(xs[i]) > caps[side] - BAND and y > ball[side][1] - 0.1 and long[side] > 0 then
        b = 3 + side * 2
      end
      if y > 0.96 then
        append_list(d.tips[a], i)
      end
    end
    append_list(one, a)
    append_list(two, b)
  end
  doll_islands(d, m, one, two)
  var tops_of = []                 # a small shell goes with its highest corner
  for i in range(0, m.verts) then
    append_list(tops_of, -1)
  end
  for i in range(0, m.verts) then
    var s = shells[i]
    if s >= 0 then
      if tops_of[s] < 0 then
        tops_of[s] = i
      elif ys[i] > ys[tops_of[s]] then
        tops_of[s] = i
      end
    end
  end
  for i in range(0, m.verts) then
    var a = one[i]
    var b = two[i]
    if shells[i] >= 0 then
      var top = tops_of[shells[i]]
      if one[top] != a then        # it only follows, and does not count for the size or the joints
        all_of[i] = one[top]
        continue
      end
    end
    append_list(all[a], i)
    if b >= 0 then
      if LIMB_OF[a] == b then
        append_list(d.rings[a], i)
      elif LIMB_OF[b] == a then
        append_list(d.rings[b], i)
      end
    end
  end
  for r in range(0, 11) then
    if len_of(d.rings[r]) == 0 and len_of(all[r]) > 0 then       # pieces that do not touch: the highest corner has to do
      var best = all[r][0]
      for i in all[r] then
        if ys[i] > ys[best] then
          best = i
        end
      end
      d.rings[r] = [best]
    end
    append_list(d.some, some_of(all[r], 60))
    d.rings[r] = some_of(d.rings[r], 40)
    d.tips[r] = some_of(d.tips[r], 30)
  end
  for i in range(0, m.verts) then
    if all_of[i] >= 0 then
      one[i] = all_of[i]
      two[i] = -1
    end
  end
  # the triangles of every piece
  var lists = []
  var many = []
  for r in range(0, 11) then
    append_list(lists, alloc(m.tris * 12))
    append_list(many, 0)
  end
  for i in range(0, m.tris) then
    var from = offset(d.data, 1024 + i * 12)
    var p = int_at(from)
    var q = int_at(offset(from, 4))
    var s = int_at(offset(from, 8))
    var put = [one[p]]
    if one[q] != one[p] then
      append_list(put, one[q])
    end
    if one[s] != one[p] and one[s] != one[q] then
      append_list(put, one[s])
    end
    if len_of(put) == 1 and two[p] >= 0 then
      if two[p] == two[q] and two[p] == two[s] then
        append_list(put, two[p])
      end
    end
    for r in put then
      c_run(mempcpy_f, OFFSET_SIG, [offset(lists[r], many[r] * 12), from, 12])
      many[r] = many[r] + 1
    end
  end
  var points = m.buffer
  if m.poses == 1 then             # load_mesh does not keep these
    points = gen("glGenBuffers")
    gl_ii("glBindBuffer", 34962, points)
    call(gl, "glBufferData", [V, I, I, P, I], [34962, m.verts * 24, offset(d.data, 1024 + m.tris * 12), 35044])
    gl_ii("glBindBuffer", 34962, 0)
  end
  for r in range(0, 11) then
    var o = null
    if many[r] > 0 and len_of(all[r]) > 3 then
      o = Model()
      o.name = key + "#" + to_string(r)
      o.tris = many[r]
      o.verts = m.verts
      o.poses = clamp(m.poses, 2, 100000)
      o.buffer = points
      o.pic = m.pic
      o.bump = m.bump
      o.kind = m.kind
      o.traits = m.traits
      o.index = gen("glGenBuffers")
      gl_ii("glBindBuffer", 34963, o.index)
      call(gl, "glBufferData", [V, I, I, P, I], [34963, many[r] * 12, lists[r], 35044])
      gl_ii("glBindBuffer", 34963, 0)
      append_list(models_ready, o)
    end
    append_list(d.models, o)
    call(libc, "free", [V, P], [lists[r]])
  end
  return d
end
# A rag that hangs below the cut and only holds on to the piece above belongs to that one, or it would fly beside it.
fn doll_islands(d, m, one, two) then
  var up = d.weld
  d.weld = null
  var edges = []                   # the ones that a cut goes through
  for i in range(0, m.tris) then
    var from = offset(d.data, 1024 + i * 12)
    var f = [int_at(from), int_at(offset(from, 4)), int_at(offset(from, 8))]
    for e in [[f[0], f[1]], [f[1], f[2]], [f[2], f[0]]] then
      if one[e[0]] == one[e[1]] then
        var p = e[0]
        while up[p] != p then
          up[p] = up[up[p]]
          p = up[p]
        end
        var q = e[1]
        while up[q] != q then
          up[q] = up[up[q]]
          q = up[q]
        end
        up[p] = q
      else
        append_list(edges, e)
      end
    end
  end
  var many = []
  var new = []
  for i in range(0, m.verts) then
    append_list(many, 0)
    append_list(new, -1)
  end
  for i in range(0, m.verts) then
    var p = i
    while up[p] != p then
      p = up[p]
    end
    up[i] = p
    many[p] = many[p] + 1
  end
  var most = []
  for r in range(0, 11) then
    append_list(most, 0)
  end
  for i in range(0, m.verts) then
    most[one[i]] = clamp(many[i], most[one[i]], 1000000)
  end
  for e in edges then
    for pair in [[e[0], e[1]], [e[1], e[0]]] then
      var a = up[pair[0]]
      var b = up[pair[1]]
      if many[a] < most[one[pair[0]]] * 0.25 and many[b] >= most[one[pair[1]]] * 0.25 then
        new[a] = one[pair[1]]
      end
    end
  end
  for i in range(0, m.verts) then
    if new[up[i]] >= 0 then
      one[i] = new[up[i]]
      two[i] = -1
    end
  end
end
fn doll_circle(next, a) then       # everybody who is in it
  var out = [a]
  var i = next[a]
  while i != a then
    append_list(out, i)
    i = next[i]
  end
  return out
end
# Fills the figure up from the feet: an arm is what stays alone for a long way and then grows together with the rest.
# Gives for every corner the shell it belongs to, or -1 for a big one: a buckle or a cable is not cut in two.
fn doll_limbs(d, m, xs, ys, arm, caps, neck, pose, ok) then
  var up = []
  var next = []
  var lows = []
  var sizes = []
  var left = []
  var right = []
  var buckets = []
  var codes = []
  for i in range(0, 4096) then
    append_list(buckets, [])
  end
  for i in range(0, m.verts) then
    append_list(next, i)
    append_list(lows, ys[i])
    append_list(sizes, 1)
    append_list(left, xs[i] < -0.02)
    append_list(right, xs[i] > 0.02)
    # corners at the same place are one: a model is cut open where its picture has a seam
    var a = to_int((xs[i] + 2) * 4000)
    var b = to_int(ys[i] * 4000)
    var c = int_at(offset(d.data, d.from + pose * m.verts * 16 + i * 16 + 4))
    c = c - floor(c / 65536.0) * 65536
    var code = (a * 4001.0 + b) * 65536 + c
    append_list(codes, code)
    var slot = a * 73 + b * 179 + c * 283
    slot = slot - to_int(slot / 4096) * 4096
    var same_as = i
    for o in buckets[slot] then
      if codes[o] == code then
        same_as = o
        break
      end
    end
    if same_as == i then
      append_list(buckets[slot], i)
    end
    append_list(up, same_as)
  end
  d.weld = copy_list(up)
  for i in range(0, m.verts) then
    if up[i] != i then             # joins the circle of the first one
      var o = up[i]
      next[i] = next[o]
      next[o] = i
    end
  end
  var levels = []
  for s in range(0, 41) then
    append_list(levels, [])
  end
  for i in range(0, m.tris) then
    var from = offset(d.data, 1024 + i * 12)
    var p = int_at(from)
    var q = int_at(offset(from, 4))
    var r = int_at(offset(from, 8))
    append_list(levels[to_int(clamp(clamp(ys[p], ys[q], 1), ys[r], 1) * 40)], [p, q, r])
  end
  var found = [[], []]
  var high = [0, 0]
  for s in range(0, 41) then
    for f in levels[s] then
      for e in [[f[0], f[1]], [f[1], f[2]]] then
        var p = e[0]
        while up[p] != p then
          up[p] = up[up[p]]
          p = up[p]
        end
        var q = e[1]
        while up[q] != q then
          up[q] = up[up[q]]
          q = up[q]
        end
        if p != q then
          if s < 24 and lows[p] < 0.06 and lows[q] < 0.06 and sizes[p] > m.verts * 0.015 and sizes[q] > m.verts * 0.015 then
            d.legs = [doll_circle(next, p), doll_circle(next, q)]      # the legs meet
          end
          for pair in [[p, q], [q, p]] then
            var a = pair[0]
            var o = pair[1]
            var count = left[a] + right[a]
            if not ok and s < 36 and lows[a] > 0.22 and s / 40.0 - lows[a] > 0.12 and count > m.verts * 0.008 and count > len_of(found[right[a] > left[a]]) then
              if (left[a] < count * 0.03 or right[a] < count * 0.03) and (lows[o] < 0.15 or (left[o] > count * 0.2 and right[o] > count * 0.2)) then
                var k = right[a] > left[a]
                found[k] = doll_circle(next, a)
                high[k] = s
              end
            end
          end
          up[p] = q
          lows[q] = clamp(lows[p], 0, lows[q])
          sizes[q] = sizes[q] + sizes[p]
          left[q] = left[q] + left[p]
          right[q] = right[q] + right[p]
          var v = next[p]
          next[p] = next[q]
          next[q] = v
        end
      end
    end
  end
  var shells = []
  for i in range(0, m.verts) then
    append_list(shells, -2)
  end
  for i in range(0, m.verts) then
    if shells[i] == -2 then
      var list = doll_circle(next, i)
      var name = i
      if len_of(list) > m.verts * 0.025 then
        name = -1
      end
      for o in list then
        shells[o] = name
      end
    end
  end
  if ok then
    return shells
  end
  for i in range(0, m.verts) then
    arm[i] = -1
  end
  for k in [0, 1] then
    if len_of(found[k]) > 0 then
      var inner = []
      for s in range(0, 41) then
        append_list(inner, 9.0)
      end
      for i in found[k] then
        arm[i] = k
        var s = to_int(ys[i] * 40)
        inner[s] = clamp(abs(xs[i]), 0, inner[s])
      end
      var wide = 0.03              # the chest right below the armpit
      for i in range(0, m.verts) then
        var s = to_int(ys[i] * 40)
        if arm[i] < 0 and (xs[i] > 0) == k and s >= high[k] - 2 and s < high[k] then
          wide = clamp(abs(xs[i]), wide, 9)
        end
      end
      caps[k] = wide
      for i in range(0, m.verts) then
        if arm[i] < 0 and (xs[i] > 0) == k then
          var s = to_int(ys[i] * 40)
          if (s >= high[k] and ys[i] < neck and abs(xs[i]) > wide) or (s < high[k] and s > 8 and abs(xs[i]) > inner[s] and lows[i] > 0.2) then
            arm[i] = k
          end
        end
      end
    end
  end
  return shells
end

# ---- where the pieces of a figure are right now ----
class DollBone
  var region = 0
  var c = null                     # its middle
  var m = null                     # its directions: sideways, up towards the piece it hangs on, forward
  var flat = false                 # a box, or else a capsule
  var hx = 0.1                     # half sizes; a capsule: hx is the radius, hy half its whole length
  var hy = 0.1
  var hz = 0.1
  var joint = null                 # the place it hangs on
end
fn doll_spots(d, t, ids) then      # corners of a model in the pose it shows, in the world
  var pose = t.pose
  if pose == null then
    pose = [0, 0, 0.0]
  end
  var a = d.from + clamp(pose[0], 0, d.poses - 1) * d.verts * 16
  var b = d.from + clamp(pose[1], 0, d.poses - 1) * d.verts * 16
  var m = axes(t.rx, t.ry, t.rz)
  var out = []
  for i in ids then
    var v = [0.0, 0.0, 0.0]
    for at in [[a, 1 - pose[2]], [b, pose[2]]] then
      if at[1] > 0 then
        var xy = int_at(offset(d.data, at[0] + i * 16))
        v[0] = v[0] + short_part(xy, false) * at[1]
        v[1] = v[1] + short_part(xy, true) * at[1]
        v[2] = v[2] + short_part(int_at(offset(d.data, at[0] + i * 16 + 4)), false) * at[1]
      end
    end
    var x = v[0] * t.sx / 65534.0
    var y = v[1] * t.sy / 65534.0
    var z = v[2] * t.sz / 65534.0
    append_list(out, [t.x + m[0][0] * x + m[1][0] * y + m[2][0] * z, t.y + m[0][1] * x + m[1][1] * y + m[2][1] * z, t.z + m[0][2] * x + m[1][2] * y + m[2][2] * z])
  end
  return out
end
fn middle_of(list) then
  var s = [0.0, 0.0, 0.0]
  for p in list then
    s = [s[0] + p[0], s[1] + p[1], s[2] + p[2]]
  end
  var n = len_of(list) + 0.0
  return [s[0] / n, s[1] / n, s[2] / n]
end
fn between_points(a, b) then
  return [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
end
fn limp_seen(t) then               # the same for a model with bones, without waking its bones up in the editor
  var ghost = Thing()
  ghost.shape = t.shape
  ghost.x = t.x
  ghost.y = t.y
  ghost.z = t.z
  ghost.rx = t.rx
  ghost.ry = t.ry
  ghost.rz = t.rz
  ghost.sx = t.sx
  ghost.sy = t.sy
  ghost.sz = t.sz
  var out = limp_bones(ghost)
  if out == null then
    return []
  end
  return out
end
fn doll_bones(d, t) then           # a list with a DollBone or null for each of the 11 pieces
  var rings = []
  var ends = []
  for r in range(0, 11) then
    var a = null
    var b = null
    if d.models[r] != null then
      if len_of(d.rings[r]) > 0 then
        a = middle_of(doll_spots(d, t, d.rings[r]))
      end
      if len_of(d.tips[r]) > 0 then
        b = middle_of(doll_spots(d, t, d.tips[r]))
      end
    end
    append_list(rings, a)
    append_list(ends, b)
  end
  var own = axes(t.rx, t.ry, t.rz)
  var out = []
  for r in range(0, 11) then
    if d.models[r] == null then
      append_list(out, null)
      continue
    end
    var spots = doll_spots(d, t, d.some[r])
    var from = rings[r]            # up is towards the joint, for the body and the head away from the legs
    var to = ends[r]
    var side = own[0]
    if r == HIPS then
      from = rings[CHEST]
      to = middle_of(spots)
      if rings[7] != null and rings[9] != null then
        to = middle_of([rings[7], rings[9]])
        side = between_points(rings[7], rings[9])
      end
    elif r == CHEST then
      to = rings[CHEST]
      from = rings[HEAD]
      if rings[3] != null and rings[5] != null then
        side = between_points(rings[3], rings[5])
      end
    elif r == HEAD then
      from = ends[r]
      to = rings[r]
    elif r == 3 or r == 5 or r == 7 or r == 9 then
      to = rings[r + 1]
    end
    if to == null then
      to = middle_of(spots)
    end
    if from == null then
      from = [to[0], to[1] + 0.1, to[2]]
    end
    var up = as_way(between_points(to, from))
    if abs(dot(as_way(side), up)) > 0.95 then
      side = own[2]
    end
    side = across(side, up)
    var m = [side, up, crossed(side, up)]
    # how big it is, seen along these directions
    var lo = [100000.0, 100000.0, 100000.0]
    var hi = [-100000.0, -100000.0, -100000.0]
    var mean = [0.0, 0.0, 0.0]
    var seen = []
    for p in spots then
      var e = between_points(to, p)
      var v = [dot(e, m[0]), dot(e, m[1]), dot(e, m[2])]
      append_list(seen, v)
      for i in [0, 1, 2] then
        lo[i] = clamp(v[i], -100000, lo[i])
        hi[i] = clamp(v[i], hi[i], 100000)
        mean[i] = mean[i] + v[i] / len_of(spots)
      end
    end
    var o = DollBone()
    o.region = r
    o.m = m
    o.joint = rings[r]
    o.hy = clamp((hi[1] - lo[1]) / 2, 0.01, 1000)
    mean[1] = (hi[1] + lo[1]) / 2
    if r == HIPS or r == CHEST then
      o.flat = true
      mean = [(hi[0] + lo[0]) / 2, mean[1], (hi[2] + lo[2]) / 2]
      o.hx = clamp((hi[0] - lo[0]) * 0.42, 0.01, 1000)
      o.hz = clamp((hi[2] - lo[2]) * 0.42, 0.01, 1000)
    else
      var wide = 0.0
      for v in seen then
        wide = wide + ((v[0] - mean[0]) ^ 2 + (v[2] - mean[2]) ^ 2) ^ 0.5 / len_of(seen)
      end
      o.hx = clamp(wide * 1.1, 0.01, o.hy)
      o.hz = o.hx
    end
    o.c = [to[0] + m[0][0] * mean[0] + m[1][0] * mean[1] + m[2][0] * mean[2], to[1] + m[0][1] * mean[0] + m[1][1] * mean[1] + m[2][1] * mean[2], to[2] + m[0][2] * mean[0] + m[1][2] * mean[1] + m[2][2] * mean[2]]
    append_list(out, o)
  end
  return out
end

# ---- going limp ----
class DollWish                     # what the component Ragdoll says, or this when a thing has none
  var when = "it dies"
  var push = 4.0
  var get_up_after = 0.0
  var vanish_after = 10.0
  var weight = 2.0
  var stiff = 8.0
  var split = "auto"
  var neck = 0.0
  var hips = 0.0
  var knees = 0.0
  var rest_move = ""
end
class DollBody                     # what make_rig and add_hull want to know
  var mass = 1.0
  var gravity = 1.0
  var drag = 0.05
  var spin_drag = 1.2
  var stay_upright = false
  var hold_x = false
  var hold_y = false
  var hold_z = false
  var start_asleep = false
  var size = [1.0, 1.0, 1.0]
  var radius = 0.5
  var height = 1.0
  var center = [0.0, 0.0, 0.0]
  var trigger = false
  var grip = 0.8
  var bounce = 0.0
end
class Doll
  var owner = null                 # who lies there, null when it is gone or lives on somewhere else
  var pieces = []
  var clock = 0.0
  var state = "limp"               # then "rising", or "going"
  var wish = null
  var feet = 1.0                   # how high the middle of the owner was above the ground
  var was = null                   # its place when it fell
  var home = null                  # and that of every piece
  var from = null                  # where the pieces lay when it began to get up
  var shift = null
  var cams = []                    # cameras that hung on it stay where they are
end
var dolls = []
var DOLLS_MOST = 12                # shortcut: more than this and the oldest vanishes, one costs about as much as ten boxes while it falls
var hurt_from = null               # [whom, x, y, z]: where the last blow came from, see send()

fn doll_wish(t) then
  var w = part(t, "ragdoll")
  if w == null then
    return DollWish()
  end
  return w
end
fn doll_shown(t) then              # everything one sees of a thing and its children
  var out = []
  for o in branch(t) then
    if o.active and o.visible and not o.gone and has_mesh(o) then
      append_list(out, o)
    end
  end
  return out
end
fn doll_figure(list, wish) then    # the animated or tall model among them
  var best = null
  if wish.split != "children" then
    for t in list then
      if ends_with(t.shape, ".mesh") then
        var m = model_of(t.shape)
        if m.size != null then
          if len_of(m.moves) > 0 or wish.split == "figure" or (t.sy > 1.2 and t.sy > t.sz * 1.8 and t.sy > t.sx * 0.9) then
            if best == null then
              best = t
            elif t.sy > best.sy then
              best = t
            end
          end
        end
      end
    end
  end
  return best
end
fn new_piece(name, shape, like) then
  var t = new_thing(name + " (limp)", shape)             # find must not take a body for somebody who is alive
  t.look = like.look
  t.r = like.r
  t.g = like.g
  t.b = like.b
  t.glow = like.glow
  t.awake = 1
  return t
end
fn piece_body(t, kind, b, mass) then
  b.mass = mass
  make_rig(t, b)
  add_hull(t, kind, b)
  var g = t.rig                    # thin limbs would spin like needles
  var most = clamp(clamp(g.ia, 0, g.ib), 0, g.ic) * 4
  g.ia = clamp(g.ia, 0, most)
  g.ib = clamp(g.ib, 0, most)
  g.ic = clamp(g.ic, 0, most)
  g.skips = []
end
fn bone_piece(o, fig, d, wish) then     # one piece of a model as a thing with a body
  var shape = "empty"
  if d != null then
    shape = d.models[o.region].name
  end
  var t = new_piece(PIECE_NAMES[o.region], shape, fig)
  t.x = o.c[0]
  t.y = o.c[1]
  t.z = o.c[2]
  set_axes(t, o.m)
  var k = clamp(clamp(o.hx, o.hy, 1000), o.hz, 1000) * 2
  t.sx = k
  t.sy = k
  t.sz = k
  # the model as it stands there, seen from this piece
  var own = axes(fig.rx, fig.ry, fig.rz)
  var rel = []
  for v in own then
    append_list(rel, [dot(v, o.m[0]), dot(v, o.m[1]), dot(v, o.m[2])])
  end
  var a = Spot3()
  set_axes(a, rel)
  var e = between_points(o.c, [fig.x, fig.y, fig.z])
  var pose = [0, 0, 0.0]
  if fig.pose != null then
    pose = [fig.pose[0], fig.pose[1], fig.pose[2]]
  end
  append_list(pose, [dot(e, o.m[0]) / k, dot(e, o.m[1]) / k, dot(e, o.m[2]) / k, a.rx, a.ry, a.rz, fig.sx / k, fig.sy / k, fig.sz / k])
  if d != null then
    t.pose = pose
  end
  var b = DollBody()
  if o.flat then
    b.size = [o.hx * 2 / k, o.hy * 2 / k, o.hz * 2 / k]
    piece_body(t, "box_collider", b, wish.weight * PIECE_WEIGHT[o.region])
  else
    b.radius = o.hx / k
    b.height = o.hy * 2 / k
    piece_body(t, "capsule_collider", b, wish.weight * PIECE_WEIGHT[o.region])
  end
  return t
end
class Spot3
  var rx = 0.0
  var ry = 0.0
  var rz = 0.0
end
fn deg(x) then
  return x * PI / 180
end
fn mixed_way(a, x, b, y) then
  return as_way([a[0] * x + b[0] * y, a[1] * x + b[1] * y, a[2] * x + b[2] * y])
end
fn angle_of(a, b) then
  return from_cos(clamp(dot(a, b), -1, 1))
end
fn doll_from_model(fig, wish, all) then
  var bones = limp_bones(fig)      # a model with bones, see limp.arc
  var d = null
  if bones == null then
    d = doll_model(fig.shape, wish.neck, wish.hips, wish.knees, wish.rest_move)
    if d == null then
      return false
    end
    bones = doll_bones(d, fig)
  end
  var got = []
  for o in bones then
    if o == null then
      append_list(got, null)
    else
      append_list(got, bone_piece(o, fig, d, wish))
      append_list(all, got[len_of(got) - 1])
    end
  end
  for r in range(1, 11) then
    var o = bones[r]
    var u = bones[LIMB_OF[r]]
    if o != null and u != null then
      var a = got[r].rig
      var b = got[LIMB_OF[r]].rig
      var down = [0 - o.m[1][0], 0 - o.m[1][1], 0 - o.m[1][2]]
      var body = [0 - u.m[1][0], 0 - u.m[1][1], 0 - u.m[1][2]]
      var ahead_ = [0 - u.m[2][0], 0 - u.m[2][1], 0 - u.m[2][2]]      # figures look along -z
      if r == CHEST or r == HEAD then
        add_ball(a, b, o.joint, o.m[1], o.m[1], deg([25, 32][r == HEAD]), deg([20, 35][r == HEAD]), wish.stiff)
      elif r == 4 or r == 6 or r == 8 or r == 10 then                  # elbows bend forward, knees backward
        var axis = crossed(body, down)
        var bent = angle_of(body, down)
        if bent < 0.25 then
          axis = crossed(body, ahead_)
          if r > 6 then
            axis = [0 - axis[0], 0 - axis[1], 0 - axis[2]]
          end
        end
        add_knee(a, b, o.joint, across(axis, body), -0.05, clamp(bent + 0.1, 2.3, 3), wish.stiff)
      else
        var out = u.m[0]
        if r == 3 or r == 7 then
          out = [0 - out[0], 0 - out[1], 0 - out[2]]
        end
        var rest = as_way([body[0] * 0.75 + ahead_[0] * 0.6 + out[0] * 0.2, body[1] * 0.75 + ahead_[1] * 0.6 + out[1] * 0.2, body[2] * 0.75 + ahead_[2] * 0.6 + out[2] * 0.2])
        var most = 55
        if r < 7 then
          rest = as_way([body[0] * 0.5 + ahead_[0] * 0.5 + out[0] * 0.7, body[1] * 0.5 + ahead_[1] * 0.5 + out[1] * 0.7, body[2] * 0.5 + ahead_[2] * 0.5 + out[2] * 0.7])
          most = 85
        end
        add_ball(a, b, o.joint, down, rest, clamp(angle_of(down, rest) + 0.05, deg(most), 3), deg([25, 40][r < 7]), wish.stiff)
      end
    end
  end
  if d == null then
    limp_figure(fig, bones, got, all)
  end
  return true
end
fn piece_like(t, mass) then        # a copy of a thing with a body
  var o = new_piece(t.name, t.shape, t)
  o.x = t.x
  o.y = t.y
  o.z = t.z
  o.rx = t.rx
  o.ry = t.ry
  o.rz = t.rz
  o.sx = t.sx
  o.sy = t.sy
  o.sz = t.sz
  o.pose = t.pose
  if mass > 0 then
    var kind = "box_collider"
    for s in [["ball", "ball_collider"], ["capsule", "capsule_collider"], ["cylinder", "drum_collider"], ["cone", "cone_collider"]] then
      if s[0] == t.shape then
        kind = s[1]
      end
    end
    piece_body(o, kind, DollBody(), mass)
  end
  return o
end
fn box_near(t, p) then             # the point of a thing's box that is closest to p
  var m = axes(t.rx, t.ry, t.rz)
  var e = between_points([t.x, t.y, t.z], p)
  var out = [t.x, t.y, t.z]
  var half = [abs(t.sx) / 2, abs(t.sy) / 2, abs(t.sz) / 2]
  for i in [0, 1, 2] then
    var k = clamp(dot(e, m[i]), 0 - half[i], half[i])
    for j in [0, 1, 2] then
      out[j] = out[j] + m[i][j] * k
    end
  end
  return out
end
fn volume_of(t) then
  return abs(t.sx * t.sy * t.sz) + 0.000001
end
# A figure that was built from single objects: the biggest one is the body, everything else hangs on what it touches.
# Gives [[thing, null, null, false], [thing, the thing it hangs on, the place, sticks to it], ...]
fn children_plan(list) then
  var root = list[0]
  for t in list then
    if volume_of(t) > volume_of(root) then
      root = t
    end
  end
  var out = [[root, null, null, false]]
  var left = []
  for t in list then
    if t.id != root.id then
      append_list(left, t)
    end
  end
  while len_of(left) > 0 then      # always the one that is closest to what is already there
    var best = 1000000.0
    var new = null
    for t in left then
      for o in out then
        if not o[3] then
          var q = box_near(o[0], [t.x, t.y, t.z])
          var p = box_near(t, q)
          q = box_near(o[0], p)
          var e = between_points(p, q)
          var w = between_points([t.x, t.y, t.z], q)
          var far = dot(e, e) ^ 0.5 + dot(w, w) ^ 0.5 * 0.2
          if far < best then
            best = far
            new = [t, o[0], middle_of([p, q]), volume_of(t) < volume_of(o[0]) * 0.02]      # eyes and buttons stick to what they are on
          end
        end
      end
    end
    append_list(out, new)
    var rest = []
    for t in left then
      if t.id != new[0].id then
        append_list(rest, t)
      end
    end
    left = rest
  end
  return out
end
fn doll_from_children(list, wish, all) then
  var sum = 0.0
  for t in list then
    sum = sum + volume_of(t)
  end
  var made = []                    # [thing, its piece]
  for e in children_plan(list) then
    var who = e[0]
    var new = piece_like(who, [clamp(volume_of(who) / sum, 0.03, 1) * wish.weight, 0][e[3]])
    var on = null
    for m in made then
      if e[1] != null then
        if m[0].id == e[1].id then
          on = m[1]
        end
      end
    end
    if e[3] then
      new.parent = on.id
    elif on != null then
      var way = between_points(e[2], [who.x, who.y, who.z])
      if dot(way, way) < 0.0001 then
        way = new.rig.m[1]
      end
      var above = who.y > e[1].y + abs(e[1].sy) * 0.4            # a head turns less than an arm
      add_ball(new.rig, on.rig, e[2], way, way, deg([65, 35][above]), deg(30), wish.stiff)
    end
    append_list(made, [who, new])
    append_list(all, new)
  end
end
# The thing goes limp. x, y, z: a push in metres per second. Gives the Doll, or null when there is nothing to see of it.
fn doll_start(t, x, y, z) then
  for d in dolls then              # it already lies there
    if d.owner != null then
      if d.owner.id == t.id then
        return d
      end
    end
  end
  link_things()
  var wish = doll_wish(t)
  var list = doll_shown(t)
  if len_of(list) == 0 then
    return null
  end
  var doll = Doll()
  doll.wish = wish
  var under = ray_from(t.x, t.y, t.z, 0, -1, 0, 100, t)
  doll.feet = abs(t.sy) / 2
  if under != null then
    doll.feet = t.y - under.y
  end
  var all = []
  var fig = doll_figure(list, wish)
  if fig != null then
    if not doll_from_model(fig, wish, all) then
      fig = null
    end
  end
  if fig != null then              # what it carries falls down
    for o in list then
      if o.id != fig.id and volume_of(o) > 0.0005 then
        append_list(all, piece_like(o, 0.2))
      end
    end
  elif len_of(list) == 1 then
    append_list(all, piece_like(list[0], wish.weight))
  else
    doll_from_children(list, wish, all)
  end
  # neighbours that already overlap must not push each other apart
  for i in range(0, len_of(all)) then
    var a = all[i]
    if a.rig != null then
      var middle = clamp((a.y - t.y + doll.feet) / (doll.feet * 2 + 0.01), 0, 1)
      a.speed_x = t.speed_x + x * (0.4 + 0.6 * middle)      # the upper half is hit harder, so it falls over
      a.speed_y = t.speed_y + y
      a.speed_z = t.speed_z + z * (0.4 + 0.6 * middle)
      if x == 0 and z == 0 then                             # a nudge, or something round would stay standing
        a.speed_x = a.speed_x + 0.4 * middle
      end
      if a.rig.band == null and a.rig.ia > 0 then
        a.rig.wz = 0 - a.speed_x * 0.6
        a.rig.wx = a.speed_z * 0.6
      end
      for k in range(0, i) then
        var b = all[k]
        if b.rig != null then
          var p = a.hulls[0]
          var q = b.hulls[0]
          if p.x0 < q.x1 + 0.02 and p.x1 > q.x0 - 0.02 and p.y0 < q.y1 + 0.02 and p.y1 > q.y0 - 0.02 and p.z0 < q.z1 + 0.02 and p.z1 > q.z0 - 0.02 then
            append_list(a.rig.skips, b.id)
            append_list(b.rig.skips, a.id)
          end
        end
      end
    end
  end
  doll.pieces = all
  append_list(dolls, doll)
  var many = 0
  for d in dolls then
    many = many + (d.state == "limp")
  end
  if many > DOLLS_MOST then
    for d in dolls then
      if d.state == "limp" then
        doll_go(d)
        break
      end
    end
  end
  link_things()
  return doll
end
fn doll_hide(d, t) then            # the owner rests while its body lies there
  d.owner = t
  d.was = [t.x, t.y, t.z]
  for o in branch(t) then
    if o.shape == "camera" and o.id != t.id then
      append_list(d.cams, [o, o.parent])
      o.parent = 0
    end
  end
  t.active = 0
  link_things()
end
fn doll_still(d) then              # the pieces are only pictures from now on
  for t in d.pieces then
    drop_hulls(t)
    drop_rig(t)
  end
  var left = []
  for j in joints then
    var gone = j[1].gone
    if j[2] != null then
      gone = gone or j[2].gone
    end
    if not gone then
      append_list(left, j)
    end
  end
  joints = left
  left = []
  for b in bands then
    var some = false
    for g in b then
      some = some or not g.gone
    end
    if some then
      append_list(left, b)
    end
  end
  bands = left
  d.clock = 0.0
  d.from = []
  for t in d.pieces then
    append_list(d.from, [t.x, t.y, t.z, axes(t.rx, t.ry, t.rz), t.sx, t.sy, t.sz])
  end
end
fn doll_go(d) then
  doll_still(d)
  d.state = "going"
end
fn doll_rise(d) then
  if d.state != "limp" or d.owner == null then
    return 0
  end
  doll_still(d)
  d.state = "rising"
  var t = d.owner
  var p = d.pieces[0]
  var y = p.y - 0.2 + d.feet
  var under = ray_from(p.x, p.y + 0.1, p.z, 0, -1, 0, 5, t)
  if under != null then
    y = under.y + d.feet
  end
  d.shift = [p.x - d.home[0][0], y - d.was[1], p.z - d.home[0][2]]
end
fn doll_update(dt) then            # once per picture
  if len_of(dolls) == 0 then
    return 0
  end
  var over = false
  for d in dolls then
    d.clock = d.clock + dt
    if d.home == null then         # where everything was when it fell, for getting up
      d.home = []
      for t in d.pieces then
        append_list(d.home, [t.x, t.y, t.z, axes(t.rx, t.ry, t.rz)])
      end
    end
    if d.state == "limp" then
      for t in d.pieces then
        if t.gone then             # fell out of the world
          d.state = "over"
        end
      end
      if d.state == "over" then
        doll_end(d)
      elif d.owner != null and d.wish.get_up_after > 0 and d.clock > d.wish.get_up_after then
        doll_rise(d)
      elif d.wish.vanish_after > 0 and d.clock > d.wish.vanish_after and (d.owner == null or d.wish.get_up_after <= 0) then
        doll_go(d)
      end
    elif d.state == "going" then
      var k = clamp(1 - d.clock / 1.2, 0, 1)
      for i in range(0, len_of(d.pieces)) then      # sinks into the ground and gets smaller
        var t = d.pieces[i]
        var f = d.from[i]
        t.y = f[1] - (1 - k) * 0.3
        t.sx = f[4] * (0.2 + 0.8 * k)
        t.sy = f[5] * (0.2 + 0.8 * k)
        t.sz = f[6] * (0.2 + 0.8 * k)
      end
      if k == 0 then
        d.state = "over"
        doll_end(d)
      end
    elif d.state == "rising" then
      var k = clamp(d.clock / 0.9, 0, 1)
      k = k * k * (3 - 2 * k)
      for i in range(0, len_of(d.pieces)) then
        var t = d.pieces[i]
        var f = d.from[i]
        var h = d.home[i]
        t.x = f[0] + (h[0] + d.shift[0] - f[0]) * k
        t.y = f[1] + (h[1] + d.shift[1] - f[1]) * k
        t.z = f[2] + (h[2] + d.shift[2] - f[2]) * k
        var a = mixed_way(f[3][0], 1 - k, h[3][0], k)
        var b = across([f[3][1][0] * (1 - k) + h[3][1][0] * k, f[3][1][1] * (1 - k) + h[3][1][1] * k, f[3][1][2] * (1 - k) + h[3][1][2] * k], a)
        set_axes(t, [a, b, crossed(a, b)])
      end
      if k == 1 then
        d.state = "over"
        var t = d.owner
        t.x = d.was[0] + d.shift[0]
        t.y = d.was[1] + d.shift[1]
        t.z = d.was[2] + d.shift[2]
        doll_end(d)
        t.active = 1
        for c in d.cams then
          c[0].parent = c[1]
        end
        link_things()
        t.speed_x = 0.0
        t.speed_y = 0.0
        t.speed_z = 0.0
        var life = part(t, "health")
        if life != null then
          if life.dead then
            life.dead = false
            life.points = life.full
          end
        end
        send(t, "up", 0)
      end
    end
    for t in d.pieces then
      limp_follow(t)
    end
    over = over or d.state == "over"
  end
  if over then
    var left = []
    for d in dolls then
      if d.state != "over" then
        append_list(left, d)
      end
    end
    dolls = left
  end
end
fn doll_end(d) then
  for t in d.pieces then
    if not t.gone then
      remove(t)
    end
  end
end

# ---- commands for scripts ----
fn away_from_blow(t) then
  if hurt_from != null then
    if hurt_from[0] == t.id then
      var e = as_way([t.x - hurt_from[1], 0.0, t.z - hurt_from[3]])
      var k = doll_wish(t).push
      return [e[0] * k, k * 0.25, e[2] * k]
    end
  end
  return [0.0, 0.0, 0.0]
end
fn ragdoll(t) then                 # goes limp, pushed away from what hurt it last
  if t == null then
    return null
  end
  var push = away_from_blow(t)
  return ragdoll_push(t, push[0], push[1], push[2])
end
fn ragdoll_push(t, x, y, z) then   # goes limp with a push of your own, in metres per second
  if t == null then
    return null
  end
  var d = doll_start(t, x, y, z)
  if d != null then
    if d.owner == null and not t.gone then
      doll_hide(d, t)
    end
  end
  return d
end
fn is_limp(t) then
  if t == null then
    return false
  end
  for d in dolls then
    if d.owner != null then
      if d.owner.id == t.id then
        return true
      end
    end
  end
  return false
end
fn stand_up(t) then
  if t == null then
    return false
  end
  for d in dolls then
    if d.owner != null then
      if d.owner.id == t.id then
        doll_rise(d)
      end
    end
  end
end
fn leave_body(t) then              # its body stays there, the thing itself lives on: for respawning or when it is removed now
  if t == null then
    return null
  end
  var push = away_from_blow(t)
  return doll_start(t, push[0], push[1], push[2])
end

# ---- what the editor shows of it ----
var doll_seen = ["", null]         # the last figure: it is only worked out again when it has changed
fn ragdoll_lines(t, p) then
  var wish = DollWish()
  wish.split = val_of(p, "split", "auto")
  wish.neck = to_float(val_of(p, "neck", "0"))
  wish.hips = to_float(val_of(p, "hips", "0"))
  wish.knees = to_float(val_of(p, "knees", "0"))
  wish.rest_move = val_of(p, "rest_move", "")
  var list = doll_shown(t)
  var fig = doll_figure(list, wish)
  if fig == null then
    if len_of(list) > 1 then
      for e in children_plan(list) then
        if e[1] != null and not e[3] then
          joint_mark(e[2])
          lines_3d([[e[0].x, e[0].y, e[0].z, e[2][0], e[2][1], e[2][2]], [e[1].x, e[1].y, e[1].z, e[2][0], e[2][1], e[2][2]]])
        end
      end
    end
    return 0
  end
  var pose = ""
  if fig.pose != null then
    pose = to_string([fig.pose[0], fig.pose[1], fig.pose[2]])
  end
  var key = join([fig.shape, to_string(stamp(fig)), pose, to_string([wish.neck, wish.hips, wish.knees]), wish.rest_move], " ")
  if doll_seen[0] != key then
    var d = doll_model(fig.shape, wish.neck, wish.hips, wish.knees, wish.rest_move)
    doll_seen = [key, []]
    if model_of(fig.shape).kit != null then
      doll_seen[1] = limp_seen(fig)
    end
    if d != null then
      doll_seen[1] = doll_bones(d, fig)
    end
  end
  for o in doll_seen[1] then
    if o != null then
      ink([0.55, 0.95, 0.6], 0.9)
      push()
      translate(o.c[0], o.c[1], o.c[2])
      turn_to_axes(o.m)
      if o.flat then
        edges_of(o.hx, o.hy, o.hz)
      else
        var s = o.hy - o.hx
        hoop(1, o.hx, 0, s, 0, 0, 360)
        hoop(1, o.hx, 0, 0 - s, 0, 0, 360)
        hoop(0, o.hx, 0, s, 0, 0, 180)
        hoop(0, o.hx, 0, 0 - s, 0, 180, 360)
        hoop(2, o.hx, 0, s, 0, 0, 180)
        hoop(2, o.hx, 0, 0 - s, 0, 180, 360)
        lines_3d([[o.hx, s, 0, o.hx, 0 - s, 0], [0 - o.hx, s, 0, 0 - o.hx, 0 - s, 0], [0, s, o.hx, 0, 0 - s, o.hx], [0, s, 0 - o.hx, 0, 0 - s, 0 - o.hx]])
      end
      pop()
      if o.joint != null and o.region > 0 then
        joint_mark(o.joint)
      end
    end
  end
end
fn turn_to_axes(m) then
  var a = Spot3()
  set_axes(a, m)
  rotate(a.ry, 0, 1, 0)
  rotate(a.rx, 1, 0, 0)
  rotate(a.rz, 0, 0, 1)
end
fn edges_of(a, b, c) then
  for s in [-1, 1] then
    lines_3d([[0 - a, s * b, c, a, s * b, c], [0 - a, s * b, 0 - c, a, s * b, 0 - c], [s * a, 0 - b, c, s * a, b, c], [s * a, 0 - b, 0 - c, s * a, b, 0 - c], [a, s * b, 0 - c, a, s * b, c], [0 - a, s * b, 0 - c, 0 - a, s * b, c]])
  end
end
fn joint_mark(p) then
  ink([1, 0.8, 0.25], 1)
  for k in [0, 1, 2] then
    hoop(k, 0.035, p[0], p[1], p[2], 0, 360)
  end
end
fn joint_lines(t, p) then          # the cone in which a Character Joint lets it swing
  var at = own_spot(t, read_numbers(val_of(p, "point", "0,0.5,0")))
  joint_mark(at)
  var way = between_points(at, [t.x, t.y, t.z])
  var long = dot(way, way) ^ 0.5
  if long < 0.01 then
    way = axes(t.rx, t.ry, t.rz)[1]
    long = 0.5
  end
  var a = deg(clamp(to_float(val_of(p, "swing", "45")), 0, 175))
  var up = as_way(way)
  var side = across([1.0, 0.0, 0.0], up)
  var r = sin(a) * long
  var h = cos(a) * long
  push()
  translate(at[0], at[1], at[2])
  turn_to_axes([side, up, crossed(side, up)])
  ink([1, 0.8, 0.25], 0.8)
  hoop(1, r, 0, h, 0, 0, 360)
  lines_3d([[0, 0, 0, r, h, 0], [0, 0, 0, 0 - r, h, 0], [0, 0, 0, 0, h, r], [0, 0, 0, 0, h, 0 - r]])
  pop()
end
fn own_spot(t, p) then
  var m = axes(t.rx, t.ry, t.rz)
  var v = [p[0] * t.sx, p[1] * t.sy, p[2] * t.sz]
  var out = [t.x, t.y, t.z]
  for i in [0, 1, 2] then
    for j in [0, 1, 2] then
      out[j] = out[j] + m[i][j] * v[i]
    end
  end
  return out
end
