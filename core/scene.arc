# The scene: things, how they are stored, how they collide and how they are drawn.
import "./draw.arc"
import "./sound.arc"
import "./settings.arc"

var LOOKS = ["plain", "metal", "wood", "stone", "grass", "checks", "brick", "concrete", "rust", "tiles", "water", "marble", "glass", "skin", "cloth", "car paint"]
var ROOT = getenv("ENGINE_ROOT")         # where the engine lives
var PROJECT = getenv("ENGINE_PROJECT")   # where the open project lives
var SAVES = getenv("ENGINE_SAVES")       # what the player keeps. A built game has a folder of its own for it
if SAVES == "" then
  SAVES = PROJECT
end

class Thing                        # the first 24 stand in this order for peek.arc, which reads them straight from memory
  var id = 0
  var name = ""
  var shape = "box"
  var look = "plain"
  var parent = 0                   # id of the thing it hangs on, 0 = none
  var active = 1
  var gone = 0
  var casts = 1                    # its shadow falls on others
  var on = 1                       # active, and all its parents too, see link_things()
  var visible = 1
  var x = 0.0
  var y = 0.0
  var z = 0.0
  var rx = 0.0
  var ry = 0.0
  var rz = 0.0
  var sx = 1.0
  var sy = 1.0
  var sz = 1.0
  var r = 0.8
  var g = 0.8
  var b = 0.8
  var glow = 0.0
  var look_n = 0                   # the number of its look, see dress()
  var parts = []                   # its components, see Part
  var prefab = "-"                 # the prefab this was made from
  # worked out by link_things()
  var kids = []
  var last = null
  var rank = 0                     # its place in the scene, see many.arc
  var listed = false
  var active_was = 1
  var parent_was = 0
  # only used while playing
  var speed_x = 0.0                # metres per second, for things with a Physics Body
  var speed_y = 0.0
  var speed_z = 0.0
  var on_ground = 0
  var area = 0                     # belongs to a World Area
  var stays = 0                    # it does not go when its World Area goes, see stream.arc
  var brain = null                 # the first of its own scripts while the game runs
  var awake = 0                    # its components have been started
  var feels = 0                    # one of them wants to know about touches
  var touching = []
  var near = []
  var rig = null                   # its physics body
  var hulls = null                 # its colliders
  var hx = 0.5                     # half the size of the box around it
  var hy = 0.5
  var hz = 0.5
  # remembered by the drawing, see dress()
  var shape_was = ""
  var look_was = ""
  var model = null
  var pic = 0
  var mat = null                   # its material made of blocks, see material.arc
  var sheer = false                # and whether one can see through it
  var mat_set = null               # values a script gave it: [name, value]
  var mat_over = null              # what differs from the material, ready for the card
  var said = null                  # its numbers as text, see thing_line()
  var key = 0.0
  var key_turn = -1
  var still = 0
  var baked = 0                    # display list that draws it completely, 0 = none
  var loose = false                # it moves, so decals leave it alone, see is_loose()
  var loose_turn = -1
  var moves = null                 # animated models: [movement, pose, speed, seconds, pose before], see animate()
  var motion = null                # a clip that plays on it, see motion.arc
  var pose = null                  # animated models: [pose, next pose, how far between them]
  var fig = null                   # what its bones do, see bones.arc
  var lod = 0                      # how coarse it is drawn, see lod.arc
  var lod_turn = -1
  var flat = null                  # draws it among the sprites, see flat.arc
  var hid = false                  # it was behind something in the last picture, see occlusion.arc
  # its place in a big scene, see crowd.arc
  var slot = -1
  var crowd_kind = null            # what it is drawn together with, null = on its own
  var crowd_cell = null            # and where, null = it moves
  var crowd_at = 0
  var crowd_role = 0               # 1 drawn on its own, 2 a lamp
  var crowd_turn = 0
  var crowd_fresh = false
end
# One component of a thing. kind is the name of its file without .arc
class Part
  var kind = ""
  var on = 1
  var vals = []                    # values that differ from the file: [name, text]
  var brain = null                 # the running script object
  var hooks = null
  var flat = null                # its values for the 2D drawing in the editor, see flat.arc
  var cost = 0.0                 # only for the Profiler, see profile.arc
  var cost_turn = -1
  var cost_top = false
end
class World
  var sun_turn = 40.0
  var sun_height = 50.0
  var sun = 1.0
  var r = 0.62
  var g = 0.74
  var b = 0.88
  var ambient = 0.6
  var fog = 0.012
  var gravity = 20.0
  var bloom = 0.35
end

var things = []
var world = World()
var next_id = 1

fn new_thing(name, shape) then
  var t = Thing()
  t.id = next_id
  next_id = next_id + 1
  t.name = name
  t.shape = shape
  append_list(things, t)
  return t
end
fn thing_by_id(id) then
  if many_on and id >= 0 and id < len_of(many_ids) then
    return many_ids[id]
  end
  for t in things then
    if t.id == id then
      return t
    end
  end
  return null
end

# ---- families ----
# Finds everyone's children. Run it after things were added, removed or moved to another parent.
fn link_things() then
  if many_on then
    return many_relink()
  end
  var index = []
  for i in range(0, next_id + 1) then
    append_list(index, null)
  end
  for t in things then
    index[t.id] = t
    t.kids = []
  end
  for t in things then
    if t.parent != 0 then
      if index[t.parent] == null then
        t.parent = 0
      else
        append_list(index[t.parent].kids, t)
      end
    end
  end
  for t in things then
    if len_of(t.kids) == 0 then
      t.last = null                # a later child must not be moved by old changes
    elif t.last == null then
      t.last = placement(t)
    end
    if t.parent == 0 then
      switch_on(t, t.active)
    end
  end
end
# What link_things() does, for a family that was just made. The others only have to be looked at when one of them was switched or
# hung somewhere else since the last time. That matters when hundreds are spawned at once.
fn link_family(made) then
  if many_on then
    return many_link()
  end
  if len_of(made) == 0 then
    return 0
  end
  for t in things then
    if t.active != t.active_was or t.parent != t.parent_was then
      if t.id < made[0].id then
        return link_things()
      end
    end
  end
  for t in made then
    t.kids = []
  end
  for t in made then
    if t.parent != 0 then
      append_list(made[t.parent - made[0].id].kids, t)
    end
  end
  for t in made then
    t.active_was = t.active
    t.parent_was = t.parent
    t.last = null
    if len_of(t.kids) > 0 then
      t.last = placement(t)
    end
    if t.parent == 0 then
      switch_on(t, t.active)
    end
  end
end
fn switch_on(t, on) then
  t.on = on
  for k in t.kids then
    switch_on(k, on and k.active)
  end
end
# a thing and everything below it, parents first
fn branch(t) then
  var out = [t]
  for k in t.kids then
    for b in branch(k) then
      append_list(out, b)
    end
  end
  return out
end
# Lights and cameras have no size: their scale fields hold other settings.
fn is_marker(t) then
  return t.shape == "light" or t.shape == "spot" or t.shape == "camera"
end
fn placement(t) then
  if is_marker(t) then
    return [t.x, t.y, t.z, t.rx, t.ry, t.rz, 1, 1, 1]
  end
  return [t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx, t.sy, t.sz]
end
# All positions are world positions. When a parent moved, turned or grew, its children are taken along.
fn follow_parents() then
  for t in things then
    if t.parent == 0 and len_of(t.kids) > 0 then
      follow(t)
    end
  end
end
fn follow(t) then
  if len_of(t.kids) > 0 then
    var now = placement(t)
    if t.last != null then
      var changed = false
      for i in range(0, 9) then
        if now[i] != t.last[i] then
          changed = true
        end
      end
      if changed then
        for k in t.kids then
          take_along(k, t.last, now)
        end
      end
    end
    t.last = now
    for k in t.kids then
      follow(k)
    end
  end
end
fn take_along(k, old, now) then
  var a = axes(old[3], old[4], old[5])
  var b = axes(now[3], now[4], now[5])
  var rel = [k.x - old[0], k.y - old[1], k.z - old[2]]
  var at = [now[0], now[1], now[2]]
  for i in [0, 1, 2] then
    var ratio = 1.0
    if old[6 + i] != 0 then
      ratio = now[6 + i] / (old[6 + i] + 0.0)
    end
    var part = dot(rel, a[i]) * ratio
    for j in [0, 1, 2] then
      at[j] = at[j] + b[i][j] * part
    end
    if ratio != 1 and not is_marker(k) then
      if i == 0 then
        k.sx = k.sx * ratio
      elif i == 1 then
        k.sy = k.sy * ratio
      else
        k.sz = k.sz * ratio
      end
    end
  end
  k.x = at[0]
  k.y = at[1]
  k.z = at[2]
  if old[3] != now[3] or old[4] != now[4] or old[5] != now[5] then
    var turned = []
    for v in axes(k.rx, k.ry, k.rz) then
      var o = [0.0, 0.0, 0.0]
      for i in [0, 1, 2] then
        var d = dot(v, a[i])
        for j in [0, 1, 2] then
          o[j] = o[j] + b[i][j] * d
        end
      end
      append_list(turned, o)
    end
    set_axes(k, turned)
  end
end
# the opposite of axes(): turns three directions back into angles
fn set_axes(t, m) then
  var k = 180 / PI
  t.rx = asin(clamp(-m[2][1], -1, 1)) * k
  if abs(m[2][1]) > 0.99999 then
    t.ry = atan2(-m[0][2], m[0][0]) * k
    t.rz = 0.0
  else
    t.ry = atan2(m[2][0], m[2][2]) * k
    t.rz = atan2(m[0][1], m[1][1]) * k
  end
end

# ---- components ----
fn add_part(t, kind) then
  var p = Part()
  p.kind = kind
  append_list(t.parts, p)
  return p
end
fn part_of(t, kind) then
  for p in t.parts then
    if p.kind == kind then
      return p
    end
  end
  return null
end
fn set_val(p, name, value) then
  for v in p.vals then
    if v[0] == name then
      v[1] = value
      return 0
    end
  end
  append_list(p.vals, [name, value])
end
fn drop_val(p, name) then
  var left = []
  for v in p.vals then
    if v[0] != name then
      append_list(left, v)
    end
  end
  p.vals = left
end
# Text may hold any letter, so the few that separate things in the file are written as %1 to %6.
var SEPARATORS = ["%", "|", ";", "=", "\t", "\n"]
fn pack(words) then
  for i in range(0, 6) then
    if find_in(words, SEPARATORS[i]) >= 0 then
      words = join(split_string(words, SEPARATORS[i]), "%" + to_string(i + 1))
    end
  end
  return words
end
fn unpack(words) then
  if find_in(words, "%") < 0 then
    return words
  end
  for i in [5, 4, 3, 2, 1, 0] then
    words = join(split_string(words, "%" + to_string(i + 1)), SEPARATORS[i])
  end
  return words
end
fn parts_text(t) then
  var out = []
  for p in t.parts then
    var one = [p.kind, to_string(p.on)]
    for v in p.vals then
      if v != null then              # null marks a component of a running game that is still to start
        append_list(one, v[0] + "=" + pack(v[1]))
      end
    end
    append_list(out, join(one, ";"))
  end
  if len_of(out) == 0 then
    return "-"
  end
  return join(out, "|")
end
# Numbers from a file that somebody may have damaged: never an error, and nothing endless.
fn file_number(s) then
  var v = to_float(s)
  if v != v or v > 1000000000000000.0 or v < -1000000000000000.0 then
    return 0.0
  end
  return v
end
fn parts_from(t, text) then
  if text != "-" and text != "" then
    for one in split_string(text, "|") then
      var w = split_string(one, ";")
      var p = add_part(t, w[0])
      for i in range(1, len_of(w)) then
        if i == 1 then
          p.on = [1, 0][w[1] == "0"]
        else
          var pair = split_string(w[i], "=")
          if len_of(pair) > 1 then
            append_list(p.vals, [pair[0], unpack(pair[1])])
          end
        end
      end
    end
  end
end
# Scenes from the first two versions had one script and one kind of body per thing.
fn parts_from_old(t, body, script, vars) then
  if body != "none" then
    var kind = "box_collider"
    if t.shape == "ball" then
      kind = "ball_collider"
    elif t.shape == "cylinder" then
      kind = "drum_collider"
    elif t.shape == "cone" then
      kind = "cone_collider"
    end
    var c = add_part(t, kind)
    if body == "sensor" then
      set_val(c, "trigger", "true")
    elif body == "falling" then
      var b = add_part(t, "physics_body")
      if script != "-" then
        set_val(b, "stay_upright", "true")
      end
    end
  end
  if script != "-" then
    var p = add_part(t, script)
    if vars != "-" then
      for v in split_string(vars, ";") then
        var pair = split_string(v, "=")
        if len_of(pair) == 2 then
          append_list(p.vals, pair)
        end
      end
    end
  end
end

# ---- saving and loading: one line per thing, fields separated by tabs ----
# parent is the line number of the parent within the same text, 0 = none
fn thing_line(t, parent) then
  var v = [t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx, t.sy, t.sz, t.r, t.g, t.b, t.glow]
  var same = t.said != null                  # writing numbers is slow, so the last text is kept
  if same then
    var old = t.said[0]
    for i in range(0, 13) then
      if v[i] != old[i] then
        same = false
        break
      end
    end
  end
  if not same then
    var s = ""
    for i in range(0, 12) then
      s = s + "\t" + num(v[i])
    end
    t.said = [v, s, num(v[12])]
  end
  return "thing\t" + t.name + "\t" + t.shape + t.said[1] + "\t" + t.look + "\t" + t.said[2] + "\tnone\t-\t" + to_string(parent) + "\t" + t.prefab + "\t" + to_string(t.active) + ["\tnoshadow\t", "\t-\t"][t.casts != 0] + parts_text(t) + "\n"
end
fn lines_for(list) then
  var place = []
  for i in range(0, next_id + 1) then
    append_list(place, 0)
  end
  var n = 1
  for t in list then
    place[t.id] = n
    n = n + 1
  end
  var s = ""
  var all = []
  for t in list then
    append_list(all, thing_line(t, place[t.parent]))
  end
  return s + join(all, "")
end
fn thing_from(p) then             # p has at least 19 fields, things_from looks after that
  var t = new_thing(p[1], p[2])
  t.x = file_number(p[3])
  t.y = file_number(p[4])
  t.z = file_number(p[5])
  t.rx = file_number(p[6])
  t.ry = file_number(p[7])
  t.rz = file_number(p[8])
  t.sx = file_number(p[9])
  t.sy = file_number(p[10])
  t.sz = file_number(p[11])
  t.r = file_number(p[12])
  t.g = file_number(p[13])
  t.b = file_number(p[14])
  t.look = p[15]
  t.glow = file_number(p[16])
  if len_of(p) > 22 then              # files from the first version end here
    t.parent = to_int(file_number(p[19]))
    t.prefab = p[20]
    t.active = [1, 0][p[21] == "0"]
  end
  if len_of(p) > 23 then
    t.casts = 0 + (p[22] != "noshadow")
    parts_from(t, p[23])
  elif len_of(p) > 22 then
    parts_from_old(t, p[17], p[18], p[22])
  else
    parts_from_old(t, p[17], p[18], "-")
  end
  return t
end
# Adds all things in a text and returns them. ids: give them these ids again (for undo), or null.
# A file that was damaged never stops anything: a broken line is left out with a note, and a thing that would be
# its own ancestor loses that parent.
fn things_from(text, ids) then
  var made = rows_from(text, ids)
  link_things()
  return made
end
fn rows_from(text, ids) then     # the same, but they are not linked with their parents yet
  if find_in(text, "\r") >= 0 then           # line ends from Windows
    text = join(split_string(text, "\r"), "")
  end
  var made = []
  var rows = []                              # one for every line, null for a broken one: parents are counted in lines
  for line in split_string(text, "\n") then
    if cut(line, 0, 6) == "thing\t" then
      var p = split_string(line, "\t")
      if len_of(p) < 19 then
        print("A damaged line of a scene or prefab was left out: " + cut(line, 6, 46))
        append_list(rows, null)
      else
        append_list(made, thing_from(p))
        append_list(rows, made[len_of(made) - 1])
      end
      breathe()
    end
  end
  if ids != null then
    for i in range(0, len_of(made)) then
      made[i].id = ids[i]
      next_id = clamp(next_id, ids[i] + 1, 999999999)
    end
  end
  var n = len_of(rows)
  var up = []                                # the line of everyone's parent, n for none
  var state = []                             # 0 not looked at, -1 fine, else the walk that came by
  for t in rows then
    var to = n
    if t != null then
      if t.parent > 0 and t.parent <= n then
        if rows[t.parent - 1] != null then
          to = t.parent - 1
        end
      end
    end
    append_list(up, to)
    append_list(state, [0, -1][t == null])
    breathe()
  end
  append_list(state, -1)
  for i in range(0, n) then
    var j = i
    while state[j] == 0 then
      state[j] = i + 1
      j = up[j]
    end
    if state[j] == i + 1 then                # the way up came back to itself
      print(rows[j].name + " was its own parent in a scene or prefab. It stands alone now.")
      up[j] = n
    end
    j = i
    while state[j] == i + 1 then
      state[j] = -1
      j = up[j]
    end
    breathe()
  end
  for i in range(0, n) then
    if rows[i] != null then
      rows[i].parent = 0
      if up[i] < n then
        rows[i].parent = rows[up[i]].id
      end
    end
  end
  return made
end
fn scene_text() then
  var s = "world"
  for v in [world.sun_turn, world.sun_height, world.sun, world.r, world.g, world.b, world.ambient, world.fog, world.gravity, world.bloom] then
    s = s + "\t" + num(v)
  end
  return s + "\n" + lines_for(things)
end
fn scene_from(text, ids) then
  for t in things then
    unbake(t)
  end
  things = []
  next_id = 1
  var p = split_string(split_string(text, "\n")[0], "\t")
  if p[0] == "world" and len_of(p) > 9 then
    world.sun_turn = file_number(p[1])
    world.sun_height = file_number(p[2])
    world.sun = file_number(p[3])
    world.r = file_number(p[4])
    world.g = file_number(p[5])
    world.b = file_number(p[6])
    world.ambient = file_number(p[7])
    world.fog = file_number(p[8])
    world.gravity = file_number(p[9])
    if len_of(p) > 10 then
      world.bloom = file_number(p[10])
    end
  end
  things_from(text, ids)
end

# ---- prefabs: a thing with its children, saved to be used again and again ----
# A file of the project in whatever folder it lies, or else the one an add-on brings along.
# A name nobody has yet leads to the folder that is open in the Project panel: new files are written there.
var new_folder = ""              # "" or "enemies/"
fn asset_file(folder, name) then
  var own = PROJECT + "/" + [folder + "/", ""][folder == ""] + name
  if not exists(own) then
    if len_of(project_files) == 0 then
      read_files(PROJECT)
    end
    var at = file_named(name)
    if at != "" and exists(PROJECT + "/" + at) then
      return PROJECT + "/" + at
    end
    own = PROJECT + "/" + new_folder + name
    for a in list_files(PROJECT + "/addons", "") then
      var path = PROJECT + "/addons/" + a + "/" + folder + "/" + name
      if exists(path) and not exists(PROJECT + "/addons/" + a + "/.off") then
        return path
      end
    end
  end
  return own
end
# Where changes to this file go: those of an add-on and of the engine stay as they are, the project gets its own.
fn own_file(path) then
  if find_in(path, PROJECT + "/") == 0 and find_in(path, PROJECT + "/addons/") < 0 then
    return path
  end
  return PROJECT + "/" + new_folder + last_name(path)
end
fn scene_path(name) then
  return asset_file("", name + ".scene")
end
fn prefab_path(name) then
  return asset_file("prefabs", name + ".prefab")
end
# Copies a whole family to a new place and returns the copy of the topmost thing.
fn copy_family(t, x, y, z) then
  var made = rows_from(lines_for(branch(t)), null)
  link_family(made)
  shift_family(made, x - t.x, y - t.y, z - t.z)
  return made[0]
end
fn shift_family(list, dx, dy, dz) then
  for m in list then
    m.x = m.x + dx
    m.y = m.y + dy
    m.z = m.z + dz
    m.last = placement(m)
    measure(m)
  end
end
var prefab_texts = null          # [name, text], only while playing: the editor writes these files
fn prefab_text(name) then
  if prefab_texts != null then
    for p in prefab_texts then
      if p[0] == name then
        return p[1]
      end
    end
  end
  if not exists(prefab_path(name)) then
    RuntimeError("Prefab not found: " + name)
  end
  var text = read_text(prefab_path(name))
  if prefab_texts != null then
    append_list(prefab_texts, [name, text])
  end
  return text
end
fn add_prefab(name, x, y, z) then
  var made = rows_from(prefab_text(name), null)
  link_family(made)
  shift_family(made, x - made[0].x, y - made[0].y, z - made[0].z)
  made[0].prefab = name
  return made[0]
end

# ---- directions ----
# The three axes of a turned thing: [right, up, back], each [x, y, z].
fn axes(rx, ry, rz) then
  var k = PI / 180
  var cx = cos(rx * k)
  var sx = sin(rx * k)
  var cy = cos(ry * k)
  var sy = sin(ry * k)
  var cz = cos(rz * k)
  var sz = sin(rz * k)
  return [
    [cy * cz + sy * sx * sz, cx * sz, cy * sx * sz - sy * cz],
    [sy * sx * cz - cy * sz, cx * cz, sy * sz + cy * sx * cz],
    [sy * cx, -sx, cy * cx]
  ]
end
fn dot(a, b) then
  return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]
end

# Half the size of the upright box around a thing.
fn measure(t) then
  var a = abs(t.sx) / 2
  var b = abs(t.sy) / 2
  var c = abs(t.sz) / 2
  if t.rx == 0 and t.rz == 0 and t.ry == 0 then
    t.hx = a
    t.hy = b
    t.hz = c
    return 0
  end
  var m = axes(t.rx, t.ry, t.rz)
  t.hx = abs(m[0][0]) * a + abs(m[1][0]) * b + abs(m[2][0]) * c
  t.hy = abs(m[0][1]) * a + abs(m[1][1]) * b + abs(m[2][1]) * c
  t.hz = abs(m[0][2]) * a + abs(m[1][2]) * b + abs(m[2][2]) * c
end
