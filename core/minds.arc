# Fighting and thinking: stats, effects over time, abilities, teams, and what the component Mind needs.
# The facts come from the tables effects and abilities. A few are there without any table.

var paces = []                   # [id, how much faster or slower it walks]: only those that are not 1
var paces_stale = true
var afflicted = []               # [thing, effect, seconds left, seconds to the next bite, who did it]
var team_pairs = []              # [team, team, friends?]: what differs from "different teams fight"
var fighters = []                # everybody with Stats or a Mind
var fighter_teams = []           # [team, [those it fights against]], worked out a few times a second
var fighter_clock = 0.0
var hurt_kind = ""               # what kind of harm is on its way, see hurt()
var hurt_by = null
var mind_spent = 0.0             # seconds spent on finding ways in this picture

fn minds_reset() then            # a new scene
  fighters = []
  fighter_teams = []
  fighter_clock = 0.0
  paces_stale = true
  if len_of(load_state) == 0 then
    var left = []
    for a in afflicted then      # only the player goes on burning
      if a[0].name == "Player" then
        append_list(left, a)
      end
    end
    afflicted = left
  end
end
fn is_there(t) then
  if t == null then
    return false
  end
  return t.on and not t.gone and not lies_down(t)
end
fn lies_down(t) then             # its Health is at zero, and it takes its time to fall
  var h = part(t, "health")
  if h == null then
    return false
  end
  return h.falling > 0
end
fn fall_down(t) then             # the movement "die", for an Animator the param with this name
  var m = part(t, "mind")
  if m != null then
    m.strike = 0.0
    m.show_only(m, t, "die")
  else
    send(t, "die", 1)
    var b = body_of(t)
    if b != null and part(t, "animator") == null then
      if body_can(b, ["die"]) != "" then
        animate(b, "die", 1)
      end
    end
  end
end

# ---- stats ----
# What somebody is worth: its Stats, the levels, what it wears and what lies on it. Unknown names are 0.
fn stat_sum(t, name) then        # [added, times]
  var add = 0.0
  var times = 1.0
  var s = part(t, "stats")
  if s != null then
    if name == "level" then
      return [s.level, 1.0]
    elif name == "strength" then
      add = add + s.strength
    elif name == "armor" then
      add = add + s.armor
    end
    for c in changes_from(s.resists) then
      if c[0] == name then
        add = add + c[1]
      end
    end
    if s.level > 1 then
      for c in changes_from(s.growth) then
        if c[0] == name then
          add = add + c[1] * (s.level - 1)
          times = times * c[2] ^ (s.level - 1)
        end
      end
    end
  end
  if t.name == "Player" then
    for w in worn then
      for c in changes_from(item_fact(w[1], "gives", "")) then
        if c[0] == name then
          add = add + c[1]
          times = times * c[2]
        end
      end
    end
  end
  for a in afflicted then
    if a[0].id == t.id then
      for c in changes_from(table_or("effects", a[1], "changes", "")) then
        if c[0] == name then
          add = add + c[1]
          times = times * c[2]
        end
      end
    end
  end
  return [add, times]
end
fn stat_of(t, name) then         # stat_of(me, "strength")
  if t == null then
    return 0
  end
  var s = stat_sum(t, name)
  return s[0] * s[1]
end
fn find_paces() then             # "speed *0.5" halves, "speed +20" is a fifth faster
  paces_stale = false
  var list = []
  for a in afflicted then
    append_list(list, a[0])
  end
  if len_of(worn) > 0 then
    var p = find("Player")
    if p != null then
      append_list(list, p)
    end
  end
  paces = []
  for t in list then
    var s = stat_sum(t, "speed")
    var k = clamp((1 + s[0] / 100.0) * s[1], 0, 10)
    if k != 1 then
      append_list(paces, [t.id, k])
    end
  end
end
fn pace_times(t) then
  if paces_stale then
    find_paces()
  end
  for p in paces then
    if p[0] == t.id then
      return p[1]
    end
  end
  return 1.0
end
fn give_points(t, count) then    # experience. Enough of it is a new level
  var s = part(t, "stats")
  if s == null or count <= 0 then
    return 0
  end
  s.experience = s.experience + count
  var need = s.next_level * s.level
  while need > 0 and s.experience >= need and s.level < 1000 then
    s.experience = s.experience - need
    s.level = s.level + 1
    need = s.next_level * s.level
    paces_stale = true
    s.fit(s, t)
    send(t, "heal", 1000000)
    send(t, "level", s.level)
    if t.name == "Player" then
      tell_news(tr("Level") + " " + to_string(s.level), 0)
      sound("win")
    end
  end
end

# ---- teams ----
fn team_of(t) then
  var s = part(t, "stats")
  if s != null then
    if s.team != "" then
      return s.team
    end
  elif t.name != "Player" and part(t, "mind") == null then
    return ""
  end
  return ["enemies", "players"][t.name == "Player"]
end
fn team_named(words) then        # the name of a team or of somebody in it
  var t = find(words)
  if t != null then
    if team_of(t) != "" then
      return team_of(t)
    end
  end
  return words
end
fn teams_fight(a, b) then
  if a == b or a == "" or b == "" then
    return false
  end
  for p in team_pairs then
    if (p[0] == a and p[1] == b) or (p[0] == b and p[1] == a) then
      return not p[2]
    end
  end
  return a != "neutral" and b != "neutral"
end
fn make_friends(a, b, friends) then          # make_friends("Player", "wolves", true)
  a = team_named(a)
  b = team_named(b)
  var left = []
  for p in team_pairs then
    if not ((p[0] == a and p[1] == b) or (p[0] == b and p[1] == a)) then
      append_list(left, p)
    end
  end
  append_list(left, [a, b, friends])
  team_pairs = left
  fighter_clock = 0.0
end
fn hostile(a, b) then            # would a fight b?
  if a == null or b == null then
    return false
  end
  return teams_fight(team_of(a), team_of(b))
end
fn foes_of(team) then            # everybody this team fights, from a list made a few times a second
  for f in fighter_teams then
    if f[0] == team then
      return f[1]
    end
  end
  var out = []
  for t in fighters then
    if is_there(t) then
      if teams_fight(team, team_of(t)) then
        append_list(out, t)
      end
    end
  end
  var p = find("Player")         # without Stats it has not joined
  if p != null then
    if part(p, "stats") == null and part(p, "health") != null and teams_fight(team, "players") then
      append_list(out, p)
    end
  end
  append_list(fighter_teams, [team, out])
  return out
end
fn join_fighters(t) then
  for f in fighters then
    if f.id == t.id then
      return 0
    end
  end
  append_list(fighters, t)
  fighter_teams = []
end

# ---- harm ----
fn hurt(t, amount, kind, by) then            # hurt(other, 20, "fire", me)
  if t == null then
    return 0
  end
  hurt_kind = kind
  hurt_by = by
  send(t, "hurt", amount)
  hurt_kind = ""
  hurt_by = null
end
fn hurt_after(t, amount) then    # what is left of it behind armor and resistances
  var s = part(t, "stats")
  if s == null and len_of(afflicted) == 0 and len_of(worn) == 0 then
    return amount
  end
  if s != null then
    s.hurt_by = [hurt_by, now_thing][hurt_by == null]
  end
  if amount > 0 then
    var armor = stat_of(t, "armor")
    if armor > 0 then
      amount = amount * 100.0 / (100 + armor)
    end
    if hurt_kind != "" then
      amount = amount * (1 - clamp(stat_of(t, hurt_kind), -400, 100) / 100.0)
    end
  end
  return amount
end
fn fallen(t) then                # somebody with Health has just died
  quest_event("defeat", t.name, 1)
  if t.prefab != "-" and t.prefab != t.name then
    quest_event("defeat", t.prefab, 1)
  end
  var s = part(t, "stats")
  var p = find("Player")
  if s != null and p != null then
    if s.gives > 0 and not same(t, p) then
      var by = p                 # guns and traps have no team, so they count for the player
      if s.hurt_by != null then
        if team_of(s.hurt_by) != "" then
          by = s.hurt_by
        end
      end
      if team_of(by) == team_of(p) then
        give_points(p, s.gives)
      end
    end
  end
  afflicted = without_things(afflicted, t)
  paces_stale = true
end
fn without_things(list, t) then
  var out = []
  for a in list then
    if a[0].id != t.id then
      append_list(out, a)
    end
  end
  return out
end

# ---- effects over time ----
fn affect(t, name) then          # affect(other, "burning")
  if t == null or name == "" then
    return 0
  end
  if not table_has("effects", name) then
    print("There is no effect " + name + " in the table effects.")
    return 0
  end
  var kind = table_or("effects", name, "kind", "")
  if kind != "" then
    if stat_of(t, kind) >= 100 then
      return 0
    end
  end
  paces_stale = true
  for a in afflicted then
    if a[0].id == t.id and a[1] == name then
      a[2] = table_or("effects", name, "seconds", 4) + 0.0
      return 0
    end
  end
  append_list(afflicted, [t, name, table_or("effects", name, "seconds", 4) + 0.0, 1.0, hurt_by])
  var show_it = table_or("effects", name, "particles", "")
  if show_it != "" then
    play_effect(show_it, t.x, t.y, t.z)
  end
  send(t, "effect", name)
end
fn cure(t, name) then            # "" takes away everything
  if t == null then
    return 0
  end
  var left = []
  for a in afflicted then
    if a[0].id != t.id or (a[1] != name and name != "") then
      append_list(left, a)
    end
  end
  afflicted = left
  paces_stale = true
end
fn has_effect(t, name) then
  if t == null then
    return false
  end
  for a in afflicted then
    if same(a[0], t) and a[1] == name then
      return true
    end
  end
  return false
end
fn effects_step(dt) then
  if len_of(afflicted) == 0 then
    return 0
  end
  var over = false
  for a in copy_list(afflicted) then
    a[2] = a[2] - dt
    a[3] = a[3] - dt
    if a[2] <= 0 or not is_there(a[0]) then
      over = true
    elif a[3] <= 0 then
      a[3] = a[3] + 1.0
      var t = a[0]
      var n = table_or("effects", a[1], "hurts", 0)
      var c = read_vector(table_or("effects", a[1], "color", "1,1,1"))
      if len_of(c) > 2 then
        burst(t.x, t.y + abs(t.sy) * 0.3, t.z, 5, 1.5, c[0], c[1], c[2])
      end
      if n > 0 then
        hurt(t, n, table_or("effects", a[1], "kind", ""), a[4])
      elif n < 0 then
        send(t, "heal", 0 - n)
      end
    end
  end
  if over then
    var left = []
    for a in afflicted then
      if a[2] > 0 and is_there(a[0]) then
        append_list(left, a)
      end
    end
    afflicted = left
    paces_stale = true
  end
end

# ---- abilities ----
fn ability_list(t) then
  var a = part(t, "abilities")
  if a == null then
    return []
  end
  return words_list(a.list)
end
fn words_list(words) then        # "bite, fireball" -> ["bite", "fireball"]
  var out = []
  for w in split_string(words, ",") then
    if trim(w) != "" then
      append_list(out, trim(w))
    end
  end
  return out
end
fn ability_wait(t, name) then    # seconds until it can be used again
  var a = part(t, "abilities")
  if a != null then
    for w in a.waits then
      if w[0] == name then
        return clamp(w[1], 0, 100000)
      end
    end
  end
  return 0
end
# Does it now, when its pause is over. target can be null: then it goes where the one who does it looks.
fn use_ability(t, name, target) then
  if t == null then
    return false
  elif not table_has("abilities", name) then
    print("There is no ability " + name + " in the table abilities.")
    return false
  end
  if ability_wait(t, name) > 0 or pace_times(t) == 0 or lies_down(t) then
    return false
  end
  var a = part(t, "abilities")
  if a != null then
    var left = []
    for w in a.waits then
      if w[0] != name then
        append_list(left, w)
      end
    end
    append_list(left, [name, table_or("abilities", name, "wait", 1) + 0.0])
    a.waits = left
  end
  do_ability(t, name, target)
  return true
end
fn do_ability(t, name, target) then
  var way = table_or("abilities", name, "way", "near")
  var reach = table_or("abilities", name, "reach", 2)
  var show_it = table_or("abilities", name, "particles", "")
  sound_near(table_or("abilities", name, "sound", ""), t, 1, 30)
  body_move(t, table_or("abilities", name, "move", ""))
  if way == "self" then
    ability_hits(name, t, t)
    if show_it != "" then
      play_effect(show_it, t.x, t.y, t.z)
    end
  elif way == "shot" then
    shoot_ability(t, name, target)
  else
    if show_it != "" then
      play_effect(show_it, t.x, t.y, t.z)
    elif way == "around" then
      for i in range(0, 24) then
        bit(t.x, t.y, t.z, cos(i * 0.2618) * reach * 2, 0.6, sin(i * 0.2618) * reach * 2, 0.45, 0.22, 0.6, 0.85, 1, 0, 1)
      end
    end
    for o in hit_by(t, reach, way == "near") then
      ability_hits(name, t, o)
    end
  end
end
fn hit_by(t, reach, in_front) then           # everybody with Health in reach whom t may hurt
  var out = []
  var mine = team_of(t)
  var d = ahead(t)
  for o in things then
    if o.on and not o.gone and o.id != t.id and abs(o.y - t.y) < reach + 1.5 then
      var dx = o.x - t.x
      var dz = o.z - t.z
      var far = (dx * dx + dz * dz) ^ 0.5 - clamp(abs(o.sx) / 2, 0, 1.5)
      if far < reach and part(o, "health") != null then
        if not in_front or far < 0.4 or dx * d[0] + dz * d[2] > 0.35 * (dx * dx + dz * dz) ^ 0.5 then
          var team = team_of(o)
          if (team == "" and mine == "players") or teams_fight(mine, team) then
            append_list(out, o)
          end
        end
      end
    end
  end
  return out
end
fn ability_hits(name, by, t) then
  var n = table_or("abilities", name, "damage", 0)
  if n > 0 then
    hurt(t, n + stat_of(by, "strength"), table_or("abilities", name, "kind", ""), by)
  elif n < 0 then
    send(t, "heal", 0 - n)
  end
  if is_there(t) then
    hurt_by = by
    affect(t, table_or("abilities", name, "effect", ""))
    hurt_by = null
  end
end
fn shoot_ability(t, name, target) then
  var goal = null
  var y = t.y + abs(t.sy) * 0.2
  if target != null then
    goal = [target.x, target.y, target.z]
  elif t.name == "Player" then               # where the middle of the picture is
    var c = ahead(camera)
    var hit = ray(camera.x + c[0] * 0.2, camera.y + c[1] * 0.2, camera.z + c[2] * 0.2, c[0], c[1], c[2], 60, t)
    if camera.rx < -60 then                  # seen from above: straight ahead
      var d = ahead(t)
      goal = [t.x + d[0] * 20, y, t.z + d[2] * 20]
    elif hit != null then
      goal = [hit.x, hit.y, hit.z]
    else
      goal = [camera.x + c[0] * 60, camera.y + c[1] * 60, camera.z + c[2] * 60]
    end
  else
    var d = ahead(t)
    goal = [t.x + d[0] * 20, y, t.z + d[2] * 20]
  end
  var dx = goal[0] - t.x
  var dy = goal[1] - y
  var dz = goal[2] - t.z
  var far = (dx * dx + dy * dy + dz * dz) ^ 0.5 + 0.001
  var out = clamp((abs(t.sx) + abs(t.sz)) / 4, 0.2, 2) + 0.3
  var s = null
  var made = table_or("abilities", name, "prefab", "")
  if made != "" and exists(prefab_path(made)) then
    s = add_prefab(made, t.x, y, t.z)
  else
    s = new_thing("Shot", "ball")
    s.sx = 0.32
    s.sy = 0.32
    s.sz = 0.32
    var c = read_vector(table_or("effects", table_or("abilities", name, "effect", ""), "color", "1,0.8,0.4"))
    s.r = c[0]
    s.g = c[1]
    s.b = c[2]
    s.glow = 1.0
  end
  s.x = t.x + dx / far * out
  s.y = y + dy / far * out
  s.z = t.z + dz / far * out
  s.ry = atan2(0 - dx, 0 - dz) * 180 / PI
  s.rx = atan2(dy, (dx * dx + dz * dz) ^ 0.5) * 180 / PI
  add_part(s, "ability_shot")
  wake_all(s)
  part(s, "ability_shot").ability = name
  part(s, "ability_shot").owner = t
  part(s, "ability_shot").left = table_or("abilities", name, "reach", 20) + 0.0
end

# ---- the figure of somebody: a model with movements on it or below it, or an Animator ----
fn body_of(t) then
  for b in branch(t) then
    if b.model != null then
      if len_of(b.model.moves) > 0 then
        return b
      end
    end
  end
  return null
end
fn body_can(b, names) then       # the first of these movements the model has, or ""
  for n in names then
    for m in b.model.moves then
      if m[0] == n then
        return n
      end
    end
  end
  return ""
end
fn body_move(t, name) then       # plays it once, on top of standing and walking
  if name == "" then
    return 0
  end
  var m = part(t, "mind")
  if m != null then
    if m.begun == name then      # a Mind began with it when it swung
      m.begun = ""
      return 0
    end
  end
  send(t, name, 1)               # an Animator may have a param with this name
  if m != null then
    m.show_once(m, t, name)
  end
end

# ---- what the component Mind needs ----
fn mind_way(t, foot, x, y, z) then           # like nav_search_for, but all minds together get one millisecond a picture
  if nav == null then
    return [[x, z]]
  end
  if mind_spent > 0.001 then
    return null
  end
  var from = perf_counter()
  var out = find_way(t.x, t.y - foot + 0.2, t.z, x, y + 0.2, z)
  mind_spent = mind_spent + perf_counter() - from
  return out
end
fn mind_state(t) then            # "stand" "patrol" "wander" "check" "chase" "fight" "cover" "flee" "search" "return", or ""
  var m = part(t, "mind")
  if m == null then
    return ""
  end
  return m.state
end
fn mind_attack(t, foe) then      # now it is after this one, whatever its team
  if t != null then
    send(t, "attack", foe)
  end
end
fn mind_calm(t) then             # forgets everything and goes home
  if t != null then
    send(t, "calm", 1)
  end
end
fn mind_go(t, x, y, z) then      # goes there, then does again what it always does
  if t != null then
    send(t, "go_to", [x, y, z])
  end
end

# ---- once per picture. dt is 0 while the game rests ----
fn systems_step(real_dt, dt) then
  news_step(real_dt)
  if dt > 0 then
    mind_spent = 0.0
    fighter_clock = fighter_clock - dt
    if fighter_clock < 0 then
      fighter_clock = 0.3
      fighter_teams = []
      var left = []
      for t in fighters then
        if not t.gone then
          append_list(left, t)
        end
      end
      fighters = left
    end
    effects_step(dt)
  end
  if paces_stale then
    find_paces()
  end
  quests_step()
  saving_step(real_dt)
end
fn news_step(dt) then
  if len_of(news) > 0 then
    var left = []
    for n in news then
      n[2] = n[2] - dt
      if n[2] > 0 then
        append_list(left, n)
      end
    end
    news = left
  end
end
