# The Scene view with its tools, and the Game view.
import "./code.arc"
import "./build.arc"
import "./cameras.arc"
import "./prefs.arc"
import "./flat_view.arc"

var sel = 0                     # id of the selected thing, 0 = the scene itself
var tool = "move"               # hand, move, rotate, scale
var local_axes = false
var snap_on = false
var snap_size = 0.5
var grid_on = true
var gizmos_on = true
var cam = Thing()
var cam_dist = 14.0             # how far ahead the point is that the camera turns around
var flying = false
var steer = ""                  # "pan" or "orbit" while the mouse does that
var grab = null                 # what is being dragged in the view
var view = [0, 0, 1, 1]
var C_ORANGE = [1.0, 0.541, 0.122]      # the outline of what is selected
var HANDLES = 1.0
var ICON_SIZE = 26
var WHOLE_PREFAB = 1
var GRID = [[0.8, 0.82, 0.85], 50, 10, 0.0]      # colour, squares, every which line is bold, height
var NAMES_ON = 0
var REACH_ON = 1
var ICON_FAR = 0
var COMPASS = 30
var STRIP_ON = 1
var HULL_INK = [0.55, 0.95, 0.50]
var ZONE_INK = [0.98, 0.80, 0.25]
var SNAP_FINE = 0.05
# A switch of the toolbar is a setting too, so it is remembered.
fn flip(key) then
  put_setting(key, ["true", "false"][setting(key)])
end
fn put_setting(key, value) then
  var s = setting_named(key)
  if s.now != value then
    s.now = value
    mark_dirty(1 + s.own)
    apply_all()                    # in setup.arc
  end
end

# where a point of the world appears on screen: [x, y, distance]
fn on_screen(m, x, y, z) then
  var p = [x - cam.x, y - cam.y, z - cam.z]
  var deep = -dot(p, m[2])
  if deep < 0.05 then
    return [0, 0, -1]
  end
  var k = view[3] / 2 / VIEW_TAN / deep
  return [view[0] + view[2] / 2 + dot(p, m[0]) * k, view[1] + view[3] / 2 - dot(p, m[1]) * k, deep]
end
fn mouse_ray(m) then
  var a = (mouse_x - view[0] - view[2] / 2) / (view[3] / 2) * VIEW_TAN
  var b = -(mouse_y - view[1] - view[3] / 2) / (view[3] / 2) * VIEW_TAN
  var d = []
  for i in [0, 1, 2] then
    append_list(d, m[0][i] * a + m[1][i] * b - m[2][i])
  end
  return d
end
# How far along the ray a thing is hit, or -1.
fn ray_hits(t, d) then
  var m = axes(t.rx, t.ry, t.rz)
  var o = [cam.x - t.x, cam.y - t.y, cam.z - t.z]
  if land_of(t) != null then
    return land_ray(land_of(t), dot(o, m[0]), dot(o, m[1]), dot(o, m[2]), dot(d, m[0]), dot(d, m[1]), dot(d, m[2]), 2000.0, t.sx, t.sy, t.sz)
  end
  if own_shape(t) != null or tiles_of(t) != null then
    return own_ray(t, [cam.x, cam.y, cam.z], d)
  end
  var size = [abs(t.sx) / 2, abs(t.sy) / 2, abs(t.sz) / 2]
  if not has_mesh(t) then
    var s = ((o[0] ^ 2 + o[1] ^ 2 + o[2] ^ 2) ^ 0.5) * 0.02 * view_scale()
    size = [s, s, s]
  end
  var near = 0.0
  var far = 100000.0
  for i in [0, 1, 2] then
    var from = dot(o, m[i])
    var way = dot(d, m[i])
    if abs(way) < 0.000001 then
      if abs(from) > size[i] then
        return -1
      end
    else
      var a = (-size[i] - from) / way
      var b = (size[i] - from) / way
      if a > b then
        var c = a
        a = b
        b = c
      end
      near = clamp(near, a, 100000.0)
      far = clamp(far, -100000.0, b)
    end
  end
  if near > far then
    return -1
  end
  return near
end
# The first thing under the mouse: [thing or null, distance]
fn thing_under_mouse(m) then
  var d = mouse_ray(m)
  var best = 100000.0
  var found = null
  for o in things then
    if o.on and o.visible and (has_mesh(o) or (gizmos_on and (is_marker(o) or (len_of(o.parts) > 0 and not has_sprite(o))))) then
      var far = ray_hits(o, d)
      if far > 0 and far < best then
        best = far
        found = o
      end
    end
  end
  return flat_nearer([found, best], d)      # sprites, in flat_view.arc
end
# The point a dropped thing should stand on.
fn drop_point(m) then
  if flat_view then
    return flat_spot()
  end
  var d = mouse_ray(m)
  var hit = thing_under_mouse(m)
  var far = 10.0
  if hit[0] != null then
    far = hit[1]
  elif d[1] < -0.02 then
    far = clamp(-cam.y / d[1], 1, 60)
  end
  var p = [cam.x + d[0] * far, cam.y + d[1] * far, cam.z + d[2] * far]
  if snap_on or held[352] then
    p[0] = round_to(p[0], snap_size)
    p[2] = round_to(p[2], snap_size)
  end
  return [round_to(p[0], 0.05), round_to(p[1], 0.01), round_to(p[2], 0.05)]
end
# Puts a family so that its lowest part stands at this height.
fn stand_at(t, x, y, z) then
  link_things()
  var low = 100000.0
  for b in branch(t) then
    measure(b)
    if has_mesh(b) then
      low = clamp(b.y - b.hy, -100000.0, low)
    end
  end
  if low > 99999 then
    low = t.y
  end
  shift_family(branch(t), x - t.x, y - low, z - t.z)
end
fn spot_ahead() then
  if flat_view then
    return [round_to(cam.x, 0.5), round_to(cam.y, 0.5), 0.0]
  end
  var m = axes(cam.rx, cam.ry, 0)
  var far = setting("new_far")
  if m[2][1] > 0.05 and far == 8 then      # on the ground, when nothing else is wanted
    far = clamp(cam.y / m[2][1], 3, 25)
  end
  return [round_to(cam.x - m[2][0] * far, 0.5), 0.0, round_to(cam.z - m[2][2] * far, 0.5)]
end
fn look_at_thing(t) then
  if flat_view then
    return flat_frame([t])
  end
  var m = axes(cam.rx, cam.ry, 0)
  var size = 1.0
  if has_mesh(t) then
    size = abs(t.sx) + abs(t.sy) + abs(t.sz)
  end
  cam_dist = (2.5 + size * 0.8) * setting("frame_times")
  cam.x = t.x + m[2][0] * cam_dist
  cam.y = t.y + m[2][1] * cam_dist
  cam.z = t.z + m[2][2] * cam_dist
end

# ---- handles for move and scale: [axis, direction, end on screen, start on screen, length in metres] ----
fn tool_axes(t) then
  if local_axes or tool == "scale" then
    return axes(t.rx, t.ry, t.rz)
  end
  return [[1, 0, 0], [0, 1, 0], [0, 0, 1]]
end
fn handles(m, t) then
  var from = on_screen(m, t.x, t.y, t.z)
  if from[2] < 0 then
    return []
  end
  var long = from[2] * 0.15 * HANDLES * view_scale()
  var out = []
  var dirs = tool_axes(t)
  for i in [0, 1, 2] then
    var d = dirs[i]
    var to = on_screen(m, t.x + d[0] * long, t.y + d[1] * long, t.z + d[2] * long)
    if to[2] > 0 and not (flat_view and abs(d[2]) > 0.7) then
      append_list(out, [i, d, to, from, long])
    end
  end
  return out
end
fn near_line(h) then
  var bx = h[2][0] - h[3][0]
  var by = h[2][1] - h[3][1]
  var part = clamp(((mouse_x - h[3][0]) * bx + (mouse_y - h[3][1]) * by) / (bx * bx + by * by + 0.001), 0.2, 1.1)
  return ((mouse_x - h[3][0] - bx * part) ^ 2 + (mouse_y - h[3][1] - by * part) ^ 2) ^ 0.5
end
# The ring around one axis, as points on screen.
fn ring(m, t, axis) then
  var dirs = tool_axes(t)
  var a = dirs[next_of(axis)]
  var b = dirs[next_of(next_of(axis))]
  var r = on_screen(m, t.x, t.y, t.z)[2] * 0.14 * HANDLES * view_scale()
  var out = []
  for i in range(0, 41) then
    var c = cos(i * PI / 20) * r
    var s = sin(i * PI / 20) * r
    append_list(out, on_screen(m, t.x + a[0] * c + b[0] * s, t.y + a[1] * c + b[1] * s, t.z + a[2] * c + b[2] * s))
  end
  return out
end
fn next_of(i) then
  if i == 2 then
    return 0
  end
  return i + 1
end
# The place on a ring next to the mouse: [distance, direction x, direction y, pixels per degree]
fn near_ring(points) then
  var best = [9999.0, 0.0, 0.0, 1.0]
  for i in range(0, 40) then
    var p = points[i]
    var q = points[i + 1]
    if p[2] > 0 and q[2] > 0 then
      var d = ((mouse_x - p[0]) ^ 2 + (mouse_y - p[1]) ^ 2) ^ 0.5
      if d < best[0] then
        var long = ((q[0] - p[0]) ^ 2 + (q[1] - p[1]) ^ 2) ^ 0.5 + 0.001
        best = [d, (q[0] - p[0]) / long, (q[1] - p[1]) / long, clamp(long / 9.0, 0.3, 100)]
      end
    end
  end
  return best
end
# Turns a thing around any direction.
fn turn_around(t, start, d, degrees) then
  var c = cos(degrees * PI / 180)
  var s = sin(degrees * PI / 180)
  var out = []
  for v in axes(start[0], start[1], start[2]) then
    var k = dot(v, d) * (1 - c)
    append_list(out, [
      v[0] * c + (d[1] * v[2] - d[2] * v[1]) * s + d[0] * k,
      v[1] * c + (d[2] * v[0] - d[0] * v[2]) * s + d[1] * k,
      v[2] * c + (d[0] * v[1] - d[1] * v[0]) * s + d[2] * k
    ])
  end
  set_axes(t, out)
  t.rx = round_to(t.rx, 0.01)
  t.ry = round_to(t.ry, 0.01)
  t.rz = round_to(t.rz, 0.01)
end
fn snapped(v, fine) then
  if snap_on or held[352] then
    return round_to(v, snap_size)
  end
  return round_to(v, fine)
end

# ---- moving the camera ----
fn drive_camera(inside, dt) then
  if flat_view then
    return drive_flat(inside)
  end
  if inside and clicked[3] then
    flying = true
    grab_mouse(true)
    fly_way = 0.0
  end
  if inside and (clicked[2] or (clicked[1] and tool == "hand" and not held[354])) then
    steer = "pan"
  elif inside and clicked[1] and held[354] then
    steer = "orbit"
  end
  if steer != "" and not button[1] and not button[2] then
    steer = ""
  end
  var f = axes(cam.rx, cam.ry, 0)
  if flying then
    if button[3] then
      fly_way = fly_way + abs(look_x) + abs(look_y) + 40 * dt + 9 * (held[119] or held[97] or held[115] or held[100] or held[113] or held[101])
      var turn = setting("fly_turn")
      cam.ry = cam.ry - look_x * turn
      cam.rx = clamp(cam.rx - look_y * turn * [1, -1][setting("fly_flip")], -89, 89)
      var speed = setting("fly_speed") * dt
      if held[353] then
        speed = speed * setting("fly_fast")
      end
      f = axes(cam.rx, cam.ry, 0)
      if wheel != 0 and setting("wheel_flies") then
        put_setting("fly_speed", num(clamp(setting("fly_speed") * (1 + 0.15 * clamp(wheel, -4, 4)), 0.5, 60)))
        say("Fly speed " + num(round_to(setting("fly_speed"), 0.1)) + " metres per second")
        wheel = 0
      end
      var soft = setting("fly_soft")
      fly_now = [fly_now[0] * soft + (held[100] - held[97]) * speed * (1 - soft), fly_now[1] * soft + (held[101] - held[113]) * speed * (1 - soft), fly_now[2] * soft + (held[115] - held[119]) * speed * (1 - soft)]
      slide_camera(f, fly_now[0], fly_now[1], fly_now[2])
    else
      flying = false
      grab_mouse(false)
      if fly_way < 14 and setting("scene_menu") then      # a short click without moving: a menu, not a flight
        scene_menu()
      end
    end
  elif steer == "pan" then
    cursor = 9
    var k = cam_dist * VIEW_TAN / (view[3] / 2.0)
    k = k * setting("pan_speed") * [1, -1][setting("pan_flip")]
    slide_camera(f, -look_x * k, look_y * k, 0)
  elif steer == "orbit" then
    slide_camera(f, 0, 0, -cam_dist)
    var turn = setting("orbit_turn") * [1, -1][setting("orbit_flip")]
    cam.ry = cam.ry - look_x * turn
    cam.rx = clamp(cam.rx - look_y * turn, -89, 89)
    slide_camera(axes(cam.rx, cam.ry, 0), 0, 0, cam_dist)
  elif inside and wheel != 0 then
    var by = clamp(cam_dist * 0.12, 0.3, 6) * wheel * setting("zoom_speed") * [1, -1][setting("zoom_flip")]
    if setting("zoom_mouse") then
      var d = mouse_ray(f)
      cam.x = cam.x + d[0] * by
      cam.y = cam.y + d[1] * by
      cam.z = cam.z + d[2] * by
    else
      slide_camera(f, 0, 0, -by)
    end
    cam_dist = clamp(cam_dist - by, 1.5, 200)
  end
end
var fly_way = 0.0
var fly_now = [0.0, 0.0, 0.0]
fn scene_menu() then
  var t = thing_under_mouse(axes(cam.rx, cam.ry, 0))[0]
  if t != null and WHOLE_PREFAB then
    if prefab_root(t) != null then
      t = prefab_root(t)
    end
  end
  if t == null then
    open_menu("action", with_first([["new prefab", "Create Prefab..."], ["paste", "Paste"], ["-", ""]], ADD_MENU), mouse_x, mouse_y, 170)
    return 0
  end
  if not is_picked(t.id) then
    also = []
  end
  sel = t.id
  look_file = null
  open_menu("action", with_first([["frame", "Frame Selected"]], thing_menu(t)), mouse_x, mouse_y, 180)
end
fn slide_camera(f, right, up, back) then
  cam.x = cam.x + f[0][0] * right + f[1][0] * up + f[2][0] * back
  cam.y = cam.y + f[0][1] * right + f[1][1] * up + f[2][1] * back
  cam.z = cam.z + f[0][2] * right + f[1][2] * up + f[2][2] * back
end
# The small compass in the corner. A click looks along that axis.
fn compass(m, x, y) then
  if COMPASS == 0 or flat_view then
    return false
  end
  var hit = false
  for pass in [0, 1] then
    for i in [0, 1, 2] then
      for way in [-1, 1] then
        var d = [0, 0, 0]
        d[i] = way
        var front = dot(d, m[2]) > 0
        if front == pass then
          var px = x + dot(d, m[0]) * COMPASS
          var py = y - dot(d, m[1]) * COMPASS
          var c = shade("A8A8A8")
          if way > 0 then
            c = AXIS_INK[i]
            ink(c, 1)
            line_2d(x, y, px, py, 2.5)
          end
          icon("infodisc", px - 8, py - 8, 16, c)
          if way > 0 then
            ink([0.08, 0.08, 0.08], 1)
            text(f_bold, ["x", "y", "z"][i], px - 3.5, py + 4)
          end
          if over(px - 8, py - 8, 16, 16) and clicked[1] and not hit then
            hit = true
            slide_camera(m, 0, 0, -cam_dist)
            cam.rx = [0.0, -89.9 * way, 0.0][i]
            cam.ry = [90.0 * way, cam.ry, 90.0 - 90.0 * way][i]
            slide_camera(axes(cam.rx, cam.ry, 0), 0, 0, cam_dist)
          end
        end
      end
    end
  end
  return hit
end

# ---- the picture around the picture: outline, grid, icons ----
fn outline(list) then
  gl_i("glDisable", 2929)
  gl_i("glEnable", 2960)
  gl_i("glClear", 1024)
  use_program(0)
  call(gl, "glStencilFunc", [V, I, I, I], [519, 1, 255])
  call(gl, "glStencilOp", [V, I, I, I], [7680, 7680, 7681])
  call(gl, "glColorMask", [V, I, I, I, I], [0, 0, 0, 0])
  for t in list then
    draw_plain(t)
  end
  call(gl, "glColorMask", [V, I, I, I, I], [1, 1, 1, 1])
  call(gl, "glStencilFunc", [V, I, I, I], [517, 1, 255])
  gl_ii("glPolygonMode", 1032, 6913)
  call(gl, "glLineWidth", SIG_F, [1.8 * setting("line_width") * win_w / (ui_w + 0.0)])
  for t in list then
    draw_plain(t)
  end
  gl_ii("glPolygonMode", 1032, 6914)
  gl_i("glDisable", 2960)
  gl_i("glEnable", 2929)
end
fn draw_plain(t) then
  if has_mesh(t) and t.on and tiles_of(t) == null then
    push()
    place_thing(t)
    scale(t.sx, t.sy, t.sz)
    color(C_ORANGE[0], C_ORANGE[1], C_ORANGE[2])
    draw_list(mesh_for(t.shape))
    pop()
  end
end
fn ground_grid() then
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  call(gl, "glLineWidth", SIG_F, [1.0])
  var unit = clamp(setting("grid_step"), 0.01, 1000)
  var ink_now = GRID[0]
  var n = GRID[1]
  var high = GRID[3] + 0.004
  if abs(cam.y - GRID[3]) > 25 * unit then
    unit = unit * 10
  end
  var strength = setting("grid_strong")
  var gx = round_to(cam.x, unit * GRID[2])
  var gz = round_to(cam.z, unit * GRID[2])
  begin_shape(LINES)
  for i in range(0 - n, n + 1) then
    var strong = 0.10
    if i - to_int(i / GRID[2]) * GRID[2] == 0 then
      strong = 0.30
    end
    var fade = clamp(strong * strength, 0, 1) * (1 - abs(i) / (n * 1.2))
    for s in [[i, 0 - n, i, 0], [i, 0, i, n], [0 - n, i, 0, i], [0, i, n, i]] then
      ink(ink_now, edge_fade(s[0], s[1], fade))
      vertex(gx + s[0] * unit, high, gz + s[1] * unit)
      ink(ink_now, edge_fade(s[2], s[3], fade))
      vertex(gx + s[2] * unit, high, gz + s[3] * unit)
    end
  end
  end_shape()
end
fn edge_fade(a, b, strong) then
  if abs(a) == GRID[1] or abs(b) == GRID[1] then
    return 0
  end
  return strong
end
# ---- colliders: green lines, drawn exactly where the physics feels them ----
var all_colliders = false
fn hull_of(t, p) then            # the collider a component would make, or null
  if entry_of(p.kind) == null then
    return null
  end
  return make_hull(t, p.kind, read_numbers(value_of(p, "center", "0,0,0")), read_numbers(value_of(p, "size", "1,1,1")), to_float(value_of(p, "radius", "0.5")), to_float(value_of(p, "height", "1")))
end
fn hoop(axis, r, x, y, z, from, to) then       # an arc around one axis
  begin_shape(3)
  for i in range(0, 33) then
    var a = (from + (to - from) * i / 32.0) * PI / 180
    var c = cos(a) * r
    var s = sin(a) * r
    if axis == 0 then
      vertex(x, y + s, z + c)
    elif axis == 1 then
      vertex(x + c, y, z + s)
    else
      vertex(x + c, y + s, z)
    end
  end
  end_shape()
end
fn collider_lines(t, chosen) then
  for i in range(0, len_of(t.parts)) then
    var p = t.parts[i]
    if contains(COLLIDER_KINDS, p.kind) and t.on then
      var h = hull_of(t, p)
      use_program(0)
      var c = HULL_INK
      if value_of(p, "trigger", "false") == "true" then
        c = ZONE_INK
      end
      if not p.on then
        c = [0.6, 0.6, 0.6]
      end
      ink(c, 0.4 + 0.5 * chosen)
      call(gl, "glLineWidth", SIG_F, [(1.1 + 0.7 * chosen) * win_w / (ui_w + 0.0)])
      push()
      place_thing(t)
      translate(h.cx, h.cy, h.cz)
      var a = h.ex
      var b = h.ey
      var d = h.ez
      if p.kind == "collider_2d" then
        pop()
        push()
        flat_hull_lines(t, p)        # in flat_view.arc
      elif p.kind == "tile_collider" then
        pop()
        push()
        tile_lines(t, p)             # in tile_panel.arc
      elif p.kind == "mesh_collider" and has_mesh(t) then
        gl_ii("glPolygonMode", 1032, 6913)
        scale(abs(t.sx) * 1.002, abs(t.sy) * 1.002, abs(t.sz) * 1.002)
        draw_list(mesh_for(t.shape))
        gl_ii("glPolygonMode", 1032, 6914)
      elif p.kind == "ball_collider" then
        for k in [0, 1, 2] then
          hoop(k, a * 1.002, 0, 0, 0, 0, 360)
        end
      elif p.kind == "capsule_collider" then
        var up = b - a
        hoop(1, a, 0, up, 0, 0, 360)
        hoop(1, a, 0, 0 - up, 0, 0, 360)
        for k in [0, 2] then
          hoop(k, a, 0, up, 0, 0, 180)
          hoop(k, a, 0, 0 - up, 0, 180, 360)
        end
        lines_3d([[a, up, 0, a, 0 - up, 0], [0 - a, up, 0, 0 - a, 0 - up, 0], [0, up, a, 0, 0 - up, a], [0, up, 0 - a, 0, 0 - up, 0 - a]])
      elif p.kind == "drum_collider" then
        hoop(1, a, 0, b, 0, 0, 360)
        hoop(1, a, 0, 0 - b, 0, 0, 360)
        lines_3d([[a, b, 0, a, 0 - b, 0], [0 - a, b, 0, 0 - a, 0 - b, 0], [0, b, a, 0, 0 - b, a], [0, b, 0 - a, 0, 0 - b, 0 - a]])
      elif p.kind == "cone_collider" then
        hoop(1, a, 0, 0 - b, 0, 0, 360)
        lines_3d([[0, b, 0, a, 0 - b, 0], [0, b, 0, 0 - a, 0 - b, 0], [0, b, 0, 0, 0 - b, a], [0, b, 0, 0, 0 - b, 0 - a]])
      elif p.kind == "ramp_collider" then
        # the slope rises towards the back, as the Ramp mesh does
        for x in [0 - a, a] then
          lines_3d([[x, 0 - b, d, x, 0 - b, 0 - d], [x, 0 - b, 0 - d, x, b, 0 - d], [x, b, 0 - d, x, 0 - b, d]])
        end
        lines_3d([[0 - a, 0 - b, d, a, 0 - b, d], [0 - a, 0 - b, 0 - d, a, 0 - b, 0 - d], [0 - a, b, 0 - d, a, b, 0 - d]])
      elif p.kind == "ground_collider" then
        for k in range(-5, 6) then
          lines_3d([[k * 2, 0.02, -10, k * 2, 0.02, 10], [-10, 0.02, k * 2, 10, 0.02, k * 2]])
        end
      else
        for u in [0 - a, a] then
          for v in [0 - b, b] then
            lines_3d([[u, v, 0 - d, u, v, d]])
          end
          for v in [0 - d, d] then
            lines_3d([[u, 0 - b, v, u, b, v]])
          end
        end
        for u in [0 - b, b] then
          for v in [0 - d, d] then
            lines_3d([[0 - a, u, v, a, u, v]])
          end
        end
      end
      pop()
    end
  end
end
fn lines_3d(list) then
  begin_shape(LINES)
  for l in list then
    vertex(l[0], l[1], l[2])
    vertex(l[3], l[4], l[5])
  end
  end_shape()
end
# Shows what a component reaches: zones, ways, the light of a lamp, the view of a camera.
fn zone_lines(t, p) then         # where a room sounds, and lighter where it fades away
  for more in [0, to_float(val_of(p, "edge", "2"))] then
    ink([0.45, 0.75, 1.0], 0.8 - 0.5 * (more > 0))
    push()
    translate(t.x, t.y, t.z)
    if val_of(p, "shape", "box") == "ball" then
      for k in [0, 1, 2] then
        hoop(k, to_float(val_of(p, "width", "10")) / 2 + more, 0, 0, 0, 0, 360)
      end
    else
      turn_to_axes(axes(t.rx, t.ry, t.rz))
      var a = to_float(val_of(p, "width", "10")) / 2 + more
      var b = to_float(val_of(p, "height", "5")) / 2 + more
      var c = to_float(val_of(p, "depth", "10")) / 2 + more
      edges_of(a, b, c)
    end
    pop()
  end
end
fn reach_lines(t) then
  use_program(0)
  call(gl, "glLineWidth", SIG_F, [1.4 * win_w / (ui_w + 0.0)])
  for p in t.parts then
    var e = entry_of(p.kind)
    if e != null then
      for v in e.vars then
        ink([0.45, 0.75, 1.0], 0.75)
        if (v[0] == "reach" or v[0] == "sees") and v[1] == "number" and p.kind != "gun" then
          var r = to_float(value_of(p, v[0], v[2]))
          push()
          translate(t.x, t.y, t.z)
          for k in [0, 1, 2] then
            hoop(k, r, 0, 0, 0, 0, 360)
          end
          pop()
        elif v[0] == "way" and v[1] == "vector" then
          var w = read_numbers(value_of(p, "way", v[2]))
          lines_3d([[t.x, t.y, t.z, t.x + w[0], t.y + w[1], t.z + w[2]]])
          push()
          translate(w[0], w[1], w[2])
          draw_ghost(t)
          pop()
        elif v[1] == "object" and v[0] != "who" and v[0] != "by" and v[0] != "only" then
          for name in split_string(value_of(p, v[0], v[2]), ",") then
            var o = find_thing(trim(name))
            if o != null then
              lines_3d([[t.x, t.y, t.z, o.x, o.y, o.z]])
            end
          end
        end
      end
    end
  end
  box_lines(t)
  flat_reach(t)
  var seen_from = camera_lines(t)         # a virtual camera: where it will stand
  if seen_from != null then
    t = seen_from
  end
  if t.shape == "camera" or t.shape == "spot" then
    ink([1, 0.9, 0.6], 0.8)
    push()
    place_thing(t)
    var far = 3.0
    if is_flat(t) and t.shape == "camera" then
      flat_frame_lines(flat_half(t) * 16 / 9.0, flat_half(t))
    elif t.shape == "camera" then
      var u = HALF_TAN * t.sx * far
      var w = u * 16 / 9.0
      lines_3d([[0, 0, 0, w, u, 0 - far], [0, 0, 0, 0 - w, u, 0 - far], [0, 0, 0, w, 0 - u, 0 - far], [0, 0, 0, 0 - w, 0 - u, 0 - far], [w, u, 0 - far, 0 - w, u, 0 - far], [w, 0 - u, 0 - far, 0 - w, 0 - u, 0 - far], [w, u, 0 - far, w, 0 - u, 0 - far], [0 - w, u, 0 - far, 0 - w, 0 - u, 0 - far]])
    else
      var half = clamp(cone_of(t), 1, 70) * PI / 180
      var r = sin(half) / cos(half) * far
      hoop(2, r, 0, 0, 0 - far, 0, 360)
      lines_3d([[0, 0, 0, r, 0, 0 - far], [0, 0, 0, 0 - r, 0, 0 - far], [0, 0, 0, 0, r, 0 - far], [0, 0, 0, 0, 0 - r, 0 - far]])
    end
    pop()
  end
  for p in t.parts then
    if p.kind == "reverb_zone" then
      zone_lines(t, p)
    elif p.kind == "ragdoll" or p.kind == "character_joint" then       # both are in ragdoll.arc, and are seen through the body
      gl_i("glDisable", 2929)
      if p.kind == "ragdoll" then
        ragdoll_lines(t, p)
      else
        joint_lines(t, p)
      end
      gl_i("glEnable", 2929)
    end
  end
  for kind in ["reflection_probe", "light_volume", "light_settings", "world_area"] then      # rooms and shining panels
    var p = part_of(t, kind)
    if p != null then
      var usual = [["10", "5", "10"], ["20", "6", "20"], ["0", "0", "0"], ["100", "4", "100"]][index_in(["reflection_probe", "light_volume", "light_settings", "world_area"], kind)]
      var a = to_float(val_of(p, "width", usual[0])) / 2
      var b = to_float(val_of(p, "height", usual[1])) / 2
      var c = to_float(val_of(p, "depth", usual[2])) / 2
      push()
      if kind == "light_settings" then
        a = to_float(val_of(p, "panel_width", "0")) / 2
        b = to_float(val_of(p, "panel_height", "0")) / 2
        place_thing(t)
      else
        translate(t.x, t.y, t.z)
      end
      ink([1, 0.9, 0.6], 0.8)
      for s in [-1, 1] then
        lines_3d([[0 - a, s * b, c, a, s * b, c], [0 - a, s * b, 0 - c, a, s * b, 0 - c], [s * a, 0 - b, c, s * a, b, c], [s * a, 0 - b, 0 - c, s * a, b, 0 - c], [a, s * b, 0 - c, a, s * b, c], [0 - a, s * b, 0 - c, 0 - a, s * b, c]])
      end
      pop()
    end
  end
end
# The box of a Post Processing Volume, with a second one where it begins to fade in, and the box of a Decal with its direction.
fn box_lines(t) then
  var p = part_of(t, "post_volume")
  if p != null then
    var b = post_from_text(p)
    if not b.everywhere then
      push()
      place_thing(t)
      ink([0.80, 0.65, 1.0], 0.9)
      edge_lines(b.width / 2.0, b.height / 2.0, b.depth / 2.0)
      ink([0.80, 0.65, 1.0], 0.35)
      var more = b.blend_distance
      edge_lines(b.width / 2.0 + more, b.height / 2.0 + more, b.depth / 2.0 + more)
      pop()
    end
  end
  p = part_of(t, "decal")
  if p != null then
    var d = Decal()
    decal_from(t, p, d)
    push()
    place_thing(d)
    if d.down then
      rotate(-90, 1, 0, 0)
    end
    translate(0, 0, 0 - d.before)
    ink([1.0, 0.7, 0.35], 0.9)
    edge_lines(d.wide / 2.0, d.high / 2.0, d.deep / 2.0)
    var k = clamp(d.deep, 0.1, 1.0) * 0.15
    var far = 0 - d.deep / 2.0
    lines_3d([[0, 0, 0 - far, 0, 0, far], [k, 0, far + k, 0, 0, far], [0 - k, 0, far + k, 0, 0, far]])
    pop()
  end
end
fn edge_lines(a, b, c) then
  for s in [-1, 1] then
    lines_3d([[0 - a, s * b, c, a, s * b, c], [0 - a, s * b, 0 - c, a, s * b, 0 - c], [s * a, 0 - b, c, s * a, b, c], [s * a, 0 - b, 0 - c, s * a, b, 0 - c], [a, s * b, 0 - c, a, s * b, c], [0 - a, s * b, 0 - c, 0 - a, s * b, c]])
  end
end
fn draw_ghost(t) then
  if has_mesh(t) then
    gl_ii("glPolygonMode", 1032, 6913)
    push()
    place_thing(t)
    scale(t.sx, t.sy, t.sz)
    draw_list(mesh_for(t.shape))
    pop()
    gl_ii("glPolygonMode", 1032, 6914)
  end
end
# The squares for Edit Shape: [axis, side, place on screen, middle on screen, metres between them]
fn shape_part(t) then
  if edit_shape < 0 or t == null then
    return null
  end
  if edit_shape >= len_of(t.parts) then
    return null
  end
  var p = t.parts[edit_shape]
  if contains(COLLIDER_KINDS, p.kind) then
    return p
  end
  return null
end
fn shape_handles(m, t, p) then
  var h = hull_of(t, p)
  var d = axes(t.rx, t.ry, t.rz)
  var c = [t.x, t.y, t.z]
  for i in [0, 1, 2] then
    c[i] = c[i] + d[0][i] * h.cx + d[1][i] * h.cy + d[2][i] * h.cz
  end
  var mid = on_screen(m, c[0], c[1], c[2])
  var out = []
  for a in [0, 1, 2] then
    for side in [-1, 1] then
      var e = [h.ex, h.ey, h.ez][a] * side
      var q = on_screen(m, c[0] + d[a][0] * e, c[1] + d[a][1] * e, c[2] + d[a][2] * e)
      if q[2] > 0 and mid[2] > 0 then
        append_list(out, [a, side, q, mid, abs(e)])
      end
    end
  end
  return out
end
# grab = ["shape", handle, values at the start, mouse x, mouse y]
fn drag_shape(t, p) then
  var a = grab[1][0]
  var side = grab[1][1]
  var bx = grab[1][2][0] - grab[1][3][0]
  var by = grab[1][2][1] - grab[1][3][1]
  var out = ((mouse_x - grab[3]) * bx + (mouse_y - grab[4]) * by) / (bx * bx + by * by + 0.001) * grab[1][4]
  var center = copy_list(grab[2][0])
  var size = copy_list(grab[2][1])
  var s = [abs(t.sx), abs(t.sy), abs(t.sz)]
  var wide = clamp(s[0], s[2], 1000000)
  var flat = p.kind == "box_collider" or p.kind == "ramp_collider"
  if flat or (a == 1 and p.kind != "ball_collider") then
    # the opposite side stays where it is
    var old = grab[2][3]
    if flat then
      old = size[a]
    end
    var new = clamp(round_to(old + out / s[a], 0.01), 0.01, 100000)
    center[a] = round_to(center[a] + side * (new - old) / 2, 0.001)
    change_value(p, "center", vector_text(center), "0,0,0")
    if flat then
      size[a] = new
      change_value(p, "size", vector_text(size), "1,1,1")
    else
      change_value(p, "height", point_text(new), "1.0")
    end
  else
    if p.kind == "ball_collider" then
      wide = clamp(wide, s[1], 1000000)
    end
    change_value(p, "radius", point_text(clamp(round_to(grab[2][2] + out / wide, 0.01), 0.01, 100000)), "0.5")
  end
end
fn point_text(v) then
  var s = num(v)
  if find_in(s, ".") < 0 then
    return s + ".0"
  end
  return s
end

var view_stats = false
var work_light = false           # goes on by itself when a dark scene is opened
fn is_dark() then
  return not flat_view and world.sun < 0.2 and world.r + world.g + world.b < 0.3
end
fn draw_lit(x, y, w, h) then     # the scene as it is, or under the work light
  var keep = [world.r, world.g, world.b, world.ambient, world.fog, world.sun]
  if work_light then
    var k = setting("work_strong")
    world.r = 0.20
    world.g = 0.22
    world.b = 0.25
    world.ambient = 1.6 * k
    world.fog = 0.0
    world.sun = clamp(world.sun, 0.55 * k, 5)
  end
  var shine = world.bloom
  var shades = [SUN_SHADOWS, LAMP_SHADOWS]
  if not setting("view_fog") then
    world.fog = 0.0
  end
  LOOK_ALL = setting("view_filters")
  if not setting("view_bloom") then
    world.bloom = 0.0
  end
  if not setting("view_shadows") then
    SUN_SHADOWS = 0
    LAMP_SHADOWS = 0
  end
  gi_show = not work_light and inside_prefab == ""
  FLAT_LIT = not work_light
  draw_extra = draw_probes
  draw_scene(cam, x, y, w, h)
  draw_extra = null
  gi_show = inside_prefab == ""
  FLAT_LIT = true
  LOOK_ALL = 0
  world.bloom = shine
  SUN_SHADOWS = shades[0]
  LAMP_SHADOWS = shades[1]
  world.r = keep[0]
  world.g = keep[1]
  world.b = keep[2]
  world.ambient = keep[3]
  world.fog = keep[4]
  world.sun = keep[5]
end
fn scene_toolbar(x, y, w) then
  fill(C_PANEL, x, y, w, 27)
  var words = "Global"
  var name = "globe"
  if local_axes then
    words = "Local"
    name = "local"
  end
  if icon_button(name, x + 6, y + 3, 24, 21, false, "") or (over(x + 30, y + 3, 46, 21) and clicked[1]) then
    flip("local_axes")
  end
  label(words, x + 32, y + 18, C_TEXT)
  if over(x + 6, y + 3, 70, 21) then
    hint("axes", "Handles follow the world or the object")
  end
  if icon_button("magnet", x + 88, y + 3, 26, 21, snap_on, "Snap while moving (or hold Ctrl)") then
    flip("snap_on")
  end
  var step = clamp(ui_number("snap", snap_size, 0.05, x + 118, y + 4, 44, 19), 0.01, 100)
  if step != snap_size then
    put_setting("snap_size", num(step))
  end
  if ui_button("2D", x + 172, y + 4, 34, 19) then
    flat_mode(not flat_view)
  end
  if flat_view then
    ink(C_ACCENT, 1)
    rect(x + 172, y + 23, 34, 2)
  end
  if over(x + 172, y + 4, 34, 19) then
    hint("flat view", "Looks straight on, for 2D games")
  end
  var list = [["", "Show"]]
  for o in [["flip grid_on", "Grid", grid_on], ["flip gizmos_on", "Gizmos and Icons", gizmos_on], ["flip all_colliders", "All Colliders", all_colliders], ["wire", "Wireframe", wireframe], ["work light", "Work Light for Dark Scenes", work_light], ["flip lod_view", "Simpler From Afar", lod_view], ["flip view_stats", "How Much Is Drawn", view_stats]] then
    append_list(list, [o[0], o[1], ["", "on"][o[2] != 0]])
  end
  if ui_choice("action", "", "View", list, x + w - 70, y + 4, 64, 19) != "" then
    picked = null
  end
end
fn tool_strip(x, y) then
  if not STRIP_ON then
    return 0
  end
  plate(shade("1E1E1E"), x - 3, y - 3, 34, 118)
  var i = 0
  for b in [["hand", "hand", "View  " + key_for("tool hand")], ["move", "move", "Move  " + key_for("tool move")], ["rotate", "rotate", "Rotate  " + key_for("tool rotate")], ["scale", "scale", "Scale  " + key_for("tool scale")]] then
    if tool != b[0] then
      plate(shade("3A3A3A"), x, y + i * 28, 28, 27)
    end
    if icon_button(b[1], x, y + i * 28, 28, 27, tool == b[0], b[2]) then
      tool = b[0]
    end
    i = i + 1
  end
end

fn scene_panel(x, y, w, h, dt) then
  flat_eye()
  scene_toolbar(x, y, w)
  y = y + 27
  h = h - 27
  prefab_bar(x, y, w)
  if inside_prefab != "" then
    y = y + 26
    h = h - 26
  end
  view = [x, y, w, h]
  var strip = [x + 5, y + 5, 34 * STRIP_ON, 118]
  var inside = over(x, y, w, h) and not in_box(strip) and not in_box([x + w - 100, y, 100, 100 * (COMPASS > 0 and not flat_view)])
  var t = thing_by_id(sel)
  var brushing = brush_scene(axes(cam.rx, cam.ry, 0), t, inside, dt)      # in ground.arc
  if level_scene(axes(cam.rx, cam.ry, 0), t, inside, dt) then             # in level.arc
    brushing = true
  end
  if brushing and inside and clicked[1] and not held[354] then
    clicked[1] = 0
  end
  drive_camera(inside, dt)
  var m = axes(cam.rx, cam.ry, 0)

  # which handle is under the mouse?
  var hot = -1
  var ring_at = null
  var edited = shape_part(t)
  var pulled = null
  if edited != null then
    if grab == null and inside then
      for a in shape_handles(m, t, edited) then
        if abs(mouse_x - a[2][0]) < 9 and abs(mouse_y - a[2][1]) < 9 then
          pulled = a
        end
      end
    end
  elif t != null and grab == null and inside and steer == "" and not flying and not brushing then
    if tool == "move" or tool == "scale" then
      for a in handles(m, t) then
        if near_line(a) < 8 then
          hot = a[0]
        end
      end
    elif tool == "rotate" then
      var closest = 9.0
      for i in turn_ways() then
        var r = near_ring(ring(m, t, i))
        if r[0] < closest then
          closest = r[0]
          ring_at = r
          hot = i
        end
      end
    end
  end
  if inside and clicked[1] and steer == "" then
    if pulled != null then
      grab = ["shape", pulled, [read_numbers(value_of(edited, "center", "0,0,0")), read_numbers(value_of(edited, "size", "1,1,1")), to_float(value_of(edited, "radius", "0.5")), to_float(value_of(edited, "height", "1"))], mouse_x, mouse_y]
    elif hot >= 0 then
      var start = [t.x, t.y, t.z]
      if tool == "rotate" then
        grab = ["ring", hot, [t.rx, t.ry, t.rz], mouse_x, mouse_y, ring_at, tool_axes(t)[hot]]
      else
        if tool == "scale" then
          start = [t.sx, t.sy, t.sz]
        end
        for a in handles(m, t) then
          if a[0] == hot then
            grab = ["axis", a, start, mouse_x, mouse_y]
          end
        end
      end
    else
      var found = thing_under_mouse(m)
      var had = sel
      if held[353] then                  # Shift adds to the selection
        if found[0] != null then
          var whole = prefab_root(found[0])
          if whole == null then
            whole = found[0]
          end
          toggle_pick(whole.id)
        end
        t = thing_by_id(sel)
        found = null
      else
        sel = 0
      end
      if found == null then
        grab = null
      elif found[0] != null then
        t = found[0]
        # the first click takes the whole prefab, the next one the part itself
        var top = prefab_root(t)
        if top != null and not (clicks == 2) and WHOLE_PREFAB then
          t = top
        end
        if had != t.id then
          edit_shape = -1
        end
        sel = t.id
        if contains(also, sel) then
          append_list(also, had)
          also = without(also, sel)
        elif had != sel then
          also = []
        end
        var d = mouse_ray(m)
        if flat_view and part_of(t, "parallax") != null and had != t.id then      # a background fills the view: one can still draw a box over it
          flat_box = [mouse_x, mouse_y, [], t.id]
        elif flat_view and tiles_of(t) == null then
          grab = ["plane", [t.x, t.y], flat_mouse(), mouse_x, mouse_y, false]
        elif land_of(t) == null and tiles_of(t) == null then             # a ground is not dragged by accident, only by its arrows
          grab = ["ground", cam.y + d[1] * found[1], [t.x, t.z], [cam.x + d[0] * found[1], cam.z + d[2] * found[1]], mouse_x, mouse_y, false]
        end
      else
        t = null
        also = []
        flat_box = [null, [mouse_x, mouse_y, [], 0]][flat_view]
      end
    end
  end
  if grab != null then
    if not button[1] or t == null then
      grab = null
    else
      if grab[0] == "shape" then
        if edited != null then
          drag_shape(t, edited)
        end
      else
        var was = [t.x, t.y, t.z]
        drag_thing(m, t)
        if len_of(also) > 0 then
          move_others(t.x - was[0], t.y - was[1], t.z - was[2])
        end
      end
      hot = -1
      if grab[0] == "axis" then
        hot = grab[1][0]
      elif grab[0] == "ring" then
        hot = grab[1]
      end
    end
  end
  follow_parents()

  var k = win_w / (ui_w + 0.0)
  var from = perf_counter()
  draw_lit(to_int(x * k), to_int((ui_h - y - h) * k), to_int(w * k), to_int(h * k))
  var facts = [drawn, drawn_tris, perf_counter() - from, drawn_not]
  if grid_on and flat_view then
    flat_grid()
  elif grid_on then
    ground_grid()
  end
  draw_nav()                     # in nav_panel.arc
  draw_brush(t)
  draw_level(t)
  use_program(0)
  if all_colliders and gizmos_on then
    for o in things then
      if len_of(o.parts) > 0 and o.id != sel then
        collider_lines(o, 0)
      end
    end
  end
  if t != null and lvl_mode == "" then
    var chosen = []
    for p in picks() then
      for b in branch(p) then
        append_list(chosen, b)
      end
    end
    if len_of(chosen) == 0 then
      chosen = branch(t)
    end
    outline(chosen)
    flat_outline(chosen)
    if gizmos_on then
      gl_i("glEnable", 3042)
      for o in branch(t) then
        collider_lines(o, 1)
      end
      if REACH_ON then
        reach_lines(t)
      end
      motion_path()
    end
  end
  gl_i("glDisable", 2929)
  begin_2d()
  window_clip(x, y, w, h)
  if gizmos_on then
    for l in things then
      if not has_mesh(l) and not has_sprite(l) and l.on and (is_marker(l) or len_of(l.parts) > 0) then
        var p = on_screen(m, l.x, l.y, l.z)
        if p[2] > 0 and (ICON_FAR == 0 or p[2] < ICON_FAR) then
          var c = C_OVER
          if is_marker(l) and l.shape != "camera" then
            c = [0.5 + l.r / 2, 0.5 + l.g / 2, 0.5 + l.b / 2]
          end
          if is_picked(l.id) then
            c = C_ORANGE
          end
          icon(thing_icon(l), p[0] - ICON_SIZE / 2, p[1] - ICON_SIZE / 2, ICON_SIZE, c)
        end
      end
    end
  end
  if NAMES_ON then
    for l in things then
      if l.on and (l.parent == 0 or is_picked(l.id)) then
        var p = on_screen(m, l.x, l.y + abs(l.sy) / 2 + 0.2, l.z)
        if p[2] > 0 and p[2] < 60 then                 # shortcut: names further than 60 m away cannot be read anyway
          var wide = text_width(f_small, l.name)
          ink([0, 0, 0], 0.5)
          rect(p[0] - wide / 2 - 4, p[1] - 17, wide + 8, 15)
          ink([C_OVER, C_ORANGE][is_picked(l.id)], 1)
          text(f_small, l.name, floor(p[0] - wide / 2), floor(p[1]) - 5)
        end
      end
    end
  end
  if t != null then
    var sp = shape_part(t)
    if sp != null then
      for a in shape_handles(m, t, sp) then
        var on = abs(mouse_x - a[2][0]) < 8 and abs(mouse_y - a[2][1]) < 8
        ink([0.05, 0.2, 0.05], 1)
        rect(a[2][0] - 6, a[2][1] - 6, 12, 12)
        ink([0.55 + 0.45 * on, 0.95, 0.5 - 0.3 * on], 1)
        rect(a[2][0] - 4.5, a[2][1] - 4.5, 9, 9)
      end
    elif not brushing then
      draw_handles(m, t, hot)
    end
  end
  level_over(m)
  flat_choose()
  if compass(m, x + w - 52, y + 52) then
    grab = null
  end
  tool_strip(x + 8, y + 8)
  if view_stats then
    ink([0, 0, 0], 0.55)
    rect(x + 48, y + 6, 196 + 60 * (OCCLUSION != 0), 62)
    label(to_string(len_of(things)) + " objects, " + to_string(facts[0]) + " drawn" + ["", ", " + to_string(facts[3]) + " hidden"][OCCLUSION != 0], x + 56, y + 22, C_OVER)
    label(to_string(facts[1]) + " triangles", x + 56, y + 40, C_OVER)
    label(num(round_to(facts[2] * 1000, 0.1)) + " ms per picture", x + 56, y + 58, C_OVER)
  end
  window_unclip()
  if t != null then
    var eye = camera_seen_by(t)
    if eye != null and setting("cam_preview") then      # what the selected camera sees
      var pw = to_int(clamp(w * setting("preview_size"), 120, w - 30))
      var ph = to_int(pw * 9 / 16)
      var px = x + w - pw - 12
      var py = y + h - ph - 12
      plate(shade("1E1E1E"), px - 2, py - 22, pw + 4, ph + 24)
      label(t.name, px + 6, py - 6, C_TEXT)
      var wire = wireframe
      wireframe = false
      draw_scene(eye, to_int(px * k), to_int((ui_h - py - ph) * k), to_int(pw * k), to_int(ph * k))
      wireframe = wire
      unclip()
      begin_2d()
    end
  end
  for kind in ["picture", "frames"] then
    if dropped_on(kind, x, y, w, h) then
      put_sprite(carry[1], drop_point(m))
    end
  end
  # things dropped from the project browser
  for kind in ["prefab", "model", "script", "clip", "animator", "effect", "screen", "material"] then
    if dropped_on(kind, x, y, w, h) then
      if kind == "material" then
        var under = thing_under_mouse(m)[0]
        if under != null then
          under.look = carry[1]
          sel = under.id
        end
      elif kind == "script" or kind == "clip" or kind == "animator" then
        var under = thing_under_mouse(m)
        if under[0] != null then
          if kind == "script" then
            give_component(under[0], carry[1])
          else
            give_film(under[0], kind, carry[1])
          end
          sel = under[0].id
        end
      else
        var at = drop_point(m)
        if setting("snap_place") then
          at = [round_to(at[0], snap_size), at[1], round_to(at[2], snap_size)]
        end
        put_asset(kind, carry[1], at)
      end
    end
  end
end
fn draw_handles(m, t, hot) then
  if tool == "rotate" then
    for i in turn_ways() then
      var c = AXIS_INK[i]
      if i == hot then
        c = C_YELLOW
      end
      ink(c, 1)
      call(gl, "glLineWidth", SIG_F, [(2 + (i == hot)) * win_w / (ui_w + 0.0)])
      begin_shape(3)
      for p in ring(m, t, i) then
        if p[2] > 0 then
          vertex(p[0], p[1], 0)
        end
      end
      end_shape()
    end
  elif tool != "hand" then
    for a in handles(m, t) then
      var c = AXIS_INK[a[0]]
      if a[0] == hot then
        c = C_YELLOW
      end
      ink(c, 1)
      line_2d(a[3][0], a[3][1], a[2][0], a[2][1], 2.5)
      if tool == "scale" then
        rect(a[2][0] - 5, a[2][1] - 5, 10, 10)
      else
        var dx = a[2][0] - a[3][0]
        var dy = a[2][1] - a[3][1]
        var long = (dx * dx + dy * dy) ^ 0.5 + 0.001
        if long > 12 then
          dx = dx / long
          dy = dy / long
          begin_shape(4)
          vertex(a[2][0] + dx * 14, a[2][1] + dy * 14, 0)
          vertex(a[2][0] - dy * 6, a[2][1] + dx * 6, 0)
          vertex(a[2][0] + dy * 6, a[2][1] - dx * 6, 0)
          end_shape()
        end
      end
    end
    var from = on_screen(m, t.x, t.y, t.z)
    if from[2] > 0 then
      ink([0.9, 0.9, 0.9], 0.9)
      rect(from[0] - 4, from[1] - 4, 8, 8)
    end
  end
end
fn drag_thing(m, t) then
  if grab[0] == "plane" then
    drag_flat(t)
  elif grab[0] == "ring" then
    var r = grab[5]
    var degrees = ((mouse_x - grab[3]) * r[1] + (mouse_y - grab[4]) * r[2]) / r[3]
    if snap_on or held[352] then
      degrees = round_to(degrees, clamp(setting("snap_turn"), 0.1, 180))
    end
    turn_around(t, grab[2], grab[6], degrees)
  elif grab[0] == "axis" then
    var a = grab[1]
    var bx = a[2][0] - a[3][0]
    var by = a[2][1] - a[3][1]
    var amount = ((mouse_x - grab[3]) * bx + (mouse_y - grab[4]) * by) / (bx * bx + by * by + 0.001) * a[4]
    var s = grab[2]
    if tool == "scale" then
      amount = s[a[0]] + amount * 2
      if snap_on or held[352] then
        amount = round_to(amount, clamp(setting("snap_scale"), 0.01, 1000))
      end
      amount = clamp(round_to(amount, 0.05), 0.05, 10000)
      if a[0] == 0 then
        t.sx = amount
      elif a[0] == 1 then
        t.sy = amount
      else
        t.sz = amount
      end
    elif local_axes then
      amount = snapped(amount, SNAP_FINE)
      t.x = s[0] + a[1][0] * amount
      t.y = s[1] + a[1][1] * amount
      t.z = s[2] + a[1][2] * amount
    elif a[0] == 0 then
      t.x = snapped(s[0] + amount, SNAP_FINE)
    elif a[0] == 1 then
      t.y = snapped(s[1] + amount, SNAP_FINE)
    else
      t.z = snapped(s[2] + amount, SNAP_FINE)
    end
  else
    if abs(mouse_x - grab[4]) + abs(mouse_y - grab[5]) > 6 then
      grab[6] = true
    end
    if grab[6] and tool == "move" then           # slide it over the plane it was picked at
      var d = mouse_ray(m)
      if abs(d[1]) > 0.02 then
        var far = (grab[1] - cam.y) / d[1]
        if far > 0 and far < 300 then
          t.x = snapped(grab[2][0] + cam.x + d[0] * far - grab[3][0], SNAP_FINE)
          t.z = snapped(grab[2][1] + cam.z + d[2] * far - grab[3][1], SNAP_FINE)
        end
      end
    end
  end
end

# ---- the Game view ----
var running = false
var paused = false
var game_focus = false          # the game has the keyboard and mouse
var grabbed = false
var game_tex = 0
var shown_picture = 0
var stats_on = false
var fps_at = 0.0
var fps_from = 0
var fps_now = 0
fn game_panel(x, y, w, h) then
  fill(C_PANEL, x, y, w, 27)
  label(["Not playing. Press F5.", "Playing " + scene_file, "Paused"][running + (running and paused)], x + 10, y + 18, C_DIM)
  if icon_button("clock", x + w - 34, y + 3, 26, 21, stats_on, "Show frames per second") then
    stats_on = not stats_on
  end
  y = y + 27
  h = h - 27
  fill([0, 0, 0], x, y, w, h)
  var k = win_w / (ui_w + 0.0)
  if not running then
    var eye = null
    for t in things then
      if t.shape == "camera" and t.on and eye == null then
        eye = t
      end
    end
    if eye == null then
      label("There is no Camera in this scene. Add one with GameObject > Camera.", x + 20, y + 40, C_TEXT)
    else
      var wire = wireframe
      wireframe = false
      draw_scene(eye, to_int(x * k), to_int((ui_h - y - h) * k), to_int(w * k), to_int(h * k))
      wireframe = wire
      unclip()
      begin_2d()
    end
    return 0
  end
  k = k * setting("test_sharp")
  share_set(0, to_int(w * k))
  share_set(4, to_int(h * k))
  tap_x = x
  tap_y = y
  tap_scale = k
  if over(x, y, w, h) and clicked[1] and not game_focus then
    game_focus = true
  end
  var n = share_get(32)
  if n > 0 then
    if game_tex == 0 then
      game_tex = gen("glGenTextures")
      gl_ii("glBindTexture", 3553, game_tex)
      tex_filter(9729, 9729)
    end
    gl_i("glEnable", 3553)
    gl_ii("glBindTexture", 3553, game_tex)
    if n != shown_picture then
      call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 32849, share_get(36), share_get(40), 0, 32993, 5121, picture_slot(n)])
      shown_picture = n
      share_set(52, n)
    end
    ink([1, 1, 1], 1)
    begin_shape(QUADS)
    for c in [[0, 1], [1, 1], [1, 0], [0, 0]] then
      c_run(texcoord_f, SIG_FF, [c[0], c[1]])
      vertex(x + c[0] * w, y + (1 - c[1]) * h, 0)
    end
    end_shape()
    gl_i("glDisable", 3553)
  else
    label("Starting...", x + 20, y + 30, C_DIM)
  end
  if perf_counter() - fps_at > 0.5 then
    fps_now = to_int((n - fps_from) / (perf_counter() - fps_at) + 0.5)
    fps_from = n
    fps_at = perf_counter()
  end
  if stats_on then
    ink([0, 0, 0], 0.55)
    rect(x + w - 78, y + 8, 70, 22)
    label(to_string(clamp(fps_now, 0, 999)) + " fps", x + w - 68, y + 23, C_OVER)
  end
  if not game_focus then
    ink([0, 0, 0], 0.55)
    rect(x, y + h - 26, w, 26)
    label("Click to control the game", x + 12, y + h - 9, C_OVER)
  end
end
# Decides who gets the keyboard and mouse. Runs once per frame.
fn route_input() then
  if tap and was_hit(fresh, "esc") then
    game_focus = false
  end
  if not running or not is_shown("Game") then
    game_focus = false
  end
  if tap and not game_focus and share_mem != null then      # tell the game that all keys are up
    put_int(ev, 512)
    put_int(offset(ev, 12), 13)
    send_event()
  end
  tap = game_focus
  if share_mem != null then
    share_set(56, 0 + tap)                # gamepads follow the keyboard, see pads.arc
  end
  var want = false
  if running and game_focus then
    want = share_get(44) == 1
  end
  if want != grabbed then
    grabbed = want
    grab_mouse(want)
  end
end
