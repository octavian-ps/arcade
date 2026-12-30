# Checks Post Processing Volumes and decals in the editor. ./check.sh runs it.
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
fn frame() then
  read_events()
  events = 1
  editor_frame(0.016)
  show_frame()
end
fn no_gl_error(where) then
  var e = call(gl, "glGetError", [I], [])
  expect(e == 0, "OpenGL is content: " + where + " " + to_string(e))
end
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
fn give(t, kind, vals) then
  var p = part_of(t, kind)
  if p == null then
    p = add_part(t, kind)
  end
  p.vals = []
  for v in vals then
    set_val(p, v[0], v[1])
  end
  return p
end
fn delete_named(name) then
  delete_thing(find_thing(name))
end
var pixel = alloc(16)
# The colour at a part of the width and height of the picture, seen from a camera or the Scene view.
fn seen(eye, u, v) then
  draw_scene(eye, 0, 0, win_w, win_h)
  gl_i("glDisable", 3089)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [to_int(win_w * u), to_int(win_h * v), 1, 1, 6407, 5121, pixel])
  return [byte_at(pixel, 0), byte_at(pixel, 1), byte_at(pixel, 2)]
end
fn other(a, b) then
  return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])
end
scene_from("world\t0\t70\t1\t0.5\t0.6\t0.8\t0.6\t0\t20\t0\n", null)
put("Floor", "box", 0, -0.5, 0, 40, 1, 40, [0.6, 0.6, 0.6])
put("Wall", "box", 0, 2, -4, 20, 4, 0.4, [0.8, 0.3, 0.2])
var eye = put("Camera", "camera", 0, 1.6, 4, 1, 1, 1, [1, 1, 1])
link_things()
work_light = false
scene_file = "main"

# ---- volumes ----
var plain = seen(eye, 0.5, 0.6)
expect(len_of(post_things) == 0 and post_mix(eye) == null, "a scene without volumes has nothing to mix")
var vol = put("Volume", "empty", 0, 1.6, 4, 1, 1, 1, [1, 1, 1])
var p = give(vol, "post_volume", [])
expect(other(seen(eye, 0.5, 0.6), plain) == 0, "a volume with nothing switched on changes nothing")
expect(len_of(post_things) == 1, "it is found")
give(vol, "post_volume", [["use_color", "true"], ["saturation", "0"]])
var grey = seen(eye, 0.5, 0.6)
expect(abs(grey[0] - grey[1]) < 3 and abs(grey[1] - grey[2]) < 3, "without saturation the red wall is grey " + to_string(grey))
expect(LOOK == null, "the project settings are back afterwards")
cam.x = 0.0
cam.y = 1.6
cam.z = 4.0
cam.rx = 0.0
cam.ry = 0.0
var filters = LOOK_ALL
expect(other(seen(cam, 0.5, 0.6), plain) < 60, "the Scene view stays without it")
LOOK_ALL = 1
var wall = seen(cam, 0.5, 0.6)
expect(abs(wall[0] - wall[1]) < 3, "until its filters are switched on")
LOOK_ALL = filters
give(vol, "post_volume", [["use_color", "true"], ["exposure", "1.5"]])
expect(seen(eye, 0.5, 0.6)[1] > plain[1] + 20, "exposure makes it brighter")
give(vol, "post_volume", [["use_vignette", "true"], ["vignette", "1.5"]])
expect(seen(eye, 0.02, 0.02)[0] < 40, "a vignette darkens the corners")
var bloom_was = world.bloom
for r in POST_READY then
  give(vol, "post_volume", [["ready_look", r[0]]])
  expect(other(seen(eye, 0.5, 0.6), plain) + other(seen(eye, 0.03, 0.97), plain) > 8, "the look " + r[0] + " can be seen")
end
expect(world.bloom == bloom_was and BLOOM_FROM == setting("bloom_from"), "bloom is as before")
var options = []
for v in entry_of("post_volume").vars then
  if v[0] == "ready_look" then
    options = v[4]
  end
end
expect(len_of(options) == len_of(POST_READY) + 1, "every look can be chosen")

# the box, its soft border and the order
give(vol, "post_volume", [["everywhere", "false"], ["width", "4"], ["height", "4"], ["depth", "4"], ["blend_distance", "2"], ["use_color", "true"], ["contrast", "2"]])
expect(post_mix(eye)[10] == 2, "inside it counts completely")
eye.x = 3.0
expect(abs(post_mix(eye)[10] - 1.5) < 0.001, "one metre outside it counts half")
vol.ry = 45.0
expect(post_mix(eye)[10] > 1.55, "the box turns with its object")
vol.ry = 0.0
eye.x = 5.0
expect(post_mix(eye) == null, "further away it does not count")
eye.x = 0.0
var second = put("Second", "empty", 0, 0, 0, 1, 1, 1, [1, 1, 1])
give(second, "post_volume", [["use_color", "true"], ["contrast", "0.5"], ["priority", "-1"]])
draw_scene(eye, 0, 0, win_w, win_h)
expect(post_mix(eye)[10] == 2, "the higher priority wins")
give(second, "post_volume", [["use_color", "true"], ["contrast", "1"], ["priority", "3"], ["strength", "0.5"]])
expect(abs(post_mix(eye)[10] - 1.5) < 0.001, "with half its strength it is half way")
second.on = false
expect(post_mix(eye)[10] == 2, "a switched off object does not count")
delete_named("Second")

# focus: a far edge gets soft, a near one stays
fn edge(u, v) then                 # how hard the border between wall and sky is
  var most = 0
  var last = null
  draw_scene(eye, 0, 0, win_w, win_h)
  gl_i("glDisable", 3089)
  for i in range(-12, 13) then
    call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [to_int(win_w * u), to_int(win_h * v) + i, 1, 1, 6407, 5121, pixel])
    var now = [byte_at(pixel, 0), byte_at(pixel, 1), byte_at(pixel, 2)]
    if last != null then
      if other(now, last) > most then
        most = other(now, last)
      end
    end
    last = now
  end
  return most
end
give(vol, "post_volume", [])
var top = 0.5 + (4 - 1.6) / 7.8 / (HALF_TAN * 2)       # where the upper edge of the wall is
var hard = edge(0.5, top)
expect(hard > 60, "the wall has an edge " + to_string(hard))
give(vol, "post_volume", [["use_focus", "true"], ["focus_distance", "2"], ["focus_range", "0.5"], ["focus_blur", "3"]])
expect(edge(0.5, top) < hard * 0.35, "out of focus it is soft")
give(vol, "post_volume", [["use_focus", "true"], ["focus_on", "Wall"], ["focus_blur", "3"]])
expect(edge(0.5, top) > hard * 0.8, "in focus it is hard again")
give(vol, "post_volume", [["use_motion_blur", "true"], ["motion_blur", "1"]])
eye.rx = 0.0
draw_scene(eye, 0, 0, win_w, win_h)
expect(edge(0.5, top) > hard * 0.8, "a camera that stands still smears nothing")
eye.rx = -2.0
draw_scene(eye, 0, 0, win_w, win_h)
eye.rx = 0.0
expect(edge(0.5, top) < hard * 0.5, "one that turns does")
no_gl_error("volumes")
delete_named("Volume")
expect(other(seen(eye, 0.5, 0.6), plain) == 0, "without the volume everything is as before")

# ---- decals ----
var clean = seen(eye, 0.5, 0.5)
var sign = put("Sign", "empty", 0, 1.6, -3.8, 1, 1, 1, [1, 1, 1])
give(sign, "decal", [["pattern", "scorch"], ["points", "forward"]])
expect(seen(eye, 0.5, 0.5)[0] < clean[0] - 60, "a decal lies on the wall")
give(sign, "decal", [["pattern", "scorch"], ["points", "down"]])
expect(other(seen(eye, 0.5, 0.5), clean) == 0, "one that points down leaves the wall free")
give(sign, "decal", [["pattern", "scorch"], ["points", "forward"], ["depth", "0.4"]])
sign.z = -2.0
expect(other(seen(eye, 0.5, 0.5), clean) == 0, "a surface outside its box stays free")
sign.z = -3.8
give(sign, "decal", [["pattern", "scorch"], ["points", "forward"]])
var crate = put("Crate", "box", 0, 1.6, -3.7, 1, 1, 0.3, [0.3, 0.3, 0.9])
var blue = seen(eye, 0.5, 0.5)
expect(blue[2] < 120, "it lies on a crate in front of the wall " + to_string(blue))
add_part(crate, "physics_body")
loose_turn = loose_turn + 1
blue = seen(eye, 0.5, 0.5)
expect(blue[2] > 120, "but not on one that moves " + to_string(blue))
give(sign, "decal", [["pattern", "scorch"], ["points", "forward"], ["on_moving", "true"]])
expect(seen(eye, 0.5, 0.5)[2] < 120, "until it is allowed")
delete_named("Crate")
# on an object with a shape the box begins at its surface
sign.shape = "box"
sign.z = -2.0
sign.r = 0.1
sign.b = 0.1
give(sign, "decal", [["pattern", "scorch"], ["points", "forward"], ["depth", "4"]])
var self_made = seen(eye, 0.5, 0.5)
expect(self_made[1] > 120, "a decal does not lie on its own object " + to_string(self_made))
sign.shape = "empty"

# a picture with see-through parts: left half red, right half nothing
if png == null then
  png = dl_open("libpng16.so.16")
end
system("mkdir -p \"$ENGINE_PROJECT/textures\"")
var dots = alloc(8 * 8 * 4)
for i in range(0, 64) then
  if i - to_int(i / 8) * 8 < 4 then
    put_int(offset(dots, i * 4), 0 - 16776961)       # the bytes 255 0 0 255
  end
end
var info = alloc(104)
put_int(offset(info, 8), 1)
put_int(offset(info, 12), 8)
put_int(offset(info, 16), 8)
put_int(offset(info, 20), 3)
call(png, "png_image_write_to_file", [I, P, S, I, P, I, P], [info, PROJECT + "/textures/half.png", 0, dots, 32, null])
give(sign, "decal", [["picture", "half.png"], ["points", "forward"], ["width", "2"], ["height", "2"], ["depth", "6"]])
var left = seen(eye, 0.47, 0.5)
expect(left[0] > left[1] + 60 and left[1] < clean[1] - 20, "a picture is laid on the wall " + to_string(left))
expect(other(seen(eye, 0.53, 0.5), seen(eye, 0.9, 0.5)) < 30, "its see-through part is not")
expect(PIC_LAYERS == 3, "other pictures are read as before")
give(sign, "decal", [["picture", "missing.png"], ["points", "forward"]])
seen(eye, 0.5, 0.5)
no_gl_error("decals")
delete_named("Sign")
expect(other(seen(eye, 0.5, 0.5), clean) == 0 and len_of(decal_things) == 0, "without the decal everything is as before")

# ---- in the editor ----
do_action("kit post")
expect(part_of(thing_by_id(sel), "post_volume") != null, "the menu makes a volume")
set_val(part_of(thing_by_id(sel), "post_volume"), "everywhere", "false")
frame()
do_action("kit decal")
expect(part_of(thing_by_id(sel), "decal") != null, "and a decal")
frame()
frame()
var kept = scene_text()
scene_from(kept, null)
expect(scene_text() == kept and part_of(find_thing("Decal"), "decal") != null, "both are saved with the scene")
frame()
no_gl_error("editor")
for i in range(0, 6) then
  expect(DECAL_PATTERNS[i] == entry_of("decal").vars[0][4][i], "the patterns have the same order")
end
if bad == 0 then
  print("Post processing and decals: all checks passed")
else
  print("Post processing and decals:", bad, "checks failed")
end
