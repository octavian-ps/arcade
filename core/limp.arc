# A model with bones that goes limp. It is not cut like the older ones in ragdoll.arc: eleven invisible bodies fall, and one
# copy of the model goes along with its bones. Belongs to ragdoll.arc, which imports it.
var DOLL_ROLES = [["hips"], ["chest", "spine"], ["head", "neck"], ["arm.L"], ["fore.L"], ["arm.R"], ["fore.R"], ["thigh.L"], ["shin.L"], ["thigh.R"], ["shin.R"]]
var limp_plans = []              # [name of the model, for every piece null or [bone, middle, axes, joint, half its size]] seen from the bone
fn limp_plan(t) then
  for p in limp_plans then
    if p[0] == t.shape then
      return p[1]
    end
  end
  var k = model_of(t.shape).kit
  var f = fig_rest(t)
  var used = []
  for r in range(0, 11) then
    var n = -1
    for role in DOLL_ROLES[r] then
      if n < 0 then
        n = bone_named(k, role)
      end
    end
    append_list(used, n)
  end
  var plan = []
  if used[0] >= 0 and used[1] >= 0 and used[2] >= 0 then
    # which piece every bone belongs to: its own or that of the bone it hangs on
    var piece = []
    var spots = []
    for r in used then
      append_list(spots, [])
    end
    for i in range(0, len_of(k.bones)) then
      var mine = 0
      if k.bones[i][1] >= 0 then
        mine = piece[k.bones[i][1]]
      end
      for r in range(0, 11) then
        if used[r] == i then
          mine = r
        end
      end
      append_list(piece, mine)
    end
    var m = model_of(t.shape)
    var hop = to_int(m.verts / 1500) + 1         # shortcut: 1500 corners tell how thick it is
    var i = 0
    while i < m.verts then
      var at = offset(k.data, k.from + i * 40)
      var b = short_part(int_at(offset(at, 24)), false)
      var p = read_corner(at)
      append_list(spots[piece[clamp(b, 0, len_of(piece) - 1)]], [p[0] * k.size[0] / 65534.0 + k.mid[0], p[1] * k.size[1] / 65534.0 + k.mid[1], p[2] * k.size[2] / 65534.0 + k.mid[2]])
      i = i + hop
    end
    var at = []                                  # where each piece begins
    for r in range(0, 11) then
      if used[r] < 0 then
        append_list(at, null)
      else
        append_list(at, bone_now(f, used[r])[1])
      end
    end
    var waist = bone_named(k, "spine")
    if waist >= 0 then
      at[1] = bone_now(f, waist)[1]
    end
    for r in range(0, 11) then
      if used[r] < 0 or len_of(spots[r]) < 3 then
        append_list(plan, null)
      else
        var from = at[r]
        var to = null
        var up = [0.0, 1.0, 0.0]
        var side = [1.0, 0.0, 0.0]
        if r == CHEST and at[2] != null then
          up = between_points(from, at[2])
        elif r > 2 then
          if r == 3 or r == 5 or r == 7 or r == 9 then
            to = at[r + 1]
          else
            to = bone_named(k, [["hand.L", "hand.R"][r == 6], ["foot.L", "foot.R"][r == 10]][r > 6])
            if to >= 0 then
              to = bone_now(f, to)[1]
            else
              to = null
            end
          end
          if to == null then
            to = middle_of(spots[r])
          end
          up = between_points(to, from)
        end
        up = as_way(up)
        if abs(up[0]) > 0.95 then
          side = [0.0, 0.0, 1.0]
        end
        side = across(side, up)
        var axes3 = [side, up, crossed(side, up)]
        var lo = [100000.0, 100000.0, 100000.0]
        var hi = [-100000.0, -100000.0, -100000.0]
        var thick = 0.0
        for p in spots[r] then
          var e = between_points(from, p)
          for i in [0, 1, 2] then
            var v = dot(e, axes3[i])
            lo[i] = clamp(v, -100000, lo[i])
            hi[i] = clamp(v, hi[i], 100000)
          end
          thick = thick + (dot(e, axes3[0]) ^ 2 + dot(e, axes3[2]) ^ 2) ^ 0.5 / len_of(spots[r])
        end
        var half = [(hi[0] - lo[0]) * 0.42, (hi[1] - lo[1]) / 2, (hi[2] - lo[2]) * 0.42]
        var c = [(hi[0] + lo[0]) / 2, (hi[1] + lo[1]) / 2, (hi[2] + lo[2]) / 2]
        if r > 2 then
          c = [0.0, c[1], 0.0]
          half = [clamp(thick * 1.1, 0.01, half[1]), half[1], 0]
        elif r == HEAD then
          half[0] = clamp((half[0] + half[2]) / 2, 0.01, half[1])
        end
        var middle = []
        for i in [0, 1, 2] then
          append_list(middle, from[i] + axes3[0][i] * c[0] + axes3[1][i] * c[1] + axes3[2][i] * c[2])
        end
        var q = bone_now(f, used[r])
        var back = turn_back(q[0])
        append_list(plan, [used[r], turn_way(back, between_points(q[1], middle)), [turn_way(back, axes3[0]), turn_way(back, axes3[1]), turn_way(back, axes3[2])], turn_way(back, between_points(q[1], from)), half])
      end
    end
  end
  append_list(limp_plans, [t.shape, plan])
  return plan
end
fn limp_bones(t) then            # like doll_bones, or null when this model has none
  if fig_for(t) == null then
    return null
  end
  var plan = limp_plan(t)
  if len_of(plan) == 0 then
    return null
  end
  var f = t.fig
  var out = []
  for r in range(0, 11) then
    var p = plan[r]
    if p == null then
      append_list(out, null)
    else
      var q = bone_now(f, p[0])
      var turn = turn_join(thing_turn(t), q[0])
      var big = t.sy / f.kit.size[1]
      var o = DollBone()
      o.region = r
      o.m = [turn_way(turn, p[2][0]), turn_way(turn, p[2][1]), turn_way(turn, p[2][2])]
      var a = turn_way(q[0], p[1])
      o.c = fig_out(t, f.kit, [q[1][0] + a[0], q[1][1] + a[1], q[1][2] + a[2]])
      a = turn_way(q[0], p[3])
      o.joint = fig_out(t, f.kit, [q[1][0] + a[0], q[1][1] + a[1], q[1][2] + a[2]])
      o.flat = r < 2
      o.hx = clamp(p[4][0] * big, 0.01, 1000)
      o.hy = clamp(p[4][1] * big, 0.01, 1000)
      o.hz = o.hx
      if o.flat then
        o.hz = clamp(p[4][2] * big, 0.01, 1000)
      end
      append_list(out, o)
    end
  end
  return out
end
fn limp_figure(fig, bones, got, all) then        # the copy one sees
  var t = new_piece(fig.name, fig.shape, fig)
  t.x = fig.x
  t.y = fig.y
  t.z = fig.z
  t.rx = fig.rx
  t.ry = fig.ry
  t.rz = fig.rz
  t.sx = fig.sx
  t.sy = fig.sy
  t.sz = fig.sz
  var f = fig_for(t)
  f.mix = fig.fig.mix
  f.own = []
  f.sets = fig.fig.sets
  f.limp = []
  var plan = limp_plan(fig)
  for r in range(0, 11) then
    if got[r] != null then
      var q = bone_now(f, plan[r][0])
      var g = got[r]
      var back = turn_back(thing_turn(g))
      var p = fig_out(fig, f.kit, q[1])
      append_list(f.limp, [plan[r][0], g, turn_join(back, turn_join(thing_turn(fig), q[0])), turn_way(back, [p[0] - g.x, p[1] - g.y, p[2] - g.z])])
    end
  end
  # parents first, as bone_put wants it
  for i in range(1, len_of(f.limp)) then
    var k = i
    while k > 0 then
      if f.limp[k - 1][0] <= f.limp[k][0] then
        break
      end
      var swap = f.limp[k]
      f.limp[k] = f.limp[k - 1]
      f.limp[k - 1] = swap
      k = k - 1
    end
  end
  append_list(all, t)
end
fn limp_follow(t) then           # called for every piece of a body, does something only for the copy
  if t.fig == null then
    return 0
  end
  var f = t.fig
  if f.limp == null then
    return 0
  end
  var g = f.limp[0][1]           # it stays around its body, or nobody would see it who does not see where it fell
  t.x = g.x
  t.y = g.y
  t.z = g.z
  f.sets = []
  f.known = []
  var back = turn_back(thing_turn(t))
  var spine = bone_named(f.kit, "spine")
  var plan = limp_plan(t)
  for l in f.limp then
    var turn = thing_turn(l[1])
    var e = turn_way(turn, l[3])
    var at = fig_in(t, f.kit, [l[1].x + e[0], l[1].y + e[1], l[1].z + e[2]])
    turn = turn_join(back, turn_join(turn, l[2]))
    if plan[1] != null and spine >= 0 then
      if l[0] == plan[1][0] and spine < l[0] then                  # the back bends in the middle
        var q = bone_now(f, spine)
        var goal = between_points(q[1], at)
        bone_put(f, spine, turn_join(turn_from(between_points(q[1], bone_now(f, l[0])[1]), goal), q[0]), q[1])
      end
    end
    bone_put(f, l[0], turn, at)
  end
end
