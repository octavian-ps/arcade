# Checks light: shadows of lamps, light in the air, baking and what is saved of it. ./check.sh runs it.
import "./editor.arc"

var bad = 0
fn expect(ok, what) then
  if not ok then
    bad = bad + 1
    print("FAILED:", what)
  end
end
LAYOUT_FILE = PROJECT + "/.layout"
open_editor()
fn put(name, shape, x, y, z, sx, sy, sz, c) then
  var t = new_thing(name, shape)
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  t.sx = sx + 0.0
  t.sy = sy + 0.0
  t.sz = sz + 0.0
  t.r = c[0]
  t.g = c[1]
  t.b = c[2]
  return t
end
fn use(pairs) then
  for s in all_settings then
    if s.own then
      s.now = s.usual
    end
  end
  for p in pairs then
    setting_named(p[0]).now = p[1]
  end
  apply_graphics()
end
var pixel = alloc(16)
# The colour in the picture at a part of its width and height, seen from a place.
fn seen(x, y, z, rx, ry, u, v) then
  cam.x = x + 0.0
  cam.y = y + 0.0
  cam.z = z + 0.0
  cam.rx = rx + 0.0
  cam.ry = ry + 0.0
  for i in [1, 2] then
    draw_scene(cam, 0, 0, win_w, win_h)
  end
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [to_int(win_w * u), to_int(win_h * v), 1, 1, 6407, 5121, pixel])
  gl_i("glDisable", 3089)
  return [byte_at(pixel, 0), byte_at(pixel, 1), byte_at(pixel, 2)]
end
fn bake_now() then
  do_action("bake")
  expect(gi_bake != null, "baking starts")
  while gi_bake != null then
    bake_some(1.0)
  end
end
fn no_gl_error(where) then
  var e = call(gl, "glGetError", [I], [])
  expect(e == 0, "OpenGL is content: " + where + " " + to_string(e))
end
no_gl_error("start")

# a closed room with a red wall and one lamp, and a second room beside it without any light
scene_from("world\t0\t50\t0\t0\t0\t0\t0\t0\t20\t0\n", null)
var W = [0.8, 0.8, 0.8]
for x in [0, 8.4] then
  put("Floor", "box", x, -0.2, 0, 8, 0.4, 8, W)
  put("Roof", "box", x, 4.2, 0, 8, 0.4, 8, W)
  put("Back", "box", x, 2, -4.2, 8, 4, 0.4, W)
  put("Front", "box", x, 2, 4.2, 8, 4, 0.4, W)
end
var red = put("Red Wall", "box", -4.2, 2, 0, 0.4, 4, 8, [0.9, 0.05, 0.05])
put("Middle Wall", "box", 4.2, 2, 0, 0.4, 4, 8, W)
put("Last Wall", "box", 12.6, 2, 0, 0.4, 4, 8, W)
var lamp = put("Lamp", "light", 1, 2.5, 0, 1, 3, 1, [1, 1, 1])
var block = put("Block", "box", -1.5, 0.5, 0, 1, 1, 1, W)
link_things()
work_light = false
use([["lamp_pictures", "9"]])
scene_file = "main"
var dark = seen(-1.5, 3.5, 3, -50, 0, 0.5, 0.95)
var next_door = seen(8.4, 1.5, 3, 0, 0, 0.5, 0.5)
expect(next_door[0] < 3, "the shadow of a point light keeps the next room dark")
use([["lamp_shadows", "false"]])
expect(seen(8.4, 1.5, 3, 0, 0, 0.5, 0.5)[0] > 10, "without shadows it shines through the wall")
use([["lamp_pictures", "9"]])

# baked: the shaded side of the block facing the red wall turns red
fn shaded_side() then
  return seen(-3.7, 0.6, 0, 0, -90, 0.5, 0.5)
end
var before = shaded_side()
expect(before[0] < 3, "without bounced light the shaded side is black")
bake_now()
no_gl_error("bake")
var after = shaded_side()
expect(after[0] > 40 and after[0] > after[1] + 40, "light bounces off the red wall and is red " + to_string(after))
next_door = seen(8.4, 1.5, 3, 0, 0, 0.5, 0.5)
expect(next_door[0] < 8, "no baked light leaks into the next room " + to_string(next_door))
expect(scene_key() == gi.key, "fresh light is up to date")
block.x = -1.6
expect(scene_key() != gi.key, "moving something makes it old")
block.x = -1.5

# saved and loaded again it is the same, and a damaged file is refused
load_light("main")
expect(gi != null, "the file can be read")
var again = shaded_side()
expect(abs(again[0] - after[0]) < 3 and abs(again[1] - after[1]) < 3, "loaded light looks the same")
write_text(light_path("broken"), "arcade light 1\n0,0,0\n1,1,1\n9,9,9\nx\n128\n")
expect(not load_light("broken") and gi == null, "a damaged file is refused")
load_light("main")
use([["gi_mode", "off"], ["lamp_pictures", "9"]])
expect(shaded_side()[0] < 3, "Bounced Light can be switched off")
use([["lamp_pictures", "9"]])
expect(shaded_side()[0] > 40, "and on again")

# a lamp that is only baked costs no live light, but shines
set_val(add_part(lamp, "light_settings"), "mode", "baked")
bake_now()
draw_scene(cam, 0, 0, win_w, win_h)
var top = seen(0, 1.5, 3, -30, 0, 0.5, 0.2)
expect(top[0] > 40, "a baked lamp lights the floor " + to_string(top))
var m = axes(0, 0, 0)
expect(len_of(choose_lights(0, 1.5, 3, m, 1, 1, cam)) == 0, "and is not worked out live")
set_val(part_of(lamp, "light_settings"), "mode", "realtime")
bake_now()
expect(shaded_side()[0] < 3, "a realtime lamp is left out of the bake")
part_of(lamp, "light_settings").vals = []

# what moves does not take part, unless it is told to
add_part(red, "spinner")
expect(not is_scenery(red), "a spinning wall is not baked")
set_val(add_part(red, "bake_options"), "in_the_bake", "always")
expect(is_scenery(red), "unless Bake Options say so")
red.parts = []

# a glowing thing lights the room by itself
lamp.on = 0
lamp.active = 0
var tube = put("Tube", "box", 0, 3.8, 0, 3, 0.1, 0.4, [0.1, 1, 0.2])
tube.glow = 3.0
link_things()
bake_now()
top = seen(0, 1.5, 3, -30, 0, 0.5, 0.2)
expect(top[1] > 25 and top[1] > top[0] * 2, "a green tube makes the floor green " + to_string(top))

# mirrors
var ball = put("Ball", "ball", 0, 1.5, 0, 1.5, 1.5, 1.5, [1, 1, 1])
ball.look = "metal"
var probe = put("Mirror", "empty", 0, 2, 0, 1, 1, 1, W)
for v in [["width", "8"], ["height", "4"], ["depth", "8"]] then
  if part_of(probe, "reflection_probe") == null then
    add_part(probe, "reflection_probe")
  end
  set_val(part_of(probe, "reflection_probe"), v[0], v[1])
end
link_things()
bake_now()
expect(len_of(gi.mirrors) == 1, "one reflection was made")
load_light("main")
expect(len_of(gi.mirrors) == 1, "and loaded")
no_gl_error("mirrors")

# the same live
use([["gi_mode", "realtime"], ["gi_speed", "400"]])
for i in range(0, 12) then
  seen(0, 1.5, 3, -30, 0, 0.5, 0.2)
end
var live = seen(0, 1.5, 3, -30, 0, 0.5, 0.2)
expect(live[1] > 20 and live[1] > live[0] * 2, "realtime bounces the green light too " + to_string(live))
no_gl_error("realtime")

# light in the air: a beam is brighter than the dark beside it, and a thing in the way cuts it
scene_from("world\t0\t50\t0\t0\t0\t0\t0\t0\t20\t0\n", null)
load_light("nothing")
var spot = put("Spot", "spot", 0, 6, 0, 2, 3, 0.5, [1, 1, 1])
spot.rx = -90.0
link_things()
use([])
expect(seen(0, 2, 8, 0, 0, 0.5, 0.5)[0] < 3, "clear air shows no beam")
use([["air_light", "2"]])
var beam_in = seen(0, 2, 8, 0, 0, 0.5, 0.5)
expect(beam_in[0] > 25, "haze shows the beam " + to_string(beam_in))
expect(seen(0, 2, 8, 0, 0, 0.05, 0.5)[0] < beam_in[0] / 3, "and nothing beside it")
put("Lid", "box", 0, 4.5, 0, 4, 0.2, 4, W)
link_things()
expect(seen(0, 2, 8, 0, 0, 0.5, 0.5)[0] < beam_in[0] / 4, "a lid cuts the beam off")
no_gl_error("air")

# every pattern, a panel, warm light, and every mood of the panel
for p in PATTERNS then
  spot.parts = []
  set_val(add_part(spot, "light_settings"), "pattern", p)
  seen(0, 2, 8, 0, 0, 0.5, 0.5)
end
do_action("kit area")
do_action("kit mirror")
do_action("kit volume")
expect(len_of(things) == 5, "an area light, a reflection probe and a light volume are added")
expect(heat_color(2000)[2] < 0.3 and heat_color(6600)[2] > 0.95 and heat_color(15000)[0] < 0.8, "Kelvin make warm and cold colours")
for m in LIGHT_MOODS then
  use_mood(m[0])
  seen(0, 2, 8, 0, 0, 0.5, 0.5)
  expect(setting("gi_mode") == "baked", "a mood leaves the bake alone")
end
no_gl_error("moods")

# the panel itself
fn frame() then
  read_events()
  events = 1
  editor_frame(0.016)
  show_frame()
end
do_action("window Lighting")
do_action("bake")
frame()
do_action("stop bake")
expect(gi_bake == null, "baking can be stopped")
do_action("bake")
var n = 0
while gi_bake != null and n < 3000 then
  frame()
  n = n + 1
end
expect(gi != null and n > 1, "the panel bakes while the editor keeps running")
probes_shown = true
for i in [0, 200, 9999] then
  light_top = i
  frame()
end
do_action("delete light")
expect(gi == null and not exists(light_path("main")), "baked light can be deleted")
frame()
no_gl_error("panel")
if bad == 0 then
  print("Light: all checks passed")
end
