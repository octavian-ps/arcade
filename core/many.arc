# The game loop in big scenes (from CROWD_FROM things on). In small ones every list is simply made anew when something comes
# or goes. Here only what came, went or was switched is looked at, so thousands of still things cost nothing.
# many_on is only true while a game runs, the editor always takes the simple way.

var many_on = false
var many_lazy = false            # very many: what scripts switch is looked up once per picture, while it is drawn, not twice.
var MANY_LAZY = 6000             # shortcut: scripts of what was switched on then start one picture later, that saves 2 ms at 20000
var many_ids = []                # number of a thing -> thing
var many_parts = []              # things that have components
var many_seen = 0                # so many things of the list are known here
var many_count = 0               # gives everyone a rank, so all lists keep the order of the scene
var many_woken = []              # got components since the last survey
var many_gone = []               # removed since the last picture
var many_bulk = false            # so many go at once that their colliders are sorted out together
var many_stamp = 0               # counts changes of names
var many_known = []              # [name, all things with it, stamp, how many things there were]

fn many_begin() then             # a scene was opened
  many_on = false
  if len_of(things) < CROWD_FROM and not has_areas() then
    return 0
  end
  if not peek_ready() then
    return 0
  end
  many_on = true
  fresh_parts = false
  many_lazy = len_of(things) >= MANY_LAZY
  many_ids = []
  many_parts = []
  many_kinds = []
  many_seen = 0
  many_woken = []
  many_switched = []
  many_gone = []
  many_known = []
  many_stamp = many_stamp + 1
  hull_begin()
  many_link()
  crowd_told = []
  crowd_ready()
  crowd_list()
end
fn has_areas() then              # the scene may become large while it is played
  for t in things then
    if part_of(t, "world_area") != null then
      return true
    end
  end
  return false
end
fn with_parts() then
  if many_on then
    many_link()
    return many_parts
  end
  return things
end
# All things that have a component of this kind, or whole scene when it is small: whoever asks looks again anyway.
var many_kinds = []              # [kind, things, so many of many_parts were looked at]
fn with_part(kind) then
  if not many_on then
    return things
  end
  many_link()
  var k = null
  for o in many_kinds then
    if o[0] == kind then
      k = o
    end
  end
  if k == null then
    k = [kind, [], 0]
    append_list(many_kinds, k)
  end
  for i in range(k[2], len_of(many_parts)) then
    var t = many_parts[i]
    for p in t.parts then
      if p.kind == kind then
        append_list(k[1], t)
        break
      end
    end
  end
  k[2] = len_of(many_parts)
  return k[1]
end
# Puts a thing into a list that is kept in the order of the scene. New ones belong to the end, so that is where it begins to look.
fn many_into(list, t) then
  var i = len_of(list)
  while i > 0 then
    var o = list[i - 1]
    if o.rank < t.rank then
      break
    end
    if o.rank == t.rank then
      return 0
    end
    i = i - 1
  end
  append_list(list, t)
  var k = len_of(list) - 1
  while k > i then
    list[k] = list[k - 1]
    k = k - 1
  end
  list[i] = t
end
# What link_things() does, only for those that are new.
fn many_link() then
  var n = len_of(things)
  if many_seen >= n then
    return 0
  end
  var first = many_seen
  many_seen = n
  while len_of(many_ids) <= next_id then
    append_list(many_ids, null)
  end
  for i in range(first, n) then
    var t = things[i]
    many_count = many_count + 1
    t.rank = many_count
    t.kids = []
    many_ids[t.id] = t
    t.listed = len_of(t.parts) > 0
    if t.listed then
      append_list(many_parts, t)
    end
  end
  for i in range(first, n) then
    var t = things[i]
    if t.parent != 0 then
      var over = null
      if t.parent < len_of(many_ids) then
        over = many_ids[t.parent]
      end
      if over == null then
        t.parent = 0
      else
        append_list(over.kids, t)
        if over.last == null then
          over.last = placement(over)
        end
      end
    end
    t.parent_was = t.parent
  end
  for i in range(first, n) then
    var t = things[i]
    if t.parent == 0 then
      switch_on(t, t.active)
    elif many_ids[t.parent].rank <= many_count - (n - first) then
      switch_on(t, many_ids[t.parent].on and t.active)
    end
    if len_of(t.kids) == 0 then
      t.last = null
    elif t.parent == 0 then
      many_into(roots, t)
    end
  end
end
fn many_unkid(over, t) then
  var left = []
  for k in over.kids then
    if k.rank != t.rank then
      append_list(left, k)
    end
  end
  over.kids = left
  if len_of(left) == 0 then
    over.last = null
  end
end
# Everybody who may have something to do from now on.
fn many_enlist(t) then
  if t.on and t.awake == 0 and not t.gone then
    wake_things([t])
  end
  if t.awake then
    for p in t.parts then
      if p.brain != null then
        if p.hooks[1] then
          many_into(updaters, t)
        end
        if p.hooks[4] then
          many_into(laters, t)
        end
      end
    end
  end
  if t.feels then
    many_into(feelers, t)
  end
end
# What a script switched or hung somewhere else. link_things() does this at once, and before that every picture does.
var many_switched = []           # these may have to be woken by the next survey
fn many_relink() then
  crowd_list()
  crowd_look()
  many_link()
  many_told()
end
fn many_told() then
  var told = crowd_told
  crowd_told = []
  for t in told then
    if t.gone == 0 and t.rank > 0 then
      if t.parent != t.parent_was then
        var over = null
        if t.parent_was != 0 then
          over = many_ids[t.parent_was]
          if over != null then
            many_unkid(over, t)
          end
        end
        over = null
        if t.parent > 0 and t.parent < len_of(many_ids) then
          over = many_ids[t.parent]
        end
        if over == null then
          t.parent = 0
        else
          append_list(over.kids, t)
          if over.last == null then
            over.last = placement(over)
          end
          if over.parent == 0 then
            many_into(roots, over)
          end
        end
        if t.parent == 0 and len_of(t.kids) > 0 then
          many_into(roots, t)
        end
        t.parent_was = t.parent
        t.active_was = -1
      end
      if t.active != t.active_was then
        t.active_was = t.active
        var on = t.active
        if t.parent != 0 then
          on = many_ids[t.parent].on and t.active
        end
        switch_on(t, on)
        append_list(many_switched, t)
      end
    end
  end
  if len_of(told) > 0 then
    many_stamp = many_stamp + 1  # one of them may have another name now
  end
end
fn many_survey() then
  if many_lazy then
    crowd_list()
    many_link()
    many_told()
  else
    many_relink()
  end
  var list = many_switched
  many_switched = []
  for t in list then
    for k in branch(t) then
      if len_of(k.parts) > 0 then
        many_enlist(k)
      end
    end
  end
  while len_of(many_woken) > 0 then
    list = many_woken
    many_woken = []
    for t in list then
      if t.rank > 0 then
        if len_of(t.parts) > 0 then
          if not t.listed then
            t.listed = true
            many_into(many_parts, t)
          end
          many_kinds = []
          append_list(crowd_redo, t)
        end
        many_enlist(t)
      end
    end
  end
  if fresh_parts then            # a component changed what others want to be called for, like the cutscene
    updaters = []
    laters = []
    feelers = []
    for t in many_parts then
      many_enlist(t)
    end
  end
  fresh_parts = false
end
# Takes out what was removed.
fn many_sweep() then
  many_link()
  var missing = 0
  for t in many_gone then
    missing = missing + (many_ids[t.id] != null)
    many_ids[t.id] = null
  end
  many_cut(things, missing)
  many_bulk = len_of(many_gone) > 30
  many_seen = len_of(things)
  for t in many_gone then
    many_leave(t)
    unbake(t)
    if t.parent != 0 then
      if many_ids[t.parent] != null then
        many_unkid(many_ids[t.parent], t)
      end
    end
  end
  many_swept()
  many_gone = []
  many_stamp = many_stamp + 1
  for k in many_kinds then
    with_part(k[0])
    k[1] = not_gone(k[1])
  end
  many_parts = not_gone(many_parts)
  for k in many_kinds then
    k[2] = len_of(many_parts)
  end
  updaters = not_gone(updaters)
  laters = not_gone(laters)
  feelers = not_gone(feelers)
  roots = not_gone(roots)
end
fn many_leave(t) then            # physics forgets a thing that is gone
  if t.hulls != null then
    wake_near(t)
    many_drop(t)
  end
  if many_bulk and t.rig != null then
    t.rig.gone = 1
    t.rig = null
  else
    drop_rig(t)
  end
end
fn many_swept() then
  if many_bulk then
    many_bulk = false
    hulls = not_gone(hulls)
    loose = not_gone(loose)
    movers = not_gone(movers)
    rigs = not_gone(rigs)
  end
end
# Takes so many that are gone out of a long list. Mostly these are the youngest, so it begins at the end.
fn many_cut(list, missing) then
  var over = []
  while missing > 0 and len_of(list) > 0 then
    var o = list[len_of(list) - 1]
    pop_list(list)
    if o.gone then
      missing = missing - 1
    else
      append_list(over, o)
    end
  end
  for i in range(0, len_of(over)) then
    append_list(list, over[len_of(over) - 1 - i])
  end
end
fn many_drop(t) then             # the colliders of a thing, see drop_hulls()
  var free = 0
  for h in t.hulls then
    h.moving = 2
    leave_cells(h)
    hull_take(h)
    if h.rig == null then
      free = free + 1
    else
      h.rig.hulls = not_gone(h.rig.hulls)
      weigh(h.rig)
    end
  end
  if t.model != null then
    if t.model.land != null then # its trees and stones stop being solid with it
      for h in plant_hulls then
        if h.t.id == t.id then
          h.moving = 2
          leave_cells(h)
        end
      end
      plant_hulls = not_gone(plant_hulls)
      hulls = not_gone(hulls)
    end
  end
  if not many_bulk then
    many_cut(hulls, len_of(t.hulls))
    many_cut(loose, free)
    movers = not_gone(movers)
  end
  t.hulls = null
end
# All things of a name, for find() and find_all().
fn many_named(name) then
  for k in many_known then
    if k[0] == name then
      if k[2] != many_stamp then
        k[1] = []
        k[2] = many_stamp
        k[3] = 0
      end
      for i in range(k[3], len_of(things)) then
        if things[i].name == name then
          append_list(k[1], things[i])
        end
      end
      k[3] = len_of(things)
      return k[1]
    end
  end
  if len_of(many_known) > 40 then
    many_known = []
  end
  append_list(many_known, [name, [], many_stamp, 0])
  return many_named(name)
end

# ---- colliders without a body: only those are looked at whose thing has moved ----
var hull_watch = null
var hull_places = []             # place -> collider or null
var hull_free = []
fn hull_begin() then
  if hull_watch == null then
    hull_watch = new_watch([PEEK_PLACE])
  end
  var none = peek_fields(peek_none)
  for i in range(0, len_of(hull_places)) then
    if hull_places[i] != null then
      watch_put(hull_watch, i, none)
    end
  end
  hull_places = []
  hull_free = []
  hull_watch.rows = 0
end
fn hull_put(h) then
  if many_lazy and h.t.crowd_cell != null then
    return 0                     # the drawing notices when it moves, see crowd_roam()
  end
  if len_of(hull_free) == 0 then
    var row = hull_watch.rows
    watch_room(hull_watch, (row + 1) * WATCH_ROW)
    hull_watch.rows = row + 1
    for i in range(0, WATCH_ROW) then
      append_list(hull_places, null)
      append_list(hull_free, (row + 1) * WATCH_ROW - 1 - i)
    end
  end
  h.place = hull_free[len_of(hull_free) - 1]
  pop_list(hull_free)
  hull_places[h.place] = h
  watch_put(hull_watch, h.place, peek_fields(h.t))
end
fn hull_take(h) then
  if h.place >= 0 then
    hull_places[h.place] = null
    watch_put(hull_watch, h.place, peek_fields(peek_none))
    append_list(hull_free, h.place)
    h.place = -1
  end
end
fn hull_moved() then             # those whose thing is somewhere else now. They count as movers from here on
  var out = with_all([], movers)
  var part = hull_watch.parts[0]
  watch_look(hull_watch)
  for row in part.news then
    for i in watch_who(part, row, 0, part.bytes) then
      var h = hull_places[i]
      if h != null then
        watch_put(hull_watch, i, peek_fields(h.t))
        if moved(h.t, h.was) then
          append_list(out, h)
          hull_take(h)
        end
      end
    end
    watch_keep(part, row)
  end
  return out
end
