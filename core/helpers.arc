# Small commands for scripts, most of them behind the blocks of Visual Scripting.

# ---- values all scripts and scenes share until the game is closed ----
var shared_values = []           # [name, value]
fn shared(name, usual) then
  for s in shared_values then
    if s[0] == name then
      return s[1]
    end
  end
  return usual
end
fn share(name, value) then
  for s in shared_values then
    if s[0] == name then
      s[1] = value
      return 0
    end
  end
  append_list(shared_values, [name, value])
end

# ---- values ----
fn one_or_other(question, a, b) then
  if question then
    return a
  end
  return b
end
fn words_of(v) then              # any value as a text
  if v == null then
    return "nothing"
  end
  var kind = typeof(v)
  if kind == "string" then
    return v
  elif kind == "int" or kind == "float" then
    return num(round_to(v, 0.001))
  elif kind == "list" then
    return list_words(v, ", ")
  end
  try
    return v.name
  catch p then
    return "something"
  end
end
fn object_of(v) then             # an object, also when only its name is known
  if v == null then
    return null
  end
  if typeof(v) == "string" then
    return find(v)
  end
  return v
end
fn is_same(a, b) then
  if a == null or b == null then
    return a == null and b == null
  end
  return same(a, b)
end

# ---- numbers ----
fn random_whole(a, b) then
  return clamp(floor(random(a, b + 1)), a, b)
end
fn rounded(x, how) then
  if how == "down" then
    return floor(x)
  elif how == "up" then
    return 0 - floor(0 - x)
  end
  return floor(x + 0.5)
end
fn smaller(a, b) then
  return [b, a][a < b]
end
fn larger(a, b) then
  return [b, a][a > b]
end
fn remainder(a, b) then
  if b == 0 then
    return 0
  end
  return a - floor(a / b) * b
end
fn mixed(a, b, part) then
  return a + (b - a) * part
end
fn wave(speed, low, high) then
  return low + (high - low) * (sin(game_time * speed * PI * 2) + 1) / 2
end

# ---- lists: the first entry is number 1 ----
fn entry_in(list, number) then
  if number < 1 or number > len_of(list) then
    return null
  end
  return list[to_int(number) - 1]
end
fn put_entry(list, number, value) then
  if number >= 1 and number <= len_of(list) then
    list[to_int(number) - 1] = value
  end
end
fn take_out(list, number) then
  if number < 1 or number > len_of(list) then
    return null
  end
  var out = list[to_int(number) - 1]
  for i in range(to_int(number), len_of(list)) then
    list[i - 1] = list[i]
  end
  pop_list(list)
  return out
end
fn empty_list(list) then
  while len_of(list) > 0 then
    pop_list(list)
  end
end
fn is_object(v) then
  if v == null then
    return false
  end
  return not contains(["int", "float", "string", "list"], typeof(v))
end
fn place_of(list, value) then    # 0 when it is not in there
  for i in range(0, len_of(list)) then
    if is_object(value) then
      if is_object(list[i]) then
        if same(list[i], value) then
          return i + 1
        end
      end
    elif list[i] == value then
      return i + 1
    end
  end
  return 0
end
fn random_of(list) then
  return entry_in(list, random_whole(1, len_of(list)))
end
fn shuffled(list) then
  var out = copy_list(list)
  for i in range(0, len_of(out)) then
    var k = random_whole(0, i)
    var swap = out[i]
    out[i] = out[k]
    out[k] = swap
  end
  return out
end
fn sorted(list) then             # shortcut: slow above some hundred entries, merge sort when a game needs more
  var out = copy_list(list)
  for i in range(1, clamp(len_of(out), 1, 999999)) then
    var k = i
    while k > 0 then
      if out[k - 1] <= out[k] then
        break
      end
      var swap = out[k]
      out[k] = out[k - 1]
      out[k - 1] = swap
      k = k - 1
    end
  end
  return out
end
fn sum_of(list) then
  var out = 0
  for v in list then
    out = out + v
  end
  return out
end
fn list_words(list, between) then
  var out = []
  for v in list then
    append_list(out, words_of(v))
  end
  return join(out, between)
end

# ---- objects ----
fn nearest(name, t) then
  var best = null
  var far = 0
  for o in find_all(name) then
    if not same(o, t) then
      var d = distance(o, t)
      if best == null or d < far then
        best = o
        far = d
      end
    end
  end
  return best
end
fn spawn_ahead(prefab, t, far, speed) then
  var d = ahead(t)
  var b = spawn(prefab, t.x + d[0] * far, t.y + d[1] * far, t.z + d[2] * far)
  b.rx = t.rx
  b.ry = t.ry
  if speed != 0 then
    b.speed_x = d[0] * speed
    b.speed_y = d[1] * speed
    b.speed_z = d[2] * speed
  end
  return b
end
fn angle_to(t, goal) then
  return atan2(t.x - goal.x, t.z - goal.z) * 180 / PI
end
fn face_object(t, goal, step) then     # step: at most so many degrees
  if goal != null then
    t.ry = turn_towards(t.ry, angle_to(t, goal), step)
  end
end
fn walk_towards(t, goal, speed, near, dt) then      # true when it is there
  if goal == null then
    return false
  end
  var dx = goal.x - t.x
  var dz = goal.z - t.z
  var far = (dx * dx + dz * dz) ^ 0.5
  if far <= near then
    return true
  end
  turn_to(t, goal.x, goal.z)
  walk(t, smaller(speed * dt, far - near), 0)
  return false
end
var hunts = []                   # [object, way, next point, when it looked last]
fn hunt_towards(t, goal, speed, near, dt) then      # around walls, true when it is there
  if goal == null then
    return false
  end
  var h = null
  var left = []
  for k in hunts then
    if not k[0].gone then
      append_list(left, k)
      if same(k[0], t) then
        h = k
      end
    end
  end
  hunts = left
  if h == null then
    h = [t, [], 0, -100.0]
    append_list(hunts, h)
  end
  if sees(t, goal) then
    h[1] = []
    h[3] = -100.0
    return walk_towards(t, goal, speed, near, dt)
  end
  if game_time - h[3] > 0.6 or game_time < h[3] then
    h[1] = way_to(t, goal.x, goal.y, goal.z)
    h[2] = 0
    h[3] = game_time
  end
  if h[2] < len_of(h[1]) then
    var p = h[1][h[2]]
    if len_of(p) > 2 then
      nav_step(t, p, speed * pace_of(t), 720, nav_foot(t), dt)
    else
      turn_to(t, p[0], p[1])
      walk(t, speed * dt, 0)
    end
    if abs(t.x - p[0]) + abs(t.z - p[1]) < 0.5 then
      h[2] = h[2] + 1
    end
  end
  return false
end
fn sees(a, b) then
  if a == null or b == null then
    return false
  end
  return can_see(a, 0.3, b, 0.3)
end
fn push_away(t, from, power) then
  if t != null and from != null then
    var dx = t.x - from.x
    var dz = t.z - from.z
    var far = (dx * dx + dz * dz) ^ 0.5 + 0.001
    shove(t, dx / far * power, power * 0.4, dz / far * power)
  end
end
fn line_between(a, b, r, g, bl) then
  if a != null and b != null then
    show_line(a.x, a.y, a.z, b.x, b.y, b.z, r, g, bl)
  end
end
fn sound_near(file, t, loud, reach) then     # the built-in sounds have no place, files do
  if ends_with(file, ".wav") then
    sound_at(file, t.x, t.y, t.z, loud, reach)
  else
    sound(file)
  end
end
# Like can_use, but also right for a camera that flies behind the player: then the player has to be near, and the nearest thing is meant.
fn usable(t, reach) then
  var p = find("Player")
  if p == null then
    return can_use(t, reach)
  end
  if distance(p, camera) < 1.3 then
    return can_use(t, reach)
  end
  var far = distance(p, t) - clamp(larger(t.sx, t.sz) / 2, 0, 3)
  if far > reach then
    return 0
  end
  if 1000 - far > use_score then
    use_score = 1000 - far
    use_next = t.id
  end
  return use_now == t.id
end
# ---- walking on the NavMesh, see nav.arc ----
var nav_tried = ""
fn nav_here() then                 # a scene that was not baked gets its NavMesh now
  if nav == null and nav_tried != scene_name + to_string(scene_count) then
    nav_tried = scene_name + to_string(scene_count)
    var list = with_all(loose, plant_hulls)
    if nav_start(list, "live") then
      while not nav_work(10) then
      end
      nav_areas(nav)               # now, while the scene begins, and not when the first one looks for a way
    end
    if nav_note != "" then
      print(nav_note)
    end
  end
  return nav != null
end
var nav_spent = 0.0                # seconds the agents have searched in this picture, so that a crowd does not make the game jerk
var nav_spent_at = -1.0
fn nav_search_for(t, foot, g) then      # the way to [x, y, z], or null: ask again in the next picture
  if nav_spent_at != game_time then
    nav_spent_at = game_time
    nav_spent = 0.0
  end
  if nav_spent > 0.003 then
    return null
  end
  var from = perf_counter()
  var out = find_way(t.x, t.y - foot + 0.2, t.z, g[0], g[1] + 0.2, g[2])
  nav_spent = nav_spent + perf_counter() - from
  return out
end
fn nav_foot(t) then                # how far its feet are below its middle
  var low = t.y
  var found = false
  for b in branch(t) then
    if b.hulls != null then
      for h in b.hulls then
        if h.trigger == 0 then
          place_hull(h)
          if h.y0 < low then
            low = h.y0
          end
          found = true
        end
      end
    end
  end
  if not found then
    for b in branch(t) then
      if has_mesh(b) then
        measure(b)
        if b.y - b.hy < low then
          low = b.y - b.hy
        end
      end
    end
  end
  return t.y - low
end
fn nav_put_at(t, x, y, z) then
  t.x = x
  t.y = y
  t.z = z
  t.on_ground = 1
  if t.rig != null then
    t.speed_x = 0.0
    t.speed_y = 0.0
    t.speed_z = 0.0
    t.rig.calm = 0.0
    t.rig.asleep = 0
  end
end
fn nav_stand(t, foot, dt) then     # keeps the feet on the ground
  var y = nav_high(t.x, t.y - foot + 0.2, t.z)
  if y != null then
    nav_put_at(t, t.x, towards(t.y, y + foot, 6 * dt), t.z)
  end
end
# One moment of walking to p = [x, z, y]. true when it is there.
fn nav_step(t, p, speed, turning, foot, dt) then
  var dx = p[0] - t.x
  var dz = p[1] - t.z
  var far = (dx * dx + dz * dz) ^ 0.5
  if far > 0.05 and turning > 0 then
    t.ry = turn_towards(t.ry, atan2(0 - dx, 0 - dz) * 180 / PI, turning * dt)
  end
  var step = clamp(speed * dt, 0, far)
  if far > 0.0001 then
    t.x = t.x + dx / far * step
    t.z = t.z + dz / far * step
  end
  var y = nav_high(t.x, t.y - foot + 0.2, t.z)
  if y != null then
    nav_put_at(t, t.x, towards(t.y, y + foot, clamp(speed, 1, 1000) * 2 * dt), t.z)
  end
  return far - step < 0.08
end
var nav_crowd = []                 # everybody with a NavMesh Agent, looked up once per picture
var nav_crowd_at = -1.0
var nav_squares = []
fn nav_square(i, k) then
  var n = i * 73 + k * 179
  return n - floor(n / 1021.0) * 1021
end
fn nav_apart(t, room, foot, dt) then
  if nav_crowd_at != game_time then
    nav_crowd_at = game_time
    nav_crowd = find_with("nav_agent")
    nav_squares = []
    if len_of(nav_crowd) > 40 then           # a large crowd is sorted into squares of two metres, and everybody looks only at the next ones
      for i in range(0, 1021) then
        append_list(nav_squares, [])
      end
      for o in nav_crowd then
        append_list(nav_squares[nav_square(floor(o.x / 2), floor(o.z / 2))], o)
      end
    end
  end
  var list = nav_crowd
  if len_of(nav_squares) > 0 and room < 1.8 then
    list = []
    var a = floor(t.x / 2)
    var b = floor(t.z / 2)
    for i in range(a - 1, a + 2) then
      for k in range(b - 1, b + 2) then
        for o in nav_squares[nav_square(i, k)] then
          append_list(list, o)
        end
      end
    end
  end
  for o in list then
    if o.id != t.id and abs(o.y - t.y) < 1.5 then
      var dx = t.x - o.x
      var dz = t.z - o.z
      var far = (dx * dx + dz * dz) ^ 0.5
      if far < room then
        if far < 0.001 then
          dx = 0.01 * (1 + t.id)
          far = dx
        end
        var push = (room - far) * clamp(4 * dt, 0, 0.5)
        var x = t.x + dx / far * push
        var z = t.z + dz / far * push
        if nav_spot(x, t.y - foot + 0.2, z, nav.cell * 0.4) >= 0 then      # never off the ground
          t.x = x
          t.z = z
        end
      end
    end
  end
end
# For scripts: an object with a NavMesh Agent gets an order.
fn nav_go(t, x, y, z) then
  send(t, "go_to", [x, y, z])
end
fn nav_follow(t, other) then
  send(t, "follow", other)
end
fn nav_stop(t) then
  send(t, "stop", 1)
end
fn nav_arrived(t) then
  var a = part(t, "nav_agent")
  if a == null then
    return false
  end
  return a.here
end
# The way for everybody else: over the NavMesh when there is one, else over the flat map. Corners are [x, z] or [x, z, y].
fn way_to(t, x, y, z) then
  if nav != null then
    return find_way(t.x, t.y - nav_foot(t) + 0.2, t.z, x, y, z)
  end
  return find_path(t.x, t.z, x, z)
end
