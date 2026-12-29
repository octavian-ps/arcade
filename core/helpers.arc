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
    h[1] = find_path(t.x, t.z, goal.x, goal.z)
    h[2] = 0
    h[3] = game_time
  end
  if h[2] < len_of(h[1]) then
    var p = h[1][h[2]]
    turn_to(t, p[0], p[1])
    walk(t, speed * dt, 0)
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
