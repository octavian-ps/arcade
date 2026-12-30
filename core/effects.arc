# Particle effects, made in the Particles panel: files effects/NAME.fx with one or more layers.
# The graphics card works every particle out by itself (shaders/particles.vert), so thousands of them cost almost nothing here.
# Whoever imports this has it already, see scene.arc.

# ---- what a layer consists of: name, card, words, kind, usual value, choices or limits, help ----
var FX_SHAPES = ["point", "ball", "cone", "box", "ring"]
var FX_PICTURES = ["dot", "smoke", "flame", "spark", "star", "ring", "snowflake", "drop", "leaf", "square", "bubble", "own"]
var FX_TOUCH = ["nothing", "bounce", "stay", "vanish"]
var FX_PROPS = [
  ["rate", "Birth", "Per Second", "number", 30.0, null, "How many are born every second."],
  ["burst", "Birth", "At Once", "number", 0.0, null, "How many are born together at the beginning. With Again and Again on, once every round."],
  ["life", "Birth", "Seconds of Life", "number", 1.5, null, "How long one of them lives."],
  ["life_vary", "Birth", "Vary", "slider", 0.3, [0, 1], "0: all live equally long. 1: some vanish at once."],
  ["loop", "Birth", "Again and Again", "bool", true, null, "Off: the layer sends out particles once and ends."],
  ["time", "Birth", "Seconds Long", "number", 2.0, null, "How long it sends them out, or the length of one round."],
  ["delay", "Birth", "Waits", "number", 0.0, null, "Seconds until this layer begins."],
  ["shape", "Place", "Born In", "choice", "cone", FX_SHAPES, "Where they are born and which way they fly: point and ball to all sides, cone and box upwards, ring outwards."],
  ["area", "Place", "Size", "vector", [0.3, 0.3, 0.3], null, "Ball, cone and ring: X is the radius, a ring is Y thick. Box: its three sides."],
  ["angle", "Place", "Opening", "slider", 20.0, [0, 89], "How wide a cone is, in degrees."],
  ["follow", "Place", "Moves Along", "bool", false, null, "On: the particles stick to the object. Off: a moving object leaves a trail."],
  ["speed", "Motion", "Speed", "number", 2.0, null, "Metres per second at birth."],
  ["speed_vary", "Motion", "Vary", "slider", 0.3, [0, 1], "How much slower some of them are."],
  ["speeds", "Motion", "Over Life", "curve", [[0.0, 1.0], [1.0, 1.0]], null, "How fast they are from birth to the end."],
  ["gravity", "Motion", "Gravity", "number", 0.0, null, "1 falls like everything else, below 0 rises."],
  ["push", "Motion", "Wind", "vector", [0.0, 0.0, 0.0], null, "Carries all of them along, metres per second."],
  ["drag", "Motion", "Air Resistance", "slider", 0.0, [0, 10], "Slows them down."],
  ["swirl", "Motion", "Turbulence", "slider", 0.0, [0, 20], "Whirls them around."],
  ["swirl_size", "Motion", "Whirl Size", "slider", 1.0, [0.1, 10], "Metres from one whirl to the next."],
  ["orbit", "Motion", "Circles", "number", 0.0, null, "Degrees per second around the middle."],
  ["pull", "Motion", "Pull to Middle", "number", 0.0, null, "Draws them in. Below 0 pushes them away."],
  ["touch", "Collision", "When It Hits", "choice", "nothing", FX_TOUCH, "Objects with a collider and terrains are solid for them. Not only looks: rain stops at a roof."],
  ["bounce", "Collision", "Bounce", "slider", 0.5, [0, 1], "How much speed is left after a hit."],
  ["picture", "Look", "Picture", "choice", "dot", FX_PICTURES, "What one of them looks like."],
  ["own", "Look", "Own Picture", "texture", "", null, "A file from the folder Textures, for the picture Own."],
  ["columns", "Look", "Columns", "number", 1.0, null, "For a picture with many small ones side by side, like a film."],
  ["rows", "Look", "Rows", "number", 1.0, null, "And below each other."],
  ["random_cell", "Look", "Any of Them", "bool", false, null, "On: everyone gets one of the small pictures. Off: they play one after the other."],
  ["size", "Look", "Size", "number", 0.3, null, "Metres."],
  ["size_vary", "Look", "Vary", "slider", 0.3, [0, 1], "How much smaller some of them are."],
  ["sizes", "Look", "Over Life", "curve", [[0.0, 1.0], [1.0, 1.0]], null, "How large they are from birth to the end."],
  ["stretch", "Look", "Stretch", "slider", 0.0, [0, 5], "Makes them long in the direction they fly."],
  ["flat", "Look", "Lies Flat", "bool", false, null, "On the ground instead of facing the camera. For rings and shock waves."],
  ["turned", "Look", "Turned", "slider", 0.0, [0, 1], "1: everyone begins at another angle."],
  ["spin", "Look", "Spin", "number", 0.0, null, "Degrees per second."],
  ["colors", "Color", "Over Life", "colors", [[0.0, [1.0, 0.8, 0.4]], [1.0, [1.0, 0.25, 0.05]]], null, "Click into the bar to add a colour, drag it, right click removes it."],
  ["clear", "Color", "Opacity", "curve", [[0.0, 0.0], [0.15, 1.0], [0.6, 0.8], [1.0, 0.0]], null, "How well they are seen from birth to the end."],
  ["shine", "Color", "Shines", "bool", true, null, "On: adds light, for fire and magic. Off: covers what is behind, for smoke and leaves."],
  ["strong", "Color", "Strength", "slider", 1.0, [0, 4], "How bright."],
  ["strength", "Color", "Opacity Times", "slider", 1.0, [0, 1], "All of it more transparent."],
  ["tone_vary", "Color", "Vary", "slider", 0.0, [0, 1], "How much darker some of them are."],
  ["lit", "Color", "Takes Light", "slider", 0.0, [0, 1], "1: dark at night like everything else. For smoke, dust and leaves."]
]
var FX_MOST = 4000               # shortcut: particles of one layer at a time, more would need no longer one square for each

class FxLayer
  var name = "Layer"
  var on = 1
  var v = []                     # its values in the order of FX_PROPS
  var ready = null               # the same as numbers for the shader
  var stale = true
  var count = 0
  var longest = 1.0              # seconds the last particle is seen after the start, for layers that end
  var ends = 1
  var own = 0
end
class Fx
  var name = ""
  var layers = []
  var version = 0
end
# One effect that is playing.
class FxRun
  var fx = null
  var of = null                  # the thing it belongs to
  var id = 0
  var x = 0.0
  var y = 0.0
  var z = 0.0
  var turn = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
  var clock = 0.0
  var stop = 1000000.0           # when it was told to end
  var speed = 1.0
  var size = 1.0
  var tint = [1.0, 1.0, 1.0]
  var seed = 0.0
  var path = []                  # the last places, newest first
  var grid = 0.0
  var moved = 0
  var solid = null               # what is solid around it
  var solid_at = -10.0
  var solids = 0
  var land = null
  var done = false
end
var fx_runs = []
var fx_files = []                # [name, Fx]

fn fx_at(name) then
  for i in range(0, len_of(FX_PROPS)) then
    if FX_PROPS[i][0] == name then
      return i
    end
  end
  RuntimeError("An effect has no value named " + name)
end
fn fx_get(l, name) then
  return l.v[fx_at(name)]
end
fn fx_put(l, name, value) then
  l.v[fx_at(name)] = value
  l.stale = true
end
fn fx_copy(v) then               # lists would be shared otherwise
  if not is_a_list(v) then
    return v
  end
  var out = []
  for x in v then
    append_list(out, fx_copy(x))
  end
  return out
end
fn is_a_list(v) then
  return typeof(v) == "list"
end
fn fresh_layer(name) then
  var l = FxLayer()
  l.name = name
  for p in FX_PROPS then
    append_list(l.v, fx_copy(p[4]))
  end
  return l
end

# ---- the file: what differs from the usual values ----
fn fx_words(kind, v) then
  if kind == "bool" then
    return ["no", "yes"][v == true]
  elif kind == "number" or kind == "slider" then
    return num(v)
  elif kind == "vector" then
    return num(v[0]) + " " + num(v[1]) + " " + num(v[2])
  elif kind == "curve" or kind == "colors" then
    var out = []
    for k in v then
      append_list(out, num(k[0]))
      if kind == "curve" then
        append_list(out, num(k[1]))
      else
        for i in [0, 1, 2] then
          append_list(out, num(k[1][i]))
        end
      end
    end
    return join(out, " ")
  end
  return v
end
fn fx_value(kind, words, usual) then
  if kind == "bool" then
    return words == "yes"
  elif kind == "number" or kind == "slider" then
    return to_float(words)
  elif kind == "choice" or kind == "texture" then
    return words
  end
  var n = []
  for w in split_string(words, " ") then
    append_list(n, to_float(w))
  end
  if kind == "vector" then
    if len_of(n) != 3 then
      return usual
    end
    return n
  end
  var each = [2, 4][kind == "colors"]
  var out = []
  for i in range(0, to_int(len_of(n) / each)) then
    var k = i * each
    if kind == "curve" then
      append_list(out, [n[k], n[k + 1]])
    else
      append_list(out, [n[k], [n[k + 1], n[k + 2], n[k + 3]]])
    end
  end
  if len_of(out) < 2 then
    return usual
  end
  return out
end
fn fx_text(f) then
  var out = ["arcade-effect\t1"]
  for l in f.layers then
    append_list(out, "layer\t" + l.name + "\t" + to_string(0 + l.on))
    for i in range(0, len_of(FX_PROPS)) then
      var p = FX_PROPS[i]
      var now = fx_words(p[3], l.v[i])
      if now != fx_words(p[3], p[4]) then
        append_list(out, p[0] + "\t" + now)
      end
    end
  end
  return join(out, "\n") + "\n"
end
fn fx_from(name, text) then
  var f = Fx()
  f.name = name
  var l = null
  for line in split_string(text, "\n") then
    var w = split_string(line, "\t")
    if w[0] == "layer" and len_of(w) > 2 then
      l = fresh_layer(w[1])
      l.on = 0 + (w[2] != "0")
      append_list(f.layers, l)
    elif l != null and len_of(w) > 1 then
      for i in range(0, len_of(FX_PROPS)) then
        if FX_PROPS[i][0] == w[0] then
          l.v[i] = fx_value(FX_PROPS[i][3], w[1], fx_copy(FX_PROPS[i][4]))
        end
      end
    end
  end
  return f
end
# The project's own come first, then those of add-ons, then the ready ones of the engine.
fn fx_path(name) then
  var path = asset_file("effects", name + ".fx")
  if exists(path) then
    return path
  end
  return ROOT + "/core/effects/" + name + ".fx"
end
fn fx_named(name) then           # null when there is none
  for f in fx_files then
    if f[0] == name then
      return f[1]
    end
  end
  var f = null
  if name != "" and exists(fx_path(name)) then
    f = fx_from(name, read_text(fx_path(name)))
  end
  append_list(fx_files, [name, f])
  return f
end

# ---- numbers for the shader ----
fn curve_at(keys, x) then        # a smooth line through the points
  var n = len_of(keys)
  if x <= keys[0][0] then
    return keys[0][1]
  end
  for i in range(1, n) then
    if x <= keys[i][0] then
      var a = keys[i - 1]
      var b = keys[i]
      var long = clamp(b[0] - a[0], 0.0001, 1)
      var before = keys[clamp(i - 2, 0, n)]
      var after = keys[clamp(i + 1, 0, n - 1)]
      var ma = (b[1] - before[1]) / clamp(b[0] - before[0], 0.0001, 1) * long
      var mb = (after[1] - a[1]) / clamp(after[0] - a[0], 0.0001, 1) * long
      if (b[1] - a[1]) * (a[1] - before[1]) <= 0 then     # no swinging over at the highest and lowest points
        ma = 0.0
      end
      if (after[1] - b[1]) * (b[1] - a[1]) <= 0 then
        mb = 0.0
      end
      var t = (x - a[0]) / long
      return (2 * t ^ 3 - 3 * t * t + 1) * a[1] + (t ^ 3 - 2 * t * t + t) * ma + (3 * t * t - 2 * t ^ 3) * b[1] + (t ^ 3 - t * t) * mb
    end
  end
  return keys[n - 1][1]
end
fn colors_at(keys, x) then
  if x <= keys[0][0] then
    return keys[0][1]
  end
  for i in range(1, len_of(keys)) then
    if x <= keys[i][0] then
      var a = keys[i - 1]
      var t = (x - a[0]) / clamp(keys[i][0] - a[0], 0.0001, 1)
      return [a[1][0] + (keys[i][1][0] - a[1][0]) * t, a[1][1] + (keys[i][1][1] - a[1][1]) * t, a[1][2] + (keys[i][1][2] - a[1][2]) * t]
    end
  end
  return keys[len_of(keys) - 1][1]
end
fn put_thousandths(buf, from, list) then
  for i in range(0, len_of(list)) then
    put_int(offset(buf, (from + i) * 4), to_int(round_to(clamp(list[i], -2000000, 2000000) * 1000, 1)))
  end
end
fn fx_ready(l) then
  var g = l.v                                # shortcut: the numbers are places in FX_PROPS, core/check_worlds.arc watches over their order
  var rate = clamp(g[0], 0, 100000)
  var life = clamp(g[2], 0.02, 1000)
  var burst = to_int(clamp(g[1], 0, FX_MOST))
  var round_ = clamp(g[5], 0.05, 100000)
  var waves = 1
  if g[4] == true then
    waves = clamp(to_int(life / round_) + 1, 1, 8)
  end
  burst = to_int(clamp(burst, 0, FX_MOST / waves))
  var steady = to_int(rate * life) + (rate > 0)
  if g[4] != true then                       # those that are born once at all
    steady = to_int(clamp(steady, 0, to_int(rate * round_) + 1))
  end
  steady = to_int(clamp(steady, 0, FX_MOST - burst * waves))
  if steady > 0 and steady < rate * life and g[4] == true then      # too many: fewer per second, but as long as they should
    rate = steady / life
  end
  l.count = steady + burst * waves
  l.ends = g[4] != true
  l.longest = g[6] + round_ * (rate > 0) + life
  l.own = 0
  if g[23] == "own" and g[24] != "" then
    l.own = picture_named(asset_file("textures", g[24]))
  end
  if l.ready == null then
    l.ready = alloc(44 * 16)
  end
  var a = g[8]
  var p = g[15]
  put_thousandths(l.ready, 0, [index_in(FX_SHAPES, g[7]), a[0], a[1], a[2], g[9], clamp(rate, 0.001, 100000), burst, g[6], round_, 0 + (g[4] == true), life, g[3], g[11], g[12], g[14], g[16], p[0], p[1], p[2], g[17], g[18], g[19], g[20], 0 + (g[10] == true)])
  put_thousandths(l.ready, 24, [index_in(FX_TOUCH, g[21]), g[22], index_in(FX_PICTURES, g[23]), g[31], g[28], g[29], g[34], g[33], 0 + (g[37] == true), g[38], g[41], 0 + (g[32] == true), clamp(g[25], 1, 64), clamp(g[26], 1, 64), g[40], 0 + (g[27] == true), steady, clamp(burst, 1, FX_MOST), waves, g[39], life / 40, life, len_of(l.name) + burst, 0])
  for i in range(0, 16) then
    var x = i / 15.0
    var c = colors_at(g[35], x)
    put_thousandths(l.ready, 48 + i * 4, [c[0], c[1], c[2], curve_at(g[36], x)])
    put_thousandths(l.ready, 112 + i * 4, [curve_at(g[30], x), curve_at(g[13], x), 0, 0])
  end
  l.stale = false
end
# ---- playing ----
fn fx_start(name, x, y, z) then
  var f = fx_named(name)
  if f == null then
    return null
  end
  var r = FxRun()
  r.fx = f
  r.x = x + 0.0
  r.y = y + 0.0
  r.z = z + 0.0
  r.seed = to_int(between(0, 900)) + 0.0
  append_list(fx_runs, r)
  return r
end
fn fx_again(r) then
  r.clock = 0.0
  r.stop = 1000000.0
  r.path = []
  r.done = false
  r.seed = to_int(between(0, 900)) + 0.0
end
fn fx_move(r, dt) then
  r.clock = r.clock + dt * r.speed
  var t = r.of
  if t != null then
    r.x = t.x
    r.y = t.y
    r.z = t.z
    r.turn = axes(t.rx, t.ry, t.rz)
  end
  # the last places, a sixteenth of the longest life apart
  var step = 0.02
  var last = 0.0
  var endless = false
  for l in r.fx.layers then
    if l.stale then
      fx_ready(l)
    end
    if l.on then
      step = clamp(step, l.v[2] / 15.0, 1000)
      last = clamp(last, l.longest, 100000)
      endless = endless or not l.ends
    end
  end
  if len_of(r.path) == 0 then
    for i in range(0, 16) then
      append_list(r.path, [r.x, r.y, r.z])
    end
    r.grid = r.clock
    r.moved = 0
  elif r.clock - r.grid >= step then
    var here = [r.x, r.y, r.z]
    var was = r.path[0]
    if abs(here[0] - was[0]) + abs(here[1] - was[1]) + abs(here[2] - was[2]) > 0.002 then
      r.moved = 16
    elif r.moved > 0 then
      r.moved = r.moved - 1
    end
    var path = [here]
    for i in range(0, 15) then
      append_list(path, r.path[i])
    end
    r.path = path
    r.grid = r.clock
  end
  r.done = (not endless and r.clock > last) or r.clock > r.stop + step * 15 + 0.05
end
fn fx_free(r) then
  if r.solid != null then
    call(libc, "free", [V, P], [r.solid])
    r.solid = null
    r.solid_at = -10.0
  end
end
fn clear_fx() then
  for r in fx_runs then
    fx_free(r)
  end
  fx_runs = []
end
fn move_fx(dt) then              # once per picture, in the game
  var left = []
  for r in fx_runs then
    fx_move(r, dt)
    var gone = r.done
    if r.of != null then
      gone = r.of.gone or not r.of.on
      if r.of.gone and not r.done and r.stop > 999999 then      # what was already sent out may finish
        r.of = null
        r.stop = r.clock
        gone = false
      end
    end
    if not gone then
      append_list(left, r)
    else
      fx_free(r)
    end
  end
  fx_runs = left
end

# ---- what is solid ----
var FX_BOXES = 12                # shortcut: only the nearest solid things count, the shader looks at each of them 40 times
fn fx_solids(r) then
  var near = []
  r.land = null
  for t in with_parts() then
    if t.on and t != r.of then
      for p in t.parts then
        if p.on and ends_with(p.kind, "_collider") then
          if val_of(p, "trigger", "false") == "true" then
            continue
          end
          if p.kind == "terrain_collider" then
            r.land = t
          else
            measure(t)
            var far = clamp(abs(t.x - r.x) - t.hx, 0, 100000) + clamp(abs(t.y - r.y) - t.hy, 0, 100000) + clamp(abs(t.z - r.z) - t.hz, 0, 100000)
            if p.kind == "ground_collider" then
              far = 0.0
            end
            var i = len_of(near)
            append_list(near, [far, t, p])
            while i > 0 then
              if near[i - 1][0] <= far then
                break
              end
              near[i] = near[i - 1]
              i = i - 1
            end
            near[i] = [far, t, p]
            if len_of(near) > FX_BOXES then
              pop_list(near)
            end
          end
        end
      end
    end
  end
  if r.solid == null then
    r.solid = alloc(48 * 16)
  end
  r.solids = 0
  for n in near then
    var t = n[1]
    var kind = n[2].kind
    var m = axes(t.rx, t.ry, t.rz)
    var c = text_three(val_of(n[2], "center", "0,0,0"))
    var s = text_three(val_of(n[2], "size", "1,1,1"))
    var half = [t.sx * s[0] / 2, t.sy * s[1] / 2, t.sz * s[2] / 2]
    var rad = to_float(val_of(n[2], "radius", "0.5"))
    var round_ = kind == "ball_collider"
    if round_ then
      half = [t.sx * rad, t.sx * rad, t.sx * rad]
    elif kind == "capsule_collider" or kind == "drum_collider" or kind == "cone_collider" then     # shortcut: as a box a little inside their skin
      half = [t.sx * rad * 0.88, t.sy * to_float(val_of(n[2], "height", "1")) / 2, t.sz * rad * 0.88]
    elif kind == "ground_collider" then
      half = [900.0, 500.0, 900.0]
      m = [[1.0, 0.0, 0.0], [0.0, 1.0, 0.0], [0.0, 0.0, 1.0]]
      c = [0.0, c[1], 0.0]
    elif kind == "mesh_collider" and t.shape == "ball" then
      round_ = true
    end
    var x = t.x + m[0][0] * c[0] * t.sx + m[1][0] * c[1] * t.sy + m[2][0] * c[2] * t.sz
    var y = t.y + m[0][1] * c[0] * t.sx + m[1][1] * c[1] * t.sy + m[2][1] * c[2] * t.sz
    var z = t.z + m[0][2] * c[0] * t.sx + m[1][2] * c[1] * t.sy + m[2][2] * c[2] * t.sz
    if kind == "ground_collider" then
      y = y - 500
    end
    put_thousandths(r.solid, r.solids * 16, [x, y, z, 0 + round_, clamp(abs(half[0]), 0.01, 1000), clamp(abs(half[1]), 0.01, 1000), clamp(abs(half[2]), 0.01, 1000), 0, m[0][0], m[0][1], m[0][2], 0, m[1][0], m[1][1], m[1][2], 0])
    r.solids = r.solids + 1
  end
end

# ---- drawing ----
var fx_prog = 0
var fx_u = []
var fx_deep = 0
var fx_square = 0
var fx_path_buf = alloc(17 * 16)
var FX_NAMES = ["uP", "uPath", "uBox", "uClock", "uTrack", "uSide", "uTop", "uFront", "uEye", "uTint", "uLight", "uAir", "uSizes", "uLandPos", "uLandSize", "uCells", "uView"]
var fx_drawn = 0                 # particles in the last picture
fn setup_fx() then
  var was = prog_now
  fx_prog = make_program(ROOT + "/shaders/particles.vert", ROOT + "/shaders/particles.frag")
  use_program(fx_prog)
  for n in FX_NAMES then
    append_list(fx_u, uniform(fx_prog, n))
  end
  gl_ii("glUniform1i", uniform(fx_prog, "uOwn"), 0)
  gl_ii("glUniform1i", uniform(fx_prog, "uDeep"), 18)
  fx_deep = gen("glGenTextures")
  gl_ii("glUniform1i", uniform(fx_prog, "uHeights"), 15)
  gl_ii("glUniform1i", uniform(fx_prog, "uPaint"), 16)
  gl_ii("glUniform1i", uniform(fx_prog, "uPlants"), 17)
  fx_square = [gen("glGenVertexArrays"), 0]
  gl_i("glBindVertexArray", fx_square[0])
  fx_square[1] = gen("glGenBuffers")
  gl_ii("glBindBuffer", 34962, fx_square[1])
  var buf = alloc(4 * 8)
  var c = [-1, -1, 1, -1, 1, 1, -1, 1]
  for i in range(0, 8) then
    put_int(offset(buf, i * 4), c[i])
  end
  call(gl, "glBufferData", [V, I, I, P, I], [34962, 32, buf, 35044])
  call(gl, "glVertexPointer", [V, I, I, I, I], [2, 5124, 8, 0])
  gl_i("glEnableClientState", 32884)
  gl_i("glBindVertexArray", 0)
  gl_ii("glBindBuffer", 34962, 0)
  call(libc, "free", [V, P], [buf])
  use_program(was)
end
fn draw_fx(cam, vx, vy, vw, vh) then
  fx_drawn = 0
  if len_of(fx_runs) == 0 then
    return 0
  end
  if fx_prog == 0 then
    setup_fx()
  end
  use_program(fx_prog)
  bind_texture(18, fx_deep)              # how far away everything is that was drawn so far
  copy_screen(fx_deep, 33190, vx, vy, vw, vh)
  tex_filter(9728, 9728)
  call(gl, "glTexParameteri", [V, I, I, I], [3553, 34892, 0])
  set3(fx_u[16], vx, vy, hdr_now != null)
  set3(fx_u[8], cam.x, cam.y, cam.z)
  set3(fx_u[11], world.fog * FOG_TIMES, FOG_FROM, setting("fog_most"))
  var day = clamp(world.sun * SUN_TIMES * 0.55, 0, 1.2)
  var amb = world.ambient * AMBIENT_TIMES
  set3(fx_u[10], clamp((world.r ^ 2.2 * amb + day) ^ 0.4545, 0, 1.2), clamp((world.g ^ 2.2 * amb + day * 0.94) ^ 0.4545, 0, 1.2), clamp((world.b ^ 2.2 * amb + day * 0.85) ^ 0.4545, 0, 1.2))
  gl_i("glEnable", 3042)
  gl_i("glDepthMask", 0)
  gl_i("glActiveTexture", 33984)
  gl_i("glBindVertexArray", fx_square[0])
  # the farthest first
  var order = []
  for r in fx_runs then
    if flat_leaves(r) then
      continue
    end
    var far = (r.x - cam.x) ^ 2 + (r.y - cam.y) ^ 2 + (r.z - cam.z) ^ 2
    var i = len_of(order)
    append_list(order, [far, r])
    while i > 0 then
      if order[i - 1][0] >= far then
        break
      end
      order[i] = order[i - 1]
      i = i - 1
    end
    order[i] = [far, r]
  end
  for o in order then
    draw_run(o[1])
  end
  gl_i("glBindVertexArray", 0)
  gl_i("glDepthMask", 1)
  gl_i("glDisable", 3042)
  use_program(scene_prog)
end
fn draw_run(r) then
  if r.done or len_of(r.path) == 0 then
    return 0
  end
  put_thousandths(fx_path_buf, 0, [r.x, r.y, r.z])
  if r.moved > 0 then
    for i in range(0, 16) then
      put_thousandths(fx_path_buf, 4 + i * 4, r.path[i])
    end
  end
  call(gl, "glUniform4iv", [V, I, I, P], [fx_u[1], 17, fx_path_buf])
  var step = 0.02
  var hits = false
  for l in r.fx.layers then
    if l.stale then
      fx_ready(l)
    end
    if l.on then
      step = clamp(step, l.v[2] / 15.0, 1000)
      hits = hits or l.v[21] != "nothing"
    end
  end
  set3(fx_u[3], r.clock, r.stop, r.seed)
  set3(fx_u[4], r.grid, step, r.moved > 0)
  set_v(fx_u[5], r.turn[0])
  set_v(fx_u[6], r.turn[1])
  set_v(fx_u[7], r.turn[2])
  set_v(fx_u[9], r.tint)
  if hits then
    if abs(r.clock - r.solid_at) > 0.3 then
      r.solid_at = r.clock
      fx_solids(r)
    end
    call(gl, "glUniform4iv", [V, I, I, P], [fx_u[2], 48, r.solid])
  end
  set3(fx_u[12], r.size, r.solids * hits, world.gravity)
  var ground = null
  if hits and r.land != null then
    ground = land_of(r.land)
    if ground != null then
      if ground.tex == null then
        ground = null
      end
    end
  end
  if ground == null then
    set3(fx_u[13], -99999, 0, 0)
  else
    var t = r.land
    set3(fx_u[13], t.x, t.y, t.z)
    set3(fx_u[14], t.sx, t.sy, t.sz)
    set3(fx_u[15], ground.n, ground.n, 1)
    bind_texture(15, ground.tex[0])
    gl_i("glActiveTexture", 33984)
  end
  for l in r.fx.layers then
    if l.on and l.count > 0 then
      if l.v[37] == true then
        gl_ii("glBlendFunc", 770, 1)
      else
        gl_ii("glBlendFunc", 770, 771)
      end
      if l.own != 0 then
        gl_ii("glBindTexture", 3553, l.own)
      end
      call(gl, "glUniform4iv", [V, I, I, P], [fx_u[0], 44, l.ready])
      c_run(instanced_f, SIG_IIII, [QUADS, 0, 4, l.count])
      fx_drawn = fx_drawn + l.count
    end
  end
end
