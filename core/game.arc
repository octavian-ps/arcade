# Runs a game: loads the scene, gives every thing its script and calls it every frame.
# The functions further down are the commands a script can use.
import "./input.arc"
import "./cameras.arc"
import "./motion.arc"
import "./helpers.arc"
import "./profile.arc"
import "./stream.arc"
import "./flat_walk.arc"
import "./limbs.arc"
import "./saving.arc"
import "./items.arc"
import "./quests.arc"
import "./talk.arc"
import "./minds.arc"
import "./pages.arc"
MOTION_LIVE = true

var game_time = 0.0
var frame_time = 0.0
var camera = null
var scene_name = ""
var next_scene = ""
var notes = []                   # texts and bars to draw this frame
var time_scale = 1.0             # 0.5 = slow motion
var shake = 0.0                  # shakes the camera, dies down by itself
var note_font = null
var note_color = [1, 1, 1]
var is_full = false
var step_cost = 0.0              # seconds one physics step takes

# ---- commands for scripts ----
fn key(name) then
  if KEY_RULES or KEY_MORE then
    return ruled_key(name, false)
  end
  return held[key_number(name)]
end
fn key_hit(name) then
  if KEY_RULES or KEY_MORE then
    return ruled_key(name, true)
  end
  return was_hit(fresh, name)
end
# The page Input can move the walking keys and turn holding into switching.
var KEY_RULES = 0
var WALK_KEYS = "wasd"
var RUN_STAYS = 0
var DUCK_STAYS = 0
var ALWAYS_RUN = 0
var ARROWS_WALK = 0
var run_on = 0
var duck_on = 0
fn ruled_key(name, hit) then
  var i = index_in(["w", "a", "s", "d"], name)
  if i >= 0 then
    var k = char_to_string(char_at(WALK_KEYS, i))
    var out = any_key(k, hit)
    if k != name and not out and pad_held[key_number(name)] then      # the stick means the walking keys, whatever they are called
      out = [1, was_hit(fresh, name)][hit]
    end
    if ARROWS_WALK and not out then
      var arrow = ["up", "left", "down", "right"][i]
      out = any_key(arrow, hit)
    end
    return out
  elif hit then
    return any_key(name, true)
  elif name == "shift" then
    var on = any_key(name, false)
    if RUN_STAYS then
      on = run_on
    end
    return [on, not on][ALWAYS_RUN]
  elif name == "ctrl" and DUCK_STAYS then
    return duck_on
  end
  return any_key(name, false)
end
fn mouse_hit() then
  if KEY_MORE then
    return clicked[1] or any_key("mouse1", true)
  end
  return clicked[1]
end
var known = []                   # what find() found lately: scripts ask for the same few things every frame
fn find(name) then
  for k in known then
    if k[0] == name then
      if k[1].name == name and not k[1].gone and k[2] == scene_count then
        return k[1]
      end
      return search(name, k)
    end
  end
  var k = [name, null, 0]
  var t = search(name, k)
  if t != null and len_of(known) < 40 then
    append_list(known, k)
  end
  return t
end
var scene_count = 0
fn search(name, k) then
  if many_on then
    for t in many_named(name) then
      if t.name == name and not t.gone then
        k[1] = t
        k[2] = scene_count
        return t
      end
    end
    return null
  end
  for t in things then
    if t.name == name and not t.gone then
      k[1] = t
      k[2] = scene_count
      return t
    end
  end
  return null
end
fn find_all(name) then
  var out = []
  var list = things
  if many_on then
    list = many_named(name)
  end
  for t in list then
    if t.name == name and not t.gone then
      append_list(out, t)
    end
  end
  return out
end
fn same(a, b) then
  if a == null or b == null then
    return 0
  end
  return a.id == b.id
end
fn distance(a, b) then
  return ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2 + (a.z - b.z) ^ 2) ^ 0.5
end
# How fast someone is, from the pages Player and Difficulty.
var PLAYER_PACE = 1.0
var OTHER_PACE = 1.0
var PLAYER_JUMP = 1.0
fn pace_of(t) then
  if paces_stale or len_of(paces) > 0 then        # slowed, or with fast boots, see minds.arc
    return [OTHER_PACE, PLAYER_PACE][t.name == "Player"] * pace_times(t)
  end
  return [OTHER_PACE, PLAYER_PACE][t.name == "Player"]
end
fn jump(t, speed) then
  if t.name == "Player" then
    speed = speed * PLAYER_JUMP
  end
  t.speed_y = speed
  t.on_ground = 0
end
# walks along its own direction: ahead and sideways, in metres
fn walk(t, ahead, side) then
  var k = PI / 180
  var s = sin(t.ry * k) * pace_of(t)
  var c = cos(t.ry * k) * pace_of(t)
  move(t, c * side - s * ahead, 0, -s * side - c * ahead)
end
fn turn_to(t, x, z) then
  t.ry = atan2(t.x - x, t.z - z) * 180 / PI
end
fn link_new() then
  if many_on then
    return many_link()
  end
  link_things()
end
fn copy_of(t, x, y, z) then
  link_new()
  return wake_family(copy_family(t, x, y, z))
end
# puts a prefab into the running game
fn spawn(prefab, x, y, z) then
  return wake_family(add_prefab(prefab, x, y, z))
end
# Reads the models and pictures of a prefab now, so that the first spawn() does not take longer than the others.
fn ready_prefab(name) then
  if contains(prefabs_ready, name) or not exists(prefab_path(name)) then
    return 0
  end
  append_list(prefabs_ready, name)
  var world_things = things
  var id = next_id
  things = []
  for t in rows_from(prefab_text(name), null) then
    dress(t)
  end
  things = world_things
  next_id = id
end
var prefabs_ready = []
fn ready_prefabs() then          # those that components of this scene name
  var names = []
  for f in project_files then
    if ends_with(f, ".prefab") then
      append_list(names, cut(last_name(f), 0, len_of(last_name(f)) - 7))
    end
  end
  if len_of(names) > 0 then
    for t in things then
      for p in t.parts then
        for v in p.vals then
          if v[1] != "" and contains(names, v[1]) then
            ready_prefab(v[1])
          end
        end
      end
    end
  end
end
fn wake_family(t) then           # it was just made, and linked by that
  wake_things(branch(t))
  return t
end
# ---- components of other things ----
fn part(t, kind) then            # part(other, "health").points
  if t == null then
    return null
  end
  for p in t.parts then
    if p.kind == kind then
      return p.brain
    end
  end
  return null
end
fn find_with(kind) then          # all things that have this component
  var out = []
  for t in with_part(kind) then
    if t.on and not t.gone then
      if part(t, kind) != null then
        append_list(out, t)
      end
    end
  end
  return out
end
# Calls "fn signal(self, me, name, value)" of every component on a thing.
var GOD_MODE = 0
var HURT_PLAYER = 1.0
var HURT_OTHERS = 1.0
var HEAL_TIMES = 1.0
var dbg_on = false             # started from the editor: a broken script says why, see explain.arc
var dbg_line = 0
var now_thing = null           # whose component is at work
var now_part = null
fn send(t, name, value) then
  if t != null then
    if name == "hurt" then
      if t.name != "Player" and HURT_OTHERS != 1 then
        value = value * HURT_OTHERS
      elif t.name == "Player" and GOD_MODE then
        return 0
      elif t.name == "Player" and HURT_PLAYER != 1 then
        value = value * HURT_PLAYER
      end
    elif name == "heal" and HEAL_TIMES != 1 then
      value = value * HEAL_TIMES
    end
    if name == "hurt" and now_thing != null then
      if now_thing.id != t.id then
        hurt_from = [t.id, now_thing.x, now_thing.y, now_thing.z]
      end
    end
    if name == "hurt" then
      value = hurt_after(t, value)
    elif name == "died" then
      fallen(t)
    end
    for p in t.parts then
      if p.brain != null and p.hooks != null and not t.gone then
        if p.hooks[5] then
          var part_was = now_part
          var thing_was = now_thing
          var line_was = dbg_line
          now_part = p
          now_thing = t
          dbg_line = 0
          p.brain.signal(p.brain, t, name, value)
          now_part = part_was
          now_thing = thing_was
          dbg_line = line_was
        end
      end
    end
  end
end
# The same for a thing known by its name. Several names are separated by commas.
fn send_to(names, name, value) then
  if names != "" then
    for n in split_string(names, ",") then
      var list = find_all(trim(n))
      for t in list then
        send(t, name, value)
      end
      if len_of(list) == 0 then
        area_post(trim(n), name, value)      # it may be in a part of the world that is not loaded
      end
    end
  end
end
fn add_component(t, kind) then
  add_part(t, kind)
  t.awake = 0
  wake_things([t])
  return part(t, kind)
end

# ---- physics commands ----
fn shove(t, x, y, z) then        # a kick: heavy bodies move less
  if t.rig != null then
    wake_rig(t.rig)
    var k = t.rig.im * KICK_TIMES
    t.speed_x = t.speed_x + x * k
    t.speed_y = t.speed_y + y * k
    t.speed_z = t.speed_z + z * k
  end
end
fn spin(t, x, y, z) then         # degrees per second
  if t.rig != null then
    wake_rig(t.rig)
    t.rig.wx = x * PI / 180
    t.rig.wy = y * PI / 180
    t.rig.wz = z * PI / 180
  end
end
# What is the first thing in this direction? Gives thing, far, x, y, z or null.
fn ray(x, y, z, dx, dy, dz, far, skip) then
  return ray_from(x, y, z, dx, dy, dz, far, skip)
end
fn ahead(t) then                 # the direction a thing looks in
  var m = axes(t.rx, t.ry, t.rz)
  return [-m[2][0], -m[2][1], -m[2][2]]
end
fn look_ray(t, far) then
  var d = ahead(t)
  return ray_from(t.x, t.y, t.z, d[0], d[1], d[2], far, t)
end
fn mouse_ray_hit(far) then       # what the mouse points at
  var r = view_ray(camera, (mouse_x - ui_w / 2.0) / (ui_h / 2.0), 1 - mouse_y / (ui_h / 2.0))
  return ray_from(r[0], r[1], r[2], r[3], r[4], r[5], far, null)
end
var KICK_TIMES = 1.0
var BLAST_TIMES = 1.0
fn explode(x, y, z, reach, power) then
  for g in rigs then
    var t = g.t
    var dx = t.x - x
    var dy = t.y - y + 0.3
    var dz = t.z - z
    var far = (dx * dx + dy * dy + dz * dz) ^ 0.5
    if far < reach and t.on then
      var k = power * BLAST_TIMES * (1 - far / reach) / (far + 0.1)
      shove(t, dx * k, dy * k, dz * k)
      if g.ic > 0 then
        g.wx = g.wx + random(-1, 1) * k * g.im
        g.wz = g.wz + random(-1, 1) * k * g.im
      end
    end
  end
end

# ---- helpers for components ----
# What the signals on, off and toggle make of a switch.
fn switched(now, name) then
  if name == "on" then
    return true
  elif name == "off" then
    return false
  elif name == "toggle" then
    return not now
  end
  return now
end
# Characters must not tip over, whatever the inspector says.
fn part_upright(t) then
  if t.rig != null then
    t.rig.upright = 1
    weigh(t.rig)
  else
    print(t.name + " needs a Physics Body and a collider to walk.")
  end
end
fn rig_of(name) then
  var t = find(name)
  if t == null then
    return null
  end
  return t.rig
end
fn own_point(t, p) then           # a point measured in the size of the thing, in the world
  var m = axes(t.rx, t.ry, t.rz)
  var x = p[0] * t.sx
  var y = p[1] * t.sy
  var z = p[2] * t.sz
  return [t.x + m[0][0] * x + m[1][0] * y + m[2][0] * z, t.y + m[0][1] * x + m[1][1] * y + m[2][1] * z, t.z + m[0][2] * x + m[1][2] * y + m[2][2] * z]
end
var strings = []                  # lines to draw in the world this frame
fn show_line(x0, y0, z0, x1, y1, z1, r, g, b) then
  append_list(strings, [x0, y0, z0, x1, y1, z1, r, g, b])
end

# ---- particles ----
# [x, y, z, speed x, y, z, seconds left, seconds in all, size, r, g, b, pull, 1 = shines]
var bits = []
var BITS_MAX = 900
var BITS_SIZE = 1.0
fn bit(x, y, z, vx, vy, vz, secs, size, r, g, b, pull, shine) then
  if len_of(bits) < BITS_MAX then      # shortcut: more than this would cost too much time per picture
    append_list(bits, [x, y, z, vx, vy, vz, secs, secs, size, r, g, b, pull, shine])
  end
end
fn burst(x, y, z, count, speed, r, g, b) then
  for i in range(0, count) then
    var a = random(0, 2 * PI)
    var up = random(-1, 1)
    var out = (1 - up * up) ^ 0.5
    var v = speed * random(0.3, 1)
    bit(x, y, z, cos(a) * out * v, up * v, sin(a) * out * v, random(0.3, 0.9), random(0.08, 0.2), r, g, b, 0.5, 1)
  end
end
fn move_bits(dt) then
  var left = []
  for b in bits then
    b[6] = b[6] - dt
    if b[6] > 0 then
      b[4] = b[4] - world.gravity * b[12] * dt
      b[0] = b[0] + b[3] * dt
      b[1] = b[1] + b[4] * dt
      b[2] = b[2] + b[5] * dt
      append_list(left, b)
    end
  end
  bits = left
end
var CORNER_1 = [-1, -1, 0]        # which corner of the picture a point is: the shader rounds it off
var CORNER_2 = [1, -1, 0]
var CORNER_3 = [1, 1, 0]
var CORNER_4 = [-1, 1, 0]
fn draw_bits() then
  if len_of(strings) > 0 then
    call(gl, "glLineWidth", SIG_F, [2.5])
    begin_shape(LINES)
    normal(0, 0, 0)
    for l in strings then
      color(l[6], l[7], l[8])
      material(1, 98)
      vertex(l[0], l[1], l[2])
      vertex(l[3], l[4], l[5])
    end
    end_shape()
  end
  if len_of(bits) == 0 then
    return 0
  end
  var m = axes(camera.rx, camera.ry, camera.rz)
  var px = m[0][0] + m[1][0]       # to the upper right corner, and to the lower right one
  var py = m[0][1] + m[1][1]
  var pz = m[0][2] + m[1][2]
  var qx = m[0][0] - m[1][0]
  var qy = m[0][1] - m[1][1]
  var qz = m[0][2] - m[1][2]
  gl_i("glDepthMask", 0)
  gl_i("glEnable", 3042)
  for shine in [0, 1] then
    if shine then
      gl_ii("glBlendFunc", 770, 1)
    else
      gl_ii("glBlendFunc", 770, 771)
    end
    begin_shape(QUADS)
    for b in bits then
      if b[13] == shine then
        var part = b[6] / b[7]
        var s = b[8] * (0.4 + 0.6 * part) * 0.5 * BITS_SIZE
        c_run(color_f, SIG_FFF, [b[9], b[10], b[11]])
        c_run(texcoord_f, SIG_FF, [clamp(part * 1.6, 0, 1), 98])
        var x = b[0]
        var y = b[1]
        var z = b[2]
        var ax = px * s
        var ay = py * s
        var az = pz * s
        var bx = qx * s
        var by = qy * s
        var bz = qz * s
        c_run(normal_f, SIG_FFF, CORNER_1)
        c_run(vertex_f, SIG_FFF, [x - ax, y - ay, z - az])
        c_run(normal_f, SIG_FFF, CORNER_2)
        c_run(vertex_f, SIG_FFF, [x + bx, y + by, z + bz])
        c_run(normal_f, SIG_FFF, CORNER_3)
        c_run(vertex_f, SIG_FFF, [x + ax, y + ay, z + az])
        c_run(normal_f, SIG_FFF, CORNER_4)
        c_run(vertex_f, SIG_FFF, [x - bx, y - by, z - bz])
      end
    end
    end_shape()
  end
  gl_i("glDepthMask", 1)
  gl_i("glDisable", 3042)
end

# An effect made in the Particles panel, once at a place:  play_effect("explosion", me.x, me.y, me.z)
# What it gives can be changed while it plays: .size  .speed  .tint = [1, 0, 0]  .x .y .z  and  .of = me  takes it along.
fn play_effect(name, x, y, z) then
  var r = fx_start(name, x, y, z)
  if r == null then
    print("Effect not found: " + name)
  end
  return r
end
fn stop_effect(r) then           # sends out no more, the last ones live to their end
  if r != null then
    r.stop = clamp(r.clock, 0, r.stop)
  end
end

# ---- numbers that stay when the game is closed, such as a best time ----
fn save_number(name, value) then
  save_line(name, num(value))
end
fn save_line(name, value) then
  var out = []
  for l in split_string(read_text(SAVES + "/.save"), "\n") then
    if l != "" and split_string(l, "=")[0] != name then
      append_list(out, l)
    end
  end
  append_list(out, name + "=" + value)
  write_text(SAVES + "/.save", join(out, "\n") + "\n")
end
fn load_number(name, usual) then
  for l in split_string(read_text(SAVES + "/.save"), "\n") then
    var p = split_string(l, "=")
    if p[0] == name and len_of(p) == 2 then
      return to_float(p[1])
    end
  end
  return usual
end
fn wake_all(t) then
  link_new()
  wake_things(branch(t))
  return t
end
var any_gone = false
fn remove(t) then
  any_gone = true
  if many_on and not t.gone then
    append_list(many_gone, t)
  end
  t.gone = 1
  t.visible = 0
  t.active = 0
  t.on = 0
  for k in t.kids then
    remove(k)
  end
end
fn show(words, x, y, size) then
  append_list(notes, [key_words(words), x, y, size, note_color])
end
fn show_left(words, x, y, size) then     # x is where the text begins
  append_list(notes, [key_words(words), x, y, size, note_color, "left"])
end
# A bar such as a health bar: x and y of its left end, width and height in percent, part from 0 to 1
fn show_bar(x, y, w, h, part) then
  append_list(notes, ["", x, y, h, note_color, "bar", w, clamp(part, 0, 1)])
end
# Where a point of the world is on the screen, in percent, or null when it is behind the camera
fn on_view(x, y, z) then
  var m = axes(camera.rx, camera.ry, camera.rz)
  var p = [x - camera.x, y - camera.y, z - camera.z]
  var deep = -dot(p, m[2])
  if deep < 0.1 then
    return null
  end
  var k = 50 / view_opens(camera, deep)
  return [50 + dot(p, m[0]) * k * ui_h / ui_w, 50 - dot(p, m[1]) * k]
end
fn show_color(r, g, b) then
  note_color = [r, g, b]
end
fn random(a, b) then
  return between(a, b)
end
fn addon_names() then
  var out = []
  for name in list_files(PROJECT + "/addons", "") then
    append_list(out, name)
  end
  return out
end
fn sound_path(file) then
  var path = asset_file("sounds", file)
  if not exists(path) then
    RuntimeError("Sound file not found: " + file)
  end
  return path
end
# For components: the path of their sound file, or "" and one note when it is missing. A forgotten file does not end the game.
var missed_sounds = []
fn part_sound(file, t) then
  var path = asset_file("sounds", file)
  if ends_with(file, ".wav") and exists(path) then
    return path
  end
  if not contains(missed_sounds, file) then
    append_list(missed_sounds, file)
    print("Sound file not found: " + file + " (on " + t.name + "). Choose a .wav file from Sounds in its component.")
  end
  return ""
end
# a .wav file, or one of the sounds that are built in: "coin" "jump" "hurt" "shot" "boom" "click" "win" "lose" "laser" "power" "step" "door"
fn sound(file) then
  if ends_with(file, ".wav") then
    play_wav(sound_path(file), 1)
  elif file != "" then
    effect(file)
  end
end
# The same, but it belongs to a group of the Mixer: sound_in("Voices", "hello.wav")
fn sound_in(group, file) then
  next_group = group
  sound(file)
  next_group = ""
end
# A sound file at a place in the world: gone after "reach" metres. Gives a voice for voice_volume and the like.
fn sound_at(file, x, y, z, loud, reach) then
  return wav_at(sound_path(file), x, y, z, loud, reach, 0)
end
fn loop_at(file, x, y, z, loud, reach) then
  return wav_at(sound_path(file), x, y, z, loud, reach, 1)
end
fn loop_sound(file, loud) then
  return wav_flat(sound_path(file), loud, 1)
end
fn load_scene(name) then
  next_scene = name
end
fn quit_game() then
  quit = true
end

# ---- eyes, ears and ways ----
# Is there nothing solid between two things? high_a and high_b: metres above their middles.
fn can_see(a, high_a, b, high_b) then
  var dx = b.x - a.x
  var dy = b.y + high_b - a.y - high_a
  var dz = b.z - a.z
  var far = (dx * dx + dy * dy + dz * dz) ^ 0.5
  if far < 0.05 then
    return 1
  end
  var hit = ray_from(a.x, a.y + high_a, a.z, dx, dy, dz, far, a)
  if hit == null then
    return 1
  end
  return hit.thing.id == b.id
end
# Is the middle of the picture on this thing, and nothing in between? For doors, buttons and things to take.
fn looking_at(t, reach) then
  var dx = t.x - camera.x
  var dy = t.y - camera.y
  var dz = t.z - camera.z
  var far = (dx * dx + dy * dy + dz * dz) ^ 0.5
  if far > reach then
    return 0
  end
  var d = ahead(camera)
  return dx * d[0] + dy * d[1] + dz * d[2] > far * 0.86
end
# The same for things one can use: only true for the one that is closest to the middle of the picture,
# so one press never opens a door and a letter at once. Found out in the picture before.
var use_now = 0
var use_next = 0
var use_score = -1.0
fn can_use(t, reach) then
  if not looking_at(t, reach) then
    return 0
  end
  var dx = t.x - camera.x
  var dy = t.y - camera.y
  var dz = t.z - camera.z
  var d = ahead(camera)
  var score = (dx * d[0] + dy * d[1] + dz * d[2]) / ((dx * dx + dy * dy + dz * dz) ^ 0.5 + 0.0001)
  if score > use_score then
    use_score = score
    use_next = t.id
  end
  return use_now == t.id
end
# Everything with a script that listens within reach hears a signal "noise" with the value [x, y, z].
fn make_noise(x, y, z, reach) then
  for t in updaters then
    if t.on and not t.gone and (t.x - x) ^ 2 + (t.y - y) ^ 2 + (t.z - z) ^ 2 < reach * reach then
      send(t, "noise", [x, y, z])
    end
  end
end
# A map of where one can walk, made from the colliders that do not move. Squares of way_cell metres.
var way_cell = 1.0
var way_width = 0.35             # half as wide as the one who walks
var way_map = null               # [first x, first z, columns, rows, list with 1 = blocked]
fn make_way_map(y) then          # y: height of the knees
  var x0 = 1000000.0
  var z0 = 1000000.0
  var x1 = -1000000.0
  var z1 = -1000000.0
  var ground = null
  var solid = []
  for h in with_all(loose, plant_hulls) then
    if h.land != null then
      ground = h
      x0 = clamp(h.x0, -400, x0)
      z0 = clamp(h.z0, -400, z0)
      x1 = clamp(h.x1, x1, 400)
      z1 = clamp(h.z1, z1, 400)
    elif h.trigger == 0 and h.kind != "ground_collider" and h.moving == 0 and h.t.on then
      append_list(solid, h)
    end
  end
  for h in solid then
    var up = y
    if ground != null then       # knees are as high above the hills as above a floor
      up = y + ground_height(h.x, h.z)
    end
    if h.y1 > up and h.y0 < up + 1.2 then
      x0 = clamp(h.x0, -400, x0)
      z0 = clamp(h.z0, -400, z0)
      x1 = clamp(h.x1, x1, 400)
      z1 = clamp(h.z1, z1, 400)
    end
  end
  if x1 < x0 then
    x0 = -50.0
    z0 = -50.0
    x1 = 50.0
    z1 = 50.0
  end
  # shortcut: people outside the walls find their way up to 8 metres around them, more needs a bigger map
  x0 = x0 - 8
  z0 = z0 - 8
  x1 = x1 + 8
  z1 = z1 + 8
  var nx = clamp(to_int((x1 - x0) / way_cell) + 1, 1, 200)
  var nz = clamp(to_int((z1 - z0) / way_cell) + 1, 1, 200)
  var map = []
  for i in range(0, nx * nz) then
    append_list(map, 0)
  end
  if ground != null then         # too steep to walk
    for b in range(0, nz) then
      for a in range(0, nx) then
        if ground_under(x0 + (a + 0.5) * way_cell, z0 + (b + 0.5) * way_cell) != null then
          if slope_x * slope_x + slope_z * slope_z > 1.2 then
            map[b * nx + a] = 1
          end
        end
      end
    end
  end
  for h in solid then
    var up = y
    if ground != null then
      up = y + ground_height(h.x, h.z)
    end
    if h.y1 > up and h.y0 < up + 1.2 then
      # every square whose middle is closer than way_width
      var a0 = clamp(floor((h.x0 - way_width - x0) / way_cell + 0.5), 0, nx)
      var a1 = clamp(floor((h.x1 + way_width - x0) / way_cell + 0.5), 0, nx)
      var b0 = clamp(floor((h.z0 - way_width - z0) / way_cell + 0.5), 0, nz)
      var b1 = clamp(floor((h.z1 + way_width - z0) / way_cell + 0.5), 0, nz)
      for b in range(b0, b1) then
        for a in range(a0, a1) then
          map[b * nx + a] = 1
        end
      end
    end
  end
  # Squares that hang together get the same number, so nobody is sent somewhere without a way.
  var area = []
  for i in range(0, nx * nz) then
    append_list(area, 0)
  end
  var number = 0
  for i in range(0, nx * nz) then
    if map[i] == 0 and area[i] == 0 then
      number = number + 1
      area[i] = number
      var ring = [i]
      while len_of(ring) > 0 then
        var next = []
        for at in ring then
          var a = at - to_int(at / nx) * nx
          for k in [[a > 0, at - 1], [a < nx - 1, at + 1], [at >= nx, at - nx], [at < nx * (nz - 1), at + nx]] then
            if k[0] then
              if map[k[1]] == 0 and area[k[1]] == 0 then
                area[k[1]] = number
                append_list(next, k[1])
              end
            end
          end
        end
        ring = next
      end
    end
  end
  way_map = [x0, z0, nx, nz, map, area]
end
fn way_square(x, z) then         # the number of the square, or of a free one next to it, or -1
  var nx = way_map[2]
  var a = floor((x - way_map[0]) / way_cell)
  var b = floor((z - way_map[1]) / way_cell)
  var best = -1
  var near = 1000000.0
  for q in range(clamp(b - 2, 0, way_map[3]), clamp(b + 3, 0, way_map[3])) then
    for p in range(clamp(a - 2, 0, nx), clamp(a + 3, 0, nx)) then
      if way_map[4][q * nx + p] == 0 then
        var d = (way_map[0] + (p + 0.5) * way_cell - x) ^ 2 + (way_map[1] + (q + 0.5) * way_cell - z) ^ 2
        if d < near then
          near = d
          best = q * nx + p
        end
      end
    end
  end
  return best
end
fn way_open(ax, az, bx, bz) then  # can one walk straight from a to b? Tried along both shoulders.
  var far = ((bx - ax) ^ 2 + (bz - az) ^ 2) ^ 0.5
  var n = to_int(far / way_cell * 3) + 1
  var wide = way_width * 0.8 / (far + 0.001)
  for side in [wide, 0 - wide] then
    var x = ax - way_map[0] - (bz - az) * side
    var z = az - way_map[1] + (bx - ax) * side
    for i in range(0, n + 1) then
      var a = floor((x + (bx - ax) * i / (n + 0.0)) / way_cell)
      var b = floor((z + (bz - az) * i / (n + 0.0)) / way_cell)
      if a < 0 or b < 0 or a >= way_map[2] or b >= way_map[3] then
        return 0
      end
      if way_map[4][b * way_map[2] + a] then
        return 0
      end
    end
  end
  return 1
end
# The shortest way from a to b around everything that stands still: a list of [x, z], or [] when there is none.
fn find_path(ax, az, bx, bz) then
  if way_map == null then
    make_way_map(0.3)
  end
  if way_open(ax, az, bx, bz) then
    return [[bx, bz]]
  end
  var from = way_square(bx, bz)      # searched backwards, so the way can be read off forwards
  var goal = way_square(ax, az)
  if from < 0 or goal < 0 then
    return []
  end
  if way_map[5][from] != way_map[5][goal] then
    return []
  end
  var nx = way_map[2]
  var nz = way_map[3]
  var map = way_map[4]
  var came = []
  for i in range(0, nx * nz) then
    append_list(came, -1)
  end
  came[from] = from
  var ring = [from]
  while len_of(ring) > 0 and came[goal] < 0 then
    var next = []
    for at in ring then
      var a = at - to_int(at / nx) * nx
      if a > 0 then
        if came[at - 1] < 0 and map[at - 1] == 0 then
          came[at - 1] = at
          append_list(next, at - 1)
        end
      end
      if a < nx - 1 then
        if came[at + 1] < 0 and map[at + 1] == 0 then
          came[at + 1] = at
          append_list(next, at + 1)
        end
      end
      if at >= nx then
        if came[at - nx] < 0 and map[at - nx] == 0 then
          came[at - nx] = at
          append_list(next, at - nx)
        end
      end
      if at < nx * (nz - 1) then
        if came[at + nx] < 0 and map[at + nx] == 0 then
          came[at + nx] = at
          append_list(next, at + nx)
        end
      end
    end
    ring = next
  end
  if came[goal] < 0 then
    return []
  end
  var points = []
  var at = goal
  while at != from then
    append_list(points, way_middle(at))
    at = came[at]
  end
  append_list(points, [bx, bz])
  # leave out every corner that can be cut
  var out = []
  var here = [ax, az]
  var i = 0
  while i < len_of(points) then
    var far = i
    var k = clamp(i + 24, 0, len_of(points) - 1)
    while k > i then
      if way_open(here[0], here[1], points[k][0], points[k][1]) then
        far = k
        break
      end
      k = k - 1
    end
    append_list(out, points[far])
    here = points[far]
    i = far + 1
  end
  return out
end
fn way_middle(at) then
  var b = to_int(at / way_map[2])
  return [way_map[0] + (at - b * way_map[2] + 0.5) * way_cell, way_map[1] + (b + 0.5) * way_cell]
end
# A place one can walk to, at least so many metres away from x, z.
fn far_place(x, z, far) then
  if way_map == null then
    make_way_map(0.3)
  end
  var best = [x, z]
  var most = 0.0
  var here = way_square(x, z)
  if here < 0 then
    return best
  end
  for i in range(0, 90) then
    var at = randint(way_map[2] * way_map[3])
    if way_map[5][at] == way_map[5][here] then
      var p = way_middle(at)
      var d = ((p[0] - x) ^ 2 + (p[1] - z) ^ 2) ^ 0.5
      if d > most and most < far then
        most = d
        best = p
      end
    end
  end
  return best
end

# ---- models that move ----
# Plays a movement of an animated model: animate(me, "walk", 1.0). Call it once or every frame, it only
# starts over when the name changes. turns: how often it plays, 0 = for ever.
fn animate(t, name, speed) then
  if t.moves == null then
    t.moves = [name, 0.0, speed, 0.0, null]
    if fig_for(t) != null then
      fig_wake(t)
    else
      append_list(actors, t)
    end
  elif t.moves[0] != name then
    t.moves = [name, 0.0, speed, 0.0, t.pose]
  end
  t.moves[2] = speed
end
var actors = []
fn move_actors(dt) then
  var left = false
  for t in actors then
    if t.gone or (t.moves == null and t.fig == null) then
      left = true
    elif t.fig != null then
      fig_step(t, dt)            # it has bones, see bones.arc
      fig_walk(t)
    elif t.on and t.visible and t.model != null then
      var m = t.model
      for one in m.moves then
        if one[0] == t.moves[0] then
          var at = t.moves[1] + dt * one[3] * t.moves[2]
          at = at - to_int(at / one[2]) * one[2]
          if at < 0 then
            at = at + one[2]
          end
          t.moves[1] = at
          var a = to_int(at)
          var b = a + 1
          if b >= one[2] then
            b = 0
          end
          t.moves[3] = t.moves[3] + dt
          var old = t.moves[4]
          if old != null and t.moves[3] < 0.18 then      # slides over from the last movement
            t.pose = [old[0], one[1] + a, t.moves[3] / 0.18]
          else
            t.pose = [one[1] + a, one[1] + b, at - a]
          end
          unbake(t)
        end
      end
    end
  end
  if left then
    var keep = []
    for t in actors then
      if not t.gone and (t.moves != null or t.fig != null) then
        append_list(keep, t)
      end
    end
    actors = keep
  end
  fig_tell()
end

# ---- things to carry ----
var taken_places = []            # used by Random Place
var bag = []                     # [name, how many], see items.arc

# ---- later, and slowly ----
var alarms = []                  # [seconds left, names, signal, value]
fn after(secs, names, name, value) then
  append_list(alarms, [secs, names, name, value])
end
fn ring_alarms(dt) then
  var due = []
  var left = []
  for a in alarms then
    a[0] = a[0] - dt
    if a[0] <= 0 then
      append_list(due, a)
    else
      append_list(left, a)
    end
  end
  alarms = left
  for a in due then
    send_to(a[1], a[2], a[3])
  end
end
fn towards(now, goal, step) then       # one step closer to a goal, never past it
  if goal > now then
    return clamp(now + step, now, goal)
  end
  return clamp(now - step, goal, now)
end
fn turn_towards(now, goal, step) then  # the same for angles in degrees, the short way around
  var d = goal - now
  while d > 180 then
    d = d - 360
  end
  while d < -180 then
    d = d + 360
  end
  return now + clamp(d, 0 - step, step)
end
# A line at the bottom of the screen, as in a film.
var spoken = ["", 0.0]
fn say(words, secs) then
  spoken = [tr(words), secs]
end

# ---- the picture: effects, fades and images ----
fn screen_effects() then         # screen_effects().grain = 0.1
  if effects == null then
    effects = Effects()
  end
  return effects
end
var fading = null                # [from, to, seconds, seconds passed, scene to open]
fn fade(r, g, b, to, secs) then
  var e = screen_effects()
  e.cover = [r, g, b]
  fading = [e.covered, to, clamp(secs, 0.01, 1000), 0.0, ""]
end
fn fade_to_scene(name, secs) then
  fade(0, 0, 0, 1, secs)
  fading[4] = name
end
fn move_fade(dt) then
  if fading != null then
    var f = fading
    f[3] = f[3] + dt
    var part = clamp(f[3] / f[2], 0, 1)
    screen_effects().covered = f[0] + (f[1] - f[0]) * part
    if part >= 1 then
      fading = null
      if f[4] != "" then
        load_scene(f[4])
      end
    end
  end
end
# A picture from the folder textures. x and y: its middle in percent, w and h in percent of the screen height.
fn show_picture(file, x, y, w, h) then
  append_list(notes, [file, x, y, h, note_color, "picture", w, 1])
end
fn show_shade(r, g, b, strong) then      # darkens or colours everything behind what is shown after it
  append_list(notes, ["", 0, 0, 100, [r, g, b], "shade", strong, 1])
end
fn save_text(name, words) then
  save_line(name, pack(words))
end
fn load_text(name, usual) then
  for l in split_string(read_text(SAVES + "/.save"), "\n") then
    if cut(l, 0, len_of(name) + 1) == name + "=" then
      return unpack(cut(l, len_of(name) + 1, len_of(l)))
    end
  end
  return usual
end

# ---- the machinery ----
fn read_number(s) then             # a value that is no number counts as 0 and never stops the game
  var v = file_number(s)
  if find_in(s, ".") >= 0 then
    return v
  end
  return to_int(v)
end
fn read_vector(s) then
  var out = []
  for w in split_string(s, ",") then
    append_list(out, to_float(w))
  end
  return out
end
# Brings things to life. In three rounds, because a collider needs to know the body above it
# and a script may want to use both in its start.
fn wake_things(list) then
  if many_on then
    for t in list then
      append_list(many_woken, t)
    end
  else
    fresh_parts = true
  end
  var fresh2 = []
  for t in list then
    if t.on and t.awake == 0 and not t.gone then
      append_list(fresh2, t)
      t.awake = 1
      for p in t.parts then
        if p.on and p.brain == null then
          p.brain = make_brain(p.kind)
          if p.brain == null then
            print("Component not found: " + p.kind + " (on " + t.name + ")")
          else
            p.hooks = script_hooks(p.kind)
            for v in p.vals then
              set_var(p.kind, p.brain, v[0], v[1])
            end
            if p.hooks[2] or p.hooks[3] then
              t.feels = 1
            end
            if p.kind == "physics_body" and t.rig == null then
              make_rig(t, p.brain)
            end
            if t.brain == null and not is_builtin(p.kind) then
              t.brain = p.brain
            end
          end
          append_list(p.vals, null)          # marks it as new until its start has run
        end
      end
      if part(t, "table_values") != null then
        fill_from_table(t)
      end
    end
  end
  for t in fresh2 then
    drop_hulls(t)
    for p in t.parts then
      if p.brain != null and contains(COLLIDER_KINDS, p.kind) then
        add_hull(t, p.kind, p.brain)
      end
    end
  end
  for t in fresh2 then
    for p in t.parts then
      if len_of(p.vals) > 0 then
        if p.vals[len_of(p.vals) - 1] == null then
          pop_list(p.vals)
          if p.brain != null then
            if p.hooks[0] and not t.gone then
              var part_was = now_part
              var thing_was = now_thing
              var line_was = dbg_line
              now_part = p
              now_thing = t
              dbg_line = 0
              p.brain.start(p.brain, t)
              now_part = part_was
              now_thing = thing_was
              dbg_line = line_was
            end
          end
        end
      end
    end
  end
end
var builtin_known = []           # [kind, is it a component of the engine]
fn is_builtin(kind) then
  for k in builtin_known then
    if k[0] == kind then
      return k[1]
    end
  end
  append_list(builtin_known, [kind, exists(ROOT + "/core/components/" + kind + ".arc")])
  return builtin_known[len_of(builtin_known) - 1][1]
end
fn open_scene(name) then
  var path = scene_path(name)
  if not exists(path) then
    RuntimeError("Scene not found: " + name)
  end
  saving_leave(name)
  scene_name = name
  next_scene = ""
  scene_count = scene_count + 1
  crowd = -1
  updaters = []                    # or the scripts of the scene before would run once more
  laters = []
  feelers = []
  roots = []
  many_on = false
  var text = read_text(path)
  scene_from(text, null)
  saving_things(text)
  for t in things then               # models and pictures are read now, not when they first come into view: that made the game stand still
    dress(t)
  end
  ready_prefabs()
  load_light(name)
  world.gravity = world.gravity * GRAVITY_TIMES
  camera = null
  clear_physics()
  clear_decals()
  tiles_reset()                    # in tiles.arc
  flat_reset()                     # in flat.arc
  read_flat_layers()
  nav_load(name)
  way_map = null
  way_cell = 1.0
  way_width = 0.35
  actors = []
  motions = []
  limbs = []
  glides = []
  alarms = []
  taken_places = []
  spoken = ["", 0.0]
  effects = null
  fading = null
  beam = 0.0
  stop_voices()
  bits = []
  clear_fx()
  clear_ui()
  mixer_snapshot("Normal", 0)
  shake = 0.0
  clear_cameras()
  time_scale = 1.0
  for t in things then
    if t.shape == "camera" and t.on and camera == null then
      camera = t
    end
  end
  if camera == null then
    camera = new_thing("Camera", "camera")
    camera.y = 4.0
    camera.z = 10.0
    print("This scene has no camera, so the game uses a fixed one.")
  end
  if setting("echo_base") > 0 then
    echo(setting("echo_base"), setting("echo_secs"))
  end
  scene_clock = 0.0
  if FADE_IN > 0 then
    var c = FADE_COLOR
    screen_effects().covered = 1.0
    fade(c[0], c[1], c[2], 0, FADE_IN)
  end
  minds_reset()
  many_begin()
  areas_find()
  var first_new = next_id
  wake_things(things)
  saving_woken(first_new)
  areas_begin()                    # in stream.arc
end
# Who has something to do every frame. Worked out again only when something was added, removed or switched.
var updaters = []
var laters = []
var feelers = []
var roots = []                   # things that take children along
var crowd = -1
fn survey() then
  if many_on then
    return many_survey()
  end
  var changed = len_of(things) != crowd or fresh_parts
  for t in things then
    if t.active != t.active_was or t.parent != t.parent_was or t.gone then
      changed = true
      break
    end
  end
  if not changed then
    return 0
  end
  link_things()
  fresh_parts = false
  crowd = len_of(things)
  updaters = []
  laters = []
  feelers = []
  roots = []
  for t in things then
    t.active_was = t.active
    t.parent_was = t.parent
    if t.on and t.awake == 0 and not t.gone then      # a script switched it on
      wake_things([t])
    end
    if t.awake then
      var both = [0, 0]
      for p in t.parts then
        if p.brain != null then
          both = [both[0] or p.hooks[1], both[1] or p.hooks[4]]
        end
      end
      if both[0] then
        append_list(updaters, t)
      end
      if both[1] then
        append_list(laters, t)
      end
    end
    if t.feels then
      append_list(feelers, t)
    end
    if t.parent == 0 and len_of(t.kids) > 0 then
      append_list(roots, t)
    end
  end
end
var fresh_parts = true
fn follow_roots() then
  for t in roots then
    follow(t)
  end
end
# How long every kind of component takes, for the F3 view: [kind, seconds]
var costs = []
var profiling = false
var cost_time = 0.0               # seconds measured so far
var cost_frames = 0
var cost_lines = []
fn show_costs(dt) then
  cost_time = cost_time + dt
  cost_frames = cost_frames + 1
  if cost_time > 0.5 then
    var n = cost_frames + 0.0
    cost_lines = [to_string(to_int(n / cost_time + 0.5)) + " pictures per second", to_string(len_of(things)) + " objects, " + to_string(drawn) + " drawn, " + ["", to_string(drawn_not) + " hidden, "][OCCLUSION != 0] + to_string(drawn_tris) + " triangles", "Physics " + num(to_int(step_cost * 100000) / 100.0) + " ms per step, " + to_string(len_of(rigs)) + " bodies"]
    for i in range(0, 8) then            # the most expensive first
      var best = null
      for c in costs then
        if c[1] > 0 then
          if best == null then
            best = c
          elif c[1] > best[1] then
            best = c
          end
        end
      end
      if best != null then
        append_list(cost_lines, best[0] + "  " + num(to_int(best[1] / n * 100000) / 100.0) + " ms")
        best[1] = 0.0
      end
    end
    costs = []
    cost_time = 0.0
    cost_frames = 0
  end
  var y = 5.0
  for l in cost_lines then
    show_left(l, 1.5, y, 2.4)
    y = y + 3
  end
end
fn cost_of(kind, secs) then
  for c in costs then
    if c[0] == kind then
      c[1] = c[1] + secs
      return 0
    end
  end
  append_list(costs, [kind, secs])
end
fn run_hook(n, dt) then            # 1 update, 4 late
  var list = updaters
  if n == 4 then
    list = laters
  end
  for t in list then
    if t.on then
      for p in t.parts then
        if p.brain != null and t.on then
          if p.hooks[n] then
            var from = 0.0
            if profiling or prof_on then
              from = perf_counter()
            end
            now_part = p
            now_thing = t
            dbg_line = 0
            if n == 1 then
              p.brain.update(p.brain, t, dt)
            else
              p.brain.late(p.brain, t, dt)
            end
            if profiling then
              cost_of(p.kind, perf_counter() - from)
            end
            if prof_on then
              prof_cost(p, t, perf_counter() - from)
            end
          end
        end
      end
    end
  end
  now_part = null                  # what breaks from here on is not a component
  dbg_line = 0
end
# Tells components when something starts or stops touching their thing.
fn tell_touches() then
  for t in feelers then
    if t.feels and t.on then
      var now = t.near
      # what sleeps is not calculated, so it is still where it was
      for o in t.touching then
        if o.on and not o.gone then
          if (is_asleep(t) or is_asleep(o)) and not contains_thing(now, o) then
            append_list(now, o)
          end
        end
      end
      var before = t.touching
      t.touching = now
      t.near = []
      for o in now then
        if not contains_thing(before, o) then
          tell(t, o, 2)
        end
      end
      for o in before then
        if not contains_thing(now, o) then
          tell(t, o, 3)
        end
      end
    end
  end
end
fn is_asleep(t) then
  if t.rig == null then
    return 0
  end
  return t.rig.asleep
end
fn tell(t, o, n) then
  for p in t.parts then
    if p.brain != null and not t.gone then
      if p.hooks[n] then
        if n == 2 and not o.gone then
          now_part = p
          now_thing = t
          dbg_line = 0
          p.brain.touch(p.brain, t, o)
        elif n == 3 then
          now_part = p
          now_thing = t
          dbg_line = 0
          p.brain.leave(p.brain, t, o)
        end
      end
    end
  end
  now_part = null
  dbg_line = 0
end
var resting = false                # stopped with the key P
var scene_clock = 0.0             # real seconds since the scene was opened
var game_clock = 0.0              # and since the game started
var soft_x = 0.0
var soft_y = 0.0
fn step_game(real_dt) then
  if P_PAUSES and key_hit("p") then
    resting = not resting
  end
  if resting then
    notes = []
    show("Paused", 50, 50, 9)
    return 0
  end
  if ui_step(real_dt) then             # a menu is open that lets the game rest
    notes = []
    systems_step(real_dt, 0)
    if next_scene != "" then
      open_scene(next_scene)
    end
    return 0
  end
  if F10_AGAIN and key_hit("f10") then
    load_scene(scene_name)
  end
  if F12_PICTURE and key_hit("f12") then
    want_picture = true
  end
  if M_MUTES and key_hit("m") then
    muted = not muted
    master_volume(loud_now)
  end
  scene_clock = scene_clock + real_dt
  game_clock = game_clock + real_dt
  if DEMO_SECS > 0 and game_clock > DEMO_SECS then
    quit = true
  end
  if SOUND_FADE > 0 and scene_clock < SOUND_FADE + 0.5 then
    fade_volume = clamp(scene_clock / SOUND_FADE, 0, 1)
    master_volume(loud_now)
  end
  if SOUND_SLOW and time_scale * GAME_SPEED != slowed then
    slowed = time_scale * GAME_SPEED
    retune()
  end
  if RUN_STAYS and was_hit(fresh, "shift") then
    run_on = not run_on
  end
  if DUCK_STAYS and was_hit(fresh, "ctrl") then
    duck_on = not duck_on
  end
  if LOOK_KEYS > 0 then
    look_x = look_x + (held[207] - held[208]) * LOOK_KEYS * real_dt
    look_y = look_y + (held[209] - held[210]) * LOOK_KEYS * real_dt
  end
  wheel = wheel * WHEEL_TIMES
  var dt = real_dt * time_scale * GAME_SPEED
  use_now = use_next
  use_next = 0
  use_score = -1.0
  look_x = look_x * MOUSE_X
  look_y = look_y * MOUSE_Y
  if KEY_MORE then               # the right stick turns like the mouse, finer near the middle
    look_x = look_x + pad_axis[2] * abs(pad_axis[2]) ^ 0.5 * PAD_LOOK * real_dt
    look_y = look_y - pad_axis[3] * abs(pad_axis[3]) ^ 0.5 * PAD_LOOK * real_dt * [0.7, -0.7][PAD_FLIP]
  end
  if MOUSE_SOFT > 0 then
    soft_x = soft_x + (look_x - soft_x) * (1 - MOUSE_SOFT)
    soft_y = soft_y + (look_y - soft_y) * (1 - MOUSE_SOFT)
    look_x = soft_x
    look_y = soft_y
  end
  frame_time = dt
  game_time = game_time + dt
  scene_time = game_time
  tiles_tick()
  notes = []
  strings = []
  note_color = [1, 1, 1]
  shake = shake * clamp(1 - real_dt * SHAKE_FADE, 0, 1)
  rest_x = camera.x
  rest_z = camera.z
  ring_alarms(dt)
  run_hook(1, dt)
  survey()
  move_motions(dt)
  follow_roots()
  if dt > 0 then
    var steps = to_int(dt * PHYSICS_RATE * 0.917) + 1
    if steps > 1 and step_cost * steps > 0.022 then     # better a little less exact than slower and slower
      steps = 1
    end
    var from = perf_counter()
    for i in range(0, steps) then
      step_physics(dt / steps, i == 0)
      follow_roots()
    end
    prof_physics = perf_counter() - from
    step_cost = step_cost * 0.9 + prof_physics / steps * 0.1
  end
  run_hook(4, dt)
  follow_roots()
  if len_of(vcams) + len_of(quakes) > 0 then
    vcam_far = CAM_BACK
    move_cameras(dt)
    follow_roots()                 # what hangs on the camera
  end
  if F3_COSTS and key_hit("f3") then
    profiling = not profiling
    costs = []
    cost_time = 0.0
  end
  if profiling then
    show_costs(real_dt)
  end
  tell_touches()
  move_bits(dt)
  move_fx(dt)
  move_actors(dt)
  move_limbs(dt)
  doll_update(dt)
  move_fade(real_dt)
  var ears = who_hears()
  mix_update(real_dt)
  ears_at(ears.x, ears.y, ears.z, axes(camera.rx, camera.ry, camera.rz))
  if BOTTOM > 0 then
    for g in rigs then
      if g.t.y < 0 - BOTTOM and not g.t.gone then
        if g.t.name == "Player" then
          load_scene(scene_name)
        else
          remove(g.t)
        end
      end
    end
  end
  more_notes(real_dt)
  if spoken[1] > 0 then
    spoken[1] = spoken[1] - dt
    if SAY_BOX then
      append_list(notes, [spoken[0], 50, SAY_HIGH, 3.6 * SAY_SIZE, note_color, "box"])
    end
    show_color(0.93, 0.92, 0.88)
    show(spoken[0], 50, SAY_HIGH, 3.6 * SAY_SIZE)
    show_color(1, 1, 1)
  end
  if any_gone and many_on then
    any_gone = false
    many_sweep()
  elif any_gone then
    any_gone = false
    many_bulk = true               # their colliders and bodies are taken out of the lists together
    var left = []
    for t in things then
      if not t.gone then
        append_list(left, t)
      else
        many_leave(t)
        unbake(t)
      end
    end
    things = left
    many_swept()
  end
  systems_step(real_dt, dt)
  if next_scene != "" then
    open_scene(next_scene)
  end
  areas_tick()
end
# What the page Display adds to every scene.
var fps_shown = 60.0
fn more_notes(dt) then
  var right = FACTS_AT == "top right" or FACTS_AT == "bottom right"
  var y = [96.0, 4.0][FACTS_AT == "top left" or FACTS_AT == "top right"]
  var way = [0 - 4.0, 4.0][y < 50]
  show_color(1, 1, 1)
  fps_shown = fps_shown + (1 / (dt + 0.00001) - fps_shown) * 0.05
  for line in [[FPS_ON, to_string(to_int(fps_shown + 0.5)) + " fps"], [CLOCK_ON, time_words(game_clock)]] then
    if line[0] then
      append_list(notes, [line[1], [1.5, 98.5][right], y, 2.8, note_color, ["left", "right"][right]])
      y = y + way
    end
  end
  if MARK_WORDS != "" then
    append_list(notes, [MARK_WORDS, 98.5, [97.5, 92.5][FACTS_AT == "bottom right"], 2.2, [0.8, 0.8, 0.8], "right"])
  end
  if TITLE_WORDS != "" and game_clock < TITLE_SECS then
    show(TITLE_WORDS, 50, 42, 11)
  end
  if CROSS_KIND != "none" then
    append_list(notes, ["", 50, 50, CROSS_SIZE, CROSS_COLOR, CROSS_KIND])
  end
  show_color(1, 1, 1)
end
fn time_words(secs) then           # 83.4 -> "1:23.4"
  var m = to_int(secs / 60)
  var s = to_int((secs - m * 60) * 10) / 10.0
  return to_string(m) + ":" + ["", "0"][s < 10] + num(s) + ["", ".0"][find_in(num(s), ".") < 0]
end
# F12: the picture as a .png in the folder pictures.
var want_picture = false
fn save_png() then
  want_picture = false
  call(libc, "mkdir", [I, S, I], [SAVES + "/pictures", 493])
  var n = 1
  while exists(SAVES + "/pictures/picture" + to_string(n) + ".png") then
    n = n + 1
  end
  var path = SAVES + "/pictures/picture" + to_string(n) + ".png"
  write_png(path, win_w, win_h)
  print("Saved " + path)
end
fn write_png(path, w, h) then      # from the lower left corner of the window
  if png == null then
    png = dl_open("libpng16.so.16")
  end
  var pixels = alloc(w * h * 3)
  gl_ii("glPixelStorei", 3333, 1)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, w, h, 6407, 5121, pixels])
  gl_ii("glPixelStorei", 3333, 4)
  var info = alloc(104)                    # the same struct as in load_texture()
  put_int(offset(info, 8), 1)
  put_int(offset(info, 12), w)
  put_int(offset(info, 16), h)
  put_int(offset(info, 20), 2)
  call(png, "png_image_write_to_file", [I, P, S, I, P, I, P], [info, path, 0, pixels, 0 - w * 3, null])
  call(libc, "free", [V, P], [pixels])
  call(libc, "free", [V, P], [info])
end
# Fewer pixels, then pulled up to the size of the window.
var small_tex = 0
fn draw_small(times) then
  var w = clamp(to_int(win_w * times), 16, win_w)
  var h = clamp(to_int(win_h * times), 16, win_h)
  var own = small_samples > 1 and MODERN == "classic"
  if own then
    own = small_target(w, h)
  end
  draw_scene(camera, 0, 0, w, h)
  if small_tex == 0 then
    small_tex = gen("glGenTextures")
  end
  unclip()
  begin_2d()
  gl_ii("glBindTexture", 3553, small_tex)
  copy_screen(small_tex, 32849, 0, 0, w, h)
  if own then
    HOME_FB = 0
    HOME_MANY = false
    SCREEN_FB = 0
    SCREEN_MANY = false
    gl_ii("glBindFramebuffer", 36160, 0)
    gl_ii("glBindTexture", 3553, small_tex)
  end
  tex_filter([9729, 9728][PIXEL_LOOK], [9729, 9728][PIXEL_LOOK])
  gl_i("glDisable", 3042)
  if LINES_MOST > 0 and not PIXEL_LOOK and h < win_h then
    enlarge(w, h)
    return 0
  end
  image_2d(small_tex, 0, ui_h, ui_w, 0 - ui_h, [1, 1, 1])
  gl_i("glEnable", 3042)
end
var LINES_MOST = 0
var small_samples = 0            # above 1: the window has no smooth edges of its own, the scene gets a target that has
var small_own = [0, 0, 0, 0, 0]  # framebuffer, colours, depth, width, height
fn small_target(w, h) then       # everything is drawn into it from now on. false when the card cannot do it
  var o = small_own
  if o[3] != w or o[4] != h then
    if o[0] == 0 then
      small_own = [gen("glGenFramebuffers"), gen("glGenTextures"), gen("glGenTextures"), w, h]
      o = small_own
    end
    o[3] = w
    o[4] = h
    if hdr_fb[0] == 0 then
      setup_finish()             # else the first copy of the picture would do it, in the middle of another program
    end
    gl_i("glActiveTexture", 33984)
    gl_ii("glBindFramebuffer", 36160, o[0])
    for q in [[1, 32856, 36064], [2, 33190, 36096]] then
      gl_ii("glBindTexture", 37120, o[q[0]])
      call(gl, "glTexImage2DMultisample", [V, I, I, I, I, I, I], [37120, small_samples, q[1], w, h, 1])
      call(gl, "glFramebufferTexture2D", [V, I, I, I, I, I], [36160, q[2], 37120, o[q[0]], 0])
    end
    if not whole_target() then
      small_samples = 0
      gl_ii("glBindFramebuffer", 36160, 0)
      return false
    end
  end
  gl_ii("glBindFramebuffer", 36160, o[0])
  HOME_FB = o[0]
  HOME_MANY = true
  SCREEN_FB = o[0]
  SCREEN_MANY = true
  return true
end
var enlarge_prog = 0
fn enlarge(w, h) then            # the small picture, bound already, over the whole window with clear edges
  if enlarge_prog == 0 then
    enlarge_prog = make_program(ROOT + "/shaders/bloom.vert", ROOT + "/shaders/enlarge.frag")
  end
  use_program(enlarge_prog)
  set3(uniform(enlarge_prog, "uSize"), w, h, 0.85)
  screen_quad()
  gl_i("glUseProgram", 0)
  gl_i("glEnable", 3042)
end
# A flat camera with Big Pixels: every pixel of the art becomes a square of whole pixels on the screen.
fn draw_rows() then
  var rows = clamp(to_int(camera.sz), 16, 4096)
  var k = clamp(to_int(win_h / rows), 1, 100)
  var h = to_int((win_h + k - 1) / k)
  var w = to_int((win_w + k - 1) / k)
  var p = camera.sy * camera.sx / rows
  camera.x = (floor(camera.x / p) + 0.5 * (w - to_int(w / 2) * 2)) * p
  camera.y = (floor(camera.y / p) + 0.5 * (h - to_int(h / 2) * 2)) * p
  FLAT_WIDER = h / (rows + 0.0)
  draw_scene(camera, 0, 0, w, h)
  FLAT_WIDER = 1.0
  if small_tex == 0 then
    small_tex = gen("glGenTextures")
  end
  unclip()
  begin_2d()
  gl_ii("glBindTexture", 3553, small_tex)
  copy_screen(small_tex, 32849, 0, 0, w, h)
  tex_filter(9728, 9728)
  gl_i("glDisable", 3042)
  var s = k * ui_h / (win_h + 0.0)
  image_2d(small_tex, 0, h * s, w * s, 0 - h * s, [1, 1, 1])
  gl_i("glEnable", 3042)
end
# ---- the project settings, see settings.arc ----
var GAME_SPEED = 1.0
var GRAVITY_TIMES = 1.0
var PHYSICS_RATE = 60
var MOUSE_X = 1.0
var MOUSE_Y = 1.0
var RENDER_SCALE = 1.0
var PIXEL_LOOK = 0
var F3_COSTS = 1
var MAX_FPS = 0
var TEST_SPEED = 1.0
var LONGEST_STEP = 0.05
var SHAKE_TIMES = 1.0
var SHAKE_FADE = 6.0
var P_PAUSES = 0
var F10_AGAIN = 0
var F12_PICTURE = 1
var M_MUTES = 0
var DEMO_SECS = 0
var LOOK_KEYS = 0
var MOUSE_SOFT = 0.0
var WHEEL_TIMES = 1.0
var EXTRA_JUMPS = 0
var LATE_JUMP = 0.12
var VIEW_SWING = 1.0
var CAM_BACK = 1.0
var OTHER_SIGHT = 1.0
var SPAWN_RATE = 1.0
var SPAWN_MOST = 1.0
var COUNTDOWN_RATE = 1.0
var SCORE_TIMES = 1.0
var GUN_RATE = 1.0
var HUD_ON = 1
var HUD_SIZE = 1.0
var HUD_SHADOW = 0.55
var HUD_STRONG = 1.0
var HUD_TINT = [1, 1, 1]
var BAR_BACK = [0, 0, 0]
var BAR_HIGH = 1.0
var SAY_SIZE = 1.0
var SAY_HIGH = 88
var SAY_BOX = 0
var CROSS_KIND = "none"
var CROSS_SIZE = 2.0
var CROSS_COLOR = [1, 1, 1]
var FPS_ON = 0
var CLOCK_ON = 0
var FACTS_AT = "top right"
var MARK_WORDS = ""
var TITLE_WORDS = ""
var TITLE_SECS = 3.0
var FADE_IN = 0.0
var FADE_COLOR = [0, 0, 0]
var GAME_WIRE = 0
var EARS_PLAYER = 0
var BOTTOM = 0
fn apply_project() then
  LONGEST_STEP = setting("longest_step")
  SHAKE_TIMES = setting("shake_times")
  SHAKE_FADE = setting("shake_fade")
  P_PAUSES = setting("p_pauses")
  F10_AGAIN = setting("f10_again")
  F12_PICTURE = setting("f12_picture")
  DEMO_SECS = setting("demo_minutes") * 60
  PLAYER_PACE = setting("player_pace")
  PLAYER_JUMP = setting("player_jump")
  EXTRA_JUMPS = setting("extra_jumps")
  LATE_JUMP = setting("late_jump")
  VIEW_SWING = setting("view_swing")
  CAM_BACK = setting("cam_back")
  GOD_MODE = setting("god_mode")
  HURT_PLAYER = setting("hurt_player")
  HEAL_TIMES = setting("heal_times")
  OTHER_PACE = setting("other_pace")
  OTHER_SIGHT = setting("other_sight")
  HURT_OTHERS = setting("hurt_others")
  SPAWN_RATE = setting("spawn_rate")
  SPAWN_MOST = setting("spawn_most")
  COUNTDOWN_RATE = setting("countdown_rate")
  SCORE_TIMES = setting("score_times")
  GUN_RATE = setting("gun_rate")
  HUD_ON = setting("hud_on")
  HUD_SIZE = setting("hud_size")
  HUD_SHADOW = setting("hud_shadow")
  HUD_STRONG = setting("hud_strong")
  HUD_TINT = setting("hud_tint")
  BAR_BACK = setting("bar_back")
  BAR_HIGH = setting("bar_high")
  SAY_SIZE = setting("say_size")
  SAY_HIGH = setting("say_high")
  SAY_BOX = setting("say_box")
  CROSS_KIND = setting("cross_kind")
  CROSS_SIZE = setting("cross_size")
  CROSS_COLOR = setting("cross_color")
  FPS_ON = setting("fps_on")
  CLOCK_ON = setting("clock_on")
  FACTS_AT = setting("facts_at")
  MARK_WORDS = setting("mark_words")
  TITLE_WORDS = setting("title_words")
  TITLE_SECS = setting("title_secs")
  FADE_IN = setting("fade_in")
  FADE_COLOR = setting("fade_color")
  BITS_SIZE = setting("bits_size")
  SHADOW_EVERY = setting("shadow_every")
  GAME_WIRE = setting("game_wire")
  TOP_SPIN = setting("top_spin")
  AIR_DRAG = setting("air_drag")
  WIND_X = setting("wind_x")
  WIND_Z = setting("wind_z")
  BLAST_TIMES = setting("blast_times")
  KICK_TIMES = setting("kick_times")
  PILE_FAST = setting("pile_fast")
  BODY_FAR = setting("body_far")
  BOTTOM = setting("bottom")
  EARS_PLAYER = setting("sound_ears") == "player"
  M_MUTES = setting("m_mutes")
  LOOK_KEYS = setting("look_keys")
  MOUSE_SOFT = setting("mouse_soft")
  WHEEL_TIMES = setting("wheel_times") * [1, -1][setting("wheel_flip")]
  WALK_KEYS = setting("walk_keys")
  ARROWS_WALK = setting("arrows_walk")
  RUN_STAYS = setting("run_stays")
  DUCK_STAYS = setting("duck_stays")
  ALWAYS_RUN = setting("always_run")
  KEY_RULES = WALK_KEYS != "wasd" or ARROWS_WALK or RUN_STAYS or DUCK_STAYS or ALWAYS_RUN
  GAME_SPEED = setting("game_speed") * TEST_SPEED
  GRAVITY_TIMES = setting("gravity_times")
  PHYSICS_RATE = setting("physics_rate")
  PHYSICS_ROUNDS = setting("physics_rounds")
  SLEEP_ON = setting("sleep_on")
  SLEEP_AFTER = setting("sleep_after")
  SLEEP_BELOW = setting("sleep_below")
  GRIP_TIMES = setting("grip_times")
  BOUNCE_TIMES = setting("bounce_times")
  TOP_SPEED = setting("top_speed")
  MOUSE_X = setting("mouse_times") * [1, -1][setting("mouse_flip_x")]
  MOUSE_Y = setting("mouse_times") * setting("mouse_high") * [1, -1][setting("mouse_flip")]
  RENDER_SCALE = setting("render_scale")
  PIXEL_LOOK = setting("pixel_look")
  LINES_MOST = setting("lines_most")
  F3_COSTS = setting("f3_costs")
  MAX_FPS = setting("max_fps")
  BITS_MAX = setting("bits_max")
  read_actions(setting("actions"))
  read_own_keys()
  PAD_ON = setting("pad_on")
  PAD_PLAYS = setting("pad_plays")
  PAD_DEAD = setting("pad_dead")
  PAD_LOOK = setting("pad_look")
  PAD_FLIP = setting("pad_flip")
  PAD_SHAKES = setting("pad_rumble")
  if not PAD_ON then
    close_pads()
  end
  apply_graphics()
  apply_sound()
end
# For a menu in the game: change_setting("volume_music", 0.5). It counts until the game ends.
fn change_setting(key, value) then
  var s = setting_named(key)
  if s.kind == "bool" then
    value = ["false", "true"][value == true or value == 1]
  elif s.kind == "number" or s.kind == "slider" then
    value = num(value)
  end
  s.now = checked(s, value)
  apply_project()
end
fn draw_game() then
  draw_extra = draw_bits
  wireframe = GAME_WIRE
  var keep = [camera.x, camera.y, camera.rz]
  var shake = (shake + quake) * SHAKE_TIMES
  if shake > 0.001 then
    camera.x = camera.x + random(-1, 1) * shake * 0.25
    camera.y = camera.y + random(-1, 1) * shake * 0.25
    camera.rz = camera.rz + random(-1, 1) * shake * 2
  end
  if is_flat(camera) and camera.sz > 1.5 then
    draw_rows()
  elif RENDER_SCALE < 1 or small_samples > 1 or (LINES_MOST > 0 and win_h > LINES_MOST) then
    draw_small([RENDER_SCALE, clamp(LINES_MOST / (win_h + 0.0), 0.2, RENDER_SCALE)][LINES_MOST > 0])
  else
    draw_scene(camera, 0, 0, win_w, win_h)
  end
  camera.x = keep[0]
  camera.y = keep[1]
  camera.rz = keep[2]
  prof_seen_at = perf_counter()
  unclip()
  begin_2d()
  for n in notes then
    if not HUD_ON then
      break
    end
    var kind = ""
    if len_of(n) > 5 then
      kind = n[5]
    end
    if kind == "shade" then
      ink(n[4], n[6])
      rect(0, 0, ui_w, ui_h)
      continue
    elif kind == "sprite" then       # of show_sprite, in flat_walk.arc
      var p = flat_pic(n[0])
      var h = n[3] / 100.0 * ui_h
      cell_2d(p, p.cells[cell_named(p, n[6])], n[1] / 100.0 * ui_w - h * 2, n[2] / 100.0 * ui_h - h / 2, h * 4, h, n[4])
      continue
    elif kind == "picture" then
      var h = n[3] / 100.0 * ui_h
      var w = n[6] / 100.0 * ui_h
      image_2d(picture_named(asset_file("textures", n[0])), n[1] / 100.0 * ui_w - w / 2, n[2] / 100.0 * ui_h - h / 2, w, h, n[4])
      continue
    end
    if len_of(n) > 6 then
      var x = n[1] / 100.0 * ui_w
      var y = n[2] / 100.0 * ui_h
      var w = n[6] / 100.0 * ui_w
      var h = n[3] / 100.0 * ui_h
      h = h * BAR_HIGH
      ink(BAR_BACK, 0.55 * HUD_STRONG)
      rect(x - 2, y - 2, w + 4, h + 4)
      ink(n[4], HUD_STRONG)
      rect(x, y, w * n[7], h)
      continue
    elif kind == "dot" or kind == "cross" or kind == "circle" then
      draw_mark(kind, n[3] / 200.0 * ui_h, n[4])
      continue
    end
    var k = n[3] / 100.0 * ui_h / note_font.size * HUD_SIZE
    if kind == "box" then
      var bw = text_width(note_font, n[0]) * k + n[3] / 60.0 * ui_h
      ink([0, 0, 0], 0.7)
      rect((ui_w - bw) / 2, n[2] / 100.0 * ui_h - n[3] / 72.0 * ui_h * HUD_SIZE, bw, n[3] / 52.0 * ui_h * HUD_SIZE)
      continue
    end
    push()
    translate(n[1] / 100.0 * ui_w, n[2] / 100.0 * ui_h, 0)
    scale(k, k, 1)
    var w = text_width(note_font, n[0])
    if kind == "left" then
      w = 0
    elif kind == "right" then
      w = w * 2
    end
    ink([0, 0, 0], HUD_SHADOW * HUD_STRONG)
    text(note_font, n[0], -w / 2 + 2, 2)
    ink([n[4][0] * HUD_TINT[0], n[4][1] * HUD_TINT[1], n[4][2] * HUD_TINT[2]], HUD_STRONG)
    text(note_font, n[0], -w / 2, 0)
    pop()
  end
  if HUD_ON then
    draw_edges()
  end
  draw_screens()
  if want_picture then
    save_png()
  end
end
fn draw_mark(kind, r, c) then       # the mark in the middle of the picture
  var x = ui_w / 2.0
  var y = ui_h / 2.0
  ink(c, 0.9)
  if kind == "cross" then
    rect(x - r, y - 1, r * 2, 2)
    rect(x - 1, y - r, 2, r * 2)
    return 0
  end
  if kind == "circle" then
    call(gl, "glLineWidth", SIG_F, [2.0])
    begin_shape(2)
  else
    begin_shape(9)
    r = r * 0.4
  end
  for i in range(0, 32) then
    vertex(x + cos(i * PI / 16) * r, y + sin(i * PI / 16) * r, 0)
  end
  end_shape()
end

fn guarded(what, value) then
  if dbg_on then
    var went = dbg_run(what, value)
    if went >= 0 then
      return went
    end                            # not the fault of a script: once more, and Arc itself says where
  end
  if what == "scene" then
    open_scene(value)
  elif what == "draw" then
    draw_game()
  else
    step_game(value)
  end
  return 1
end
fn run_game(name) then
  load_settings(PROJECT + "/project.txt", 1)
  load_file_marks()
  prefab_texts = []
  WIN_MSAA = to_int(setting("msaa"))
  small_samples = 0
  if setting("lines_most") > 0 then      # the window only gets the finished picture: smoothing it again would cost a millisecond on fine screens
    small_samples = WIN_MSAA
    WIN_MSAA = 0
  end
  WIN_VSYNC = setting("vsync")
  WIN_FLAGS = 32 * setting("win_resize") + 16 * setting("win_plain") + 32768 * setting("win_top")
  win_w = clamp(setting("win_width"), 160, 16000)
  win_h = clamp(setting("win_height"), 120, 16000)
  remote = getenv("GAME_SHARE") != ""
  if remote then
    open_share(getenv("GAME_SHARE"))
    win_w = SHARE_W
    win_h = SHARE_H
  end
  var parts = split_string(PROJECT, "/")
  var title = setting("title")
  if title == "" then
    title = parts[len_of(parts) - 1]
  end
  is_full = setting("win_full") and not remote
  open_window(title, is_full)
  if setting("win_max") and not is_full then
    call(sdl, "SDL_MaximizeWindow", [V, P], [window])
  end
  if setting("win_alpha") < 1 then
    call(sdl, "SDL_SetWindowOpacity", [I, P, F], [window, setting("win_alpha")])
  end
  if setting("win_awake") then
    call(sdl, "SDL_DisableScreenSaver", [V], [])
  else
    call(sdl, "SDL_EnableScreenSaver", [V], [])
  end
  if setting("win_min_width") > 0 or setting("win_min_height") > 0 then
    call(sdl, "SDL_SetWindowMinimumSize", [V, P, I, I], [window, clamp(setting("win_min_width"), 1, 16000), clamp(setting("win_min_height"), 1, 16000)])
  end
  if setting("hide_mouse") then
    call(sdl, "SDL_ShowCursor", [I, I], [0])
  end
  profiling = setting("costs_open")
  if remote then
    fit_share()
    muted = getenv("TEST_MUTE") == "true"
    TEST_SPEED = to_float(getenv("TEST_SPEED"))
  end
  setup_scene_drawing()
  note_font = make_font(font_path(setting("hud_font")), 48)
  ui_live = true
  open_sound()
  apply_project()
  language = load_text("language", "")
  read_languages()
  typing(false)
  if not guarded("scene", name) then
    return 0
  end
  if remote then
    loop_last = perf_counter()
    run_inside_editor(false)
  else
    loop_last = perf_counter()
    run_window(false)
  end
  call(sdl, "SDL_Quit", [V], [])
end
# The editor says how big the picture should be.
fn fit_share() then
  win_w = clamp(share_get(0), 64, SHARE_W)
  win_h = clamp(share_get(4), 64, SHARE_H)
  ui_w = win_w
  ui_h = win_h
end
fn who_hears() then
  if EARS_PLAYER then
    var t = find("Player")
    if t != null then
      return t
    end
  end
  return camera
end
# The Mixer panel and the running game: 4032 counts changes of mixer.txt, 4036 the meters are looked at, 4040 which groups are on solo,
# 4044 the snapshot that is on, from 4048 on the meters: four groups in one number, 0 to 100 each.
var mixer_seen = 0
fn talk_to_mixer() then
  mix_meters = share_get(4036) > 0       # the panel sets it anew as long as it is shown
  if mix_meters then
    share_set(4036, share_get(4036) - 1)
  end
  if share_get(4032) != mixer_seen then
    mixer_seen = share_get(4032)
    mix_load()
    var bits = share_get(4040)
    for g in mix_groups then
      g.solo = bits - to_int(bits / 2) * 2
      bits = to_int(bits / 2)
    end
    if mix_total() then
      mix_apply()
    end
  end
  if mix_meters then
    mix_busy = true
    var spot = 0
    for m in mix_moods then
      spot = spot + 1
      if m.name == mix_mood then
        share_set(4044, spot)
      end
    end
    if mix_mood == "Normal" then
      share_set(4044, 0)
    end
    for i in range(0, 12) then
      var word = 0
      for k in [3, 2, 1, 0] then
        word = word * 256
        if i * 4 + k < len_of(mix_groups) then
          word = word + to_int(clamp(mix_groups[i * 4 + k].level, 0, 1) * 100)
        end
      end
      share_set(4048 + i * 4, word)
    end
  end
end
var loop_last = 0.0              # when this picture began
var loop_steps = 0
var loop_count = 0               # pictures so far
# one: play only one picture, while an area is loaded, see area_pause()
fn run_inside_editor(one) then
  var editor = "/proc/" + getenv("EDITOR_PID")
  while not quit then
    var dt = clamp(perf_counter() - loop_last, 0.0005, LONGEST_STEP)
    loop_last = perf_counter()
    var paused = share_get(8)
    if share_get(12) != loop_steps then       # the step button: one picture at a time
      loop_steps = share_get(12)
      paused = 0
      dt = 1 / 60.0
    end
    fit_share()
    prof_begin()
    talk_to_mixer()
    if paused then
      prof_on = false
      sleep(15)
    else
      read_events()
      if not guarded("step", dt) then
        return 0
      end
    end
    prof_mark(1)
    if not guarded("draw", 0) then
      return 0
    end
    prof_mark(2)
    # no waiting picture is overwritten: two take turns
    call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, win_w, win_h, 32993, 5121, picture_slot(loop_count + 1)])
    prof_mark(3)
    share_set(36, win_w)
    share_set(40, win_h)
    hold_back(loop_last)
    loop_count = loop_count + 1
    share_set(32, loop_count)
    var waited = 0
    while share_get(52) < loop_count and waited < 40 then
      sleep(1)
      waited = waited + 1
    end
    if waited >= 40 and access(editor, 0) != 0 then     # the editor is gone
      quit = true
    end
    prof_tell()
    if one then
      return 1
    end
  end
  return 1
end
# Waits when there would be more pictures per second than the project wants.
fn hold_back(from) then
  var most = MAX_FPS
  if not focused and setting("away_fps") > 0 and not remote then
    most = setting("away_fps")
  end
  if most > 0 then
    var left = 1.0 / most - (perf_counter() - from)
    if left > 0.001 then
      sleep(to_int(left * 1000))
    end
  end
end
var asked_at = -10.0
fn run_window(one) then
  # TEST_FRAMES=100 TEST_SHOT=x.ppm runs without a clock, saves a picture and stops
  var test = getenv("TEST_FRAMES")
  var skip = getenv("TEST_FAST") != ""      # only every 20th picture, for robots that play a whole game
  while not quit then
    read_events()
    if was_hit(fresh, "esc") and setting("esc_quits") and not ui_wants_esc() then
      if setting("quit_asks") and perf_counter() - asked_at > 3 then
        asked_at = perf_counter()
        say("Press Esc again to leave.", 3)
      else
        quit = true
      end
    end
    if key_hit("f11") and setting("f11_full") then
      is_full = not is_full
      call(sdl, "SDL_SetWindowFullscreen", [I, P, I], [window, is_full * 4097])
    end
    var now = perf_counter()
    var dt = clamp(now - loop_last, 0.0005, LONGEST_STEP)
    loop_last = now
    if test != "" then
      dt = 1 / 60.0
    end
    if test == "" and not focused then
      if setting("quiet_away") and VOL_ALL > 0 then
        VOL_ALL = 0.0
        master_volume(loud_now)
      end
      if setting("pause_away") then
        sleep(50)
        draw_game()
        show_frame()
        continue
      end
    elif setting("quiet_away") and VOL_ALL == 0 then
      apply_sound()
    end
    if not guarded("step", dt) then
      return 0
    end
    loop_count = loop_count + 1
    if skip == 0 or loop_count - to_int(loop_count / 20) * 20 == 0 then
      if not guarded("draw", 0) then
        return 0
      end
    end
    if test != "" then
      if loop_count >= to_int(test) then
        screenshot(getenv("TEST_SHOT"))
        quit = true
      end
    end
    show_frame()
    if test == "" then
      hold_back(loop_last)
    end
    if one then
      return 1
    end
  end
  return 1
end
