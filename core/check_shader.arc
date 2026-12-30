# Tests materials made of blocks and the Shader panel. Used by check.sh, the game side is tried in check_shader/.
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
var shot = getenv("SHOTS")
fn nothing() then
  read_events()
  events = 1
end
fn frame() then
  editor_frame(0.016)
  show_frame()
end
fn picture(name) then
  if shot != "" then
    nothing()
    frame()
    nothing()
    editor_frame(0.016)
    screenshot(shot + "/" + name + ".ppm")
    show_frame()
  end
end
fn let_go() then
  nothing()
  for i in [1, 2, 3] then
    released[i] = button[i]
    button[i] = 0
  end
  frame()
end
fn press_at(x, y, which) then
  nothing()
  mouse_x = x
  mouse_y = y
  clicks = 1
  clicked[which] = 1
  button[which] = 1
  frame()
end
fn click(x, y) then
  press_at(x, y, 1)
  let_go()
end
fn drag(x0, y0, x1, y1) then
  press_at(x0, y0, 1)
  for i in [1, 2, 3, 4] then
    nothing()
    look_x = (x1 - x0) / 4.0
    look_y = (y1 - y0) / 4.0
    mouse_x = x0 + (x1 - x0) * i / 4
    mouse_y = y0 + (y1 - y0) * i / 4
    frame()
  end
  let_go()
end
fn key(k, ctrl) then
  nothing()
  held[352] = ctrl
  hits = [key_number(k)]
  fresh = [key_number(k)]
  frame()
  held[352] = 0
  let_go()
end
fn type_in(words) then
  focus_text = words
  focus_at = len_of(words)
  focus_from = focus_at
  frame()
  frame()
end
fn page() then                   # the open material
  return mat_state[0]
end
fn spot(id, side, i) then        # where a port is on the screen
  var n = vnode(page(), id)
  var p = viz_port(n, shape_of(page(), n), side, i)
  var box = mat_state[5]
  return [box[0] + mat_state[3][0] + p[0] * mat_state[4], box[1] + mat_state[3][1] + p[1] * mat_state[4]]
end
fn newest() then
  return page().nodes[len_of(page().nodes) - 1]
end
fn gl_error() then
  return call(gl, "glGetError", [I], [])
end

# ---- every block, in every stage of the shaders ----
graph_block("output")
expect(len_of(graph_blocks) > 60, "there are many blocks: " + to_string(len_of(graph_blocks)))
fn try_text(words, what) then
  var m = Material()
  m.name = what
  m.alone = true
  compile_graph(m, words)
  if m.error == "" then
    draw_sample(m, "ball", 0, 0, 64, 64, 30)
  end
  expect(m.error == "", what + ": " + m.error)
  return m
end
# feed: null, or a block whose value goes into every input that takes one
fn try_group(name, feed) then
  var out = ["node\t1\tmat:output\t0\t0", "node\t2\tmat:" + ["time", feed][feed != null] + "\t0\t0"]
  var id = 10
  var last = 0
  for b in graph_blocks then
    if b.group == name and b.id != "output" then
      var one = id
      var row = "node\t" + to_string(one) + "\tmat:" + b.id + "\t0\t0"
      for i in range(0, len_of(b.ins)) then
        var words = b.ins[i][2]
        if b.ins[i][1] == "Name" then
          words = "p" + to_string(one)
        end
        row = row + "\t" + words
        if feed != null and viz_takes_line(b.ins[i][0]) then
          append_list(out, "wire\t2\t0\t" + to_string(one) + "\t" + to_string(i))
        end
      end
      append_list(out, row)
      for i in range(0, len_of(b.outs)) then
        id = id + 1
        append_list(out, "node\t" + to_string(id) + "\tmat:add\t0\t0\t0\t0")
        append_list(out, "wire\t" + to_string(one) + "\t" + to_string(i) + "\t" + to_string(id) + "\t0")
        if last > 0 then
          append_list(out, "wire\t" + to_string(last) + "\t0\t" + to_string(id) + "\t1")
        end
        last = id
      end
      id = id + 1
    end
  end
  for goal in [0, 1, 3, 5, 7, 8, 9] then
    append_list(out, "wire\t" + to_string(last) + "\t0\t1\t" + to_string(goal))
  end
  try_text(join(out, "\n"), name + " with " + ["nothing", feed][feed != null])
end
for g in graph_groups then
  if g[0] != "Material" then
    for feed in [null, "time", "world"] then
      try_group(g[0], feed)
    end
  end
end
expect(gl_error() == 0, "no complaint of the graphics card about a block")
for b in graph_blocks then
  expect(len_of(b.help) > 4, b.title + " has a help")
end

# ---- mistakes are said and break nothing ----
fn mistake(words, part) then
  var m = Material()
  m.alone = true
  compile_graph(m, words)
  expect(find_in(m.error, part) >= 0, "a mistake is explained with \"" + part + "\": " + m.error)
  return m
end
mistake("", "no block Material")
mistake("node\t1\tmat:output\t0\t0\nnode\t2\tmat:nonsense\t0\t0\nwire\t2\t0\t1\t0", "")
expect(mistake("node\t1\tmat:output\t0\t0\nnode\t2\tmat:formula\t0\t0\ta +* b\nwire\t2\t0\t1\t0", " ").error_at == 2, "the block with the wrong formula is found")
mistake("node\t1\tmat:output\t0\t0\nnode\t2\tmat:prop_number\t0\t0\tx\nnode\t3\tmat:prop_number\t0\t0\tx\nwire\t2\t0\t1\t3\nwire\t3\t0\t1\t4", "Two properties")
mistake("node\t1\tmat:output\t0\t0\nnode\t2\tmat:add\t0\t0\nwire\t2\t0\t2\t0\nwire\t2\t0\t1\t0", " ")

# ---- the ready materials, all of them at once in a scene ----
expect(len_of(ready_materials()) > 9, "there are ready materials")
do_action("window Shader")
nothing()
frame()
var n = 0
for r in ready_materials() then
  expect(r[2].error == "" and r[1] != "", r[0] + " is right: " + r[2].error)
  create_material(file_name(r[0]), r[0])
  var t = new_thing(r[0], ["box", "ball", "sheet"][n - floor(n / 3) * 3])
  t.look = file_name(r[0]) + ".mat"
  t.x = (n - floor(n / 4) * 4) * 1.6 - 2.4
  t.y = 0.7 + 0.2 * floor(n / 4)
  t.z = 1.0 - floor(n / 4) * 1.8
  n = n + 1
  nothing()
  frame()
  expect(open_material_name() == file_name(r[0]) and len_of(mat_state[8]) == 0, r[0] + " is open")
end
link_things()
picture("panel")
expect(len_of(materials) == n, "all are files of the project")
do_action("window Scene")
fn wait_shaders() then
  var k = 0
  while (graph_dirty or graph_next != null or k < 3) and k < 3000 then
    nothing()
    frame()
    sleep(5)
    k = k + 1
  end
end
sel = 0
wait_shaders()
cam.x = 0.0
cam.y = 4.0
cam.z = 8.5
cam.rx = -24.0
cam.ry = 0.0
nothing()
frame()
expect(graph_note == "" and scene_prog != graph_plain[0] and shadow_prog != graph_plain[1], "they are in both shaders: " + graph_note)
picture("scene")
expect(gl_error() == 0, "no complaint of the graphics card about the scene")
var brick = find_thing("Brick")
expect(brick.look_n >= 20 and not brick.sheer and find_thing("Water").sheer, "things know their material")

# ---- values of one object ----
sel = brick.id
brick.look = look_with(brick.look, "width", "1.5", "0.44")
brick.look = look_with(brick.look, "brick", "0.1, 0.2, 0.9", "1, 1, 1")
nothing()
frame()
expect(len_of(brick.mat_over[1]) > 0, "it has numbers of its own")
expect(material_value(brick, "width") == 1.5 and material_value(brick, "height") == 0.15, "they can be asked for")
set_material(brick, "width", 0.7)
expect(material_value(brick, "width") == 0.7, "and set by scripts")
brick.mat_set = null
picture("inspector")
do_action("save")
var kept = brick.look
open_scene_file("main")
brick = find_thing("Brick")
expect(brick.look == kept, "they are saved with the scene: " + brick.look)
expect(look_with(look_with(kept, "width", "0.44", "0.44"), "brick", "x", "x") == "Brick.mat", "back to normal they are gone")

# ---- the page with the mouse and the keyboard ----
open_asset(["material", "Plain.mat", "Plain"])
nothing()
frame()
var many = len_of(page().nodes)
var box = mat_state[5]
click(box[0] + 30, box[1] + 30)
key("space", 0)
expect(mat_state[11] != null, "space opens the window with all blocks")
nothing()
frame()
type_in("noise")
key("enter", 0)
expect(mat_state[11] == null and len_of(page().nodes) == many + 1, "enter puts the block in")
expect(newest().type == "mat:noise", "the best one: " + newest().type)
expect(viz == null, "the Visual panel knows nothing of it")
var id = newest().id
var goal = null
for k in page().nodes then
  if k.type == "mat:output" then
    goal = k.id
  end
end
var a = spot(id, "out", 0)
var b = spot(goal, "in", 5)
drag(a[0], a[1], b[0], b[1])
var wired = false
for w in page().wires then
  wired = wired or (w[0] == id and w[2] == goal and w[3] == 5)
end
expect(wired, "a line from the noise to Bump")
expect(find_in(material_named("Plain.mat").parts[1], "gNoise") > 0, "and the material has bumps at once")
a = spot(id, "in", 1)
click(a[0] + (VIZ_LEFT + 30) * mat_state[4], a[1])
expect(focus == "mat field", "a click types into the field")
type_in("0.25")
key("enter", 0)
nothing()
frame()
expect(vnode(page(), id).vals[1] == "0.25" and contains(material_named("Plain.mat").vals, 0.25), "the number is in the material")
a = spot(id, "in", 0)
click(a[0] + (VIZ_LEFT + 30) * mat_state[4], a[1])
expect(menu != null, "the place has a list")
menu = null
picked = ["mat field", "world"]
nothing()
frame()
expect(vnode(page(), id).vals[0] == "world", "world is chosen")
a = spot(goal, "in", 1)
click(a[0] + (VIZ_LEFT + 30) * mat_state[4], a[1])
expect(find_in(color_id, "mat color") == 0, "a colour opens the colour window")
color_now = [0.25, 0.5, 1.0]
nothing()
frame()
color_id = ""
nothing()
frame()
expect(vnode(page(), goal).vals[1] == "0.25, 0.5, 1", "the colour is in: " + vnode(page(), goal).vals[1])
many = len_of(page().nodes)
do_action("undo")
expect(vnode(page(), goal).vals[1] == "0, 0, 0", "undo takes the colour back")
do_action("redo")
expect(vnode(page(), goal).vals[1] == "0.25, 0.5, 1" and len_of(page().nodes) == many, "and redo brings it again")
mat_action("all")
mat_action("double")
expect(len_of(page().nodes) == many * 2 - 1, "doubled, but there is only one Material")
key("delete", 0)
expect(len_of(page().nodes) == many, "delete removes them")
mat_action("all")
key("delete", 0)
expect(len_of(page().nodes) == 1 and page().nodes[0].type == "mat:output", "the block Material stays")
clipboard_set("node\t1\tstart\t0\t0\nnode\t2\tmat:time\t0\t0\n")
mat_action("paste")
expect(len_of(page().nodes) == 2, "blocks of visual scripts do not come in")
mat_action("arrange")
nothing()
frame()
do_action("undo")
do_action("undo")

# ---- files ----
save_all()
sel = brick.id
double_asset(["material", "Brick.mat", "Brick"])
expect(contains(materials, "Brick_2.mat"), "duplicated")
rename_asset(["material", "Brick.mat", "Brick"], "Wall")
brick = find_thing("Brick")
expect(contains(materials, "Wall.mat") and not contains(materials, "Brick.mat"), "renamed")
expect(brick.look == "Wall.mat" + cut(kept, 9, len_of(kept)), "the objects follow, with their values: " + brick.look)
do_action("window Scene")
nothing()
frame()
expect(brick.look_n >= 20, "and still wear it")
asset_menu = ["material", "Lava.mat", "Lava"]
sel = brick.id
do_action("use asset")
expect(brick.look == "Lava.mat", "put on the selection")
do_action("view asset")
nothing()
frame()
picture("viewer")
trash_asset(["material", "Lava.mat", "Lava"])
do_action("window Scene")
wait_shaders()
expect(brick.look_n == 0 and brick.mat == null, "without its file an object looks plain")
var path = asset_file("materials", "Rust.mat")
write_text(path, join(split_string(read_text(path), "amount\t0.5"), "amount\t0.9"))
refresh_files()
expect(find_in(material_named("Rust.mat").text, "amount\t0.9") > 0, "what another program changes is read")
var last_error = ""
for l in log_lines then
  if l[3] then
    last_error = l[0]
  end
end
expect(last_error == "", "no error in the Console: " + last_error)
expect(gl_error() == 0, "no complaint of the graphics card at the end")
if bad == 0 then
  print("Shader: all checks passed")
end
