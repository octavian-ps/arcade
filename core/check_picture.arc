# Checks Graphics: modern in the editor, with everything that changes how a picture is made. ./check.sh runs it.
import "./editor.arc"

var bad = 0
fn expect(ok, what) then
  if not ok then
    bad = bad + 1
    print("FAILED:", what)
  end
end
LAYOUT_FILE = PROJECT + "/.layout"
var shot = getenv("SHOTS")
open_editor()
var eye = null
for t in things then
  if t.shape == "camera" then
    eye = t
  end
end
var pixels = alloc(win_w * win_h * 4)
# Sums of the picture on a grid: [red, green, blue], each 0 to 255 on average.
fn seen(name, times) then
  for i in range(0, times) then
    draw_scene(eye, 0, 0, win_w, win_h)
    gl_i("glDisable", 3089)
  end
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, win_w, win_h, 6408, 5121, pixels])
  if shot != "" then
    screenshot(shot + "/" + name + ".ppm")
  end
  var e = call(gl, "glGetError", [I], [])
  expect(e == 0, "OpenGL is content: " + name + " " + to_string(e))
  var sum = [0, 0, 0]
  var n = 0
  for y in range(0, 24) then
    for x in range(0, 40) then
      var at = (to_int(win_h * (y + 0.5) / 24) * win_w + to_int(win_w * (x + 0.5) / 40)) * 4
      for k in [0, 1, 2] then
        sum[k] = sum[k] + byte_at(pixels, at + k)
      end
      n = n + 1
    end
  end
  return [sum[0] / n, sum[1] / n, sum[2] / n]
end
fn far_from(a, b) then
  return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2])
end
fn use(key, value) then
  put_setting(key, value)
  apply_graphics()
end
expect(MODERN != "classic", "this graphics card can do modern")
var base = seen("modern", 6)
expect(base[0] > 60 and base[0] < 200 and base[2] > 60 and base[2] < 215, "neither dark nor glaring: " + to_string(base))
expect(hdr_now == null and SCREEN_FB == 0 and SCREEN_MANY == 0, "afterwards the screen is the screen again")

# the same scene in other ways: always about as bright, never an error
for way in [["graphics", "modern fast", "modern"], ["msaa", "0", "4"], ["msaa", "8", "4"], ["render_scale", "0.5", "1.0"], ["wet", "1", "0"], ["sharpen", "1", "0"], ["ao_strong", "0", "0.7"], ["sun_shadows", "false", "true"], ["tone_curve", "natural", "film"], ["tone_curve", "soft", "film"], ["clouds", "0", "0.5"], ["shading", "classic", "real"]] then
  use(way[0], way[1])
  var now = seen(way[0] + " " + way[1], 3)
  expect(far_from(now, base) < 130 and now[1] > 40, way[0] + " " + way[1] + " looks like the scene: " + to_string(now) + " instead of " + to_string(base))
  use(way[0], way[2])
end
wireframe = 1
seen("wireframe", 2)
wireframe = 0
var small = [win_w / 3, win_h / 2]                # another view next to it, as in the panels
draw_scene(eye, 0, 0, to_int(small[0]), to_int(small[1]))
gl_i("glDisable", 3089)
expect(far_from(seen("after a small view", 3), base) < 12, "another view leaves this one alone")

# eyes, and black
var keep = [world.ambient, world.sun, world.r, world.g, world.b, things]
var usual_eyes = [setting_named("eyes_adapt").now, setting_named("eyes_dark").now, setting_named("eyes_bright").now]
fn eyes_after(adapt, dark, bright) then          # how bright the picture gets with these eyes
  use("eyes_adapt", adapt)
  use("eyes_dark", dark)
  use("eyes_bright", bright)
  hdr_views = []                                  # begin again: the first picture adapts at once
  return seen("eyes " + adapt + " " + dark + " " + bright, 4)[1]
end
var off = eyes_after("0", "0.75", "1.25")
expect(eyes_after("1", "0.2", "1.25") < off - 5, "a bright place gets darker for eyes that adapt")
world.ambient = 0.06
world.sun = 0.0
things = []
for t in keep[5] then
  if t.shape != "light" then
    append_list(things, t)
  end
end
link_things()
off = eyes_after("0", "0.75", "1.25")
var little = eyes_after("1", "0.75", "1.25")
expect(eyes_after("1", "0.75", "6") > little + 3 and little >= off, "a dark one brighter, up to the limit")
use("eyes_dark", usual_eyes[1])
use("eyes_bright", usual_eyes[2])
world.ambient = 0.0
world.sun = 0.0
world.r = 0.0
world.g = 0.0
world.b = 0.0
things = [eye]
link_things()
use("clouds", "0")
use("eyes_adapt", "1")
var black = seen("black", 20)
expect(black[0] + black[1] + black[2] < 2, "black stays black: " + to_string(black))
world.ambient = keep[0]
world.sun = keep[1]
world.r = keep[2]
world.g = keep[3]
world.b = keep[4]
things = keep[5]
link_things()
use("clouds", "0.5")
use("eyes_adapt", usual_eyes[0])

# there and back at run time, with a material made of blocks in the scene
use("graphics", "classic")
var old = seen("classic", 2)
expect(MODERN == "classic" and far_from(old, base) > 3, "classic is another picture")
use("graphics", "modern")
expect(far_from(seen("modern again", 6), base) < 25, "and modern comes back")
modern_card = 0                                   # as on a card without float pictures
use("graphics", "modern fast")
expect(MODERN == "classic" and far_from(seen("no float", 2), old) < 2, "a card that cannot do it shows classic")
if bad == 0 then
  print("Graphics: all checks passed")
end
