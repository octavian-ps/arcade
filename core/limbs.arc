# Components that take hold of single bones after the movements of a picture are done: feet on the ground, a look, a hand
# at something, a thing that hangs on a bone. The bones themselves are in bones.arc.
# Imports nothing: whoever plays has scene, bones and ragdoll already, and Arc would run them a second time.

var limbs = []                   # [kind, thing, component] of everybody at work
fn limb_add(kind, me, part) then
  append_list(limbs, [kind, me, part])
end
fn limb_figure(me, name) then    # whose bones: of the thing with this name, or of the nearest one
  if name != "" then
    var t = find(name)
    if t == null then
      return null
    end
    for b in branch(t) then
      if fig_for(b) != null then
        return b
      end
    end
    return null
  end
  var t = me
  while t != null then
    for b in branch(t) then
      if fig_for(b) != null then
        return b
      end
    end
    t = thing_by_id(t.parent)
  end
  return null
end
fn limb_top(t) then              # what it hangs on in the end: rays go through all of that
  while t.parent != 0 then
    var over = thing_by_id(t.parent)
    if over == null then
      break
    end
    t = over
  end
  return t
end
fn move_limbs(dt) then           # once per picture, after move_actors
  if len_of(limbs) == 0 then
    return 0
  end
  var left = []
  var able = []
  for l in limbs then
    var part = l[2]
    if not l[1].gone then
      append_list(left, l)
      if part.who != null then
        if part.who.gone then
          part.who = null
        end
      end
      if part.who == null then
        part.who = limb_figure(l[1], part.figure)
      end
      if part.who != null and l[1].on then
        var f = fig_for(part.who)
        if f != null and part.who.on then
          append_list(able, [l[0], l[1], part, f])
        end
      end
    end
  end
  limbs = left
  # what hangs on a hand can be what the other hand reaches for, so that comes twice
  var reaches = false
  for round in ["feet", "look", "hold", "reach", "hold"] then
    for l in able then
      if l[0] == round and l[3].limp == null then
        if round == "feet" then
          feet_step(l[2], l[3], dt)
        elif round == "look" then
          look_step(l[2], l[3], dt)
        elif round == "reach" then
          reaches = true
          reach_step(l[2], l[3], dt)
        else
          hold_step(l[2], l[1], l[3])
        end
      end
    end
    if round == "reach" and not reaches then
      break
    end
  end
end
fn limb_soft(now, goal, secs, dt) then           # comes closer to its goal, quick at first
  return now + (goal - now) * clamp(dt / (secs + 0.0001), 0, 1)
end
fn limb_signal(part, name) then                  # the same for all of them
  if name == "on" then
    part.works = true
  elif name == "off" then
    part.works = false
  end
end
fn way_in(t, d) then                             # a direction of the world, as the model sees it
  var m = axes(t.rx, t.ry, t.rz)
  return [dot(d, m[0]), dot(d, m[1]), dot(d, m[2])]
end
fn between_way(a, b, k) then
  return [a[0] + (b[0] - a[0]) * k, a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k]
end
# Bends an arm or a leg so that its end is at goal: a the upper bone, b the lower one, c the hand or foot. hint: where the
# knee or elbow goes when it was straight. All in the model.
fn bend_limb(f, a, b, c, goal, hint, turn) then
  var qa = bone_now(f, a)
  var qb = bone_now(f, b)
  var qc = bone_now(f, c)
  var up = between_points(qa[1], qb[1])
  var low = between_points(qb[1], qc[1])
  var la = dot(up, up) ^ 0.5
  var lb = dot(low, low) ^ 0.5
  var was = between_points(qa[1], qc[1])
  var to = between_points(qa[1], goal)
  var far = clamp(dot(to, to) ^ 0.5, abs(la - lb) + 0.001, (la + lb) * 0.9995)
  if la < 0.0001 or lb < 0.0001 or dot(to, to) < 0.0000001 then
    return 0
  end
  var dir = as_way(to)
  var line = as_way(was)
  var k = dot(up, line)
  var side = [up[0] - line[0] * k, up[1] - line[1] * k, up[2] - line[2] * k]
  if dot(side, side) < la * la * 0.0004 then
    side = hint
  end
  side = across(turn_way(turn_from(line, dir), side), dir)
  var along = (la * la + far * far - lb * lb) / (2 * far)
  var out = clamp(la * la - along * along, 0, la * la) ^ 0.5
  var knee = []
  var end_ = []
  for i in [0, 1, 2] then
    append_list(knee, qa[1][i] + dir[i] * along + side[i] * out)
    append_list(end_, qa[1][i] + dir[i] * far)
  end
  bone_put(f, a, turn_join(turn_from(up, between_points(qa[1], knee)), qa[0]), qa[1])
  bone_put(f, b, turn_join(turn_from(low, between_points(knee, end_)), qb[0]), knee)
  bone_put(f, c, turn, end_)
end

# ---- a thing on a bone ----
fn hold_start(part, me) then     # how it hangs there, as it was built in the editor
  part.who = limb_figure(me, part.figure)
  part.rests = [0.0, 0.0, 0.0, 1.0]
  part.away = [0.0, 0.0, 0.0]
  if part.who != null and part.place == "where it is" then
    var t = part.who
    var bone = bone_named(t.model.kit, part.bone)
    if bone >= 0 then
      var f = fig_rest(t)
      var at = bone_now(f, bone)
      var back = turn_back(turn_join(thing_turn(t), at[0]))
      var p = fig_out(t, f.kit, at[1])
      part.rests = turn_join(back, thing_turn(me))
      part.away = turn_way(back, [me.x - p[0], me.y - p[1], me.z - p[2]])
    end
  end
  if part.who == null then
    print("Attach to Bone finds no model with bones (on " + me.name + ").")
  elif bone_named(part.who.model.kit, part.bone) < 0 then
    print(part.who.name + " has no bone " + part.bone + ".")
  end
end
fn hold_step(part, me, f) then
  var bone = bone_named(f.kit, part.bone)
  if bone < 0 or not part.works then
    return 0
  end
  var at = bone_now(f, bone)
  var turn = turn_join(thing_turn(f.t), at[0])
  var p = fig_out(f.t, f.kit, at[1])
  var e = turn_way(turn, [part.away[0] + part.shift[0], part.away[1] + part.shift[1], part.away[2] + part.shift[2]])
  me.x = p[0] + e[0]
  me.y = p[1] + e[1]
  me.z = p[2] + e[2]
  set_axes(me, turn_axes(turn_join(turn_join(turn, part.rests), axes_turn(axes(part.turn[0], part.turn[1], part.turn[2])))))
  follow(me)
  unbake(me)
end

# ---- looking at something ----
fn look_step(part, f, dt) then
  var t = f.t
  var head = bone_named(f.kit, "head")
  if head < 0 then
    return 0
  end
  var goal = null
  if part.works then
    goal = find(part.target)
  end
  var side = 0.0
  var up = 0.0
  var much = 0.0
  if goal != null then
    var d = between_points(bone_now(f, head)[1], fig_in(t, f.kit, [goal.x, goal.y + part.higher, goal.z]))
    side = atan2(0 - d[0], 0 - d[2])
    up = atan2(d[1], (d[0] * d[0] + d[2] * d[2]) ^ 0.5)
    if abs(side) * 180 / PI < part.most + 25 then                  # behind its back: it does not even try
      much = part.strength
    end
    side = clamp(side, 0 - deg(part.most), deg(part.most))
    up = clamp(up, 0 - deg(50), deg(50))
  end
  if part.now == null then
    part.now = [0.0, 0.0]
  end
  part.now = [limb_soft(part.now[0], side * much, part.softness, dt), limb_soft(part.now[1], up * much, part.softness, dt)]
  if abs(part.now[0]) + abs(part.now[1]) < 0.001 then
    return 0
  end
  # the back turns a little, the neck more, the head the rest
  var list = [[bone_named(f.kit, "spine"), part.back / 2], [bone_named(f.kit, "chest"), part.back / 2], [bone_named(f.kit, "neck"), 0.4 * (1 - part.back)], [head, 1.0]]
  var used = 0.0
  for l in list then
    if l[0] >= 0 then
      var k = l[1]
      if l[0] == head then
        k = 1 - used
      end
      used = used + k
      var a = part.now[0] * k
      var turn = [0.0, sin(a / 2), 0.0, cos(a / 2)]
      a = part.now[0] * used                                       # up and down is across to where it looks by then
      var b = part.now[1] * k / 2
      turn = turn_join([cos(a) * sin(b), 0.0, 0 - sin(a) * sin(b), cos(b)], turn)
      var q = bone_now(f, l[0])
      bone_put(f, l[0], turn_join(turn, q[0]), q[1])
    end
  end
end

# ---- feet ----
fn feet_step(part, f, dt) then
  var t = f.t
  var k = f.kit
  var hips = bone_named(k, "hips")
  var legs = []
  for s in [".L", ".R"] then
    append_list(legs, [bone_named(k, "thigh" + s), bone_named(k, "shin" + s), bone_named(k, "foot" + s)])
    if legs[len_of(legs) - 1][0] < 0 or legs[len_of(legs) - 1][1] < 0 or legs[len_of(legs) - 1][2] < 0 or hips < 0 then
      return 0
    end
  end
  if part.now == null then
    part.now = [0.0, 0.0, 0.0, [0.0, 1.0, 0.0], [0.0, 1.0, 0.0]]
    var r = fig_rest(t)
    part.rests = [bone_now(r, legs[0][2])[1][1], bone_now(r, legs[1][2])[1][1]]
  end
  var top = limb_top(t)
  var metre = k.size[1] / t.sy                   # of the world, in the model
  var base = fig_out(t, k, [0, 0, 0])[1]
  var on = part.works and not (top.rig != null and not top.on_ground)
  var goals = []
  for i in [0, 1] then
    var q = bone_now(f, legs[i][2])
    append_list(goals, q)
    var want = 0.0
    var flat = [0.0, 1.0, 0.0]
    if on then
      var p = fig_out(t, k, q[1])
      var hit = ray_from(p[0], base + part.step, p[2], 0, -1, 0, part.step * 2, top)
      if hit != null then
        if hit.ny > 0.5 then
          want = hit.y - base
          flat = way_in(t, [hit.nx, hit.ny, hit.nz])
        end
      end
    end
    part.now[i] = limb_soft(part.now[i], want * part.strength, part.softness, dt)
    part.now[3 + i] = between_way(part.now[3 + i], flat, clamp(dt / (part.softness + 0.0001), 0, 1))
  end
  var low = part.now[0]
  if part.now[1] < low then
    low = part.now[1]
  end
  if abs(part.now[0]) + abs(part.now[1]) < 0.002 and part.now[3][1] > 0.9995 and part.now[4][1] > 0.9995 then
    return 0                     # level ground: as it was made
  end
  var h = bone_now(f, hips)
  bone_put(f, hips, h[0], [h[1][0], h[1][1] + low * metre, h[1][2]])
  for i in [0, 1] then
    var q = goals[i]
    var near = clamp(1 - (q[1][1] - part.rests[i]) / (0.15 * metre), 0, 1) * part.strength
    var turn = turn_join(turn_mix([0.0, 0.0, 0.0, 1.0], turn_from([0, 1, 0], part.now[3 + i]), near), q[0])
    bend_limb(f, legs[i][0], legs[i][1], legs[i][2], [q[1][0], q[1][1] + part.now[i] * metre, q[1][2]], [0, 0, -1], turn)
  end
end

# ---- a hand at something ----
fn reach_step(part, f, dt) then
  var s = [".R", ".L"][part.hand == "left"]
  var a = bone_named(f.kit, "arm" + s)
  var b = bone_named(f.kit, "fore" + s)
  var c = bone_named(f.kit, "hand" + s)
  if a < 0 or b < 0 or c < 0 then
    return 0
  end
  var goal = find(part.target)
  var t = f.t
  var want = 0.0
  if part.works and goal != null then
    want = part.strength
    if part.within > 0 then
      var p = fig_out(t, f.kit, bone_now(f, a)[1])
      if ((goal.x - p[0]) ^ 2 + (goal.y - p[1]) ^ 2 + (goal.z - p[2]) ^ 2) ^ 0.5 > part.within then
        want = 0.0
      end
    end
  end
  part.now = limb_soft(part.now, want, part.softness, dt)
  if part.now < 0.003 or goal == null then
    return 0
  end
  var q = bone_now(f, c)
  var turn = q[0]
  if part.point then                             # the fingers point where the target looks
    var m = axes(goal.rx, goal.ry, goal.rz)
    turn = turn_mix(turn, turn_join(turn_from(turn_way(turn, [0, 1, 0]), way_in(t, [0 - m[2][0], 0 - m[2][1], 0 - m[2][2]])), turn), part.now)
  end
  bend_limb(f, a, b, c, between_way(q[1], fig_in(t, f.kit, [goal.x, goal.y, goal.z]), part.now), [0.3 * [1, -1][s == ".L"], -1, 0.6], turn)
end
