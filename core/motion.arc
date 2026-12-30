# Animations made in Arcade: clips with keys, blending, and the states of an Animator.
# A clip never says where something is, only how far it is from where it was built. So one clip fits every copy.
# Needs scene.arc. Whoever imports this has it already: Arc would run it a second time and forget the settings.

# ---- a clip and its file ----
class Clip
  var name = ""
  var long = 1.0                   # seconds
  var mode = "once"                # once, loop, back (there and back again)
  var tracks = []
  var events = []                  # [time, signal, value, object, chosen], object "" = the one that is animated
end
class Track
  var path = ""                    # which object: "" is the animated one, "Arm|Hand" its child's child
  var prop = "x"
  var keys = []                    # [time, value, ease, slope before, slope after, chosen in the editor]
end
var MODES = [["once", "Once"], ["loop", "Loop"], ["back", "There and Back"]]
var EASES = [["smooth", "Smooth"], ["line", "Straight"], ["hold", "Jump"], ["free", "Free Curve"], ["in", "Slow Start"], ["out", "Slow End"], ["back", "Swing Over"], ["bounce", "Bounce"], ["elastic", "Rubber Band"]]
# the ones that shift, turn and grow: 0 to 8 in the list of a MotionPart
var POSES = ["x", "y", "z", "rx", "ry", "rz", "sx", "sy", "sz"]
fn pose_index(prop) then
  for i in range(0, 9) then
    if POSES[i] == prop then
      return i
    end
  end
  return -1
end
fn clip_path(name) then
  return asset_file("animations", name + ".anim")
end
fn clip_text(c) then
  var out = ["clip\t" + num(c.long) + "\t" + c.mode]
  for t in c.tracks then
    append_list(out, "track\t" + t.path + "\t" + t.prop)
    for k in t.keys then
      var line = "key\t" + num(k[0]) + "\t" + num(k[1]) + "\t" + k[2]
      if k[2] == "free" then
        line = line + "\t" + num(k[3]) + "\t" + num(k[4])
      end
      append_list(out, line)
    end
  end
  for e in c.events then
    append_list(out, "event\t" + num(e[0]) + "\t" + pack(e[1]) + "\t" + pack(e[2]) + "\t" + pack(e[3]))
  end
  return join(out, "\n") + "\n"
end
fn clip_from(name, words) then
  var c = Clip()
  c.name = name
  c.tracks = []
  c.events = []
  for line in split_string(words, "\n") then
    var w = split_string(line, "\t")
    if w[0] == "clip" and len_of(w) > 2 then
      c.long = clamp(to_float(w[1]), 0.05, 3600)
      c.mode = trim(w[2])
    elif w[0] == "track" and len_of(w) > 2 then
      var t = Track()
      t.path = w[1]
      t.prop = trim(w[2])
      t.keys = []
      append_list(c.tracks, t)
    elif w[0] == "key" and len_of(w) > 3 and len_of(c.tracks) > 0 then
      var k = [to_float(w[1]), to_float(w[2]), trim(w[3]), 0.0, 0.0, 0]
      if len_of(w) > 5 then
        k[3] = to_float(w[4])
        k[4] = to_float(w[5])
      end
      append_list(c.tracks[len_of(c.tracks) - 1].keys, k)
    elif w[0] == "event" and len_of(w) > 4 then
      append_list(c.events, [to_float(w[1]), unpack(w[2]), unpack(w[3]), unpack(trim(w[4])), 0])
    end
  end
  for t in c.tracks then
    sort_keys(t)
  end
  return c
end
fn sort_keys(t) then             # by time
  for i in range(1, len_of(t.keys)) then
    var k = i
    while k > 0 then
      if t.keys[k - 1][0] <= t.keys[k][0] then
        break
      end
      var swap = t.keys[k]
      t.keys[k] = t.keys[k - 1]
      t.keys[k - 1] = swap
      k = k - 1
    end
  end
end
var clip_shelf = []              # clips that were read already
fn clip_of(name) then            # null when there is none
  for c in clip_shelf then
    if c.name == name then
      return c
    end
  end
  if name == "" or not exists(clip_path(name)) then
    return null
  end
  var c = clip_from(name, read_text(clip_path(name)))
  append_list(clip_shelf, c)
  return c
end

# ---- the way from one key to the next ----
# How steep the curve is at a smooth key: never beyond its neighbours, flat at the ends and on every peak.
fn slope_at(keys, i, side) then            # side 3 = arriving, 4 = leaving
  if keys[i][2] == "free" then
    return keys[i][side]
  end
  if i == 0 or i == len_of(keys) - 1 then
    return 0.0
  end
  var a = keys[i - 1]
  var b = keys[i]
  var c = keys[i + 1]
  var up = (b[1] - a[1]) / (b[0] - a[0] + 0.00001)
  var on = (c[1] - b[1]) / (c[0] - b[0] + 0.00001)
  if up * on <= 0 then
    return 0.0
  end
  var most = clamp(abs(up), 0, abs(on)) * 3
  return clamp((c[1] - a[1]) / (c[0] - a[0] + 0.00001), 0 - most, most)
end
fn ease(kind, p) then            # p from 0 to 1, gives 0 at the start and 1 at the end
  if kind == "smooth" then
    return p * p * (3 - 2 * p)
  elif kind == "hold" then
    return 0 + (p >= 1)
  elif kind == "in" then
    return p * p * p
  elif kind == "out" then
    return 1 - (1 - p) ^ 3
  elif kind == "back" then
    return 1 + 2.70158 * (p - 1) ^ 3 + 1.70158 * (p - 1) ^ 2
  elif kind == "bounce" then
    if p < 0.3636 then
      return 7.5625 * p * p
    elif p < 0.7273 then
      return 7.5625 * (p - 0.54545) ^ 2 + 0.75
    elif p < 0.9091 then
      return 7.5625 * (p - 0.81818) ^ 2 + 0.9375
    end
    return clamp(7.5625 * (p - 0.95455) ^ 2 + 0.984375, 0, 1)
  elif kind == "elastic" then
    if p <= 0 or p >= 1 then
      return p + 0.0
    end
    return 1 - (1 - p) ^ 3 * cos(p * 6 * PI) * (1 - p * 0.3)
  end
  return p + 0.0
end
fn value_at(track, at) then
  var keys = track.keys
  var n = len_of(keys)
  if at <= keys[0][0] then
    return keys[0][1]
  end
  if at >= keys[n - 1][0] then
    return keys[n - 1][1]
  end
  var i = 0
  while keys[i + 1][0] <= at then
    i = i + 1
  end
  var a = keys[i]
  var b = keys[i + 1]
  var long = b[0] - a[0]
  var p = (at - a[0]) / long
  if a[2] == "smooth" or a[2] == "free" then
    var s = slope_at(keys, i, 4) * long
    var e = slope_at(keys, i + 1, 3) * long
    var q = p * p
    var c = q * p
    return a[1] * (2 * c - 3 * q + 1) + s * (c - 2 * q + p) + b[1] * (3 * q - 2 * c) + e * (c - q)
  end
  return a[1] + (b[1] - a[1]) * ease(a[2], p)
end
# From the time since the start to the place in the clip.
fn clip_time(c, at) then
  if c.mode == "once" then
    return clamp(at, 0, c.long)
  end
  var round = c.long * (1 + (c.mode == "back"))
  at = at - floor(at / round) * round
  if at > c.long then
    return round - at
  end
  return at
end

# ---- one animated family ----
class MotionPart
  var thing = null
  var over = null                  # its parent, or null
  var path = ""
  var spot = [0, 0, 0]             # where it was built: from the parent, in parts of the parent's size
  var turn = [0, 0, 0]             # and how it was turned, as seen from the parent
  var dirs = null                  # the same as three directions
  var size = [1, 1, 1]
  var over_size = [1, 1, 1]        # the parent's size at that time
  var vals = [0, 0, 0, 0, 0, 0, 1, 1, 1]
  var was = null                   # the values a blend starts from
  var uses = [0, 0, 0]             # moves, turns, grows
  var wrote = null                 # what was set last, to notice when someone else moves it
  var frees = []                   # everything else: [prop, value when at rest, value, value before the blend]
end
class Motion
  var root = null
  var clip = null
  var at = 0.0                     # seconds since the clip began
  var speed = 1.0
  var on = true
  var done = false
  var fade = 0.0                   # seconds the blend takes
  var fade_at = 0.0
  var parts = []
  var fresh = true                 # the first moment of a clip has not been seen yet
end
fn path_step(t) then             # its name, and its number when a sister has the same one
  return pack(t.name)
end
fn kid_named(t, step) then
  var n = 1
  var name = step
  if find_in(step, "%#") >= 0 then
    var w = split_string(step, "%#")
    name = w[0]
    n = to_int(w[1])
  end
  for k in t.kids then
    if path_step(k) == name then
      n = n - 1
      if n == 0 then
        return k
      end
    end
  end
  return null
end
fn path_thing(root, path) then
  var t = root
  if path != "" then
    for step in split_string(path, "|") then
      if t != null then
        t = kid_named(t, step)
      end
    end
  end
  return t
end
fn path_of(root, t) then         # null when it does not belong to root
  var steps = ""
  while t.id != root.id then
    var over = thing_by_id(t.parent)
    if over == null then
      return null
    end
    var n = 0
    for k in over.kids then
      if k.name == t.name then
        n = n + 1
        if k.id == t.id then
          break
        end
      end
    end
    var step = path_step(t)
    if n > 1 then
      step = step + "%#" + to_string(n)
    end
    if steps != "" then
      step = step + "|"
    end
    steps = step + steps
    t = over
  end
  return steps
end
fn new_motion(root) then
  var m = Motion()
  m.root = root
  m.parts = []
  motion_part(m, "")
  return m
end
fn motion_part(m, path) then
  for p in m.parts then
    if p.path == path then
      return p
    end
  end
  var t = path_thing(m.root, path)
  if t == null then
    return null                    # renamed or removed: the rest plays on
  end
  var p = MotionPart()
  p.thing = t
  p.path = path
  p.vals = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0]
  p.uses = [0, 0, 0]
  p.frees = []
  if t.parent != 0 then
    p.over = thing_by_id(t.parent)
  end
  take_home(p)
  # parents first
  var depth = len_of(split_string(path, "|"))
  var out = []
  var placed = false
  for o in m.parts then
    if not placed and path != "" and o.path != "" then
      if len_of(split_string(o.path, "|")) > depth then
        append_list(out, p)
        placed = true
      end
    end
    append_list(out, o)
  end
  if not placed then
    append_list(out, p)
  end
  m.parts = out
  return p
end
# Remembers how a part stands now as the place it was built in.
fn take_home(p) then
  var t = p.thing
  p.size = [t.sx, t.sy, t.sz]
  if p.over == null then
    p.spot = [t.x, t.y, t.z]
    p.turn = [t.rx, t.ry, t.rz]
    p.dirs = axes(t.rx, t.ry, t.rz)
    p.wrote = [t.x, t.y, t.z, t.rx, t.ry, t.rz]
    return 0
  end
  var o = placement(p.over)
  var a = axes(o[3], o[4], o[5])
  p.over_size = [o[6], o[7], o[8]]
  var rel = [t.x - o[0], t.y - o[1], t.z - o[2]]
  p.spot = []
  for i in [0, 1, 2] then
    append_list(p.spot, dot(rel, a[i]) / (o[6 + i] + 0.0))
  end
  p.turn = angles_for(a, t)
  p.dirs = axes(p.turn[0], p.turn[1], p.turn[2])
end
var angle_box = Thing()
fn angles_for(a, t) then          # the angles of a thing as its parent sees them
  var rows = []
  for v in axes(t.rx, t.ry, t.rz) then
    append_list(rows, [dot(v, a[0]), dot(v, a[1]), dot(v, a[2])])
  end
  set_axes(angle_box, rows)
  return [angle_box.rx, angle_box.ry, angle_box.rz]
end
# Puts a part where its values say. The parents have been placed before.
fn pose_part(p) then
  var t = p.thing
  var v = p.vals
  var u = p.uses
  if u[0] + u[1] + u[2] == 0 then
    return 0
  end
  if p.over == null then
    if u[0] then
      if t.x != p.wrote[0] or t.y != p.wrote[1] or t.z != p.wrote[2] then      # someone else moved it
        p.spot = [p.spot[0] + t.x - p.wrote[0], p.spot[1] + t.y - p.wrote[1], p.spot[2] + t.z - p.wrote[2]]
      end
      var d = p.dirs
      t.x = p.spot[0] + d[0][0] * v[0] + d[1][0] * v[1] + d[2][0] * v[2]
      t.y = p.spot[1] + d[0][1] * v[0] + d[1][1] * v[1] + d[2][1] * v[2]
      t.z = p.spot[2] + d[0][2] * v[0] + d[1][2] * v[1] + d[2][2] * v[2]
    end
    if u[1] then
      if t.rx != p.wrote[3] or t.ry != p.wrote[4] or t.rz != p.wrote[5] then
        p.turn = [p.turn[0] + t.rx - p.wrote[3], p.turn[1] + t.ry - p.wrote[4], p.turn[2] + t.rz - p.wrote[5]]
        p.dirs = axes(p.turn[0], p.turn[1], p.turn[2])
      end
      t.rx = p.turn[0] + v[3]
      t.ry = p.turn[1] + v[4]
      t.rz = p.turn[2] + v[5]
    end
    p.wrote = [t.x, t.y, t.z, t.rx, t.ry, t.rz]
    if u[2] then
      t.sx = p.size[0] * v[6]
      t.sy = p.size[1] * v[7]
      t.sz = p.size[2] * v[8]
    end
  else
    var o = placement(p.over)
    var a = axes(o[3], o[4], o[5])
    var grown = [o[6] / (p.over_size[0] + 0.0), o[7] / (p.over_size[1] + 0.0), o[8] / (p.over_size[2] + 0.0)]
    if u[0] then
      var d = p.dirs
      var at = [o[0], o[1], o[2]]
      for i in [0, 1, 2] then
        var far = p.spot[i] * o[6 + i] + (d[0][i] * v[0] + d[1][i] * v[1] + d[2][i] * v[2]) * grown[i]
        at[0] = at[0] + a[i][0] * far
        at[1] = at[1] + a[i][1] * far
        at[2] = at[2] + a[i][2] * far
      end
      t.x = at[0]
      t.y = at[1]
      t.z = at[2]
    end
    if u[1] then
      var rows = []
      for q in axes(p.turn[0] + v[3], p.turn[1] + v[4], p.turn[2] + v[5]) then
        append_list(rows, [q[0] * a[0][0] + q[1] * a[1][0] + q[2] * a[2][0], q[0] * a[0][1] + q[1] * a[1][1] + q[2] * a[2][1], q[0] * a[0][2] + q[1] * a[1][2] + q[2] * a[2][2]])
      end
      set_axes(t, rows)
    end
    if u[2] then
      t.sx = p.size[0] * grown[0] * v[6]
      t.sy = p.size[1] * grown[1] * v[7]
      t.sz = p.size[2] * grown[2] * v[8]
    end
  end
  follow(t)
end
# The opposite: which values would put it where it stands now?
fn read_pose(p) then
  var t = p.thing
  var out = []
  var d = p.dirs
  if p.over == null then
    var rel = [t.x - p.spot[0], t.y - p.spot[1], t.z - p.spot[2]]
    for i in [0, 1, 2] then
      append_list(out, dot(rel, d[i]))
    end
    return with_all(out, [t.rx - p.turn[0], t.ry - p.turn[1], t.rz - p.turn[2], t.sx / p.size[0], t.sy / p.size[1], t.sz / p.size[2]])
  end
  var o = placement(p.over)
  var a = axes(o[3], o[4], o[5])
  var rel = [t.x - o[0], t.y - o[1], t.z - o[2]]
  var local = []
  var grown = []
  for i in [0, 1, 2] then
    append_list(grown, o[6 + i] / (p.over_size[i] + 0.0))
    append_list(local, (dot(rel, a[i]) - p.spot[i] * o[6 + i]) / grown[i])
  end
  for i in [0, 1, 2] then
    append_list(out, dot(local, d[i]))
  end
  var turned = angles_for(a, t)
  for i in [0, 1, 2] then
    append_list(out, near_angle(turned[i] - p.turn[i], p.vals[3 + i]))
  end
  return with_all(out, [t.sx / p.size[0] / grown[0], t.sy / p.size[1] / grown[1], t.sz / p.size[2] / grown[2]])
end
fn near_angle(a, to) then        # the same direction, less than half a round away from another angle
  return a - floor((a - to) / 360.0 + 0.5) * 360
end

# ---- colours, switches and the values of components ----
var MOTION_LIVE = false          # true in a game: only there components are awake
fn free_now(t, prop) then        # null when only a running component would know
  if prop == "r" then
    return t.r
  elif prop == "g" then
    return t.g
  elif prop == "b" then
    return t.b
  elif prop == "glow" then
    return t.glow
  elif prop == "active" then
    return t.active
  elif prop == "sx" then           # lamps and cameras keep other things in their size
    return t.sx
  elif prop == "sy" then
    return t.sy
  elif prop == "sz" then
    return t.sz
  end
  return null
end
fn set_free(p, prop, v) then
  var t = p.thing
  if prop == "r" then
    t.r = clamp(v, 0, 1)
  elif prop == "g" then
    t.g = clamp(v, 0, 1)
  elif prop == "b" then
    t.b = clamp(v, 0, 1)
  elif prop == "glow" then
    t.glow = clamp(v, 0, 1)
  elif prop == "active" then
    t.active = 0 + (v > 0.5)
  elif prop == "sx" then
    t.sx = v
  elif prop == "sy" then
    t.sy = v
  elif prop == "sz" then
    t.sz = v
  elif MOTION_LIVE then
    # part:flicker:strength:n    n number, b switch, 0 1 2 one of three numbers
    var w = split_string(prop, ":")
    var c = part_of(t, w[1])
    if c == null then
      return 0
    end
    if c.brain == null then
      return 0
    end
    if w[3] == "b" then
      set_var(w[1], c.brain, w[2], ["false", "true"][v > 0.5])
    elif w[3] == "n" then
      set_var(w[1], c.brain, w[2], num(v))
    elif w[3] == "2" then            # the third one sets all three
      var three = []
      for f in p.frees then
        if cut(f[0], 0, len_of(prop) - 1) == cut(prop, 0, len_of(prop) - 1) then
          append_list(three, num(f[2]))
        end
      end
      if len_of(three) == 3 then
        set_var(w[1], c.brain, w[2], join(three, ","))
      end
    end
  else
    preview_value(p, split_string(prop, ":"), v)       # in timeline.arc
  end
end

# ---- playing ----
fn free_of(p, prop, first) then
  for f in p.frees then
    if f[0] == prop then
      return f
    end
  end
  var rest = free_now(p.thing, prop)
  if rest == null then
    rest = first
  end
  var f = [prop, rest, rest, rest]
  append_list(p.frees, f)
  return f
end
# Sets everything to a moment of the clip. A clip that does not mention something leaves it as it was built.
fn pose_motion(m, at) then
  for p in m.parts then
    p.vals = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, 1.0, 1.0]
    for f in p.frees then
      f[2] = f[1]
    end
  end
  if m.clip != null then
    for t in m.clip.tracks then
      if len_of(t.keys) > 0 then
        var p = motion_part(m, t.path)
        if p != null then
          if not p.thing.gone then
            var i = pose_index(t.prop)
            var v = value_at(t, at)
            if i >= 0 and not (i > 5 and is_marker(p.thing)) then
              p.vals[i] = v
              p.uses[to_int(i / 3)] = 1
            else
              free_of(p, t.prop, t.keys[0][1])[2] = v
            end
          end
        end
      end
    end
  end
  if m.fade_at < m.fade then
    var k = ease("smooth", m.fade_at / m.fade)
    for p in m.parts then
      if p.was != null then
        for i in range(0, 9) then
          p.vals[i] = p.was[i] + (p.vals[i] - p.was[i]) * k
        end
      end
      for f in p.frees then
        f[2] = f[3] + (f[2] - f[3]) * k
      end
    end
  end
  for p in m.parts then
    if not p.thing.gone then
      pose_part(p)
      for f in p.frees then
        set_free(p, f[0], f[2])
      end
    end
  end
end
fn start_clip(m, name, blend) then       # 1 when there is such a clip
  var c = clip_of(name)
  if c == null then
    return 0
  end
  blend_to(m, c, blend)
  return 1
end
fn blend_to(m, c, blend) then
  for p in m.parts then
    p.was = copy_list(p.vals)
    for f in p.frees then
      f[3] = f[2]
    end
  end
  m.clip = c
  m.at = 0.0
  m.on = true
  m.done = false
  m.fresh = true
  m.fade = blend + 0.0
  m.fade_at = 0.0
end
fn step_motion(m, dt) then
  if m.clip == null or not m.on or dt == 0 then
    return 0
  end
  var c = m.clip
  var from = m.at
  m.at = m.at + dt * m.speed
  m.fade_at = m.fade_at + dt
  if c.mode == "once" then
    if m.at >= c.long or m.at <= 0 then
      m.at = clamp(m.at, 0, c.long)
      if m.fade_at >= m.fade then
        m.on = false
      end
      m.done = true
    end
  end
  pose_motion(m, clip_time(c, m.at))
  if len_of(c.events) > 0 then
    ring_events(m, from, m.at)
  end
  m.fresh = false
end
fn ring_events(m, from, to) then
  var c = m.clip
  for e in copy_list(c.events) then
    var times = [e[0]]
    var round = c.long + 0.0
    if c.mode == "back" then
      times = [e[0], 2 * c.long - e[0]]
      round = c.long * 2.0
    end
    for at in times then
      var hit = false
      if c.mode == "once" then
        hit = (from < at and to >= at) or (from > at and to <= at) or (m.fresh and at == from)
      elif to > from then
        var next = at + (floor((from - at) / round) + 1) * round       # the first time after from
        hit = next <= to or (m.fresh and at == 0)
      end
      if hit then
        if e[3] == "" then
          send(m.root, e[1], e[2])
        else
          send_to(e[3], e[1], e[2])
        end
      end
    end
  end
end

# ---- the states of an Animator ----
# Params: [name, kind, value]. Kinds: number, switch, signal, and the measured ones speed, rising, ground.
class States
  var name = ""
  var params = []
  var states = []                  # [name, clip or movement, speed, x, y] and maybe a mix, see mix_of
  var ways = []                    # [from, to, blend, wait for the end, conditions], from "*" = any state
  var first = ""
  var any = [40.0, 220.0]          # where the box Any State is drawn
end
var PARAM_KINDS = [["number", "Number"], ["switch", "Switch"], ["signal", "Signal"], ["speed", "Speed over Ground (measured)"], ["ahead", "Speed Ahead (measured)"], ["aside", "Speed to the Right (measured)"], ["rising", "Speed Upwards (measured)"], ["ground", "On Ground (measured)"]]
var STATE_OPS = [[">", "more than"], ["<", "less than"], ["on", "is on"], ["off", "is off"]]
fn states_path(name) then
  return asset_file("animations", name + ".states")
end
fn states_text(s) then
  var out = ["first\t" + s.first, "any\t" + num(s.any[0]) + "\t" + num(s.any[1])]
  for p in s.params then
    append_list(out, "param\t" + p[0] + "\t" + p[1] + "\t" + num(p[2]))
  end
  for a in s.states then
    append_list(out, "state\t" + a[0] + "\t" + a[1] + "\t" + num(a[2]) + "\t" + num(a[3]) + "\t" + num(a[4]))
    var mix = mix_of(a)
    if mix != null then
      var line = "mix\t" + mix[0] + "\t" + mix[1]
      for m in mix[2] then
        line = line + "\t" + m[0] + ":" + num(m[1]) + ":" + num(m[2])
      end
      append_list(out, line)
    end
  end
  for w in s.ways then
    var line = "way\t" + w[0] + "\t" + w[1] + "\t" + num(w[2]) + "\t" + to_string(0 + (w[3] == 1))
    for c in w[4] then
      line = line + "\t" + c[0] + " " + c[1] + " " + num(c[2])
    end
    append_list(out, line)
  end
  return join(out, "\n") + "\n"
end
fn states_from(name, words) then
  var s = States()
  s.name = name
  s.params = []
  s.states = []
  s.ways = []
  s.any = [40.0, 220.0]
  for line in split_string(words, "\n") then
    var w = split_string(line, "\t")
    if w[0] == "first" and len_of(w) > 1 then
      s.first = w[1]
    elif w[0] == "any" and len_of(w) > 2 then
      s.any = [to_float(w[1]), to_float(w[2])]
    elif w[0] == "param" and len_of(w) > 3 then
      append_list(s.params, [w[1], w[2], to_float(w[3])])
    elif w[0] == "state" and len_of(w) > 5 then
      append_list(s.states, [w[1], w[2], to_float(w[3]), to_float(w[4]), to_float(w[5])])
    elif w[0] == "mix" and len_of(w) > 2 and len_of(s.states) > 0 then
      var mix = [w[1], w[2], []]
      for i in range(3, len_of(w)) then
        var m = split_string(w[i], ":")
        if len_of(m) == 3 then
          append_list(mix[2], [m[0], file_number(m[1]), file_number(m[2])])
        end
      end
      set_mix(s.states[len_of(s.states) - 1], mix)
    elif w[0] == "way" and len_of(w) > 4 then
      var conds = []
      for i in range(5, len_of(w)) then
        var c = split_string(w[i], " ")
        if len_of(c) == 3 then
          append_list(conds, [c[0], c[1], to_float(c[2])])
        end
      end
      append_list(s.ways, [w[1], w[2], to_float(w[3]), to_int(file_number(w[4])), conds])
    end
  end
  return s
end
# A state can play several movements of a model with bones at once: [param, second param or "", [[movement, at, at], ...]].
# The closer the params are to where a movement stands, the more of it one sees: stand at 0, walk at 1.5, run at 4.
fn mix_of(state) then
  if len_of(state) > 5 then
    return state[5]
  end
  return null
end
fn set_mix(state, mix) then
  if len_of(state) > 5 then
    state[5] = mix
  else
    append_list(state, mix)
  end
end
fn mix_shares(list, x, y) then   # [movement, how much, movement, how much, ...], together 1
  var much = []
  var all = 0.0
  for a in list then
    var k = 1.0
    for b in list then
      var dx = b[1] - a[1]
      var dy = b[2] - a[2]
      var far = dx * dx + dy * dy
      if far > 0 then
        k = clamp(1 - ((x - a[1]) * dx + (y - a[2]) * dy) / far, 0, k)
      end
    end
    append_list(much, k)
    all = all + k
  end
  var out = []
  for i in range(0, len_of(list)) then
    append_list(out, list[i][0])
    append_list(out, much[i] / clamp(all, 0.0001, 1000))
  end
  return out
end
fn state_named(s, name) then
  for a in s.states then
    if a[0] == name then
      return a
    end
  end
  return null
end
fn param_named(s, name) then
  for p in s.params then
    if p[0] == name then
      return p
    end
  end
  return null
end

# ---- only in a game ----
var motions = []
fn motion_for(t) then            # the one place that moves this object
  if t.motion == null then
    t.motion = new_motion(t)
    append_list(motions, t.motion)
  end
  return t.motion
end
# Commands for scripts. play_clip can be called every frame: a clip that is running goes on.
fn play_clip(t, name) then
  var m = motion_for(t)
  if m.clip != null then
    if m.clip.name == name and m.on and m.speed > 0 then
      return 1
    end
  end
  if not start_clip(m, name, 0.15) then
    print("Animation not found: " + name)
    return 0
  end
  m.speed = abs(m.speed)
  return 1
end
fn play_back(t) then             # the clip runs backwards from where it is
  var m = motion_for(t)
  m.speed = 0 - abs(m.speed)
  m.on = true
  m.done = false
end
fn stop_clip(t) then
  motion_for(t).on = false
end
fn clip_done(t) then             # a clip that plays once has reached its end
  return motion_for(t).done
end
fn move_motions(dt) then
  if len_of(motions) > 0 then
    var left = false
    for m in motions then
      if m.root.gone then
        left = true
      else
        step_motion(m, dt)
      end
    end
    if left then
      var keep = []
      for m in motions then
        if not m.root.gone then
          append_list(keep, m)
        end
      end
      motions = keep
    end
  end
  if len_of(glides) > 0 then
    move_glides(dt)
  end
end
# Takes one number of an object softly to a goal: glide(me, "y", 3, 0.5, "bounce")
var glides = []                  # [thing, number, from, to, seconds, ease, seconds passed]
fn glide(t, prop, goal, secs, kind) then
  var from = glide_now(t, prop)
  if from == null then
    print("glide knows x y z rx ry rz sx sy sz r g b and glow, not " + prop)
    return 0
  end
  var kept = []
  for g in glides then           # a new one takes over
    if not (same(g[0], t) and g[1] == prop) then
      append_list(kept, g)
    end
  end
  append_list(kept, [t, prop, from + 0.0, goal, clamp(secs, 0.001, 100000), kind, 0.0])
  glides = kept
end
fn glide_now(t, prop) then
  if prop == "x" then
    return t.x
  elif prop == "y" then
    return t.y
  elif prop == "z" then
    return t.z
  elif prop == "rx" then
    return t.rx
  elif prop == "ry" then
    return t.ry
  elif prop == "rz" then
    return t.rz
  end
  return free_now(t, prop)
end
fn move_glides(dt) then
  var left = []
  for g in glides then
    var t = g[0]
    if not t.gone then
      g[6] = g[6] + dt
      var v = g[2] + (g[3] - g[2]) * ease(g[5], clamp(g[6] / g[4], 0, 1))
      if g[1] == "x" then
        t.x = v
      elif g[1] == "y" then
        t.y = v
      elif g[1] == "z" then
        t.z = v
      elif g[1] == "rx" then
        t.rx = v
      elif g[1] == "ry" then
        t.ry = v
      elif g[1] == "rz" then
        t.rz = v
      else
        glide_box.thing = t
        set_free(glide_box, g[1], v)
      end
      if g[6] < g[4] then
        append_list(left, g)
      end
    end
  end
  glides = left
end
var glide_box = MotionPart()

class Puppet                     # an Animator at work
  var plan = null                  # its States, a copy: every object has its own params
  var me = null
  var state = null
  var since = 0.0
  var long = 0.0                   # seconds until the state has played once
  var model = null                 # the one with movements from Blender
  var before = null
end
fn new_puppet(me, name) then
  if name == "" or not exists(states_path(name)) then
    return null
  end
  var u = Puppet()
  u.me = me
  u.plan = states_from(name, read_text(states_path(name)))
  for b in branch(me) then
    if u.model == null and ends_with(b.shape, ".mesh") then
      if len_of(model_of(b.shape).moves) > 0 then
        u.model = b
      end
    end
  end
  var first = state_named(u.plan, u.plan.first)
  if first == null and len_of(u.plan.states) > 0 then
    first = u.plan.states[0]
  end
  if first != null then
    enter_state(u, first, 0.0)
  end
  return u
end
fn enter_state(u, state, blend) then
  u.state = state
  u.since = 0.0
  u.long = 0.0
  var m = motion_for(u.me)
  var c = clip_of(state[1])
  if c != null then
    u.long = c.long / clamp(abs(state[2]), 0.001, 1000)
  else
    c = Clip()                     # nothing moves, so everything glides back to how it was built
    c.mode = "loop"
    c.tracks = []
    c.events = []
    if u.model != null then
      animate_soft(u.model, blend)
      var plays = state[1]
      var mix = mix_of(state)
      if mix != null then
        if len_of(mix[2]) > 0 then
          plays = mix[2][0][0]
          play_mix(u)
        end
        mix = len_of(mix[2]) > 0
      end
      var one = kit_move(model_of(u.model.shape), plays)
      if one != null then
        if mix == null or mix == 0 then
          animate(u.model, plays, state[2])
        end
        u.long = one[2] / (one[3] + 0.0) / clamp(abs(state[2]), 0.001, 1000)
      end
    end
    u.long = u.long + sprite_state(u.me, state)          # in flat_walk.arc
  end
  m.speed = state[2]
  blend_to(m, c, blend)
end
fn play_mix(u) then
  var mix = mix_of(u.state)
  var at = [0.0, 0.0]
  for i in [0, 1] then
    var p = param_named(u.plan, mix[i])
    if p != null then
      at[i] = p[2]
    end
  end
  animate_mix(u.model, mix_shares(mix[2], at[0], at[1]), u.state[2])
end
fn step_puppet(u, dt) then
  if u.state == null or dt == 0 then
    return 0
  end
  var me = u.me
  u.since = u.since + dt
  if u.before != null then
    for p in u.plan.params then
      if p[1] == "speed" then
        p[2] = p[2] + ((((me.x - u.before[0]) ^ 2 + ([me.z - u.before[2], me.y - u.before[1]][part_of(me, "top_down_2d") != null]) ^ 2) ^ 0.5) / dt - p[2]) * clamp(dt * 12, 0, 1)
      elif p[1] == "ahead" or p[1] == "aside" then
        var a = me.ry * PI / 180
        var x = (me.x - u.before[0]) / dt
        var z = (me.z - u.before[2]) / dt
        var v = 0 - sin(a) * x - cos(a) * z
        if p[1] == "aside" then
          v = cos(a) * x - sin(a) * z
        end
        p[2] = p[2] + (v - p[2]) * clamp(dt * 12, 0, 1)
      elif p[1] == "rising" then
        p[2] = (me.y - u.before[1]) / dt
      elif p[1] == "ground" then
        p[2] = me.on_ground
      end
    end
  end
  u.before = [me.x, me.y, me.z]
  if mix_of(u.state) != null and u.model != null then
    if len_of(mix_of(u.state)[2]) > 0 then
      play_mix(u)
    end
  end
  for w in u.plan.ways then
    if (w[0] == u.state[0] or w[0] == "*") and w[1] != u.state[0] then
      if (w[3] == 0 or u.since >= u.long) and (len_of(w[4]) > 0 or w[3]) then
        if all_true(u.plan, w[4]) then
          var goal = state_named(u.plan, w[1])
          if goal != null then
            for c in w[4] then           # a signal is used up
              var p = param_named(u.plan, c[0])
              if p[1] == "signal" then
                p[2] = 0
              end
            end
            enter_state(u, goal, w[2])
            return 1
          end
        end
      end
    end
  end
end
fn all_true(plan, conds) then
  for c in conds then
    var p = param_named(plan, c[0])
    if p == null then
      return 0
    end
    if (c[1] == ">" and p[2] <= c[2]) or (c[1] == "<" and p[2] >= c[2]) or (c[1] == "on" and p[2] == 0) or (c[1] == "off" and p[2] != 0) then
      return 0
    end
  end
  return 1
end
# set_anim(me, "jump", 1): changes a param of the Animator on an object.
fn set_anim(t, name, value) then
  var a = part(t, "animator")
  if a != null then
    if a.puppet != null then
      var p = param_named(a.puppet.plan, name)
      if p != null then
        p[2] = value + 0.0
        return 1
      end
    end
  end
  return 0
end
fn anim_state(t) then            # the name of the state it is in, or ""
  var a = part(t, "animator")
  if a != null then
    if a.puppet != null then
      if a.puppet.state != null then
        return a.puppet.state[0]
      end
    end
  end
  return ""
end
