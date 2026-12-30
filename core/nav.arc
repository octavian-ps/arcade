# NavMesh: where one can walk, on every floor, over stairs and ramps. Baked into SCENE.nav next to the scene.
# The ground is cut into small squares. Every square can have several floors above each other: each is a "spot".
import "./ragdoll.arc"

class NavMesh
  var id = 0
  var x0 = 0.0
  var z0 = 0.0
  var cell = 0.25                  # metres per square
  var nx = 1
  var nz = 1
  var climb = 0.4                  # so much higher may the next spot be
  var key = ""                     # the scene it was made from, to notice changes
  var high = []                    # height of every spot
  var at = []                      # its square
  var cost = []                    # 1 = normal ground, 5 = only when there is no better way
  var cols = []                    # the spots of every square, or null
  var area = []                    # spots that hang together have the same number
  var near = []                    # neighbours, worked out when first asked for
  var shut = []                    # above 0: something stands there right now
  var seen = []                    # for the search
  var sum = []
  var came = []
  var links = []                   # [from spot, to spot, cost]
  var jumps = []                   # the links that begin at a spot, or null
  var loose = true                 # the areas have to be worked out (again)
  var version = 0                  # counts up when something opens or closes a way
end
var nav_count = 0                  # objects cannot be compared, so every NavMesh gets a number
var nav = null
var nav_note = ""
var nav_search = 0
var NAV_MOST = 160000              # squares. In bigger scenes they grow
# Built-in components whose objects do not stand still
var NAV_MOVES = ["physics_body", "door", "mover", "orbiter", "spinner", "path_walker", "floater", "follow_object", "collectible", "projectile", "gun", "breakable", "nav_agent", "nav_obstacle", "stalker", "hunter", "patrol", "wanderer", "animation", "animator", "cutscene", "mouse_drag", "first_person", "third_person", "top_down", "car", "space_ship", "side_scroller", "click_to_move", "random_place", "ragdoll", "character_joint"]

# ---- what counts as ground ----
fn nav_rule(t) then                # ["" or "walk" or "wall" or "ignore" or "moves", cost]
  var rule = ""
  var cost = 1
  while t != null then
    for p in t.parts then
      if p.on then
        if p.kind == "nav_area" and rule == "" then
          if p.brain != null then
            rule = p.brain.kind
            cost = p.brain.cost
          else
            rule = val_of(p, "kind", "walk")
            cost = to_float(val_of(p, "cost", "1"))
          end
        elif contains(NAV_MOVES, p.kind) then
          return ["moves", 1]
        end
      end
    end
    if t.parent == 0 then
      break
    end
    t = thing_by_id(t.parent)
  end
  return [rule, clamp(cost, 1, 20)]
end
class NavBake
  var hulls = []
  var n = null
  var floors = []                  # per square: [height, cost, ...]
  var walls = []                   # per square: [from, to, distance, ...]
  var step = 0
  var row = 0
  var radius = 0.35
  var tall = 1.8
  var steep = 0.7
  var rise = 0.4
  var note = ""
end
var nav_bake = null
fn nav_part_done() then            # 0 to 1
  if nav_bake == null then
    return 1.0
  end
  return (nav_bake.step + nav_bake.row) / (len_of(nav_bake.hulls) + nav_bake.n.nz + 0.001)
end
# hulls: colliders with a place. key: words that change when the scene does.
# The setting Only This Area as [x0, z0, x1, z1], or null
fn nav_area_box() then
  var p = split_string(join(split_string(setting("nav_box"), " "), ""), ",")
  if len_of(p) != 4 then
    return null
  end
  try
    var a = to_float(p[0])
    var b = to_float(p[1])
    var c = to_float(p[2])
    var d = to_float(p[3])
    return [clamp(a, -2000, c), clamp(b, -2000, d), clamp(c, a, 2000), clamp(d, b, 2000)]
  catch problem then
    return null
  end
end
fn nav_start(list, key) then
  var b = NavBake()
  b.radius = setting("nav_radius")
  b.tall = setting("nav_height")
  b.rise = setting("nav_step")
  b.steep = cos(setting("nav_slope") * PI / 180)
  var n = NavMesh()
  n.key = key
  n.cell = clamp(setting("nav_cell"), 0.05, 5)
  var x0 = 1000000.0
  var z0 = 1000000.0
  var x1 = -1000000.0
  var z1 = -1000000.0
  for h in list then
    if h.trigger == 0 and h.t.on then
      var rule = nav_rule(h.t)
      if rule[0] != "ignore" and rule[0] != "moves" then
        append_list(b.hulls, [h, rule])
        if h.kind != "ground_collider" then
          x0 = clamp(h.x0, -2000, x0)
          z0 = clamp(h.z0, -2000, z0)
          x1 = clamp(h.x1, x1, 2000)
          z1 = clamp(h.z1, z1, 2000)
        end
      end
    end
  end
  if len_of(b.hulls) == 0 then
    nav_note = "Nothing to walk on: the scene has no colliders that stand still."
    return false
  end
  for h in b.hulls then             # a ground without end is walkable a few metres further than the last thing on it
    if h[0].kind == "ground_collider" then
      x0 = clamp(x0 - 10, -2000, -25)
      z0 = clamp(z0 - 10, -2000, -25)
      x1 = clamp(x1 + 10, 25, 2000)
      z1 = clamp(z1 + 10, 25, 2000)
      break
    end
  end
  var box = nav_area_box()
  if box != null then
    x0 = clamp(box[0], x0, x1)
    z0 = clamp(box[1], z0, z1)
    x1 = clamp(box[2], x0 + 1, x1 + 1)
    z1 = clamp(box[3], z0 + 1, z1 + 1)
  end
  while (x1 - x0) / n.cell * ((z1 - z0) / n.cell) > NAV_MOST then
    n.cell = n.cell * 1.25
  end
  n.x0 = x0
  n.z0 = z0
  n.nx = to_int((x1 - x0) / n.cell) + 1
  n.nz = to_int((z1 - z0) / n.cell) + 1
  var slope = setting("nav_slope") * PI / 180
  n.climb = clamp(sin(slope) / cos(slope) * n.cell * 1.1, b.rise + 0.02, 10)
  for i in range(0, n.nx * n.nz) then
    append_list(b.floors, null)
    append_list(b.walls, null)
  end
  b.n = n
  nav_bake = b
  nav_note = ""
  return true
end
# Works for about so many seconds. true when it is done.
fn nav_work(secs) then
  var b = nav_bake
  var until = perf_counter() + secs
  while b.step < len_of(b.hulls) then
    nav_fill(b, b.hulls[b.step][0], b.hulls[b.step][1])
    b.step = b.step + 1
    if perf_counter() > until then
      return false
    end
  end
  while b.row < b.n.nz then
    nav_row(b, b.row)
    b.row = b.row + 1
    if perf_counter() > until then
      return false
    end
  end
  nav_ready(b.n)
  nav = b.n
  nav_bake = null
  if len_of(nav.high) == 0 then
    nav_note = "Nobody of this size finds a place to stand here. Try a smaller Radius or Height."
  end
  return true
end
fn nav_put(b, at, top, low, far, floor_here, cost) then
  if b.walls[at] == null then
    b.walls[at] = []
    b.floors[at] = []
  end
  if floor_here then
    append_list(b.floors[at], top)
    append_list(b.floors[at], cost)
  end
  append_list(b.walls[at], low)
  append_list(b.walls[at], top)
  append_list(b.walls[at], far)
end
# One collider into the squares: the floor on top of it, and what of it is in the way.
fn nav_fill(b, h, rule) then
  var n = b.n
  var r = b.radius
  var stand = rule[0] != "wall"
  var cost = rule[1]
  if h.kind == "mesh_collider" then
    nav_mesh_fill(b, h, stand, cost)
    return 0
  end
  var a0 = 0
  var a1 = n.nx
  var c0 = 0
  var c1 = n.nz
  if h.kind != "ground_collider" then
    a0 = clamp(floor((h.x0 - r - n.x0) / n.cell), 0, n.nx)
    a1 = clamp(floor((h.x1 + r - n.x0) / n.cell) + 1, 0, n.nx)
    c0 = clamp(floor((h.z0 - r - n.z0) / n.cell), 0, n.nz)
    c1 = clamp(floor((h.z1 + r - n.z0) / n.cell) + 1, 0, n.nz)
  end
  var m = h.m
  var upright = m[1][1] > 0.9999
  var flat = upright and (h.kind == "box_collider" or h.kind == "drum_collider" or h.kind == "ramp_collider" or h.kind == "ground_collider")
  var round = h.kind == "drum_collider"
  var ramp = h.kind == "ramp_collider"
  var ex = h.ex
  var ez = h.ez
  for c in range(c0, c1) then
    var z = n.z0 + (c + 0.5) * n.cell
    for a in range(a0, a1) then
      var x = n.x0 + (a + 0.5) * n.cell
      var at = c * n.nx + a
      if h.kind == "ground_collider" then
        nav_put(b, at, h.y, h.y - 1000, 0.0, stand, cost)
      elif h.land != null then
        var lx = (x - h.x) * m[0][0] + (z - h.z) * m[0][2]
        var lz = (x - h.x) * m[2][0] + (z - h.z) * m[2][2]
        if abs(lx) <= ex and abs(lz) <= ez then
          var y = land_high(h.land, lx, lz, ex * 2, h.ey * 2, ez * 2)
          var dx = (land_high(h.land, clamp(lx + 0.2, 0 - ex, ex), lz, ex * 2, h.ey * 2, ez * 2) - y) / 0.2
          var dz = (land_high(h.land, lx, clamp(lz + 0.2, 0 - ez, ez), ex * 2, h.ey * 2, ez * 2) - y) / 0.2
          nav_put(b, at, h.y + y, h.y - 1000, 0.0, stand and 1 / (1 + dx * dx + dz * dz) ^ 0.5 >= b.steep, cost)
        end
      elif flat then
        var lx = (x - h.x) * m[0][0] + (z - h.z) * m[0][2]
        var lz = (x - h.x) * m[2][0] + (z - h.z) * m[2][2]
        var far = 0.0
        if round then
          far = clamp((lx * lx + lz * lz) ^ 0.5 - ex, 0, 100000)
        else
          far = (clamp(abs(lx) - ex, 0, 100000) ^ 2 + clamp(abs(lz) - ez, 0, 100000) ^ 2) ^ 0.5
        end
        if far < r then
          var top = h.y1
          var good = stand
          if ramp then               # it rises towards the back
            top = h.y - clamp(lz, 0 - ez, ez) * h.ey / ez
            good = stand and ez / (h.ey * h.ey + ez * ez) ^ 0.5 >= b.steep
          end
          nav_put(b, at, top, h.y0, far, far == 0 and good, cost)
        end
      else
        nav_feel(b, h, at, x, z, stand, cost)
      end
    end
  end
end
# Round and tilted forms are felt from above, in the middle of the square and around it.
fn nav_feel(b, h, at, x, z, stand, cost) then
  var far = h.y1 - h.y0 + 1
  var hit = ray_hull(h, x, h.y1 + 0.2, z, 0.0, -1.0, 0.0, 0.0, far)
  if hit != null then
    var low = h.y0
    var under = ray_hull(h, x, h.y0 - 0.2, z, 0.0, 1.0, 0.0, 0.0, far)
    if under != null then
      low = under.y
    end
    nav_put(b, at, hit.y, low, 0.0, stand and hit.ny >= b.steep, cost)
    return 0
  end
  var r = b.radius * 0.95
  var top = null
  for i in range(0, 8) then
    var o = ray_hull(h, x + cos(i * PI / 4) * r, h.y1 + 0.2, z + sin(i * PI / 4) * r, 0.0, -1.0, 0.0, 0.0, far)
    if o != null then
      if top == null then
        top = o.y
      elif o.y > top then
        top = o.y
      end
    end
  end
  if top != null then
    nav_put(b, at, top, h.y0, r, false, cost)
  end
end
# Any mesh: triangle by triangle.
fn nav_mesh_fill(b, h, stand, cost) then
  var n = b.n
  var r = b.radius
  for t in h.tris then
    var p = []                      # its corners in the world
    for q in [t[0], [t[0][0] + t[2][0], t[0][1] + t[2][1], t[0][2] + t[2][2]], [t[0][0] + t[3][0], t[0][1] + t[3][1], t[0][2] + t[3][2]]] then
      append_list(p, [h.x + q[0] * h.m[0][0] + q[1] * h.m[1][0] + q[2] * h.m[2][0], h.y + q[0] * h.m[0][1] + q[1] * h.m[1][1] + q[2] * h.m[2][1], h.z + q[0] * h.m[0][2] + q[1] * h.m[1][2] + q[2] * h.m[2][2]])
    end
    var up = t[1][0] * h.m[0][1] + t[1][1] * h.m[1][1] + t[1][2] * h.m[2][1]
    var x0 = clamp(clamp(p[0][0], -1000000, p[1][0]), -1000000, p[2][0])
    var x1 = clamp(clamp(p[0][0], p[1][0], 1000000), p[2][0], 1000000)
    var y0 = clamp(clamp(p[0][1], -1000000, p[1][1]), -1000000, p[2][1])
    var y1 = clamp(clamp(p[0][1], p[1][1], 1000000), p[2][1], 1000000)
    var z0 = clamp(clamp(p[0][2], -1000000, p[1][2]), -1000000, p[2][2])
    var z1 = clamp(clamp(p[0][2], p[1][2], 1000000), p[2][2], 1000000)
    for c in range(clamp(floor((z0 - r - n.z0) / n.cell), 0, n.nz), clamp(floor((z1 + r - n.z0) / n.cell) + 1, 0, n.nz)) then
      var z = n.z0 + (c + 0.5) * n.cell
      for a in range(clamp(floor((x0 - r - n.x0) / n.cell), 0, n.nx), clamp(floor((x1 + r - n.x0) / n.cell) + 1, 0, n.nx)) then
        var x = n.x0 + (a + 0.5) * n.cell
        var f = nav_over(p, x, z)
        if f[0] < r then
          if abs(up) < 0.1 then      # a wall
            nav_put(b, c * n.nx + a, y1, y0, f[0], false, cost)
          else
            nav_put(b, c * n.nx + a, f[1], f[1] - 0.02, f[0], f[0] == 0 and stand and up >= b.steep, cost)
          end
        end
      end
    end
  end
end
# Seen from above: how far is x, z from the triangle, and how high is its nearest place? [distance, height]
fn nav_over(p, x, z) then
  var a = p[0]
  var ux = p[1][0] - a[0]
  var uz = p[1][2] - a[2]
  var vx = p[2][0] - a[0]
  var vz = p[2][2] - a[2]
  var d = ux * vz - uz * vx
  if abs(d) > 0.0000001 then
    var s = ((x - a[0]) * vz - (z - a[2]) * vx) / d
    var t = (ux * (z - a[2]) - uz * (x - a[0])) / d
    if s >= -0.0001 and t >= -0.0001 and s + t <= 1.0001 then
      return [0, a[1] + (p[1][1] - a[1]) * s + (p[2][1] - a[1]) * t]
    end
  end
  var best = [1000000.0, 0.0]
  for e in [[0, 1], [1, 2], [2, 0]] then
    var q = p[e[0]]
    var w = p[e[1]]
    var dx = w[0] - q[0]
    var dz = w[2] - q[2]
    var k = clamp(((x - q[0]) * dx + (z - q[2]) * dz) / (dx * dx + dz * dz + 0.0000001), 0, 1)
    var far = ((q[0] + dx * k - x) ^ 2 + (q[2] + dz * k - z) ^ 2) ^ 0.5
    if far < best[0] then
      best = [far, q[1] + (w[1] - q[1]) * k]
    end
  end
  return best
end
# One row of squares: which of the floors have room above and nothing beside them?
fn nav_row(b, c) then
  var n = b.n
  var side = to_int(b.radius / n.cell + 0.5)
  for a in range(0, n.nx) then
    var at = c * n.nx + a
    var out = null
    var list = b.floors[at]
    if list != null then
      var walls = b.walls[at]
      for i in range(0, to_int(len_of(list) / 2)) then
        var y = list[i * 2]
        var free = true
        var k = 0
        var many = len_of(walls)
        while k < many then
          var far = walls[k + 2]
          if walls[k] < y + b.tall then
            if (far == 0 and walls[k + 1] > y + 0.05) or walls[k + 1] > y + b.rise + far * 1.05 then
              free = false
              break
            end
          end
          k = k + 3
        end
        if free and side > 0 then       # not with one foot over the edge
          for w in [[a - side, c], [a + side, c], [a, c - side], [a, c + side]] then
            if free then
              free = nav_holds(b, w[0], w[1], y - b.rise - side * n.cell)
            end
          end
        end
        if free and out != null then    # two floors at the same height are one
          for o in out then
            if abs(n.high[o] - y) < 0.05 then
              free = false
              if y > n.high[o] then      # the upper one counts: a puddle on the floor
                n.high[o] = y
                n.cost[o] = list[i * 2 + 1]
              end
            end
          end
        end
        if free then
          if out == null then
            out = []
          end
          append_list(out, len_of(n.high))
          append_list(n.high, y)
          append_list(n.at, at)
          append_list(n.cost, list[i * 2 + 1])
        end
      end
    end
    append_list(n.cols, out)
  end
end
fn nav_holds(b, a, c, y) then       # is there anything at this height or above it?
  if a < 0 or c < 0 or a >= b.n.nx or c >= b.n.nz then
    return false
  end
  var walls = b.walls[c * b.n.nx + a]
  if walls == null then
    return false
  end
  var k = 1
  while k < len_of(walls) then
    if walls[k] >= y then
      return true
    end
    k = k + 3
  end
  return false
end
# Lists for the search, links, and which spots hang together.
fn nav_ready(n) then
  nav_count = nav_count + 1
  n.id = nav_count
  var many = len_of(n.high)
  for i in range(0, many) then
    append_list(n.area, 0)
    append_list(n.near, null)
    append_list(n.shut, 0)
    append_list(n.seen, 0)
    append_list(n.sum, 0)
    append_list(n.came, -1)
    append_list(n.jumps, null)
  end
end
fn nav_areas(n) then
  if not n.loose then
    return 0
  end
  n.loose = false
  var both = []                     # a link joins areas in both directions, or people would be told there is no way back
  for i in range(0, len_of(n.high)) then
    n.area[i] = 0
    append_list(both, null)
  end
  for l in n.links then
    for e in [[l[0], l[1]], [l[1], l[0]]] then
      if both[e[0]] == null then
        both[e[0]] = []
      end
      append_list(both[e[0]], e[1])
    end
  end
  var number = 0
  for i in range(0, len_of(n.high)) then
    if n.area[i] == 0 then
      number = number + 1
      n.area[i] = number
      var ring = [i]
      while len_of(ring) > 0 then
        var next = []
        for s in ring then
          for o in nav_near(n, s) then
            if n.area[o] == 0 then
              n.area[o] = number
              append_list(next, o)
            end
          end
          if both[s] != null then
            for o in both[s] then
              if n.area[o] == 0 then
                n.area[o] = number
                append_list(next, o)
              end
            end
          end
        end
        ring = next
      end
    end
  end
end
# The neighbours of a spot, the four straight ones first: [spots], and how many of them are straight in front.
fn nav_beside(n, at, high) then     # the spot of a square one can step to from this height, or -1
  var list = n.cols[at]
  if list != null then
    for o in list then
      if abs(n.high[o] - high) <= n.climb then
        return o
      end
    end
  end
  return -1
end
fn nav_near(n, s) then
  var out = n.near[s]
  if out != null then
    return out
  end
  out = []
  var at = n.at[s]
  var c = to_int(at / n.nx)
  var a = at - c * n.nx
  var y = n.high[s]
  var l = -1
  var r = -1
  if a > 0 then
    l = nav_beside(n, at - 1, y)
  end
  if a < n.nx - 1 then
    r = nav_beside(n, at + 1, y)
  end
  for o in [l, r] then
    if o >= 0 then
      append_list(out, o)
    end
  end
  for way in [-1, 1] then
    if c + way >= 0 and c + way < n.nz then
      var f = nav_beside(n, at + way * n.nx, y)
      if f >= 0 then
        append_list(out, f)
        if l >= 0 then
          var o = nav_beside(n, at + way * n.nx - 1, y)
          if o >= 0 then
            append_list(out, o)
          end
        end
        if r >= 0 then
          var o = nav_beside(n, at + way * n.nx + 1, y)
          if o >= 0 then
            append_list(out, o)
          end
        end
      end
    end
  end
  n.near[s] = out
  return out
end

# ---- the file ----
fn nav_path(name) then
  var at = asset_file("lighting", name + ".nav")
  if exists(at) then
    return at
  end
  var scene = scene_path(name)       # next to its scene
  return cut(scene, 0, len_of(scene) - 6) + ".nav"
end
fn nav_save(name) then
  var n = nav
  var out = ["arcade nav 1", num(n.x0) + " " + num(n.z0) + " " + num(n.cell) + " " + to_string(n.nx) + " " + to_string(n.nz) + " " + num(n.climb), n.key]
  var row = []
  var c = 0
  for i in range(0, len_of(n.high)) then
    while n.at[i] >= (c + 1) * n.nx then
      append_list(out, join(row, " "))
      row = []
      c = c + 1
    end
    append_list(row, to_string(n.at[i] - c * n.nx) + " " + to_string(to_int(n.high[i] * 100 + [0.5, -0.5][n.high[i] < 0])) + " " + to_string(to_int(n.cost[i])))
  end
  append_list(out, join(row, " "))
  write_text(nav_path(name), join(out, "\n") + "\n")
  return exists(nav_path(name))
end
fn nav_load(name) then
  nav = null
  nav_bake = null
  nav_note = ""
  if not exists(nav_path(name)) then
    return false
  end
  try
    var rows = split_string(read_text(nav_path(name)), "\n")
    var h = split_string(rows[1], " ")
    var n = NavMesh()
    n.x0 = to_float(h[0])
    n.z0 = to_float(h[1])
    n.cell = to_float(h[2])
    n.nx = to_int(h[3])
    n.nz = to_int(h[4])
    n.climb = to_float(h[5])
    n.key = rows[2]
    if rows[0] == "arcade nav 1" and n.cell > 0.01 and n.nx > 0 and n.nz > 0 and n.nx * n.nz < NAV_MOST * 2 then
      for i in range(0, n.nx * n.nz) then
        append_list(n.cols, null)
      end
      for c in range(0, clamp(len_of(rows) - 3, 0, n.nz)) then
        if rows[c + 3] != "" then
          var w = split_string(rows[c + 3], " ")
          for i in range(0, to_int(len_of(w) / 3)) then
            var a = to_int(w[i * 3])
            if a >= 0 and a < n.nx then
              var at = c * n.nx + a
              if n.cols[at] == null then
                n.cols[at] = []
              end
              append_list(n.cols[at], len_of(n.high))
              append_list(n.high, to_int(w[i * 3 + 1]) / 100.0)
              append_list(n.at, at)
              append_list(n.cost, clamp(to_int(w[i * 3 + 2]), 1, 20))
            end
          end
        end
      end
      nav_ready(n)
      nav = n
    end
  catch problem then
    nav = null
  end
  if nav == null then
    nav_note = "The NavMesh of " + name + " is damaged. Bake it again."
    print(nav_note)
  end
  return nav != null
end
# Changes when something of the scene that counts for the NavMesh does.
fn nav_key(list) then
  var sum = 0.0
  var many = 0
  for h in list then
    if h.trigger == 0 and h.t.on then
      var rule = nav_rule(h.t)
      if rule[0] != "ignore" and rule[0] != "moves" then
        many = many + 1
        sum = sum + (h.x * 3 + h.y * 5 + h.z * 7 + h.ex * 11 + h.ey * 13 + h.ez * 17 + h.t.ry * 0.19 + h.t.rx * 0.23 + h.t.rz * 0.29) * (1 + many * 0.01) + len_of(rule[0]) + rule[1] * 2
      end
    end
  end
  return to_string(many) + " " + num(round_to(sum, 0.01)) + " " + num(setting("nav_radius")) + " " + num(setting("nav_height")) + " " + num(setting("nav_step")) + " " + num(setting("nav_slope")) + " " + num(setting("nav_cell")) + [" " + setting("nav_box"), ""][setting("nav_box") == ""]
end

# ---- finding the way ----
# The spot nearest to a place, or -1. y is where the feet are, or anything up to a body height above them.
fn nav_spot(x, y, z, reach) then
  var n = nav
  if n == null then
    return -1
  end
  var a = floor((x - n.x0) / n.cell)
  var c = floor((z - n.z0) / n.cell)
  var best = -1
  var least = 1000000.0
  var side = clamp(to_int(reach / n.cell + 0.5), 0, 60)
  for ring in range(0, side + 1) then
    if best >= 0 and (ring * n.cell) ^ 2 > least * 2 then
      break
    end
    for q in range(c - ring, c + ring + 1) then
      var step = clamp(ring * 2, 1, 1000)
      if abs(q - c) == ring then
        step = 1
      end
      var p = a - ring
      while p <= a + ring then
        if p >= 0 and q >= 0 and p < n.nx and q < n.nz then
          var list = n.cols[q * n.nx + p]
          if list != null then
            for s in list then
              if n.shut[s] == 0 then
                var up = y - n.high[s]
                if up < 0 then
                  up = up * 3
                end
                var d = (n.x0 + (p + 0.5) * n.cell - x) ^ 2 + (n.z0 + (q + 0.5) * n.cell - z) ^ 2 + up * up
                if d < least and up < 4 then
                  least = d
                  best = s
                end
              end
            end
          end
        end
        p = p + step
      end
    end
  end
  return best
end
fn nav_place(s) then               # [x, z, y] of a spot
  var c = to_int(nav.at[s] / nav.nx)
  return [nav.x0 + (nav.at[s] - c * nav.nx + 0.5) * nav.cell, nav.z0 + (c + 0.5) * nav.cell, nav.high[s]]
end
# Walks straight from a spot to a place and looks whether the ground goes on. The spot it ends on, or -1.
fn nav_straight(s, x0, z0, x1, z1) then
  var n = nav
  var far = ((x1 - x0) ^ 2 + (z1 - z0) ^ 2) ^ 0.5
  var steps = to_int(far / n.cell * 2.5) + 1
  var at = n.at[s]
  var cost = n.cost[s]
  for i in range(1, steps + 1) then
    var a = floor((x0 + (x1 - x0) * i / (steps + 0.0) - n.x0) / n.cell)
    var c = floor((z0 + (z1 - z0) * i / (steps + 0.0) - n.z0) / n.cell)
    if a < 0 or c < 0 or a >= n.nx or c >= n.nz then
      return -1
    end
    if c * n.nx + a != at then
      at = c * n.nx + a
      s = nav_beside(n, at, n.high[s])
      if s < 0 then
        return -1
      end
      if n.shut[s] > 0 or n.cost[s] != cost then
        return -1
      end
    end
  end
  return s
end
# The way from one place to another over floors, stairs and links: a list of [x, z, y].
# When the goal cannot be reached it leads as near as possible. [] means there is no NavMesh here.
fn find_way(ax, ay, az, bx, by, bz) then
  var n = nav
  var from = nav_spot(ax, ay, az, 2.5)
  var goal = nav_spot(bx, by, bz, 2.5)
  if from < 0 then
    return []
  end
  nav_areas(n)
  if goal < 0 then
    goal = nav_nearest(from, bx, by, bz)
  elif n.area[goal] != n.area[from] then
    goal = nav_nearest(from, bx, by, bz)
  end
  if goal < 0 or goal == from then
    return []
  end
  var a_place = nav_place(from)
  var b_place = nav_place(goal)
  if n.cost[from] == 1 and nav_straight(from, a_place[0], a_place[1], b_place[0], b_place[1]) == goal then      # often nothing is in between
    if nav_spot(bx, by, bz, 0) == goal then
      b_place = [bx + 0.0, bz + 0.0, b_place[2]]
    end
    return [b_place]
  end
  var g = n.at[goal]
  var gc = to_int(g / n.nx)
  var ga = g - gc * n.nx
  nav_search = nav_search + 1
  var mark = nav_search
  n.seen[from] = mark
  n.sum[from] = 0
  n.came[from] = -1
  var c = to_int(n.at[from] / n.nx)
  var dx = abs(n.at[from] - c * n.nx - ga)
  var dz = abs(c - gc)
  var start = 10 * (dx + dz) - 6 * clamp(dx, 0, dz)
  var shelf = [[from]]              # spots sorted by how long the whole way would be: shelf 0 is the shortest
  var k = 0
  var closest = from
  var least = start
  var found = false
  while k < len_of(shelf) and not found then
    var list = shelf[k]
    var i = 0
    while i < len_of(list) then     # the list may grow while it is read
      var s = list[i]
      i = i + 1
      if s == goal then
        found = true
        break
      end
      if n.seen[s] == mark then
        n.seen[s] = 0 - mark         # done with it
        var so_far = n.sum[s]
        var at = n.at[s]
        c = to_int(at / n.nx)
        var a = at - c * n.nx
        for o in nav_near(n, s) then
          if n.seen[o] != 0 - mark and n.shut[o] == 0 then
            var d = abs(n.at[o] - at)
            var long = 14
            if d == 1 or d == n.nx then
              long = 10
            end
            long = so_far + long * n.cost[o]
            if n.seen[o] != mark or long < n.sum[o] then
              n.seen[o] = mark
              n.sum[o] = long
              n.came[o] = s
              var oc = to_int(n.at[o] / n.nx)
              dx = abs(n.at[o] - oc * n.nx - ga)
              dz = abs(oc - gc)
              var rest = 10 * (dx + dz) - 6 * clamp(dx, 0, dz)
              if rest < least then
                least = rest
                closest = o
              end
              nav_shelve(shelf, clamp(to_int(long + rest - start), k, 10000000), o)
            end
          end
        end
        if n.jumps[s] != null then
          for l in n.jumps[s] then
            var o = l[1]
            var long = so_far + l[2]
            if n.seen[o] != 0 - mark and n.shut[o] == 0 and (n.seen[o] != mark or long < n.sum[o]) then
              n.seen[o] = mark
              n.sum[o] = long
              n.came[o] = s
              var oc = to_int(n.at[o] / n.nx)
              dx = abs(n.at[o] - oc * n.nx - ga)
              dz = abs(oc - gc)
              nav_shelve(shelf, clamp(to_int(long + 10 * (dx + dz) - 6 * clamp(dx, 0, dz) - start), k, 10000000), o)
            end
          end
        end
      end
    end
    k = k + 1
  end
  if not found then
    goal = closest                  # somebody stands in the way
    if goal == from then
      return []
    end
  end
  var back = []
  var s = goal
  while s >= 0 then
    append_list(back, s)
    s = n.came[s]
  end
  # corners that can be cut are left out
  var out = []
  var i = len_of(back) - 1
  var here = from
  var hx = nav_place(from)[0]
  var hz = nav_place(from)[1]
  while i > 0 then
    var take = i - 1
    var jump = nav_is_jump(here, back[take])
    if not jump then
      var step = 1                   # further and further, twice as far each time, then the rest in halves
      var growing = true
      while step >= 1 then
        var ok = take - step >= 0
        if ok then
          var p = nav_place(back[take - step])
          ok = nav_straight(here, hx, hz, p[0], p[1]) == back[take - step] and not nav_jump_between(back, i, take - step)
        end
        if ok then
          take = take - step
        else
          growing = false
        end
        step = [to_int(step / 2), step * 2][growing]
      end
    end
    here = back[take]
    var p = nav_place(here)
    if jump then
      append_list(p, 1)             # [x, z, y, 1]: this piece is a link
    end
    append_list(out, p)
    hx = p[0]
    hz = p[1]
    i = take
  end
  if found and len_of(out) > 0 and nav_spot(bx, by, bz, n.cell) == goal then      # not to the middle of the square but to the very place
    var last = out[len_of(out) - 1]
    if abs(last[0] - bx) <= n.cell and abs(last[1] - bz) <= n.cell and len_of(last) == 3 then
      last[0] = bx + 0.0
      last[1] = bz + 0.0
    end
  end
  return out
end
fn nav_shelve(shelf, at, s) then
  while len_of(shelf) <= at then
    append_list(shelf, [])
  end
  append_list(shelf[at], s)
end
fn nav_is_jump(a, b) then
  if nav.jumps[a] != null then
    for l in nav.jumps[a] then
      if l[1] == b then
        return not contains(nav_near(nav, a), b)
      end
    end
  end
  return false
end
fn nav_jump_between(back, i, k) then     # is one of the pieces from i down to k a link?
  if len_of(nav.links) == 0 then
    return false
  end
  while i > k then
    if nav_is_jump(back[i], back[i - 1]) then
      return true
    end
    i = i - 1
  end
  return false
end
fn nav_nearest(from, x, y, z) then      # the reachable spot nearest to a place that cannot be reached
  var n = nav
  var best = -1
  var least = 1000000000.0
  for s in range(0, len_of(n.high)) then
    if n.area[s] == n.area[from] and n.shut[s] == 0 then
      var c = to_int(n.at[s] / n.nx)
      var d = (n.x0 + (n.at[s] - c * n.nx + 0.5) * n.cell - x) ^ 2 + (n.z0 + (c + 0.5) * n.cell - z) ^ 2 + (n.high[s] - y) ^ 2
      if d < least then
        least = d
        best = s
      end
    end
  end
  return best
end
# How high the walkable ground is here, softly from square to square. null when there is none near this height.
fn nav_high(x, y, z) then
  var n = nav
  if n == null then
    return null
  end
  var u = (x - n.x0) / n.cell - 0.5
  var w = (z - n.z0) / n.cell - 0.5
  var a = floor(u)
  var c = floor(w)
  var s = nav_spot(x, y, z, 0.1)
  if s < 0 then
    s = nav_spot(x, y, z, n.cell * 1.5)
    if s < 0 then
      return null
    end
  end
  var sum = 0.0
  var full = 0.0
  for q in [0, 1] then
    for p in [0, 1] then
      if a + p >= 0 and c + q >= 0 and a + p < n.nx and c + q < n.nz then
        var o = nav_beside(n, (c + q) * n.nx + a + p, n.high[s])
        if o >= 0 then
          var k = abs(1 - p - u + a) * abs(1 - q - w + c)
          sum = sum + n.high[o] * k
          full = full + k
        end
      end
    end
  end
  if full < 0.001 then
    return n.high[s]
  end
  return sum / full
end
# A random place that can be reached from here, [x, z, y].
fn nav_random(x, y, z, far) then
  var here = nav_spot(x, y, z, 2.5)
  if here < 0 then
    return [x, z, y]
  end
  nav_areas(nav)
  var best = nav_place(here)
  var most = 0.0
  for i in range(0, 60) then
    var s = randint(len_of(nav.high))
    if nav.area[s] == nav.area[here] and nav.shut[s] == 0 then
      var p = nav_place(s)
      var d = ((p[0] - x) ^ 2 + (p[1] - z) ^ 2) ^ 0.5
      if d > most and most < far then
        most = d
        best = p
      end
    end
  end
  return best
end
# The same, but never farther away than that. nav_random gives any place that far or farther, so its people roam a whole level.
fn nav_around(x, y, z, far) then
  var here = nav_spot(x, y, z, 2.5)
  if here < 0 then
    return [x, z, y]
  end
  nav_areas(nav)
  var best = nav_place(here)
  var most = 0.0
  for i in range(0, 60) then
    var c = floor((z + between(0 - far, far) - nav.z0) / nav.cell + 0.5)
    var a = floor((x + between(0 - far, far) - nav.x0) / nav.cell + 0.5)
    if most < far * 0.7 and c >= 0 and c < nav.nz and a >= 0 and a < nav.nx then
      var list = nav.cols[c * nav.nx + a]
      if list != null then
        var s = list[randint(len_of(list))]
        if nav.area[s] == nav.area[here] and nav.shut[s] == 0 then
          var p = nav_place(s)
          var d = ((p[0] - x) ^ 2 + (p[1] - z) ^ 2) ^ 0.5
          if d > most and d <= far then
            most = d
            best = p
          end
        end
      end
    end
  end
  return best
end
# Closes (1) or opens (-1) every spot inside a box, plus the width of who walks. Gives the spots.
fn nav_shut(x0, y0, z0, x1, y1, z1) then
  var n = nav
  var out = []
  var r = setting("nav_radius")
  for c in range(clamp(floor((z0 - r - n.z0) / n.cell + 0.5), 0, n.nz), clamp(floor((z1 + r - n.z0) / n.cell + 0.5), 0, n.nz)) then
    for a in range(clamp(floor((x0 - r - n.x0) / n.cell + 0.5), 0, n.nx), clamp(floor((x1 + r - n.x0) / n.cell + 0.5), 0, n.nx)) then
      var list = n.cols[c * n.nx + a]
      if list != null then
        for s in list then
          if n.high[s] < y1 - 0.05 and n.high[s] + 1.5 > y0 then
            n.shut[s] = n.shut[s] + 1
            append_list(out, s)
          end
        end
      end
    end
  end
  if len_of(out) > 0 then
    n.version = n.version + 1
  end
  return out
end
fn nav_open(list) then
  for s in list then
    nav.shut[s] = nav.shut[s] - 1
  end
  if len_of(list) > 0 then
    nav.version = nav.version + 1
  end
end
# A way that is no ground: a jump, a ladder, a drop.
fn nav_link(a, b, both, cost) then
  if nav == null then
    return false
  end
  var s = nav_spot(a[0], a[1], a[2], 1.5)
  var g = nav_spot(b[0], b[1], b[2], 1.5)
  if s < 0 or g < 0 or s == g then
    return false
  end
  var long = to_int((((a[0] - b[0]) ^ 2 + (a[2] - b[2]) ^ 2) ^ 0.5 + abs(a[1] - b[1])) / nav.cell * 10 * clamp(cost, 1, 20)) + 10
  for e in [[s, g], [g, s]] then
    if e[0] == s or both then
      if nav.jumps[e[0]] == null then
        nav.jumps[e[0]] = []
      end
      var l = [e[0], e[1], long]
      append_list(nav.jumps[e[0]], l)
      append_list(nav.links, l)
    end
  end
  nav.loose = true
  nav.version = nav.version + 1
  return true
end
