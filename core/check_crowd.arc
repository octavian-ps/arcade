# Tests big scenes in the editor: whatever is changed, the picture with things drawn together must be the one that
# comes out when they are drawn one by one. Used by check.sh, on a copy of Dead Circuit.
import "./editor.arc"
var bad = 0
fn expect(ok, words) then
  if not ok then
    bad = bad + 1
    print("FAILED: " + words)
  end
end
LAYOUT_FILE = PROJECT + "/.layout"
open_editor()
expect(peek_ready(), "the variables of things can be read straight from memory")
for t in things then
  unbake(t)
end
things = []
world = World()
var W = 640
var H = 360
var eye = new_thing("Eye", "camera")
eye.x = 0.0
eye.y = 9.0
eye.z = 24.0
eye.rx = -16.0
var floor_ = new_thing("Floor", "box")
floor_.y = -0.5
floor_.sx = 90.0
floor_.sz = 90.0
floor_.look = "grass"
var kinds = ["box", "ball", "cylinder", "cone", "crate.mesh", "ramp", "barrel.mesh"]
var looks = ["plain", "wood", "metal", "stone"]
var nr = 0
for x in range(-20, 20) then
  for z in range(-20, 20) then
    var t = new_thing("T" + to_string(nr), kinds[nr - to_int(nr / 7) * 7])
    t.look = looks[nr - to_int(nr / 4) * 4]
    t.x = x * 1.7 + sin(nr) * 0.4
    t.z = z * 1.7
    t.y = 0.5
    t.ry = nr * 17.0
    t.rz = sin(nr) * 20
    t.sx = 0.7 + cos(nr) * 0.3
    t.r = 0.5 + sin(nr * 3) * 0.4
    t.g = 0.5 + sin(nr * 5) * 0.4
    nr = nr + 1
  end
end
var lamp = new_thing("Lamp", "light")
lamp.y = 3.0
lamp.z = 12.0
lamp.sx = 14.0
link_things()
var shots = [alloc(W * H * 4), alloc(W * H * 4)]
fn shoot(n, from) then
  CROWD_FROM = from
  if setting("graphics") != "classic" then    # their reflections come from the picture before
    for i in range(0, 12) then
      draw_scene(eye, 0, 0, W, H)
    end
  end
  draw_scene(eye, 0, 0, W, H)
  gl_ii("glPixelStorei", 3333, 4)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, W, H, 6408, 5121, shots[n]])
end
fn colour_far(a, b) then         # how far two points are apart
  var out = 0
  for i in range(0, 3) then
    var p = a - floor(a / 256.0) * 256
    var q = b - floor(b / 256.0) * 256
    out = out + abs(p - q)
    a = floor(a / 256.0)
    b = floor(b / 256.0)
  end
  return out
end
fn differ(a, b) then             # so many of 1000 points are not the same
  var n = 0
  for i in range(0, 5000) then
    var at = to_int(i * 7919 - floor(i * 7919 / (W * H + 0.0)) * (W * H)) * 4
    if colour_far(int_at(offset(shots[a], at)), int_at(offset(shots[b], at))) > 12 then
      n = n + 1
    end
  end
  return n / 5.0
end
var last_differ = 0.0
fn alike(words) then             # drawn together, then one by one
  shoot(0, 10)
  var together = crowd_now
  shoot(1, 100000)
  last_differ = differ(0, 1)
  expect(together and not crowd_now, words + ": drawn in the way it should be")
  expect(last_differ < 4, words + ": " + to_string(last_differ) + " of 1000 points are different")
end
fn set_more(t, i) then
  if i == 0 then
    t.extra_a = 1
  elif i == 1 then
    t.extra_b = 1
  else
    t.extra_c = [1]
  end
end
fn named(name) then
  for t in things then
    if t.name == name then
      return t
    end
  end
end
shoot(0, 10)
shoot(1, 10)
shoot(0, 10)
expect(len_of(crowd_kinds) == 7 and len_of(crowd_rest) < 5, "most things are drawn together")
expect(len_of(named("T5").crowd_cell.list) > 0, "and sorted into regions")
alike("a still scene")
shoot(1, 10)
var t = named("T1010")
t.x = 0.0
t.y = 3.0
t.z = 14.0
t.sx = 5.0
t.sy = 3.0
shoot(0, 10)
expect(differ(0, 1) > 30, "a thing that is moved shows at once")
expect(t.crowd_cell == null, "and counts as moving from now on")
alike("moved")
t.r = 1.0
t.g = 0.0
t.b = 0.0
alike("coloured")
t.glow = 1.5
alike("glowing")
t.look = "glass"
alike("glass")
t.look = "wood"
t.glow = 0.0
alike("no longer glass")
t.shape = "ball"
alike("another shape")
t.visible = 0
alike("hidden")
t.visible = 1
t.active = 0
link_things()
alike("switched off")
t.active = 1
link_things()
alike("switched on")
t = named("T905")                # a still one
t.look = "metal"
t.shape = "cone"
alike("a still one with another look and shape")
expect(t.crowd_cell != null, "which still stands still")
named("T906").parent = t.id
named("T906").sy = 6.0
link_things()
t.y = 4.0
follow_parents()
alike("a child moves along")
named("T905").casts = 0
shoot(1, 10)
t.casts = 0
t.look = "metal"
alike("without a shadow")
named("T1010").casts = 0
shoot(0, 10)
expect(differ(0, 1) > 2, "a shadow can be switched off")
alike("a moving one without a shadow")
expect(find_in(thing_line(t, 0), "\tnoshadow\t") > 0 and find_in(thing_line(lamp, 0), "noshadow") < 0, "the scene file knows it")
expect(things_from(thing_line(t, 0), null)[0].casts == 0, "and brings it back")
pop_list(things)
eye.ry = 40.0
alike("looking elsewhere")
eye.ry = 0.0
# deleting, and new ones
var left = []
for o in things then
  if o.name != "T1010" and o.name != "T905" and o.name != "T930" then
    append_list(left, o)
  end
end
things = left
link_things()
alike("deleted")
for i in range(0, 60) then
  var o = new_thing("N" + to_string(i), "ball")
  o.x = i * 0.5 - 15
  o.y = 5 + sin(i)
end
link_things()
alike("60 new ones")
var one = new_thing("One", "crate.mesh")
one.y = 6.0
one.z = 10.0
alike("a single new one")
expect(one.slot >= 0 and one.crowd_cell == null, "it has a place")
for i in range(0, 3) then         # more variables than Arc has room for: it moves them all to another place in memory
  set_more(one, i)
end
one.y = 3.0
alike("a thing that lies somewhere else in memory")
# the whole list exchanged and brought back, like the preview pictures do it
var keep = things
things = [eye, floor_]
shoot(0, 10)
things = keep
alike("back again")
eye.z = 200.0
eye.y = 60.0
alike("from far away")
# a large terrain: coarser far away, but without holes, and nothing shines through
for t in things then
  t.active = 0
end
eye.active = 1
write_text(PROJECT + "/models/hills.land", read_text(ROOT + "/core/check_play/models/hills.land"))
var hills = new_thing("Hills", "hills.land")
hills.sx = 90.0
hills.sy = 4.0
hills.sz = 90.0
link_things()
dress(hills)
var land = land_of(hills)
resize_land(land, 256)
land.plants = []
land.plants_stale = true
LAND_GRASS_ON = 0
eye.x = 0.0
eye.y = 8.0
eye.z = 30.0
eye.rx = -50.0
world.fog = 0.0
world.r = 1.0
world.g = 0.0
world.b = 1.0
fn holes(n) then                 # points that show the sky, which is pink. The ground is green
  var found = 0
  for i in range(0, W * H) then
    var v = int_at(offset(shots[n], i * 4))
    var red = v - floor(v / 256.0) * 256
    v = floor(v / 256.0)
    var green = v - floor(v / 256.0) * 256
    v = floor(v / 256.0)
    if red > 150 and green < 60 and v - floor(v / 256.0) * 256 > 150 then
      found = found + 1
    end
  end
  return found
end
shoot(1, 100000)
var levels = len_of(walk_levels)
LAND_FINE = 16
LAND_LEVEL_FAR = 24.0
shoot(0, 100000)
expect(levels == 0 and len_of(walk_levels) > 8, "the terrain is drawn in levels: " + to_string(len_of(walk_levels)))
var steps = []
for w in walk_levels then
  if not contains(steps, w[2]) then
    append_list(steps, w[2])
  end
end
expect(len_of(steps) > 2, "of several sizes: " + to_string(len_of(steps)))
expect(holes(0) == 0 and holes(1) == 0, "no holes between them: " + to_string(holes(0)) + " and " + to_string(holes(1)))
eye.rx = 80.0
shoot(0, 100000)
expect(holes(0) > 1000, "a hole would be found: " + to_string(holes(0)))
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")
print([to_string(bad) + " CHECKS FAILED", "all checks passed"][bad == 0])
