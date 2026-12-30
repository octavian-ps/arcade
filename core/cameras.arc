# Virtual cameras: they only describe a view, the real camera flies to the one that counts most right now.
# Used by game.arc, and by view.arc to show what a chosen one would see. Costs nothing in scenes without them.
import "./nav.arc"

var vcams = []                     # [component, its object]
var vcam_live = 0                  # id of the object that is seen, 0 = the real camera on its own
var vcam_mix = 1.0                 # the way from the last view to this one, 1 = arrived
var vcam_time = 0.0                # seconds this way takes
var vcam_from = null               # where it began: a pose that stands still
var vcam_last = 0                  # or the camera seen before, while it goes on moving
var vcam_frame = 0
var vcam_count = 0
var vcam_called = ""               # what use_camera asked for
var vcam_zones = []                # names from the zones the player stands in
var vcam_eye = 0                   # id of the real camera
var vcam_own = null                # what the real camera would show without virtual ones
var vcam_wrote = null
var vcam_secs = 1.0                # set by the Camera Brain
var vcam_curve = "soft"
var vcam_wide = 16 / 9.0
var vcam_flat = 0.0              # a real camera without perspective: metres from its middle to the upper edge
var vcam_far = 1.0
var vcam_game = false              # false in the editor: no walls, no mouse
var quakes = []                    # [x, y, z, strength, seconds left, seconds]
var quake = 0.0                    # how much they shake the picture now

fn clear_cameras() then
  vcams = []
  vcam_live = 0
  vcam_mix = 1.0
  vcam_from = null
  vcam_last = 0
  vcam_frame = 0
  vcam_called = ""
  vcam_zones = []
  vcam_eye = 0
  vcam_own = null
  vcam_wrote = null
  vcam_secs = 1.0
  vcam_curve = "soft"
  vcam_game = true
  quakes = []
  quake = 0.0
end

# ---- for scripts ----
fn use_camera(name) then           # this virtual camera is seen, whatever its priority. "" goes back to the priorities
  if name != "" and find(name) == null then
    print("Camera not found: " + name)
    return 0
  end
  vcam_called = name
end
fn live_camera() then              # the name of the virtual camera that is seen, "" when none is
  for v in vcams then
    if v[1].id == vcam_live then
      return v[1].name
    end
  end
  return ""
end
# Shakes the view, strongest next to the place. 1 is an explosion. Half as strong 10 metres away.
fn camera_shake(x, y, z, strength, secs) then
  append_list(quakes, [x, y, z, strength, secs + 0.0, secs + 0.001])
  rumble(strength * quake_near(quakes[len_of(quakes) - 1]), secs)
end
fn quake_near(q) then
  return 1 / (1 + ((q[0] - camera.x) ^ 2 + (q[1] - camera.y) ^ 2 + (q[2] - camera.z) ^ 2) / 100.0)
end

# ---- once per picture, after everything else has moved ----
fn move_cameras(dt) then
  quake = 0.0
  var left = []
  for q in quakes then
    q[4] = q[4] - dt
    if q[4] > 0 then
      quake = quake + q[3] * quake_near(q) * q[4] / q[5]
      append_list(left, q)
    end
  end
  quakes = left
  if len_of(vcams) == 0 then
    return 0
  end
  if vcam_eye == 0 then
    vcam_eye = camera.id
  end
  if camera.id != vcam_eye then    # a cutscene shows another camera
    vcam_zones = []
    return 0
  end
  vcam_frame = vcam_frame + 1
  vcam_wide = ui_w / (ui_h + 0.0)
  vcam_flat = is_flat(camera) * camera.sy / 2.0
  # what the real camera's own components have done to it
  var now = pose_of(camera)
  if vcam_own == null then
    vcam_own = now
  else
    for i in range(0, 7) then
      if now[i] != vcam_wrote[i] then
        vcam_own[i] = now[i]
      end
    end
  end
  var best = best_camera()
  if best != vcam_live or vcam_frame == 1 then
    vcam_change(best, now)
  end
  var pose = vcam_pose(vcam_live, dt, true)
  if vcam_mix < 1 then
    vcam_mix = clamp(vcam_mix + dt / vcam_time, 0, 1)
    var from = vcam_from
    if from == null then
      from = vcam_pose(vcam_last, dt, false)
    end
    pose = mix_poses(from, pose, [vcam_mix, vcam_mix * vcam_mix * (3 - 2 * vcam_mix)][vcam_curve == "soft"])
  end
  camera.x = pose[0]
  camera.y = pose[1]
  camera.z = pose[2]
  camera.rx = pose[3]
  camera.ry = pose[4]
  camera.rz = pose[5]
  camera.sx = pose[6]
  vcam_wrote = pose
  vcam_zones = []
end
fn pose_of(t) then
  return [t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx]
end
fn best_camera() then              # id of the one that counts most, 0 when all are off
  var best = 0
  var most = -1000000.0
  for v in vcams then
    var s = v[0]
    if v[1].on and not v[1].gone then
      var rank = s.priority + s.since * 0.000001      # equal ones: the one switched on last
      var wanted = s.on
      if contains(vcam_zones, v[1].name) then
        rank = rank + 10000 + index_in(vcam_zones, v[1].name)
        wanted = true
      end
      if v[1].name == vcam_called then
        rank = rank + 100000
        wanted = true
      end
      if wanted and rank > most then
        most = rank
        best = v[1].id
      end
    end
  end
  return best
end
fn vcam_by_id(id) then
  for v in vcams then
    if v[1].id == id then
      return v
    end
  end
  return null
end
fn vcam_change(to, now) then
  var secs = vcam_secs
  var v = vcam_by_id(to)
  if v != null then
    if v[0].blend_time >= 0 then
      secs = v[0].blend_time
    end
  end
  if vcam_curve == "cut" or secs <= 0 or vcam_frame == 1 then
    vcam_mix = 1.0
  else
    vcam_from = null
    if vcam_mix < 1 then           # still on its way: go on from there
      vcam_from = now
    end
    vcam_last = vcam_live
    vcam_mix = 0.0
    vcam_time = secs
  end
  vcam_live = to
end
fn vcam_pose(id, dt, live) then
  var v = vcam_by_id(id)
  if v == null then
    return copy_list(vcam_own)
  end
  var s = v[0]
  var me = v[1]
  if me.gone then
    return pose_of(me)
  end
  var jump = s.frame < vcam_frame - 1      # was not seen lately, so it begins where it belongs
  s.frame = vcam_frame
  aim_camera(s, me, find_or_null(s.follow), find_or_null(s.look_at), find_or_null(s.rail), dt, jump, live)
  var out = pose_of(me)
  out[6] = zoom_for(s.view)
  if s.hand_noise > 0 then         # three slow waves that never meet again
    var t = game_time * s.noise_speed
    out[3] = out[3] + (sin(t * 1.3) + sin(t * 2.9 + 1) * 0.5) * s.hand_noise
    out[4] = out[4] + (sin(t * 1.1 + 2) + sin(t * 2.3) * 0.5) * s.hand_noise
    out[5] = out[5] + sin(t * 0.9 + 4) * 0.5 * s.hand_noise
    out[1] = out[1] + sin(t * 1.7 + 3) * 0.02 * s.hand_noise
  end
  return out
end
fn find_or_null(name) then
  if name == "" then
    return null
  end
  return find(name)
end
fn zoom_for(degrees) then          # field of view, up and down
  if degrees <= 0 then
    return 1.0
  end
  var a = clamp(degrees, 1, 170) * PI / 360
  return sin(a) / cos(a) / HALF_TAN
end
fn short_way(a) then               # -180 to 180
  return a - floor((a + 180) / 360.0) * 360
end
fn mix_poses(a, b, k) then
  var out = []
  for i in range(0, 7) then
    var way = b[i] - a[i]
    if i > 2 and i < 6 then
      way = short_way(way)
    end
    append_list(out, a[i] + way * k)
  end
  return out
end
fn ease_part(dt, secs, jump) then  # after these seconds nine tenths of the way are done
  if jump or secs <= 0.001 then
    return 1.0
  end
  return 1 - 0.1 ^ (dt / (secs + 0.0))
end

# Puts a virtual camera where it belongs. s has its values, me is moved, t is followed and look looked at,
# rail has the points for the way (each of them can be null).
fn aim_camera(s, me, t, look, rail, dt, jump, live) then
  var k = ease_part(dt, s.damping, jump)
  var o = s.offset
  var turned = false               # the body has already turned it
  if t == null or s.body == "stay" then
    # stays where it is
  elif s.body == "orbit" then
    if jump then
      s.at = [t.x, t.y + o[1], t.z]
      s.turn = [-15.0, t.ry]
      if vcam_frame > 1 then
        s.turn = [clamp(camera.rx, -75, 35), camera.ry]
      end
    end
    if vcam_game and live and dt > 0 then
      s.turn = [clamp(s.turn[0] - look_y * s.mouse_speed, -75, 35), s.turn[1] - look_x * s.mouse_speed]
    end
    s.at = [s.at[0] + (t.x - s.at[0]) * k, s.at[1] + (t.y + o[1] - s.at[1]) * k, s.at[2] + (t.z - s.at[2]) * k]
    var m = axes(s.turn[0], s.turn[1], 0)
    me.x = s.at[0] + m[0][0] * o[0] + m[2][0] * o[2] * vcam_far
    me.y = s.at[1] + m[0][1] * o[0] + m[2][1] * o[2] * vcam_far
    me.z = s.at[2] + m[0][2] * o[0] + m[2][2] * o[2] * vcam_far
    me.rx = s.turn[0]
    me.ry = s.turn[1]
    turned = true
  elif s.body == "frame" then      # keeps its direction, moves only when the target leaves the middle
    var m = axes(me.rx, me.ry, me.rz)
    var d = [t.x - me.x, t.y - me.y, t.z - me.z]
    var a = d[0] * m[0][0] + d[1] * m[0][1] + d[2] * m[0][2] + o[0]
    var b = d[0] * m[1][0] + d[1] * m[1][1] + d[2] * m[1][2] + o[1]
    var c = d[0] * m[2][0] + d[1] * m[2][1] + d[2] * m[2][2] + o[2] * vcam_far
    var high = [HALF_TAN * o[2] * vcam_far, vcam_flat][vcam_flat > 0] * zoom_for(s.view)
    if not jump then
      a = frame_way(a, high * vcam_wide, s.dead_zone, k)
      b = frame_way(b, high, s.dead_zone, k)
      c = c * k
    end
    me.x = me.x + m[0][0] * a + m[1][0] * b + m[2][0] * c
    me.y = me.y + m[0][1] * a + m[1][1] * b + m[2][1] * c
    me.z = me.z + m[0][2] * a + m[1][2] * b + m[2][2] * c
    turned = true
  else
    var goal = null
    if s.body == "rail" then
      goal = near_rail(rail_points(rail), t.x, t.y, t.z)
    else
      if jump then
        s.turn = [0.0, t.ry]
      end
      s.turn = [0.0, s.turn[1] + short_way(t.ry - s.turn[1]) * k]
      var m = axes(0, s.turn[1], 0)
      goal = [t.x + m[0][0] * o[0] + m[2][0] * o[2] * vcam_far, t.y + o[1] * vcam_far, t.z + m[0][2] * o[0] + m[2][2] * o[2] * vcam_far]
      if look == null then
        look = t
      end
    end
    if goal != null then
      me.x = me.x + (goal[0] - me.x) * k
      me.y = me.y + (goal[1] - me.y) * k
      me.z = me.z + (goal[2] - me.z) * k
    end
  end
  if vcam_game and s.avoid_walls and t != null and (s.body == "behind" or s.body == "orbit") then
    var eye = [t.x, t.y + clamp(o[1], 0, 1), t.z]
    var d = [me.x - eye[0], me.y - eye[1], me.z - eye[2]]
    var long = (d[0] * d[0] + d[1] * d[1] + d[2] * d[2]) ^ 0.5 + 0.0001
    var hit = ray_from(eye[0], eye[1], eye[2], d[0], d[1], d[2], long + 0.3, t)
    if hit != null then
      if hit.thing.rig == null then            # things that move do not count
        var part = clamp((hit.far - 0.3) / long, 0.05, 1)
        me.x = eye[0] + d[0] * part
        me.y = eye[1] + d[1] * part
        me.z = eye[2] + d[2] * part
      end
    end
  end
  if look != null and vcam_flat == 0 and not (turned and s.look_at == "") then
    var m = axes(0, look.ry, 0)
    var p = s.look_offset
    var dx = look.x + m[0][0] * p[0] + m[2][0] * p[2] - me.x
    var dy = look.y + p[1] - me.y
    var dz = look.z + m[0][2] * p[0] + m[2][2] * p[2] - me.z
    var flat = (dx * dx + dz * dz) ^ 0.5
    if flat + abs(dy) > 0.001 then
      var high = HALF_TAN * zoom_for(s.view)
      var a = short_way(atan2(0 - dx, 0 - dz) * 180 / PI - me.ry)
      var b = short_way(atan2(dy, flat) * 180 / PI - me.rx)
      if not jump then
        var k2 = ease_part(dt, s.turn_damping, false)
        a = frame_way(a, atan2(high * vcam_wide, 1.0) * 180 / PI, s.dead_zone, k2)
        b = frame_way(b, atan2(high, 1.0) * 180 / PI, s.dead_zone, k2)
      end
      me.ry = me.ry + a
      me.rx = clamp(me.rx + b, -89, 89)
    end
  end
end
# How far to follow something that is off the middle by this much. half is the edge of the picture.
# In the dead zone nothing happens, outside it follows softly, and it never leaves the picture.
fn frame_way(off, half, dead, k) then
  var inside = half * clamp(dead, 0, 0.9)
  var way = (off - clamp(off, 0 - inside, inside)) * k
  var most = half * 0.92
  return off - clamp(off - way, 0 - most, most)
end
fn rail_points(rail) then          # the children of an object, in their order
  var out = []
  if rail != null then
    for t in rail.kids then
      append_list(out, [t.x, t.y, t.z])
    end
  end
  return out
end
fn near_rail(list, x, y, z) then   # the place on the line that is nearest
  if len_of(list) == 0 then
    return null
  end
  var best = list[0]
  var least = 1000000000.0
  for i in range(0, len_of(list) - 1) then
    var a = list[i]
    var b = list[i + 1]
    var d = [b[0] - a[0], b[1] - a[1], b[2] - a[2]]
    var k = clamp(((x - a[0]) * d[0] + (y - a[1]) * d[1] + (z - a[2]) * d[2]) / (d[0] * d[0] + d[1] * d[1] + d[2] * d[2] + 0.000001), 0, 1)
    var p = [a[0] + d[0] * k, a[1] + d[1] * k, a[2] + d[2] * k]
    var far = (p[0] - x) ^ 2 + (p[1] - y) ^ 2 + (p[2] - z) ^ 2
    if far < least then
      least = far
      best = p
    end
  end
  return best
end

# ---- in the editor ----
class VcamValues                   # what aim_camera needs, read from the scene instead of a running component
  var body = ""
  var look_at = ""
  var offset = [0.0, 0.0, 0.0]
  var look_offset = [0.0, 0.0, 0.0]
  var view = 0.0
  var damping = 0.0
  var turn_damping = 0.0
  var dead_zone = 0.0
  var avoid_walls = false
  var turn = [0.0, 0.0]
  var at = [0.0, 0.0, 0.0]
end
fn vcam_words(p, name) then
  for v in entry_of("virtual_camera").vars then
    if v[0] == name then
      return val_of(p, name, v[2])
    end
  end
  return ""
end
# The camera whose picture belongs to a chosen object: itself, a stand-in for a virtual camera, or null.
fn camera_seen_by(t) then
  if t.shape == "camera" then
    return t
  end
  var p = part_of(t, "virtual_camera")
  if p == null then
    return null
  end
  var s = VcamValues()
  s.body = vcam_words(p, "body")
  s.look_at = vcam_words(p, "look_at")
  s.offset = read_numbers(vcam_words(p, "offset"))
  s.look_offset = read_numbers(vcam_words(p, "look_offset"))
  s.view = to_float(vcam_words(p, "view"))
  var eye = Thing()
  eye.name = t.name
  eye.shape = "camera"
  vcam_flat = 0.0
  for o in things then
    if o.shape == "camera" and o.on then
      eye.look = o.look
      eye.sy = o.sy
      eye.sz = o.sz
      vcam_flat = is_flat(o) * o.sy / 2.0
      break
    end
  end
  eye.x = t.x
  eye.y = t.y
  eye.z = t.z
  eye.rx = t.rx
  eye.ry = t.ry
  eye.rz = t.rz
  aim_camera(s, eye, find_thing(vcam_words(p, "follow")), find_thing(s.look_at), find_thing(vcam_words(p, "rail")), 0.0, true, false)
  eye.sx = zoom_for(s.view)
  return eye
end
# Lines around a chosen object: the picture of a virtual camera and its rail, the box of a camera zone.
fn camera_lines(t) then
  if part_of(t, "camera_trigger") != null then
    ink([0.5, 0.9, 1.0], 0.8)
    push()
    place_thing(t)
    wire_box(t.sx / 2.0, t.sy / 2.0, t.sz / 2.0)
    pop()
  end
  var p = part_of(t, "virtual_camera")
  if p == null then
    return null
  end
  if vcam_words(p, "body") == "rail" then
    ink([0.5, 0.9, 1.0], 0.9)
    var points = rail_points(find_thing(vcam_words(p, "rail")))
    for i in range(0, len_of(points) - 1) then
      var a = points[i]
      var b = points[i + 1]
      lines_3d([[a[0], a[1], a[2], b[0], b[1], b[2]]])
    end
  end
  return camera_seen_by(t)
end
fn wire_box(w, h, d) then
  for a in [-1, 1] then
    for b in [-1, 1] then
      lines_3d([[0 - w, a * h, b * d, w, a * h, b * d], [a * w, 0 - h, b * d, a * w, h, b * d], [a * w, b * h, 0 - d, a * w, b * h, d]])
    end
  end
end
# What the GameObject menu makes.
fn add_camera_kit(what) then
  var target = ""
  if find_thing("Player") != null then
    target = "Player"
  elif thing_by_id(sel) != null then
    target = thing_by_id(sel).name
  end
  if what == "camzone" then
    var z = add_thing("empty")
    z.name = free_name("Camera Zone")
    z.sx = 6.0
    z.sy = 4.0
    z.sz = 6.0
    z.y = 2.0
    var cam = ""
    for o in things then
      if part_of(o, "virtual_camera") != null then
        cam = o.name
      end
    end
    set_val(add_part(z, "camera_trigger"), "camera_name", cam)
    say("While the Player is in this box, " + [cam, "the camera you choose"][cam == ""] + " is seen.")
    return 0
  end
  var rail = ""
  if what == "railcam" then
    var r = add_thing("empty")
    r.name = free_name("Rail")
    r.y = 3.0
    rail = r.name
    for i in range(0, 3) then
      var p = add_thing("empty")
      p.name = free_name("Point")
      p.x = r.x + (i - 1) * 6
      p.y = r.y
      p.z = r.z
      p.parent = r.id
    end
  end
  var t = add_thing("empty")
  t.name = free_name(["Virtual Camera", "Orbit Camera", "Rail Camera"][index_in(["vcam", "orbitcam", "railcam"], what)])
  t.y = 3.0
  var p = add_part(t, "virtual_camera")
  if target != "Player" then
    set_val(p, "follow", target)
  end
  if what == "vcam" and target == "" then
    like_view(t)
  elif what == "vcam" then
    set_val(p, "body", "behind")
  elif what == "orbitcam" then
    set_val(p, "body", "orbit")
  elif what == "railcam" then
    set_val(p, "body", "rail")
    set_val(p, "rail", rail)
    set_val(p, "look_at", target)
  end
  link_things()
  say("The real camera flies to the Virtual Camera with the highest priority. The picture at the bottom right shows what it sees.")
end
