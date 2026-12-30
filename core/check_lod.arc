# Tests LOD Group and skipping hidden things in the editor. Used by check.sh, on a copy of Dead Circuit.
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
fn frame() then
  read_events()
  events = 1
  editor_frame(0.016)
  show_frame()
end
# ---- the coarser models ----
for f in ["crate.mesh", "lineman.mesh"] then
  var m = model_of(f)
  var l = lod_models(m)
  expect(l[0].tris < m.tris * 0.46 and l[1].tris < l[0].tris and l[2].tris < l[1].tris and l[2].tris > 10, f + " gets fewer triangles in every step")
  expect(l[0].pic == m.pic and l[2].poses == m.poses, f + " keeps its pictures and poses")
end
var flat = ""
for a in range(0, 21) then
  for b in range(0, 21) then
    flat = flat + "v " + to_string(a / 10.0) + " " + to_string(sin(a / 3.0) / 4) + " " + to_string(b / 10.0) + "\n"
  end
end
for a in range(0, 20) then
  for b in range(0, 20) then
    var q = a * 21 + b + 1
    flat = flat + "f " + to_string(q) + " " + to_string(q + 1) + " " + to_string(q + 22) + " " + to_string(q + 21) + "\n"
  end
end
write_text(PROJECT + "/models/wave.obj", flat)
expect(model_of("wave.obj").tris == 800, "an .obj with 800 triangles")
expect(lod_models(model_of("wave.obj"))[1].tris < 121, "an .obj gets steps too")
expect(lod_models(model_of("box"))[2].name == "box", "a box stays a box")
# ---- the steps of a thing ----
for t in things then
  unbake(t)
end
things = []
world = World()
var barrel = new_thing("Barrel", "barrel.mesh")
var lid = new_thing("Lid", "crate.mesh")
lid.parent = barrel.id
var eye = new_thing("Eye", "camera")
add_part(barrel, "lod_group")
var part = part_of(barrel, "lod_group")
set_val(part, "gone", "1.0")
link_things()
fn seen_at(far) then                       # the step the barrel has from so many metres
  eye.z = far + 0.0
  draw_scene(eye, 0, 0, 640, 360)
  return barrel.lod
end
var whole = barrel.model
expect(seen_at(2) == 0, "near: the whole model")
expect(seen_at(8) == 1 and lid.lod == 1, "further away: step 1, and its child too")
expect(barrel.model.tris < model_of("barrel.mesh").tris / 2, "step 1 is what is drawn")
expect(seen_at(15) == 2, "step 2")
expect(seen_at(50) == 3, "step 3")
expect(seen_at(300) == 4 and barrel.model == null, "tiny: not drawn")
expect(seen_at(2) == 0 and barrel.model.tris == model_of("barrel.mesh").tris, "near again: whole again")
var edge = 0.0                             # a border is crossed later on the way back than on the way there
var far = 2.0
while seen_at(far) == 0 then
  far = far + 0.05
end
expect(seen_at(far - 0.2) == 1 and seen_at(far - 1) == 0, "it does not flicker at the border")
set_val(part, "model_1", "crate.mesh")
set_val(part, "step_2", "0")
set_val(part, "children", "false")
lod_next = 0
expect(seen_at(12) == 1 and barrel.model.name == "crate.mesh", "another model of the project")
expect(lid.lod == 0, "the child is left alone")
sel = barrel.id
view_stats = true
frame()
expect(len_of(lod_words(barrel)[1]) == 4, "the Inspector knows the triangles")
expect(contains(words_for("model")[3], "arrow.mesh") or len_of(words_for("model")) > 10, "models can be chosen")
flip("lod_view")
eye.z = 12.0
frame()
draw_scene(eye, 0, 0, 640, 360)
expect(barrel.lod == 0, "it can be switched off in the Scene view")
flip("lod_view")
frame()
draw_scene(eye, 0, 0, 640, 360)
expect(barrel.lod == 1, "and on")
drop_part = null
barrel.parts = []
lod_next = 0
expect(seen_at(12) == 0, "without the component it is whole")
LOD_AUTO = 3000
lod_next = 0
expect(seen_at(12) > 0 and lid.lod == 0 or lid.lod > 0, "the project setting does it for heavy models")
LOD_AUTO = 0
lod_next = 0
expect(seen_at(12) == 0 and lid.lod == 0, "and stops again")

# ---- skipping what is hidden: the picture must always be the same as without ----
for t in things then
  unbake(t)
end
things = []
eye = new_thing("Eye", "camera")
eye.y = 1.6
var doors = []
var dice = 1.0
fn random(a, b) then                         # always the same numbers
  dice = dice * 69.13 + 0.377
  dice = dice - floor(dice)
  return a + (b - a) * dice
end
fn put(shape, x, y, z, sx, sy, sz, ink) then
  var t = new_thing("T", shape)
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  t.sx = sx + 0.0
  t.sy = sy + 0.0
  t.sz = sz + 0.0
  t.r = ink[0]
  t.g = ink[1]
  t.b = ink[2]
  return t
end
put("box", 0, -0.5, 0, 60, 1, 60, [0.5, 0.5, 0.5])
for i in range(0, 5) then                    # rooms in a row, each with a wall with a door
  put("box", -5.6, 1.5, i * 6 - 12, 9, 3, 0.2, [0.8, 0.7, 0.6])
  put("box", 5.6, 1.5, i * 6 - 12, 9, 3, 0.2, [0.6, 0.7, 0.8])
  append_list(doors, put("box", 0, 1.5, i * 6 - 12, 2.2, 3, 0.1, [0.5, 0.2, 0.1]))
  for k in range(0, 12) then
    put(["ball", "box", "cone", "crate.mesh"][k - to_int(k / 4) * 4], random(-8, 8), 0.6 + k * 0.03 + i * 0.003, i * 6 - 9 + random(-2, 2), 1, 1, 1, [random(0.2, 1), random(0.2, 1), random(0.2, 1)])
  end
end
link_things()
AO_STRONG = 0.0
AIR_LIGHT = 0.0
var one = alloc(640 * 360 * 4)
var two = alloc(640 * 360 * 4)
fn picture(into, on) then
  OCCLUSION = on
  draw_scene(eye, 0, 0, 640, 360)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, 640, 360, 32993, 5121, into])
end
fn differ() then                             # points that are clearly different
  if call(libc, "memcmp", [I, P, P, I], [one, two, 640 * 360 * 4]) == 0 then
    return 0
  end
  var n = 0
  for i in range(0, 640 * 360) then
    var a = int_at(offset(one, i * 4))
    var b = int_at(offset(two, i * 4))
    if a != b then
      if abs(floor(a / 65536.0) - floor(b / 65536.0)) > 1030 or abs(half_word(a - floor(a / 65536.0) * 65536) - half_word(b - floor(b / 65536.0) * 65536)) > 1030 then
        n = n + 1
      end
    end
  end
  return n
end
var wrong = 0
var most = 0
for s in range(0, 120) then
  if s - to_int(s / 6) * 6 == 0 then         # jumps into another room, and turns fast in between
    eye.x = random(-6, 6)
    eye.z = random(-14, 14)
  end
  eye.ry = eye.ry + random(-70, 70)
  for d in doors then
    d.y = [1.5, 4.5][random(0, 1) > 0.5]     # doors open and close from one picture to the next
  end
  picture(two, 0)
  picture(one, 1)
  most = clamp(drawn_not, most, 9999)
  wrong = wrong + (differ() > 20)
end
expect(wrong == 0, "with it the picture is the same: " + to_string(wrong) + " of 120 are not")
expect(most > 15, "it skips something: " + to_string(most))
eye.x = 0.0
eye.z = 14.0
eye.ry = 0.0
for d in doors then
  d.y = 1.5
end
for i in range(0, 60) then
  picture(one, 1)
end
expect(drawn_not > 30, "behind a closed door much is skipped: " + to_string(drawn_not))
doors[4].y = 4.5
picture(two, 0)
picture(one, 1)
expect(differ() <= 20, "the first picture with an open door shows what is behind it")
if bad == 0 then
  print("Lod: all checks passed")
end
