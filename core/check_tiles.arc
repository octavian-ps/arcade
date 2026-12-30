# Tests tilemaps in the editor: the file, painting with a fake mouse, edges, colliders, undo. Used by check.sh.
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
fn gl_error(words) then
  var e = call(gl, "glGetError", [I], [])
  expect(e == 0, words + " leaves no graphics error (" + to_string(e) + ")")
end
fn picture(name) then
  nothing()
  frame()
  nothing()
  editor_frame(0.016)
  if shot != "" then
    screenshot(shot + "/" + name + ".ppm")
  end
  show_frame()
end
fn move_to(p) then
  nothing()
  mouse_x = p[0]
  mouse_y = p[1]
  frame()
end
fn press(p) then
  move_to(p)
  nothing()
  clicks = 1
  clicked[1] = 1
  button[1] = 1
  frame()
end
fn let_go() then
  nothing()
  released[1] = button[1]
  button[1] = 0
  frame()
end
fn key(name, ctrl) then
  nothing()
  held[352] = ctrl
  hits = [key_number(name)]
  fresh = [key_number(name)]
  frame()
  held[352] = 0
  nothing()
  frame()
end
fn count(l) then
  var n = 0
  for v in l.cells then
    n = n + (v > 0)
  end
  return n
end
fn spot(t, x, y) then                 # where a tile is in the Scene view
  var at = tile_middle(t, tiles_of(t), x, y)
  return on_screen(axes(cam.rx, cam.ry, 0), at[0], at[1], at[2])
end
fn stroke(t, a, b) then
  press(spot(t, a[0], a[1]))
  move_to(spot(t, b[0], b[1]))
  let_go()
end
fn check_boxes(l, words) then              # the boxes cover every solid tile once and nothing else
  var seen = []
  for i in range(0, l.w * l.h) then
    append_list(seen, 0)
  end
  var n = 0
  for i in range(0, len_of(l.chunks)) then
    for b in tile_boxes(l, i, true) then
      n = n + 1
      for y in range(b[1], b[1] + b[3]) then
        for x in range(b[0], b[0] + b[2]) then
          seen[y * l.w + x] = seen[y * l.w + x] + 1
        end
      end
    end
  end
  var wrong = 0
  for i in range(0, l.w * l.h) then
    var want = 0
    if l.cells[i] > 0 then
      want = 0 + (l.kinds[l.cells[i] - 1][3] == true)
    end
    wrong = wrong + (seen[i] != want)
  end
  expect(wrong == 0, words + ": boxes fit the solid tiles, wrong: " + to_string(wrong))
  return n
end
for i in [1, 2, 3] then
  nothing()
  frame()
end

# ---- a new map ----
do_action("kit tilemap")
var t = thing_by_id(sel)
var l = tiles_of(t)
expect(l != null and exists(PROJECT + "/" + t.shape), "a new map with its file")
expect(exists(asset_file("textures", "ready_tiles.png")), "and the ready picture in the project")
expect(len_of(l.kinds) == 46 and l.tex[0] != 0, "with a palette, " + to_string(len_of(l.kinds)))
expect(t.parts[0].kind == "tile_collider", "and a collider")
nothing()
frame()
cam.x = t.x
cam.y = 10.0
cam.z = t.z + 24
cam.rx = 0.0
cam.ry = 0.0
expect(tile_tool == "paint", "ready to paint")

# ---- brushes ----
tile_picks = [1]
stroke(t, [4, 4], [15, 4])
expect(count(l) == 12, "one stroke paints 12 tiles, not " + to_string(count(l)))
expect(tile_at(t, 4, 4) == "Grass" and tile_at(t, 3, 4) == "" and tile_at(t, -1, 900) == "", "tile_at")
expect(tile_index(l, l.kinds[0], 5, 4, 1) == 0 + 2 * 16 * 0 + 16 * 2 + 2, "an end in a row has edges above and below, " + to_string(tile_index(l, l.kinds[0], 5, 4, 1)))
key("u", 0)
expect(tile_tool == "rect", "a key chooses the brush")
tile_picks = [8]
stroke(t, [20, 2], [25, 7])
expect(count(l) == 48, "a rectangle, " + to_string(count(l)))
key("z", 1)
expect(count(l) == 12, "undo takes the whole rectangle away, " + to_string(count(l)))
key("y", 1)
expect(count(l) == 48, "redo, " + to_string(count(l)))
t = thing_by_id(sel)
expect(tiles_of(t) != null, "the map is still selected")
key("g", 0)
tile_picks = [2]
stroke(t, [22, 4], [22, 4])
expect(tile_at(t, 20, 2) == "Stone" and tile_at(t, 25, 7) == "Stone" and count(l) == 48, "fill")
key("i", 0)
stroke(t, [6, 4], [6, 4])
expect(tile_tool == "paint" and tile_picks[0] == 1, "pick")
key("d", 0)
stroke(t, [4, 4], [6, 4])
expect(count(l) == 45, "erase, " + to_string(count(l)))
key("b", 0)
tile_picks = [30, 31, 32]
stroke(t, [4, 10], [30, 10])
var kinds_seen = []
for x in range(4, 31) then
  if not contains(kinds_seen, l.cells[10 * l.w + x]) then
    append_list(kinds_seen, l.cells[10 * l.w + x])
  end
end
expect(len_of(kinds_seen) > 1, "several tiles are mixed")
key("esc", 0)
expect(tile_tool == "", "Esc puts the brush away")
expect(check_boxes(l, "small map") == 2, "two blocks are two boxes")
gl_error("painting")

# ---- the file ----
var words = tiles_text(l)
var again = read_tiles(TileMap(), words)
expect(tiles_text(again) == words, "the file reads back the same")
do_action("save")
expect(read_text(asset_file("models", l.name)) == words, "saving writes the map")
for hurt in ["", "nonsense", "arcade-tiles 1\nsize 9999999 x\nrow 5 3*4", "arcade-tiles 1\nsize 4 4\ntile pic\ntile\nrow 1 2*1 x 9*9\nrow 99 1*1\nrow", "arcade-tiles 1\nstand\ncell 0\nsheet 0 0 none.png\ntile auto x 1 0 A\nsize 3 3\nrow 0 3*1"] then
  write_text(PROJECT + "/broken.tiles", hurt)
  var m = load_tiles("broken.tiles")
  expect(m.own != null and len_of(m.own.cells) == m.own.w * m.own.h, "a damaged file still gives a map")
end
system("rm \"$ENGINE_PROJECT/broken.tiles\"")
gl_error("damaged files")

# ---- a picture to look at ----
fn put(name, x, y) then
  put_tile(l, x, y, tile_number(l, name))
end
fn block(name, x0, y0, x1, y1) then
  for y in range(y0, y1 + 1) then
    for x in range(x0, x1 + 1) then
      put(name, x, y)
    end
  end
end
for i in range(0, l.w * l.h) then
  put_tile(l, i - to_int(i / l.w) * l.w, to_int(i / l.w), 0)
end
block("Grass", 0, 0, 14, 3)
block("Grass", 18, 0, 39, 2)
block("Lake", 15, 0, 17, 2)
block("Stone", 20, 6, 25, 7)
block("Brick Wall", 30, 3, 37, 9)
block("Castle Wall", 5, 8, 9, 11)
put("Door", 33, 3)
put("Window", 32, 6)
put("Torch", 35, 6)
for x in [20, 21, 22, 23, 24, 25] then
  put("Coin", x, 8)
end
put("Red Flower", 2, 4)
put("Bush", 6, 4)
put("Crate", 10, 4)
put("Sign", 12, 4)
put("Cloud Left", 12, 16)
put("Cloud Right", 13, 16)
add_tile(l, ["Blue", "color", "0.1,0.3,0.9", true, 1])
block("Blue", 27, 14, 30, 15)
keep_land(l)
picture("tiles_stand")
all_colliders = true
expect(len_of(tile_hulls_of(t, t.parts[0])) < 25, "few boxes, " + to_string(len_of(tile_hulls_of(t, t.parts[0]))))
check_boxes(l, "second map")
expect(len_of(l.moments) == 4, "coins and torches have 4 pictures")
resize_tiles(l, 50, 30)
expect(l.w == 50 and t.sx == 50 and t.sy == 30 and tile_at(t, 27, 14) == "Blue" and tile_at(t, 45, 25) == "", "a larger map keeps its tiles")
var where = tile_of_place(t, tile_middle(t, l, 7, 9)[0], tile_middle(t, l, 7, 9)[1], 0)
expect(where[0] == 7 and where[1] == 9, "tile_of_place")
drop_tile(l, tile_number(l, "Lake"))
expect(tile_at(t, 16, 1) == "" and tile_at(t, 33, 3) == "Door", "a kind taken out of the palette")
key("z", 1)
expect(tile_at(t, 16, 1) == "Lake", "and brought back")
rename_asset(["picture", "ready_tiles.png", "ready_tiles"], "my_tiles")
expect(tiles_of(find_thing("Tilemap")).sheet == "my_tiles.png", "a picture with a new name: " + tiles_of(find_thing("Tilemap")).sheet)
rename_asset(["model", l.name, "tilemap"], "level_one")
expect(exists(PROJECT + "/level_one.tiles") and find_thing("Tilemap").shape == "level_one.tiles", "a map with a new name")
gl_error("changes")

# ---- a floor, prefabs, walking ----
do_action("kit tilefloor")
t = thing_by_id(sel)
l = tiles_of(t)
for q in [["Meadow", 0, 0, 31, 31], ["Path", 14, 0, 16, 31], ["Path", 0, 14, 31, 16], ["Lake", 3, 20, 9, 27], ["Castle Wall", 20, 20, 28, 20], ["Castle Wall", 20, 20, 20, 28], ["Carpet", 21, 21, 28, 28]] then
  block(q[0], q[1], q[2], q[3], q[4])
end
keep_land(l)
cam.x = t.x
cam.y = 18.0
cam.z = t.z + 24
cam.rx = -40.0
cam.ry = 0.0
picture("tiles_floor")
if len_of(prefabs) > 0 then
  var n = len_of(things)
  add_tile(l, ["Tree", "prefab", cut(prefabs[0], 0, len_of(prefabs[0]) - 7), false, 1])
  one_tile(t, l, 5, 5)
  one_tile(t, l, 5, 5)
  expect(len_of(tile_things(t, l, 5, 5)) == 1, "a prefab is put on a tile once")
  erase_tile(t, l, 5, 5)
  expect(len_of(things) == n, "and taken away again")
end
expect(len_of(tile_hulls_of(t, t.parts[0])) > 1, "walls and ground")
picture("tiles_colliders")
gl_error("the floor")

# ---- large maps stay quick ----
var big = TileMap()
big.name = "big.tiles"
big.sheet = "my_tiles.png"
big.w = 200
big.h = 200
big.kinds = l.kinds
for i in range(0, 40000) then
  append_list(big.cells, 1 + to_int(i / 7) - to_int(i / 21) * 3)
end
write_text(asset_file("models", "big.tiles"), tiles_text(big))
var began = perf_counter()
var m = load_tiles("big.tiles")
expect(count(m.own) > 26000 and len_of(m.own.chunks) == 49, "a large map is complete, " + to_string(count(m.own)))
print("200 x 200 loaded in " + num(round_to(perf_counter() - began, 0.01)) + " s")
if bad == 0 then
  print("Tiles: all checks passed")
end
