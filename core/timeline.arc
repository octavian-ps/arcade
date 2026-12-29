# The Animation panel: a clip with its keys over time, as marks or as curves.
# While it shows a moment, the scene is posed only from pose_on to pose_off, for one picture at a time. So
# saving, undo and the game always see the objects the way they were built.
import "./motion.arc"

var anim = null                  # the clip that is open
var anim_saved = ""              # as it is in its file
var anim_root = 0                # id of the object it plays on
var anim_on = false              # the scene shows the moment under the red line
var anim_rec = false             # changes in the scene and the Inspector become keys
var anim_play = false
var anim_at = 0.0
var anim_track = -1              # the chosen row, -1 = all
var anim_curves = false
var anim_clip = []               # copied keys: [path, prop, seconds after the first, value, ease, slopes]
var tl_zoom = 0.0                # points per second, 0 = everything fits
var tl_from = 0.0                # the second at the left edge
var tl_top = 0.0                 # how far the rows are scrolled
var tl_drag = null
var tl_span = [-1.0, 1.0]        # lowest and highest value the curves show
var KEY_SNAP = 0.05              # seconds
var INKS = [shade("F5C32C"), shade("E27BD0"), shade("63D6C9"), shade("FF9B54"), shade("A48BFF"), shade("C9D05C")]

# ---- which object, which clip ----
fn anim_thing(t) then            # the one with an Animation, an Animator or a Cutscene: itself or above
  while t != null then
    for k in ["animation", "animator", "cutscene"] then
      if part_of(t, k) != null then
        return t
      end
    end
    t = thing_by_id(t.parent)
  end
  return null
end
fn clip_on(t) then               # the clip its component plays
  var p = part_of(t, "animation")
  if p == null then
    p = part_of(t, "cutscene")
  end
  if p != null then
    return value_of(p, "clip", "")
  end
  p = part_of(t, "animator")
  var file = states_path(value_of(p, "states", ""))
  if value_of(p, "states", "") != "" and exists(file) then
    for s in states_from("", read_text(file)).states then
      if exists(clip_path(s[1])) then
        return s[1]
      end
    end
  end
  return ""
end
fn keep_clip() then              # writes the open clip when it was changed
  if anim != null then
    var words = clip_text(anim)
    if words != anim_saved then
      system("mkdir -p \"$ENGINE_PROJECT/animations\"")
      write_text(PROJECT + "/animations/" + anim.name + ".anim", words)
      anim_saved = words
    end
  end
end
fn open_clip(name) then
  keep_clip()
  tl_drag = null
  anim_track = -1
  tl_zoom = 0.0
  tl_from = 0.0
  tl_top = 0.0
  anim_at = 0.0
  anim_play = false
  if name == "" or not exists(clip_path(name)) then
    anim = null
    anim_stop()
    return 0
  end
  anim = clip_from(name, read_text(clip_path(name)))
  anim_saved = clip_text(anim)
end
fn anim_stop() then
  anim_on = false
  anim_rec = false
  anim_play = false
end
fn follow_selection() then
  var root = thing_by_id(anim_root)
  var t = thing_by_id(sel)
  if root != null then
    if anim_thing(root) == null then             # its component was removed
      root = null
    elif t == null or tl_drag != null then
      return root
    elif path_of(root, t) != null then
      return root
    end
  end
  var next = anim_thing(t)
  if next == null then
    anim_root = 0
    anim_stop()
    return null
  end
  if next.id != anim_root then
    anim_root = next.id
    anim_stop()
    open_clip(clip_on(next))
  end
  return next
end

# ---- posing the scene for one picture ----
var posed = null                 # [motion, [thing, numbers at rest, components at rest, numbers posed, components posed]]
fn numbers_of(t) then
  return [t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx, t.sy, t.sz, t.r, t.g, t.b, t.glow, t.active]
end
fn put_numbers(t, v) then
  t.x = v[0]
  t.y = v[1]
  t.z = v[2]
  t.rx = v[3]
  t.ry = v[4]
  t.rz = v[5]
  t.sx = v[6]
  t.sy = v[7]
  t.sz = v[8]
  t.r = v[9]
  t.g = v[10]
  t.b = v[11]
  t.glow = v[12]
  t.active = v[13]
end
fn vals_of(t) then
  var out = []
  for p in t.parts then
    var one = []
    for v in p.vals then
      append_list(one, [v[0], v[1]])
    end
    append_list(out, [p, one])
  end
  return out
end
fn pose_on() then
  var root = thing_by_id(anim_root)
  if posed != null or not anim_on or anim == null or root == null then
    return 0
  end
  link_things()
  var m = new_motion(root)
  m.clip = anim
  var list = []
  for b in branch(root) then
    append_list(list, [b, numbers_of(b), vals_of(b), null, null, motion_part(m, path_of(root, b))])
  end
  pose_motion(m, clip_time(anim, anim_at))
  if len_of(root.kids) + (root.parent != 0) > 0 then
    link_things()                  # who is switched off now
  end
  for l in list then
    l[3] = numbers_of(l[0])
    l[4] = vals_of(l[0])
  end
  posed = [m, list, sel]
end
# Shows the animated value of a component in the Inspector while the scene is posed.
fn preview_value(p, w, v) then
  var c = part_of(p.thing, w[1])
  if c == null then
    return 0
  end
  if w[3] == "b" then
    set_val(c, w[2], ["false", "true"][v > 0.5])
  elif w[3] == "n" then
    set_val(c, w[2], number_text(v, "", usual_of(w[1], w[2])))
  else
    var three = read_numbers(value_of(c, w[2], usual_of(w[1], w[2])))
    three[to_int(w[3])] = v
    set_val(c, w[2], vector_text(three))
  end
end
fn usual_of(kind, name) then
  var e = entry_of(kind)
  if e != null then
    for v in e.vars then
      if v[0] == name then
        return v[2]
      end
    end
  end
  return "0.0"
end
var told_rec = false
fn pose_off() then
  if posed == null then
    return 0
  end
  var m = posed[0]
  var list = posed[1]
  posed = null
  var now = clip_time(anim, anim_at)
  var lost = false
  var news = []                    # [path, prop, value, value at rest]
  for l in list then
    var t = l[0]
    var p = l[5]
    var seen = numbers_of(t)
    var changed = false
    for i in range(0, 14) then
      if seen[i] != l[3][i] then
        changed = true
      end
    end
    append_list(l, seen)
    append_list(l, changed)
  end
  # places first, while every parent still stands where it was posed
  for l in list then
    if l[7] and l[5] != null then
      var p = l[5]
      var v = read_pose(p)
      for i in range(0, 9) then
        if not (i > 5 and is_marker(l[0])) then
          if abs(v[i] - p.vals[i]) > [0.0015, 0.02, 0.002][to_int(i / 3)] then
            append_list(news, [p.path, POSES[i], round_to(v[i], [0.001, 0.01, 0.001][to_int(i / 3)]), 0.0 + (i > 5)])
          end
        end
      end
    end
  end
  for l in list then
    var t = l[0]
    var rest = l[1]
    var seen = l[6]
    var path = ""
    if l[5] != null then
      path = l[5].path
    end
    for i in range(6 + 3 * (not is_marker(t)), 14) then
      var prop = ["", "", "", "", "", "", "sx", "sy", "sz", "r", "g", "b", "glow", "active"][i]
      if seen[i] != l[3][i] then
        if anim_rec then
          append_list(news, [path, prop, seen[i], rest[i]])
        elif track_named(path, prop) < 0 then
          rest[i] = seen[i]          # not animated: an ordinary change
        else
          lost = true
        end
      end
    end
    # values of components
    for i in range(0, len_of(l[2])) then
      var part = l[2][i][0]
      if contains_part(t, part) then
        var before = l[4][i][1]
        var kept = l[2][i][1]
        var after = part.vals
        part.vals = kept
        if vals_text(after) != vals_text(before) then
          var e = entry_of(part.kind)
          if e != null then
            for v in e.vars then
              var a = pair_of(before, v[0], v[2])
              var b = pair_of(after, v[0], v[2])
              if a != b then
                var ends = value_ends(v[1])
                if anim_rec and len_of(ends) > 0 then
                  for end_ in ends then
                    if read_value(a, end_) != read_value(b, end_) then
                      append_list(news, [path, "part:" + part.kind + ":" + v[0] + ":" + end_, read_value(b, end_), read_value(pair_of(kept, v[0], v[2]), end_)])
                    end
                  end
                else
                  change_value(part, v[0], b, v[2])
                end
              end
            end
          end
        end
      end
    end
    put_numbers(t, rest)
    t.last = placement(t)
  end
  link_things()
  for n in news then
    if anim_rec then
      record(n[0], n[1], now, n[2], n[3])
    else
      lost = true
    end
  end
  if lost and not told_rec then
    told_rec = true
    say("The scene shows the animation. Press the red record button to keep changes as keys, or the eye to leave.")
  elif not lost and not button[1] then
    told_rec = false
  end
end
fn contains_part(t, part) then
  for p in t.parts then
    if p.kind == part.kind and vals_text(p.vals) == vals_text(part.vals) then
      return 1
    end
  end
  return 0
end
fn vals_text(vals) then
  var out = ""
  for v in vals then
    out = out + v[0] + "=" + v[1] + ";"
  end
  return out
end
fn pair_of(vals, name, usual) then
  for v in vals then
    if v[0] == name then
      return v[1]
    end
  end
  return usual
end
fn value_ends(kind) then         # what a value of this kind consists of
  if kind == "number" or kind == "slider" then
    return ["n"]
  elif kind == "bool" then
    return ["b"]
  elif kind == "vector" or kind == "color" then
    return ["0", "1", "2"]
  end
  return []
end
fn read_value(words, end_) then
  if end_ == "n" then
    return to_float(words)
  elif end_ == "b" then
    return 0.0 + (words == "true")
  end
  return read_numbers(words)[to_int(end_)]
end

# ---- tracks and keys ----
fn track_named(path, prop) then
  for i in range(0, len_of(anim.tracks)) then
    if anim.tracks[i].path == path and anim.tracks[i].prop == prop then
      return i
    end
  end
  return -1
end
fn is_switch(prop) then
  return prop == "active" or ends_with(prop, ":b")
end
# Where a value rests: what it is without any animation.
fn rest_value(t, prop) then
  var i = pose_index(prop)
  if i >= 0 and not (i > 5 and is_marker(t)) then
    return 0.0 + (i > 5)
  end
  var v = free_now(t, prop)
  if v != null then
    return v + 0.0
  end
  var w = split_string(prop, ":")
  var p = part_of(t, w[1])
  if p == null then
    return 0.0
  end
  return read_value(value_of(p, w[2], usual_of(w[1], w[2])), w[3])
end
fn new_track(path, prop) then    # rows of one object stay together
  var t = Track()
  t.path = path
  t.prop = prop
  t.keys = []
  var out = []
  var at = -1
  for i in range(0, len_of(anim.tracks)) then
    if anim.tracks[i].path == path then
      at = i
    end
  end
  for i in range(0, len_of(anim.tracks)) then
    append_list(out, anim.tracks[i])
    if i == at then
      append_list(out, t)
    end
  end
  if at < 0 then
    append_list(out, t)
  end
  anim.tracks = out
  return t
end
fn key_near(t, at) then
  for k in t.keys then
    if abs(k[0] - at) < 0.004 then
      return k
    end
  end
  return null
end
fn put_key(t, at, value) then
  at = round_to(at, 0.001)
  var k = key_near(t, at)
  if k != null then
    k[1] = value + 0.0
    return k
  end
  var kind = "smooth"
  if is_switch(t.prop) then
    kind = "hold"
  end
  for o in t.keys then           # goes on the way the key before it does
    if o[0] < at and o[2] != "free" then
      kind = o[2]
    end
  end
  k = [at, value + 0.0, kind, 0.0, 0.0, 0]
  append_list(t.keys, k)
  sort_keys(t)
  if at > anim.long then
    anim.long = at
  end
  return k
end
fn record(path, prop, at, value, rest) then
  var i = track_named(path, prop)
  var t = null
  if i >= 0 then
    t = anim.tracks[i]
  else
    t = new_track(path, prop)
    if at > 0.004 then             # it starts from where it was
      put_key(t, 0.0, rest)
    end
  end
  put_key(t, at, value)
end
fn drop_picked() then            # deletes the chosen keys and signals
  var n = 0
  for t in anim.tracks then
    var left = []
    for k in t.keys then
      if k[5] then
        n = n + 1
      else
        append_list(left, k)
      end
    end
    t.keys = left
  end
  var left = []
  for e in anim.events then
    if e[4] then
      n = n + 1
    else
      append_list(left, e)
    end
  end
  anim.events = left
  drop_empty()
  return n
end
fn drop_empty() then             # a row without keys has nothing to say
  var left = []
  for t in anim.tracks then
    if len_of(t.keys) > 0 then
      append_list(left, t)
    end
  end
  if len_of(left) != len_of(anim.tracks) then
    anim_track = -1
  end
  anim.tracks = left
end
fn pick_none() then
  for t in anim.tracks then
    for k in t.keys then
      k[5] = 0
    end
  end
  for e in anim.events then
    e[4] = 0
  end
end
fn picked_keys() then            # [track, key]
  var out = []
  for t in anim.tracks then
    for k in t.keys then
      if k[5] then
        append_list(out, [t, k])
      end
    end
  end
  return out
end
fn copy_keys() then
  var list = picked_keys()
  if len_of(list) == 0 then
    return 0
  end
  var first = 100000.0
  for p in list then
    first = clamp(p[1][0], 0, first)
  end
  anim_clip = []
  for p in list then
    var k = p[1]
    append_list(anim_clip, [p[0].path, p[0].prop, k[0] - first, k[1], k[2], k[3], k[4]])
  end
  say("Copied " + to_string(len_of(list)) + [" keys.", " key."][len_of(list) == 1])
end
fn paste_keys() then
  pick_none()
  var now = clip_time(anim, anim_at)
  for c in anim_clip then
    var i = track_named(c[0], c[1])
    var t = null
    if i >= 0 then
      t = anim.tracks[i]
    else
      t = new_track(c[0], c[1])
    end
    var k = put_key(t, now + c[2], c[3])
    k[2] = c[4]
    k[3] = c[5]
    k[4] = c[6]
    k[5] = 1
  end
end
fn set_ease(kind) then
  for p in picked_keys() then
    var t = p[0]
    var k = p[1]
    if kind == "free" and k[2] != "free" then        # begins with the curve that is there
      for i in range(0, len_of(t.keys)) then
        if t.keys[i][0] == k[0] then
          var a = slope_at(t.keys, i, 3)
          var b = slope_at(t.keys, i, 4)
          k[3] = a
          k[4] = b
        end
      end
    end
    k[2] = kind
  end
end
fn jump_key(way) then            # to the next key of any row, or the one before
  var now = clip_time(anim, anim_at)
  var best = -1.0
  for t in anim.tracks then
    for k in t.keys then
      var far = (k[0] - now) * way
      if far > 0.004 and (best < 0 or far < (best - now) * way) then
        best = k[0]
      end
    end
  end
  if best >= 0 then
    anim_at = best
  end
end

# ---- names, and what can be animated ----
fn prop_words(t, prop) then
  var i = pose_index(prop)
  if i > 5 and t != null then
    if is_marker(t) then
      if t.shape == "camera" then
        return "Zoom Out"
      end
      return ["Intensity", "Range", "Cone"][i - 6]
    end
  end
  if i >= 0 then
    return ["Position X", "Position Y", "Position Z", "Rotation X", "Rotation Y", "Rotation Z", "Scale X", "Scale Y", "Scale Z"][i]
  end
  for p in [["r", "Color Red"], ["g", "Color Green"], ["b", "Color Blue"], ["glow", "Emission"], ["active", "Active"]] then
    if p[0] == prop then
      return p[1]
    end
  end
  var w = split_string(prop, ":")
  var e = entry_of(w[1])
  var title = nice_name(w[1])
  if e != null then
    title = e.title
  end
  var tail = ""
  for i in [0, 1, 2] then
    if w[3] == to_string(i) then
      tail = " " + [["X", "Y", "Z"], ["Red", "Green", "Blue"]][find_in(w[2], "color") >= 0][i]
    end
  end
  return nice_name(w[2]) + tail + " (" + title + ")"
end
fn prop_ink(prop, i) then
  if contains(["x", "rx", "sx", "r"], prop) or ends_with(prop, ":0") then
    return AXIS_INK[0]
  elif contains(["y", "ry", "sy", "g"], prop) or ends_with(prop, ":1") then
    return AXIS_INK[1]
  elif contains(["z", "rz", "sz", "b"], prop) or ends_with(prop, ":2") then
    return AXIS_INK[2]
  end
  return INKS[i - to_int(i / 6) * 6]
end
fn anim_who() then               # new rows are for the chosen object
  var root = thing_by_id(anim_root)
  var t = thing_by_id(sel)
  if root == null then
    return null
  end
  if t != null then
    if path_of(root, t) != null then
      return t
    end
  end
  return root
end
fn prop_menu() then
  var t = anim_who()
  var out = [["", t.name]]
  append_list(out, ["anim add x,y,z", "Position"])
  append_list(out, ["anim add rx,ry,rz", "Rotation"])
  if t.shape == "camera" then
    append_list(out, ["anim add sx", "Zoom Out"])
  elif t.shape == "light" or t.shape == "spot" then
    append_list(out, ["anim add sx", "Intensity"])
    append_list(out, ["anim add sy", "Range"])
    if t.shape == "spot" then
      append_list(out, ["anim add sz", "Cone"])
    end
  else
    append_list(out, ["anim add sx,sy,sz", "Scale"])
  end
  if t.shape != "camera" and t.shape != "empty" then
    append_list(out, ["anim add r,g,b", "Color"])
    if not is_marker(t) then
      append_list(out, ["anim add glow", "Emission"])
    end
  end
  append_list(out, ["anim add active", "Active"])
  for p in t.parts then
    var e = entry_of(p.kind)
    if e != null and p.kind != "animation" and p.kind != "animator" and p.kind != "cutscene" then
      var titled = false
      for v in e.vars then
        var ends = value_ends(v[1])
        if len_of(ends) > 0 and (v[3] != "" or e.from == "project") then
          if not titled then
            append_list(out, ["", e.title])
            titled = true
          end
          var props = []
          for end_ in ends then
            append_list(props, "part:" + p.kind + ":" + v[0] + ":" + end_)
          end
          append_list(out, ["anim add " + join(props, ","), nice_name(v[0])])
        end
      end
    end
  end
  return out
end

# ---- ready moves: name, seconds, mode, rows of [prop, ease, time, value, time, value ...] ----
var READY = [
  ["Open Like a Door", 1.0, "once", [["ry", "smooth", 0, 0, 1, 95]]],
  ["Slide Aside", 1.0, "once", [["x", "smooth", 0, 0, 1, 1.5]]],
  ["Rise", 1.5, "once", [["y", "smooth", 0, 0, 1.5, 3]]],
  ["Pop In", 0.5, "once", [["sx", "back", 0, 0.01, 0.5, 1], ["sy", "back", 0, 0.01, 0.5, 1], ["sz", "back", 0, 0.01, 0.5, 1]]],
  ["Shrink Away", 0.4, "once", [["sx", "in", 0, 1, 0.4, 0.01], ["sy", "in", 0, 1, 0.4, 0.01], ["sz", "in", 0, 1, 0.4, 0.01]]],
  ["Shake", 0.5, "once", [["x", "smooth", 0, 0, 0.05, 0.12, 0.15, -0.12, 0.25, 0.08, 0.35, -0.05, 0.5, 0]]],
  ["Jump", 0.8, "once", [["y", "smooth", 0, 0, 0.12, 0, 0.42, 1.4, 0.7, 0, 0.8, 0], ["sy", "smooth", 0, 1, 0.12, 0.75, 0.25, 1.15, 0.7, 1, 0.75, 0.8, 0.8, 1]]],
  ["Drop and Bounce", 1.2, "once", [["y", "bounce", 0, 4, 1.2, 0]]],
  ["Turn Over", 0.7, "once", [["rx", "back", 0, 0, 0.7, 360]]],
  ["Float", 3.0, "loop", [["y", "smooth", 0, 0, 1.5, 0.3, 3, 0]]],
  ["Spin", 2.0, "loop", [["ry", "line", 0, 0, 2, 360]]],
  ["Swing", 2.0, "loop", [["rz", "smooth", 0, -25, 1, 25, 2, -25]]],
  ["Breathe", 2.4, "loop", [["sx", "smooth", 0, 1, 1.2, 1.05, 2.4, 1], ["sy", "smooth", 0, 1, 1.2, 1.08, 2.4, 1], ["sz", "smooth", 0, 1, 1.2, 1.05, 2.4, 1]]],
  ["Heartbeat", 1.0, "loop", [["sx", "smooth", 0, 1, 0.12, 1.18, 0.25, 1, 0.37, 1.12, 0.55, 1, 1, 1], ["sy", "smooth", 0, 1, 0.12, 1.18, 0.25, 1, 0.37, 1.12, 0.55, 1, 1, 1], ["sz", "smooth", 0, 1, 0.12, 1.18, 0.25, 1, 0.37, 1.12, 0.55, 1, 1, 1]]],
  ["Glow Up and Down", 2.0, "loop", [["glow", "smooth", 0, 0, 1, 1, 2, 0]]],
  ["Blink", 1.0, "loop", [["active", "hold", 0, 1, 0.5, 0]]]
]
fn use_ready(n) then
  var r = READY[n]
  var path = path_of(thing_by_id(anim_root), anim_who())
  if len_of(anim.tracks) == 0 then
    anim.long = r[1]
    anim.mode = r[2]
  end
  pick_none()
  for row in r[3] then
    var i = track_named(path, row[0])
    if i < 0 then
      new_track(path, row[0])
      i = track_named(path, row[0])
    end
    anim.tracks[i].keys = []
    for k in range(0, to_int((len_of(row) - 2) / 2)) then
      put_key(anim.tracks[i], row[2 + k * 2], row[3 + k * 2])[2] = row[1]
    end
  end
  tl_zoom = 0.0
  anim_on = true
  anim_play = true
  anim_at = 0.0
end

# ---- what the menus of this panel do ----
fn anim_action(what) then
  if anim == null then
    return 0
  end
  var w = split_string(what + " -", " ")
  if anim_who() == null then
    if w[0] == "add" or w[0] == "ready" then
      say("Select an object first.")
      return 0
    end
  end
  if w[0] == "add" then
    var t = anim_who()
    var path = path_of(thing_by_id(anim_root), t)
    for prop in split_string(w[1], ",") then
      if track_named(path, prop) < 0 then
        put_key(new_track(path, prop), 0.0, rest_value(t, prop))
      end
    end
    anim_on = true
  elif w[0] == "ready" then
    use_ready(to_int(w[1]))
  elif w[0] == "ease" then
    set_ease(w[1])
  elif w[0] == "drop" then           # a whole row
    anim.tracks[to_int(w[1])].keys = []
    drop_empty()
  elif w[0] == "flip" then           # the row runs backwards
    var t = anim.tracks[to_int(w[1])]
    for k in t.keys then
      k[0] = anim.long - k[0]
      var s = k[3]
      k[3] = 0 - k[4]
      k[4] = 0 - s
    end
    sort_keys(t)
  elif w[0] == "loopend" then        # ends where it began, so that it can go round
    for t in anim.tracks then
      put_key(t, anim.long, t.keys[0][1])
    end
  elif w[0] == "delete" then
    drop_picked()
  elif w[0] == "copy" then
    copy_keys()
  elif w[0] == "paste" then
    paste_keys()
  elif w[0] == "key" then
    add_keys()
  elif w[0] == "signal" then
    pick_none()
    append_list(anim.events, [round_to(clip_time(anim, anim_at), 0.001), "on", "1", "", 1])
  elif w[0] == "all" then
    for t in anim.tracks then
      for k in t.keys then
        k[5] = 1
      end
    end
  elif w[0] == "fit" then
    tl_zoom = 0.0
    tl_from = 0.0
  end
end
fn add_keys() then               # on the chosen row, or on all of them
  var now = clip_time(anim, anim_at)
  pick_none()
  for i in range(0, len_of(anim.tracks)) then
    if anim_track < 0 or anim_track == i then
      var t = anim.tracks[i]
      put_key(t, now, value_at(t, now))[5] = 1
    end
  end
  if len_of(anim.tracks) == 0 then
    say("Add a property first, or press record and move something.")
  end
end
fn key_menu() then
  var out = [["", "The way to the next key"]]
  for e in EASES then
    append_list(out, ["anim ease " + e[0], e[1]])
  end
  return with_first(out, [["-", ""], ["anim copy", "Copy Keys"], ["anim delete", "Delete Keys"]])
end
fn anim_keys() then              # the keyboard, while the panel is the active one
  if active_tab != "Animation" or focus != "" or menu != null or tap or naming != "" or finder then
    return 0
  end
  for k in hits then
    if k == 32 then
      anim_toggle()
    elif k == 127 or k == 8 then
      drop_picked()
    elif held[352] and k == 99 then
      copy_keys()
    elif held[352] and k == 118 then
      paste_keys()
    elif held[352] and k == 97 then
      anim_action("all")
    elif held[352] then
      k = 0
    elif k == 107 then             # k
      add_keys()
    elif k == 114 then             # r
      anim_rec = not anim_rec
      anim_on = anim_on or anim_rec
    elif k == 99 then              # c
      anim_curves = not anim_curves
    elif k == 102 then             # f
      anim_action("fit")
    elif k == 44 then              # ,
      jump_key(-1)
    elif k == 46 then              # .
      jump_key(1)
    elif k == 208 or k == 207 then
      anim_at = clamp(round_to(clip_time(anim, anim_at) + KEY_SNAP * ((k == 207) * 2 - 1), KEY_SNAP), 0, anim.long)
      anim_on = true
    elif k == 202 then
      anim_at = 0.0
    end
  end
end
fn anim_toggle() then
  anim_play = not anim_play
  if anim_play then
    anim_on = true
    if anim.mode == "once" and anim_at >= anim.long then
      anim_at = 0.0
    end
  else
    anim_at = clip_time(anim, anim_at)
  end
end

# ---- drawing ----
fn tl_x(at) then
  return tl_box[0] + 12 + (at - tl_from) * tl_scale()
end
fn tl_time(px) then
  return tl_from + (px - tl_box[0] - 12) / tl_scale()
end
fn tl_scale() then
  if tl_zoom == 0 then
    return (tl_box[2] - 40) / anim.long
  end
  return tl_zoom
end
fn tl_snap(at) then              # Ctrl gives fine steps
  if held[352] then
    return clamp(round_to(at, 0.01), 0, 3600)
  end
  return clamp(round_to(at, KEY_SNAP), 0, 3600)
end
var tl_box = [0, 0, 1, 1]
fn diamond(cx, cy, r, c) then
  ink(c, 1)
  begin_shape(9)
  vertex(cx, cy - r, 0)
  vertex(cx + r, cy, 0)
  vertex(cx, cy + r, 0)
  vertex(cx - r, cy, 0)
  end_shape()
end
fn draw_key(k, cx, cy) then
  diamond(cx, cy, 6.5, shade("1C1C1C"))
  var c = shade("C8C8C8")
  if k[5] then
    c = C_ACCENT
  end
  if k[2] == "hold" then
    fill(c, cx - 4, cy - 4, 8, 8)
  elif k[2] == "smooth" or k[2] == "free" then
    diamond(cx, cy, 5, c)
  else
    diamond(cx, cy, 5, c)
    diamond(cx, cy, 2, shade("1C1C1C"))
  end
end
fn animation_panel(x, y, w, h, dt) then
  var root = follow_selection()
  if root == null then
    nothing_animated(x, y, w, h)
    return 0
  end
  if anim == null then
    label("Animates " + root.name, x + 14, y + 22, C_TEXT)
    if ui_button("Create Clip...", x + 14, y + 34, 130, 24) then
      do_action("new clip")
    end
    var list = clip_options()
    if len_of(list) > 2 then
      var got = ui_choice("anim clip", "", "Open a Clip", list, x + 152, y + 34, 160, 24)
      if got != "" then
        choose_clip(got)
      end
    end
    return 0
  end
  if anim_play then
    lively = true
    anim_at = anim_at + dt
    if anim.mode == "once" and anim_at > anim.long + 0.5 then         # again, after a short rest
      anim_at = 0.0
    end
  end
  anim_keys()
  if anim_toolbar(x, y, w, root) then
    return 0
  end
  y = y + 28
  h = h - 28
  var left = clamp(floor(w * 0.28), 210, 330)
  tl_box = [x + left + 1, y, w - left - 1, h - 27]
  fill(C_LINE, x + left, y, 1, h)
  anim_rows(x, y, left, h, root)
  fill(shade("303030"), tl_box[0], y, tl_box[2], h - 27)
  tl_input()
  window_clip(tl_box[0], y, tl_box[2], h - 27)
  tl_ruler()
  if anim_curves then
    tl_curves()
  else
    tl_keys()
  end
  tl_events()
  # the red line of the present moment
  var px = tl_x(clip_time(anim, anim_at))
  var c = [shade("9A9A9A"), C_WHITE][anim_on]
  if anim_rec then
    c = C_RED
  end
  fill(c, floor(px), y + 2, 1, h)
  icon("down", px - 6.5, y + 6, 13, c)
  if tl_drag != null then
    if tl_drag[0] == "box" then
      ink(C_ACCENT, 0.22)
      rect(clamp(mouse_x, 0, tl_drag[1]), clamp(mouse_y, 0, tl_drag[2]), abs(mouse_x - tl_drag[1]), abs(mouse_y - tl_drag[2]))
    end
  end
  window_unclip()
  tl_details(tl_box[0], y + h - 26, tl_box[2])
end
fn nothing_animated(x, y, w, h) then
  var t = thing_by_id(sel)
  if t == null then
    label("Select an object to animate it.", x + 14, y + 26, C_DIM)
    return 0
  end
  label("To animate " + fit(t.name, 200) + ", create a clip.", x + 14, y + 22, C_TEXT)
  if ui_button("Create Clip...", x + 14, y + 34, 130, 24) then
    do_action("new clip")
  end
  if ui_button("Create Animator...", x + 152, y + 34, 150, 24) then
    do_action("new animator")
  end
  paragraph("A clip moves, turns, grows or colours an object and its children over time. An Animator switches between several clips, for example stand, walk and jump.", x + 14, y + 70, clamp(w - 28, 60, 560), C_DIM)
end
fn clip_options() then
  var out = []
  for f in clips then
    append_list(out, [cut(f, 0, len_of(f) - 5), cut(f, 0, len_of(f) - 5)])
  end
  append_list(out, ["-", ""])
  append_list(out, ["+", "New Clip..."])
  return out
end
fn choose_clip(name) then
  if name == "+" then
    do_action("new clip")
    return 0
  end
  open_clip(name)
  var t = thing_by_id(anim_root)
  if t != null then
    for k in ["animation", "cutscene"] then      # a component without a clip takes the first one
      var p = part_of(t, k)
      if p != null then
        if value_of(p, "clip", "") == "" then
          set_val(p, "clip", name)
        end
      end
    end
  end
end
# Returns 1 when another clip was opened.
fn anim_toolbar(x, y, w, root) then
  fill(C_LINE, x, y + 27, w, 1)
  x = x + 4
  y = y + 3
  if icon_button("eye", x, y, 24, 22, anim_on, "Show the animation in the Scene") then
    anim_on = not anim_on
    if not anim_on then
      anim_stop()
    end
  end
  var hot = over(x + 25, y, 24, 22)
  if anim_rec or hot then
    plate([C_ROW, mix(C_RED, C_PANEL, 0.6)][anim_rec], x + 25, y, 24, 22)
  end
  icon("ball", x + 30, y + 4, 14, C_RED)
  if hot then
    hint("anim rec", "Record: whatever you move, turn or change becomes a key  R")
    if clicked[1] then
      anim_rec = not anim_rec
      anim_on = anim_on or anim_rec
    end
  end
  x = x + 54
  if icon_button("first", x, y, 22, 22, false, "To the start  Home") then
    anim_at = 0.0
  end
  if icon_button("left", x + 22, y, 22, 22, false, "Key before  ,") then
    jump_key(-1)
  end
  if icon_button(["play", "pause"][anim_play], x + 44, y, 26, 22, anim_play, "Play  Space") then
    anim_toggle()
  end
  if icon_button("right", x + 70, y, 22, 22, false, "Next key  .") then
    jump_key(1)
  end
  x = x + 97
  var now = clip_time(anim, anim_at)
  var to = ui_number("anim time", round_to(now, 0.01), 0.01, x, y + 1, 52, 20)
  if abs(to - round_to(now, 0.01)) > 0.001 then
    anim_at = clamp(to, 0, anim.long)
    anim_on = true
  end
  x = x + 60
  var got = ui_choice("anim clip", anim.name, anim.name, clip_options(), x, y + 1, 130, 20)
  if got != anim.name then
    choose_clip(got)
    return 1
  end
  x = x + 138
  label("Length", x, y + 15, C_DIM)
  var long = clamp(ui_number("anim long", anim.long, 0.05, x + 44, y + 1, 50, 20), 0.05, 3600)
  anim.long = long
  anim.mode = ui_choice("anim mode", anim.mode, word_for(MODES, anim.mode), MODES, x + 100, y + 1, 112, 20)
  x = x + 220
  if icon_button("key", x, y, 24, 22, false, "Add a key here  K") then
    add_keys()
  end
  if icon_button("flag", x + 25, y, 24, 22, false, "Add a signal here: tells an object something at this moment") then
    anim_action("signal")
  end
  if icon_button("curve", x + 50, y, 24, 22, anim_curves, "Curves  C") then
    anim_curves = not anim_curves
  end
  if ui_choice("action", "", "Ready Moves", ready_menu(), x + 82, y + 1, 112, 20) != "" then
    picked = null
  end
  return 0
end
fn ready_menu() then
  var out = [["", "For " + anim_who().name]]
  for i in range(0, len_of(READY)) then
    append_list(out, ["anim ready " + to_string(i), READY[i][0]])
  end
  return out
end
fn mix(a, b, k) then
  return [a[0] * (1 - k) + b[0] * k, a[1] * (1 - k) + b[1] * k, a[2] * (1 - k) + b[2] * k]
end
# The rows: ["all"], ["thing", path], ["track", number]
fn anim_list() then
  var out = [["all", 0]]
  var last = null
  for i in range(0, len_of(anim.tracks)) then
    if anim.tracks[i].path != last then
      last = anim.tracks[i].path
      append_list(out, ["thing", last])
    end
    append_list(out, ["track", i])
  end
  return out
end
var ROW_H = 20
var TL_HEAD = 38                 # the ruler and the strip for signals
fn anim_rows(x, y, w, h, root) then
  var rows = anim_list()
  var now = clip_time(anim, anim_at)
  if ui_button("Add Property", x + 8, y + 7, 110, 22) then
    open_menu("action", prop_menu(), x + 8, y + 30, 170)
  end
  label(fit(anim_who().name, w - 136), x + 126, y + 22, C_DIM)
  y = y + TL_HEAD
  h = h - TL_HEAD
  if over(x, y, w, h) then
    tl_top = tl_top - wheel * 40
  end
  var full = len_of(rows) * ROW_H + 6
  tl_top = clamp(tl_top, 0, clamp(full - h, 0, 99999))
  tl_top = scrollbar("anim bar", x + w - BAR_W, y, h, full, tl_top)
  w = w - BAR_W * (full > h)
  window_clip(x, y, w, h)
  for n in range(0, len_of(rows)) then
    var r = rows[n]
    var ry = y + n * ROW_H - tl_top
    if ry > y - ROW_H and ry < y + h then
      if r[0] == "all" then
        fill(C_HEAD, x, ry, w, ROW_H - 1)
        label("All Keys", x + 8, ry + 14, C_DIM)
        if over(x, ry, w, ROW_H) and clicked[1] then
          anim_track = -1
        end
      elif r[0] == "thing" then
        var t = path_thing(root, r[1])
        var words = "missing: " + unpack(r[1])
        var c = C_RED
        if t != null then
          words = t.name
          c = C_WHITE
          if t.id == sel then
            c = C_ORANGE
          end
          icon(thing_icon(t), x + 6, ry + 3, 13, C_DIM)
        end
        bold(fit(words, w - 34), x + 24, ry + 14, c)
        if over(x, ry, w, ROW_H) and clicked[1] and t != null then
          sel = t.id
          anim_track = -1
        end
      else
        anim_row(root, r[1], x, ry, w, now)
      end
    end
  end
  if len_of(anim.tracks) == 0 then
    paragraph("Empty. Press the red button, move the line to another second and change something. Or take one of the Ready Moves.", x + 10, y + 30, w - 20, C_DIM)
  end
  window_unclip()
end
fn anim_row(root, i, x, ry, w, now) then
  if i >= len_of(anim.tracks) then
    return 0
  end
  var t = anim.tracks[i]
  var id = "anim row " + to_string(i)
  if anim_track == i then
    fill(C_SELECT, x, ry, w, ROW_H - 1)
  elif over(x, ry, w, ROW_H) then
    fill(C_ROW, x, ry, w, ROW_H - 1)
  end
  fill(prop_ink(t.prop, i), x + 14, ry + 7, 6, 6)
  label(fit(prop_words(path_thing(root, t.path), t.prop), w - 118), x + 26, ry + 14, C_TEXT)
  var v = value_at(t, now)
  if is_switch(t.prop) then
    var new = ui_check(v > 0.5, x + w - 84, ry + 2)
    if (new != 0) != (v > 0.5) then
      put_key(t, now, 0.0 + (new != 0))
      clicked[1] = 0
      anim_on = true
    end
  else
    var step = [0.01, 1][contains(["rx", "ry", "rz"], t.prop)]
    var shown = round_to(v, 0.001)
    var new = ui_number(id, shown, step, x + w - 86, ry, 60, ROW_H - 2)
    if abs(new - shown) > 0.0005 then
      put_key(t, now, new)
      anim_on = true
    end
    if drag_id == id or focus == id then
      return 0
    end
  end
  var k = key_near(t, now)
  var hot = over(x + w - 23, ry, 20, ROW_H)
  diamond(x + w - 13, ry + 10, 5.5, [[C_FIELD_EDGE, C_DIM][hot], C_ACCENT][k != null])
  if hot then
    hint("anim key", "Set or remove a key here")
    if clicked[1] then
      if k != null then
        pick_none()
        k[5] = 1
        drop_picked()
      else
        put_key(t, now, v)
      end
    end
  elif over(x, ry, w - 88, ROW_H) then
    if clicked[1] then
      if anim_track == i then
        anim_track = -1
      else
        anim_track = i
      end
    elif clicked[3] then
      anim_track = i
      var n = to_string(i)
      open_menu("action", [["anim drop " + n, "Remove Property"], ["anim flip " + n, "Run Backwards"], ["-", ""], ["anim loopend", "End All Where They Began"]], mouse_x, mouse_y, 170)
    end
  end
end

# ---- the part with the time ----
fn tl_ruler() then
  var x = tl_box[0]
  var y = tl_box[1]
  var w = tl_box[2]
  fill(shade("2B2B2B"), x, y, w, 22)
  fill(shade("353535"), x, y + 22, w, TL_HEAD - 22)
  # what lies after the end of the clip
  var end_ = tl_x(anim.long)
  if end_ < x + w then
    ink([0, 0, 0], 0.22)
    rect(clamp(end_, x, x + w), y + TL_HEAD, x + w - clamp(end_, x, x + w), tl_box[3])
  end
  var step = 0.01
  for s in [0.02, 0.05, 0.1, 0.25, 0.5, 1, 2, 5, 10, 30, 60, 300, 600] then
    if step * tl_scale() < 52 then
      step = s + 0.0
    end
  end
  var i = floor(clamp(tl_time(x), 0, 99999) / step)
  while tl_x(i * step) < x + w then
    var px = floor(tl_x(i * step))
    if px >= x then
      ink([1, 1, 1], 0.07)
      rect(px, y + TL_HEAD, 1, tl_box[3])
      fill(C_DIM, px, y + 15, 1, 7)
      ink(C_DIM, 1)
      text(f_small, num(i * step), px + 3, y + 13)
    end
    for s in [1, 2, 3, 4] then
      fill(shade("5A5A5A"), floor(tl_x((i + s / 5.0) * step)), y + 19, 1, 3)
    end
    i = i + 1
  end
  fill(C_LINE, x, y + TL_HEAD - 1, w, 1)
end
fn tl_events() then
  var y = tl_box[1] + 22
  for e in anim.events then
    var px = tl_x(e[0])
    icon("flag", px - 3, y, 15, [shade("E0A458"), C_ACCENT][e[4]])
    if over(px - 5, y, 18, 16) and tl_drag == null then
      hint("event " + e[1] + num(e[0]), "Sends " + e[1] + " to " + [e[3], "itself"][e[3] == ""])
    end
  end
end
fn tl_keys() then
  var top = tl_box[1] + TL_HEAD
  var x = tl_box[0]
  var w = tl_box[2]
  window_unclip()
  window_clip(x, top, w, tl_box[3] - TL_HEAD)
  var rows = anim_list()
  for n in range(0, len_of(rows)) then
    var r = rows[n]
    var ry = top + n * ROW_H - tl_top
    if ry > top - ROW_H and ry < top + tl_box[3] then
      if r[0] == "track" then
        if r[1] == anim_track then
          ink(C_SELECT, 0.35)
          rect(x, ry, w, ROW_H - 1)
        end
        var keys = anim.tracks[r[1]].keys
        for i in range(0, len_of(keys) - 1) then           # a bar where the value stays the same
          if keys[i][1] == keys[i + 1][1] then
            fill(shade("5A5A5A"), tl_x(keys[i][0]), ry + 8, tl_x(keys[i + 1][0]) - tl_x(keys[i][0]), 3)
          end
        end
        for k in keys then
          draw_key(k, tl_x(k[0]), ry + 9.5)
        end
      else
        fill([shade("3A3A3A"), shade("343434")][r[0] == "all"], x, ry, w, ROW_H - 1)
        for t in anim.tracks then
          if r[0] == "all" or t.path == r[1] then
            for k in t.keys then
              draw_key(k, tl_x(k[0]), ry + 9.5)
            end
          end
        end
      end
    end
  end
  window_unclip()
  window_clip(x, tl_box[1], w, tl_box[3])
end
fn curve_y(v) then
  var top = tl_box[1] + TL_HEAD + 14
  var high = tl_box[3] - TL_HEAD - 28
  return top + (tl_span[1] - v) / (tl_span[1] - tl_span[0]) * high
end
fn curve_v(py) then
  var top = tl_box[1] + TL_HEAD + 14
  var high = tl_box[3] - TL_HEAD - 28
  return tl_span[1] - (py - top) / high * (tl_span[1] - tl_span[0])
end
fn curve_shown(i) then
  return anim_track < 0 or anim_track == i
end
fn tl_curves() then
  var x = tl_box[0]
  var w = tl_box[2]
  if tl_drag == null then          # everything fits, but it does not move under the hand
    var lo = 1000000.0
    var hi = -1000000.0
    for i in range(0, len_of(anim.tracks)) then
      if curve_shown(i) then
        for k in anim.tracks[i].keys then
          lo = clamp(k[1], -1000000, lo)
          hi = clamp(k[1], hi, 1000000)
        end
      end
    end
    if lo > hi then
      lo = 0.0
      hi = 1.0
    end
    var room = clamp((hi - lo) * 0.12, 0.05, 1000000)
    tl_span = [lo - room, hi + room]
  end
  window_unclip()
  window_clip(x, tl_box[1] + TL_HEAD, w, tl_box[3] - TL_HEAD)
  # lines for the values
  var step = 0.001
  var high = tl_box[3] - TL_HEAD - 28
  for s in [0.01, 0.02, 0.05, 0.1, 0.2, 0.5, 1, 2, 5, 10, 20, 45, 90, 180, 360, 1000, 10000, 100000] then
    if step / (tl_span[1] - tl_span[0]) * high < 26 then
      step = s + 0.0
    end
  end
  var i = floor(tl_span[0] / step)
  while i * step < tl_span[1] then
    var py = floor(curve_y(i * step))
    ink([1, 1, 1], 0.05 + 0.08 * (i == 0))
    rect(x, py, w, 1)
    ink(C_DIM, 1)
    text(f_small, num(i * step), x + 3, py - 2)
    i = i + 1
  end
  for n in range(0, len_of(anim.tracks)) then
    if curve_shown(n) then
      var t = anim.tracks[n]
      ink(prop_ink(t.prop, n), 1)
      call(gl, "glLineWidth", SIG_F, [1.8 * win_w / (ui_w + 0.0)])
      begin_shape(3)
      var px = x + 0.0
      while px < x + w then
        vertex(px, curve_y(value_at(t, tl_time(px))), 0)
        px = px + 3
      end
      end_shape()
      for k in range(0, len_of(t.keys)) then
        for s in slope_grips(t, k) then
          ink(C_DIM, 1)
          line_2d(tl_x(t.keys[k][0]), curve_y(t.keys[k][1]), s[1], s[2], 1)
          icon("ball", s[1] - 4, s[2] - 4, 8, C_WHITE)
        end
        draw_key(t.keys[k], tl_x(t.keys[k][0]), curve_y(t.keys[k][1]))
      end
    end
  end
  window_unclip()
  window_clip(x, tl_box[1], w, tl_box[3])
end
# The two handles of a chosen key on a free curve: [3 or 4, x, y]
fn slope_grips(t, i) then
  var k = t.keys[i]
  if not k[5] or k[2] != "free" then
    return []
  end
  var out = []
  for side in [3, 4] then
    var way = side * 2 - 7
    if (side == 3 and i > 0) or (side == 4 and i < len_of(t.keys) - 1) then
      var dx = 1.0
      var dy = curve_y(k[1] + k[side] / tl_scale()) - curve_y(k[1])
      var far = 42 / (dx * dx + dy * dy) ^ 0.5
      append_list(out, [side, tl_x(k[0]) + dx * far * way, curve_y(k[1]) + dy * far * way])
    end
  end
  return out
end
# What is under the mouse: ["slope", track, key, side], ["key", list of keys], ["event", e] or null
fn tl_hit() then
  var top = tl_box[1] + TL_HEAD
  if mouse_y < top then
    for e in anim.events then
      if abs(mouse_x - tl_x(e[0]) - 4) < 9 then
        return ["event", e]
      end
    end
    return null
  end
  var found = []
  if anim_curves then
    for n in range(0, len_of(anim.tracks)) then
      if curve_shown(n) then
        var t = anim.tracks[n]
        for i in range(0, len_of(t.keys)) then
          for s in slope_grips(t, i) then
            if abs(mouse_x - s[1]) < 7 and abs(mouse_y - s[2]) < 7 then
              return ["slope", t, t.keys[i], s[0]]
            end
          end
          if abs(mouse_x - tl_x(t.keys[i][0])) < 7 and abs(mouse_y - curve_y(t.keys[i][1])) < 7 then
            found = [t.keys[i]]
          end
        end
      end
    end
  else
    var rows = anim_list()
    var n = floor((mouse_y - top + tl_top) / ROW_H)
    if n >= 0 and n < len_of(rows) then
      var best = 7.0                 # the nearest moment, and there all keys of the row
      var at = -1.0
      for pass in [0, 1] then
        for i in range(0, len_of(anim.tracks)) then
          var t = anim.tracks[i]
          if rows[n][0] == "all" or (rows[n][0] == "thing" and rows[n][1] == t.path) or (rows[n][0] == "track" and rows[n][1] == i) then
            for k in t.keys then
              var far = abs(mouse_x - tl_x(k[0]))
              if pass == 0 and far < best then
                best = far
                at = k[0]
              elif pass == 1 and at >= 0 and k[0] == at then
                append_list(found, k)
              end
            end
          end
        end
      end
    end
  end
  if len_of(found) > 0 then
    return ["key", found]
  end
  return null
end
fn tl_input() then
  var x = tl_box[0]
  var y = tl_box[1]
  var w = tl_box[2]
  var h = tl_box[3]
  if over(x, y, w, h) then
    if wheel != 0 then
      if held[353] then
        tl_from = clamp(tl_from - wheel * 60 / tl_scale(), 0, anim.long)
      else                           # the moment under the mouse stays where it is
        var at = tl_time(mouse_x)
        tl_zoom = clamp(tl_scale() * 1.18 ^ wheel, 2, 4000)
        tl_from = clamp(at - (mouse_x - x - 12) / tl_zoom, 0, 3600)
      end
    end
    if clicked[2] then
      tl_drag = ["pan"]
    elif clicked[1] or clicked[3] then
      var hit = tl_hit()
      if hit == null and mouse_y < y + 22 then
        tl_drag = ["scrub"]
      elif hit == null then
        if not held[353] then
          pick_none()
        end
        if clicked[3] then
          anim_at = tl_snap(tl_time(mouse_x))
          open_menu("action", [["anim key", "Add Keys Here"], ["anim signal", "Add a Signal Here"], ["anim paste", "Paste Keys"], ["-", ""], ["anim all", "Select All"], ["anim fit", "Show Everything"], ["anim loopend", "End All Where They Began"]], mouse_x, mouse_y, 170)
        elif clicks == 2 and mouse_y < y + TL_HEAD then
          anim_at = tl_snap(tl_time(mouse_x))
          anim_action("signal")
        elif clicks == 2 and anim_curves and anim_track >= 0 then
          put_key(anim.tracks[anim_track], tl_snap(tl_time(mouse_x)), round_to(curve_v(mouse_y), 0.001))[5] = 1
        else
          tl_drag = ["box", mouse_x, mouse_y]
        end
      elif hit[0] == "slope" then
        tl_drag = hit
      else
        var list = [hit[1]]
        var flag = 4
        if hit[0] == "key" then
          list = hit[1]
          flag = 5
        end
        var all = true
        for k in list then
          all = all and k[flag]
        end
        if held[353] then
          for k in list then
            k[flag] = 0 + (not all)
          end
        elif not all then
          pick_none()
          for k in list then
            k[flag] = 1
          end
        end
        if clicked[3] and hit[0] == "key" then
          open_menu("action", key_menu(), mouse_x, mouse_y, 170)
        elif clicked[3] then
          open_menu("action", [["anim delete", "Delete Signal"]], mouse_x, mouse_y, 140)
        else
          var held_keys = []
          for p in picked_keys() then
            append_list(held_keys, [p[1], p[1][0], p[1][1]])
          end
          for e in anim.events then
            if e[4] then
              append_list(held_keys, [e, e[0], null])
            end
          end
          tl_drag = ["keys", mouse_x, mouse_y, held_keys, list[0][0], false]
        end
      end
    end
  end
  if tl_drag == null then
    return 0
  end
  var kind = tl_drag[0]
  if not button[1] and not (kind == "pan" and button[2]) then
    if kind == "keys" then
      settle_keys()
    end
    tl_drag = null
    return 0
  end
  if kind == "scrub" then
    anim_play = false
    anim_on = true
    anim_at = clamp(tl_snap(tl_time(mouse_x)), 0, anim.long)
  elif kind == "pan" then
    tl_from = clamp(tl_from - look_x / tl_scale(), 0, 3600)
  elif kind == "box" then
    box_pick()
  elif kind == "slope" then
    var k = tl_drag[2]
    var dt = tl_time(mouse_x) - k[0]
    if (tl_drag[3] == 4 and dt > 0.002) or (tl_drag[3] == 3 and dt < -0.002) then
      var s = (curve_v(mouse_y) - k[1]) / dt
      k[tl_drag[3]] = s
      if not held[354] then          # Alt breaks the curve in two
        k[7 - tl_drag[3]] = s
      end
    end
  elif kind == "keys" then
    if abs(mouse_x - tl_drag[1]) + abs(mouse_y - tl_drag[2]) > 3 then
      tl_drag[5] = true
    end
    if tl_drag[5] then
      var by = tl_snap(tl_drag[4] + (mouse_x - tl_drag[1]) / tl_scale()) - tl_drag[4]
      if held[353] and anim_curves then
        by = 0.0                     # Shift: only up and down
      end
      for o in tl_drag[3] then
        o[0][0] = clamp(o[1] + by, 0, 3600)
        if anim_curves and o[2] != null then
          o[0][1] = round_to(o[2] + curve_v(mouse_y) - curve_v(tl_drag[2]), 0.001)
        end
      end
      for t in anim.tracks then
        sort_keys(t)
      end
    end
  end
end
fn box_pick() then
  var x0 = clamp(mouse_x, 0, tl_drag[1])
  var x1 = clamp(mouse_x, tl_drag[1], 99999)
  var y0 = clamp(mouse_y, 0, tl_drag[2])
  var y1 = clamp(mouse_y, tl_drag[2], 99999)
  if x1 - x0 + y1 - y0 < 5 then
    return 0
  end
  var rows = anim_list()
  for n in range(0, len_of(rows)) then
    if rows[n][0] == "track" then
      var t = anim.tracks[rows[n][1]]
      for k in t.keys then
        var px = tl_x(k[0])
        var py = tl_box[1] + TL_HEAD + n * ROW_H - tl_top + 9
        if anim_curves then
          py = curve_y(k[1])
        end
        k[5] = 0 + (px >= x0 and px <= x1 and py >= y0 and py <= y1 and (not anim_curves or curve_shown(rows[n][1])))
      end
    end
  end
end
# After moving: two keys at one moment become one, the moved one wins. The clip grows when a key lies behind its end.
fn settle_keys() then
  if not tl_drag[5] then
    return 0
  end
  for t in anim.tracks then
    var left = []
    for k in t.keys then
      var covered = false
      if not k[5] then
        for o in t.keys then
          if o[5] and abs(o[0] - k[0]) < 0.004 then
            covered = true
          end
        end
      end
      if not covered then
        append_list(left, k)
        if k[0] > anim.long then
          anim.long = k[0]
          tl_zoom = 0.0
        end
      end
    end
    t.keys = left
  end
end
# The line under it: the numbers of the chosen key or signal.
fn tl_details(x, y, w) then
  fill(C_HEAD, x, y, w, 26)
  fill(C_LINE, x, y, w, 1)
  for e in anim.events then
    if e[4] then
      label("At", x + 8, y + 18, C_DIM)
      e[0] = clamp(ui_number("event at", e[0], 0.01, x + 24, y + 4, 48, 19), 0, 3600)
      label("send", x + 80, y + 18, C_DIM)
      e[1] = ui_text("event name", e[1], x + 114, y + 4, 90, 19)
      label("to", x + 212, y + 18, C_DIM)
      e[3] = ui_pick("event object", e[3], "object", "thing", x + 230, y + 4, 130, 19)
      if e[3] == "" and focus != "event object" then
        label("itself", x + 236, y + 18, C_DIM)
      end
      label("value", x + 368, y + 18, C_DIM)
      e[2] = ui_text("event value", e[2], x + 404, y + 4, 70, 19)
      return 0
    end
  end
  var list = picked_keys()
  if len_of(list) == 0 then
    var words = "Wheel: zoom.  Drag over keys to select them.  Right click: more."
    label(fit(words, w - 16), x + 8, y + 18, C_DIM)
    return 0
  end
  var k = list[0][1]
  if len_of(list) == 1 then
    label("At", x + 8, y + 18, C_DIM)
    var at = clamp(ui_number("key at", k[0], 0.01, x + 24, y + 4, 52, 19), 0, 3600)
    if at != k[0] then
      k[0] = at
      sort_keys(list[0][0])
    end
    label("Value", x + 84, y + 18, C_DIM)
    k[1] = ui_number("key value", k[1], 0.01, x + 118, y + 4, 60, 19)
  else
    label(to_string(len_of(list)) + " keys", x + 8, y + 18, C_TEXT)
  end
  label("Way to the next", x + 190, y + 18, C_DIM)
  var kind = ui_choice("key ease", k[2], word_for(EASES, k[2]), EASES, x + 286, y + 4, 116, 19)
  if kind != k[2] then
    set_ease(kind)
  end
end

# The way of the chosen object through the scene, drawn while it is posed.
fn motion_path() then
  if posed == null then
    return 0
  end
  var who = anim_who()
  for l in posed[1] then
    if l[0].id == who.id and l[5] != null then
      var p = l[5]
      if p.uses[0] then
        var rows = []
        for prop in ["x", "y", "z"] then
          var i = track_named(p.path, prop)
          append_list(rows, null)
          if i >= 0 then
            rows[len_of(rows) - 1] = anim.tracks[i]
          end
        end
        var lines = []
        var before = null
        for i in range(0, 61) then
          var at = path_point(p, rows, anim.long * i / 60.0)
          if before != null then
            append_list(lines, [before[0], before[1], before[2], at[0], at[1], at[2]])
          end
          before = at
        end
        call(gl, "glLineWidth", SIG_F, [2.2 * win_w / (ui_w + 0.0)])
        ink([1.0, 0.75, 0.2], 1)
        lines_3d(lines)
        call(gl, "glPointSize", SIG_F, [7.0 * win_w / (ui_w + 0.0)])
        begin_shape(0)
        for t in rows then
          if t != null then
            for k in t.keys then
              var at = path_point(p, rows, k[0])
              vertex(at[0], at[1], at[2])
            end
          end
        end
        end_shape()
      end
    end
  end
end
fn path_point(p, rows, at) then
  var v = []
  for t in rows then
    if t == null then
      append_list(v, 0.0)
    else
      append_list(v, value_at(t, at))
    end
  end
  var d = p.dirs
  var off = []
  for j in [0, 1, 2] then
    append_list(off, d[0][j] * v[0] + d[1][j] * v[1] + d[2][j] * v[2])
  end
  if p.over == null then
    return [p.spot[0] + off[0], p.spot[1] + off[1], p.spot[2] + off[2]]
  end
  var o = placement(p.over)
  var a = axes(o[3], o[4], o[5])
  var out = [o[0], o[1], o[2]]
  for i in [0, 1, 2] then
    var far = p.spot[i] * o[6 + i] + off[i] * o[6 + i] / (p.over_size[i] + 0.0)
    out = [out[0] + a[i][0] * far, out[1] + a[i][1] * far, out[2] + a[i][2] * far]
  end
  return out
end
