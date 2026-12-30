# Worlds made of several scenes. A thing with the component World Area brings its scene into the running game when the player
# comes near, and takes it away again. All that happens in small pieces between the pictures, so the game never stands still:
# whoever reads or builds something large calls breathe() now and then. While an area is loaded and the time for this picture
# is used up, breathe() lets the game play and draw one whole picture and only then goes on.
# shortcut: a .png picture, a .mesh model and one line of a .land file are read in one go, use .webp and terrains up to 256 squares

var AREA_MS = 2.5                # so long it works in every picture
var AREA_PIECE = 80              # so many things join or leave the game in one picture: everybody who keeps lists of them has work then
class Area
  var t = null                   # the thing with the component
  var part = null
  var state = 0                  # 0 away, 1 here, 2 cannot be loaded
  var wanted = 0                 # a script wants it here (1) or away (-1). 0 = the distance decides
  var rows = []                  # its things in the order of the file. null: was not taken along
  var memory = null              # for every row how it was when the player left, or "gone"
  var whole = false              # all of it is here
  var notes = null               # while it goes: its new memory
end
var areas = []
var area_mail = []               # signals for things that were not there: [name, signal, value]
var AREA_MAIL_MOST = 300         # shortcut: more are forgotten, the oldest first. Some never arrive, as their thing is gone for good
var area_count = 0
var area_busy = false            # one is on its way in or out
var area_scene = 0               # number of the scene in which that began
var area_hidden = false          # things is a list of its own at the moment, the game goes on with area_world
var area_world = []

fn areas_find() then             # a scene was opened, its scripts do not run yet but may already send signals in their start
  areas = []
  for t in things then
    if part_of(t, "world_area") != null then
      var a = Area()
      a.t = t
      append_list(areas, a)
    end
  end
  areas_recall()
end
fn areas_begin() then            # what is near is there from the first picture on
  var list = []
  for a in areas then
    a.part = part(a.t, "world_area")
    if a.part != null then       # it may be switched off
      append_list(list, a)
    end
  end
  areas = list
  if area_busy then              # the old scene is still at it and will notice
    return 0
  end
  var n = scene_count
  for a in areas then
    if n == scene_count then
      if area_far(a) <= a.part.distance then
        area_load(a)
      end
    end
  end
end
fn area_eye() then
  var t = find("Player")
  if t == null then
    return camera
  end
  return t
end
fn area_far(a) then              # metres from the player to its edge, 0 inside
  var e = area_eye()
  var x = clamp(abs(e.x - a.t.x) - a.part.width / 2, 0, 1000000000)
  var z = clamp(abs(e.z - a.t.z) - a.part.depth / 2, 0, 1000000000)
  return (x * x + z * z) ^ 0.5
end
fn areas_tick() then             # at the end of every step
  if area_busy or len_of(areas) == 0 or quit then
    return 0
  end
  var best = null
  var near = 1000000000.0
  for a in areas then
    if a.state < 2 and not a.t.gone then
      var far = area_far(a)
      if a.state == 0 and (a.wanted == 1 or (a.wanted == 0 and a.t.on and far <= a.part.distance)) and far < near then
        best = a
        near = far
      elif a.state == 1 and best == null and (a.wanted == -1 or (a.wanted == 0 and far > a.part.distance * 1.15 + 5)) then
        best = a                 # a little further than where it came, or it would come and go at the border
      end
    end
  end
  if best != null then
    area_busy = true
    area_scene = scene_count
    pause_at = perf_counter() + AREA_MS / 1000
    if best.state == 0 then
      area_load(best)
    else
      area_leave(best)
    end
    pause_at = 0.0
    area_busy = false
    if area_scene != scene_count then
      areas_begin()              # another scene was opened meanwhile, its areas had to wait
    end
  end
end
fn area_pause() then             # called by breathe(): one picture of the game
  pause_at = 0.0
  var mine = things
  var hidden = area_hidden
  if hidden then
    things = area_world
    area_hidden = false
  end
  var went = 0
  if remote then
    went = run_inside_editor(true)
  else
    went = run_window(true)
  end
  if not went then
    quit = true
  end
  if hidden then
    area_world = things
    things = mine
    area_hidden = true
  end
  if area_scene == scene_count and not quit then
    pause_at = perf_counter() + AREA_MS / 1000
  end
end
fn area_load(a) then
  var n = scene_count
  var path = scene_path(a.part.scene)
  if a.part.scene == "" or not exists(path) or a.part.scene == scene_name then
    print("The World Area " + a.t.name + " has no scene that can be loaded: " + a.part.scene)
    a.state = 2
    return 0
  end
  # 1. make its things, unseen
  area_world = things
  things = []
  area_hidden = true
  var made = rows_from(read_text(path), null)
  var kids = []                  # row -> rows below it
  var place = []                 # number of a thing -> row
  var first = 1000000000
  for t in made then
    append_list(kids, [])
    first = clamp(first, 0, t.id)
  end
  for i in range(0, len_of(made)) then
    while len_of(place) <= made[i].id - first then
      append_list(place, 0)
    end
    place[made[i].id - first] = i
    breathe()
  end
  for i in range(0, len_of(made)) then
    if made[i].parent != 0 then
      append_list(kids[place[made[i].parent - first]], i)
    end
    breathe()
  end
  var families = []
  for i in range(0, len_of(made)) then
    if made[i].parent == 0 then
      # so that an area can also be played alone, it may have a camera and a player
      if made[i].shape != "camera" and made[i].name != "Player" then
        append_list(families, area_family(made, kids, i, []))
      end
    end
    breathe()
  end
  a.rows = []
  area_count = area_count + 1
  for t in made then
    append_list(a.rows, null)
  end
  var ready = []
  for f in families then
    var kept = []
    for i in f then
      var t = made[i]
      var was = null
      if a.memory != null then
        was = a.memory[i]
      end
      if was == null then
        t.x = t.x + a.t.x
        t.y = t.y + a.t.y
        t.z = t.z + a.t.z
      elif was != "gone" then
        area_place(t, was)
      end
      if was != "gone" then
        a.rows[i] = t
        t.area = area_count
        append_list(kept, i)
      end
    end
    for i in kept then
      var t = made[i]
      if t.parent != 0 then
        if a.rows[place[t.parent - first]] == null then
          t.parent = 0
        end
      end
      dress(t)
      if t.model != null then
        if t.model.land != null then
          send_land(t.model.land)
        elif many_on and t.model.poses == 1 and t.model.list != 0 then
          crowd_shape(t.model)   # or that would be done for all of them when they join
        end
      end
      breathe()
    end
    if len_of(kept) > 0 then
      append_list(ready, kept)
    end
  end
  things = area_world
  area_hidden = false
  if n != scene_count then       # somebody left the scene meanwhile
    return 0
  end
  # 2. let them join the game, family by family
  a.state = 1
  var count = 0
  for f in ready then
    for i in f then
      append_list(things, a.rows[i])
    end
    count = count + len_of(f)
    if many_on and count >= AREA_PIECE then
      count = 0
      link_new()
      breathe_now()
      if n != scene_count then
        return 0
      end
    end
  end
  link_new()
  breathe_now()
  if n != scene_count then
    return 0
  end
  # 3. now all of them are there and can find each other
  for f in ready then
    var list = []
    for i in f then
      var t = a.rows[i]
      if not t.gone and len_of(t.parts) > 0 then
        append_list(list, t)
      end
    end
    count = count + len_of(list)
    if count >= AREA_PIECE then
      count = 0
      breathe_now()
      if n != scene_count then
        return 0
      end
    end
    if len_of(list) > 0 then
      wake_things(list)
      if a.memory != null then
        for i in f then
          if a.memory[i] != null and a.memory[i] != "gone" then
            area_recall(a.rows[i], a.memory[i])
          end
        end
      end
      breathe()
      if n != scene_count then
        return 0
      end
    end
  end
  a.whole = true
  var mail = area_mail
  area_mail = []
  for m in mail then
    if len_of(find_all(m[0])) > 0 then
      send_to(m[0], m[1], m[2])
    else
      append_list(area_mail, m)
    end
  end
  send(a.t, "area here", 1)
end
fn area_family(made, kids, i, out) then
  append_list(out, i)
  for k in kids[i] then
    area_family(made, kids, k, out)
  end
  return out
end
fn area_leave(a) then
  var n = scene_count
  send(a.t, "area gone", 1)
  a.state = 0
  a.whole = false
  a.notes = []
  for i in range(0, len_of(a.rows)) then
    append_list(a.notes, area_row(a, i))
    breathe()
    if n != scene_count then
      return 0
    end
  end
  var leaving = []
  var staying = []
  for t in a.rows then
    if t != null then
      if not t.gone and area_owns(t) then
        area_hush(t)
        append_list(leaving, t)  # it keeps its mark: a game that is saved meanwhile must not take it along
      else
        append_list(staying, t)
      end
    end
  end
  for t in staying then
    t.area = 0
  end
  a.memory = null
  if a.part.remembers then
    a.memory = a.notes
  end
  a.notes = null
  a.rows = []
  # children before their parents: remove() also takes what a parent has got from somewhere else
  var count = 0
  for i in range(0, len_of(leaving)) then
    var t = leaving[len_of(leaving) - 1 - i]
    if not t.gone then
      for k in t.kids then       # was hung onto something that goes now, but stays itself
        if not k.gone then
          k.parent = 0
        end
      end
      t.kids = []
      remove(t)
      count = count + 1
      if count >= AREA_PIECE then
        count = 0
        breathe_now()
        if n != scene_count then
          return 0
        end
      end
    end
  end
end
fn area_owns(t) then             # does it go when its area goes? Not when it hangs on something else, such as the hand of the player
  if t.area == 0 or t.stays then
    return false
  end
  var from = t.area
  while t.parent != 0 then
    t = thing_by_id(t.parent)
    if t == null then
      return true
    end
    if t.area != from or t.stays then
      return false
    end
  end
  return true
end

# ---- what is remembered of a thing ----
var AREA_VALUES = ["int", "float", "string", "list"]
fn area_plain(v) then            # numbers, texts and lists of them. Other things are not the same when one comes back
  var kind = typeof(v)
  if kind == "list" then
    for w in v then
      if not area_plain(w) then
        return false
      end
    end
    return true
  end
  return contains(AREA_VALUES, kind)
end
fn area_copy(v) then
  if typeof(v) != "list" then
    return v
  end
  var out = []
  for w in v then
    append_list(out, area_copy(w))
  end
  return out
end
fn area_row(a, i) then           # what is remembered of one row of its file: null, "gone" or how it is now
  var t = a.rows[i]
  if t == null then
    if a.memory == null then
      return null
    end
    return a.memory[i]
  elif t.gone or not area_owns(t) then
    return "gone"
  end
  return area_note(t)
end
fn area_note(t) then
  var parts = []
  for p in t.parts then
    var values = []
    if p.brain != null and not contains(SAVE_NOT, p.kind) then
      for f in brain_fields(p.kind, p.brain) then
        if area_plain(f[1]) and not contains(SAVE_NOT, p.kind + "." + f[0]) then
          append_list(values, [f[0], area_copy(f[1])])
        end
      end
    end
    append_list(parts, [p.kind, p.on, values])
  end
  return [[t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx, t.sy, t.sz, t.r, t.g, t.b, t.glow], t.name, t.shape, t.look, t.active, t.visible, t.casts, parts]
end
fn area_hush(t) then             # or its sounds would go on without it
  for p in t.parts then
    if p.brain != null then
      for f in brain_fields(p.kind, p.brain) then
        if typeof(f[1]) == "Voice" then
          voice_stop(f[1])
        end
      end
    end
  end
end
fn area_place(t, was) then       # before it joins the game
  var v = was[0]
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
  t.name = was[1]
  t.shape = was[2]
  t.look = was[3]
  t.active = was[4]
  t.visible = was[5]
  t.casts = was[6]
  for i in range(0, len_of(was[7])) then     # components a script added are there again too
    if i >= len_of(t.parts) then
      add_part(t, was[7][i][0])
    end
    t.parts[i].on = was[7][i][1]
  end
end
fn area_recall(t, was) then      # after its scripts have started, as that sets their values back
  for i in range(0, clamp(len_of(was[7]), 0, len_of(t.parts))) then
    var p = t.parts[i]
    if p.brain != null and p.kind == was[7][i][0] then
      for v in was[7][i][2] then
        put_field(p.kind, p.brain, v[0], area_copy(v[1]))
      end
    end
  end
  area_place(t, was)
end

# ---- saved games, see saving.arc: the things of areas are not saved with the scene but as what their area remembers ----
var area_keep = []               # [scene, name of the area, memory, wanted]. A name of "" holds the mail
fn areas_state() then
  var out = []
  for k in area_keep then
    if k[0] != scene_name then
      append_list(out, k)
    end
  end
  for a in areas then
    var memory = a.memory
    if a.whole or a.notes != null then       # else it is away, or not all of it has come yet
      memory = []
      if a.notes != null then                # on its way out
        memory = copy_list(a.notes)
      end
      for i in range(len_of(memory), len_of(a.rows)) then
        append_list(memory, area_row(a, i))
      end
      if not a.part.remembers then
        memory = null
      end
    end
    append_list(out, [scene_name, a.t.name, memory, a.wanted])
  end
  if len_of(area_mail) > 0 then
    append_list(out, [scene_name, "", copy_list(area_mail), 0])
  end
  return out
end
fn areas_recall() then
  area_mail = []
  for k in area_keep then
    if k[0] == scene_name and k[1] == "" then
      area_mail = copy_list(k[2])
    end
  end
  for a in areas then
    for k in area_keep then
      if k[0] == scene_name and k[1] == a.t.name then
        a.memory = k[2]
        a.wanted = k[3]
      end
    end
  end
end
fn areas_leave(keep) then        # another scene comes. keep: this one is remembered, see the component Saved
  var out = []
  for k in areas_state() then
    if keep or k[0] != scene_name then
      append_list(out, k)
    end
  end
  area_keep = out
  areas = []
end

# ---- commands ----
fn area_named(name) then
  for a in areas then
    if a.t.name == name then
      return a
    end
  end
  print("There is no World Area with the name " + name)
  return null
end
fn area_want(name, how) then
  var a = area_named(name)
  if a != null then
    a.wanted = how
  end
end
fn load_area(name) then          # it comes and stays, however far away the player is
  area_want(name, 1)
end
fn leave_area(name) then         # it goes and does not come back by itself
  area_want(name, -1)
end
fn auto_area(name) then          # the distance decides again
  area_want(name, 0)
end
fn area_here(name) then          # is it loaded? Its things come in one after another, so this is 1 only when all are there
  var a = area_named(name)
  if a == null then
    return 0
  end
  return a.state == 1 and a.whole
end
fn area_post(name, signal, value) then   # send_to() found nobody. It waits until an area brings somebody with this name
  var away = false
  for a in areas then
    away = away or (a.state < 2 and not a.whole)
  end
  if away then
    if len_of(area_mail) >= AREA_MAIL_MOST then
      var left = []
      for i in range(to_int(AREA_MAIL_MOST / 2), len_of(area_mail)) then
        append_list(left, area_mail[i])
      end
      area_mail = left
    end
    append_list(area_mail, [name, signal, value])
  end
end
