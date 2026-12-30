# Painting tilemaps: the brushes in the Scene view and the palette in the Inspector. The maps themselves are in tiles.arc.
import "./level.arc"

var TILE_TOOLS = [["paint", "Paint", "brush", "b"], ["erase", "Erase", "close", "d"], ["rect", "Area", "square", "u"], ["fill", "Fill", "drop", "g"], ["pick", "Pick", "search", "i"]]
var tile_tool = ""               # "" = the mouse selects as usual
var tile_picks = [1]             # numbers of the chosen tiles; several are mixed
var tile_mouse = null            # [column, row] under the mouse
var tile_from = null             # where the stroke or the rectangle began
var tile_works = false
var tile_erases = false          # Shift was down when the stroke began
var TILE_PICTURE = "ready_tiles.png"
# What a new map can paint at once: [name, kind, place on the picture, solid, pictures]. 16 tiles in a row.
var READY_TILES = [
  ["Grass", "auto", 0, 1, 1], ["Stone", "auto", 4, 1, 1], ["Sand", "auto", 8, 1, 1], ["Snow", "auto", 12, 1, 1], ["Lake", "auto", 64, 1, 1], ["Path", "auto", 68, 0, 1], ["Castle Wall", "auto", 72, 1, 1], ["Brick Wall", "auto", 76, 1, 1],
  ["Crate", "pic", 128, 1, 1], ["Planks", "pic", 129, 1, 1], ["Metal", "pic", 130, 1, 1], ["Star Block", "pic", 131, 1, 1], ["Glass", "pic", 132, 1, 1], ["Door", "pic", 133, 0, 1], ["Window", "pic", 134, 0, 1], ["Ladder", "pic", 135, 0, 1],
  ["Spikes", "pic", 136, 0, 1], ["Fence", "pic", 137, 0, 1], ["Sign", "pic", 138, 0, 1], ["Rock", "pic", 139, 0, 1], ["Bush", "pic", 140, 0, 1], ["Mushroom", "pic", 141, 0, 1], ["Cloud Left", "pic", 142, 0, 1], ["Cloud Right", "pic", 143, 0, 1],
  ["Coin", "pic", 144, 0, 4], ["Gem", "pic", 148, 0, 4], ["Torch", "pic", 152, 0, 4], ["Water", "pic", 156, 0, 4], ["Lava", "pic", 160, 0, 4], ["Tall Grass", "pic", 164, 0, 1], ["Red Flower", "pic", 165, 0, 1], ["Blue Flower", "pic", 166, 0, 1],
  ["White Flower", "pic", 167, 0, 1], ["Meadow", "pic", 176, 0, 1], ["Meadow Dark", "pic", 177, 0, 1], ["Meadow Yellow", "pic", 178, 0, 1], ["Meadow Pink", "pic", 179, 0, 1], ["Earth", "pic", 180, 0, 1], ["Beach", "pic", 181, 0, 1], ["Snow Floor", "pic", 182, 0, 1],
  ["Gravel", "pic", 183, 0, 1], ["Wood Floor", "pic", 184, 0, 1], ["Dark Wood", "pic", 185, 0, 1], ["Carpet", "pic", 186, 0, 1], ["Chess Floor", "pic", 187, 0, 1], ["Warm Floor", "pic", 188, 0, 1]
]

fn new_tilemap(stand) then
  if file_named(TILE_PICTURE) == "" then            # every project gets its own copy, so it can be painted over
    set_env("ASSET", ROOT + "/core/" + TILE_PICTURE)
    set_env("ASSET_TO", asset_file("textures", TILE_PICTURE))
    system("cp -- \"$ASSET\" \"$ASSET_TO\"")
    refresh_files()
  end
  var l = TileMap()
  l.name = free_file("tilemap", ".tiles")
  l.stand = stand
  l.sheet = TILE_PICTURE
  if not stand then
    l.w = 32
    l.h = 32
  end
  for k in READY_TILES then
    append_list(l.kinds, [k[0], k[1], to_string(k[2]), k[3] == 1, k[4]])
  end
  for i in range(0, l.w * l.h) then
    append_list(l.cells, 0)
  end
  write_text(asset_file("models", l.name), tiles_text(l))
  refresh_files()
  var at = spot_ahead()
  var t = new_thing(free_name(["Tile Floor", "Tilemap"][stand]), l.name)
  t.x = round_to(at[0], 1) + 0.0
  t.z = round_to(at[2], 1) + 0.0
  t.y = [0.0, l.h / 2.0][stand]
  var size = model_of(l.name).size
  t.sx = size[0]
  t.sy = size[1]
  t.sz = size[2]
  t.r = 1.0
  t.g = 1.0
  t.b = 1.0
  add_part(t, "tile_collider")
  if flat_view then
    add_part(t, "flat_layer")
  end
  link_things()
  sel = t.id
  also = []
  tile_tool = "paint"
  tile_picks = [[34, 1][stand]]
  show_tab("Inspector")
  show_tab("Scene")
  say("Choose a tile in the Inspector and paint in the Scene. Shift takes tiles away.")
  return t
end

# ---- painting ----
fn tile_middle(t, l, x, y) then            # the middle of a tile in the scene
  var a = (x + 0.5) / l.w - 0.5
  var b = (y + 0.5) / l.h - 0.5
  if l.stand then
    return to_world(t, [t.sx, t.sy, t.sz], [a, b, 0.0])
  end
  return to_world(t, [t.sx, t.sy, t.sz], [a, 0.0, 0 - b])
end
fn tile_things(t, l, x, y) then            # the prefabs that were painted here
  var out = []
  for o in things then
    if o.parent == t.id and o.prefab != "" then
      var c = tile_of_place(t, o.x, o.y, o.z)
      if c != null then
        if c[0] == x and c[1] == y then
          append_list(out, o)
        end
      end
    end
  end
  return out
end
fn paint_tile(t, l, x, y) then             # with one of the chosen tiles
  if x < 0 or y < 0 or x >= l.w or y >= l.h or len_of(tile_picks) == 0 then
    return 0
  end
  var v = tile_picks[clamp(to_int(random_part() * len_of(tile_picks)), 0, len_of(tile_picks) - 1)]
  if v > len_of(l.kinds) then
    return 0
  end
  if l.kinds[v - 1][1] != "prefab" then
    put_tile(l, x, y, v)
    return 0
  end
  var name = l.kinds[v - 1][2]
  if name == inside_prefab or not exists(prefab_path(name)) then
    say("The prefab " + name + " cannot be put here.")
    return 0
  end
  for o in tile_things(t, l, x, y) then
    if o.prefab == name then
      return 0
    end
  end
  var at = tile_middle(t, l, x, y)
  var o = add_prefab(name, at[0], at[1], at[2])
  link_things()
  if not l.stand then
    stand_at(o, at[0], at[1], at[2])
  end
  o.parent = t.id
  link_things()
end
fn erase_tile(t, l, x, y) then
  put_tile(l, x, y, 0)
  for o in tile_things(t, l, x, y) then
    delete_thing(o)
  end
end
fn one_tile(t, l, x, y) then
  if tile_erases then
    erase_tile(t, l, x, y)
  else
    paint_tile(t, l, x, y)
  end
end
fn tile_line(t, l, a, b) then              # a quick hand leaves no gaps
  var n = clamp(abs(b[0] - a[0]), abs(b[1] - a[1]), 100000)
  for i in range(1, n + 1) then
    one_tile(t, l, floor(a[0] + (b[0] - a[0]) * (i + 0.0) / n + 0.5), floor(a[1] + (b[1] - a[1]) * (i + 0.0) / n + 0.5))
  end
end
fn tile_box(a, b) then                     # [lowest column, lowest row, highest, highest]
  return [clamp(a[0], -100000, b[0]), clamp(a[1], -100000, b[1]), clamp(a[0], b[0], 100000), clamp(a[1], b[1], 100000)]
end
fn fill_tiles(t, l, x, y) then             # everything of one kind that hangs together
  if x < 0 or y < 0 or x >= l.w or y >= l.h then
    return 0
  end
  var was = l.cells[y * l.w + x]
  for v in tile_picks then
    if not tile_erases then
      if v > len_of(l.kinds) or l.kinds[clamp(v, 1, len_of(l.kinds)) - 1][1] == "prefab" then
        say("Prefabs are painted one by one.")
        return 0
      end
    end
  end
  var seen = []
  for i in range(0, l.w * l.h) then
    append_list(seen, false)
  end
  var todo = [y * l.w + x]
  seen[y * l.w + x] = true
  var found = []
  while len_of(todo) > 0 then
    var i = todo[len_of(todo) - 1]
    pop_list(todo)
    append_list(found, i)
    var r = to_int(i / l.w)
    var c = i - r * l.w
    for q in [[c - 1, r], [c + 1, r], [c, r - 1], [c, r + 1]] then
      if q[0] >= 0 and q[1] >= 0 and q[0] < l.w and q[1] < l.h then
        var k = q[1] * l.w + q[0]
        if not seen[k] and l.cells[k] == was then
          seen[k] = true
          append_list(todo, k)
        end
      end
    end
  end
  for i in found then
    var r = to_int(i / l.w)
    one_tile(t, l, i - r * l.w, r)
  end
end
# Called by level_scene. Gives true when the brush keeps the mouse.
fn tile_scene(m, t, inside) then
  var l = tiles_of(t)
  if len_of(l.moments) > 0 then
    lively = true                          # coins turn while the map is selected
    scene_time = perf_counter()
  end
  tile_mouse = null
  if tile_tool == "" then
    tile_works = false
    return false
  end
  if (inside or tile_works) and steer == "" and not flying then
    var hit = tile_ray(t, l, [cam.x - t.x, cam.y - t.y, cam.z - t.z], mouse_ray(m))
    if hit != null then
      tile_mouse = [hit[1], hit[2]]
    end
  end
  if inside and clicked[1] and not held[354] and steer == "" and tile_mouse != null then
    var x = tile_mouse[0]
    var y = tile_mouse[1]
    if tile_tool == "pick" then
      if x >= 0 and y >= 0 and x < l.w and y < l.h then
        if l.cells[clamp(y, 0, l.h - 1) * l.w + clamp(x, 0, l.w - 1)] > 0 then
          tile_picks = [l.cells[y * l.w + x]]
          tile_tool = "paint"
        end
      end
      return true
    end
    first_state(l)
    tile_works = true
    tile_erases = held[353] == 1 or tile_tool == "erase"
    tile_from = tile_mouse
    if tile_tool == "fill" then
      fill_tiles(t, l, x, y)
    elif tile_tool != "rect" then
      one_tile(t, l, x, y)
    end
  elif tile_works and button[1] and tile_mouse != null then
    if tile_tool == "paint" or tile_tool == "erase" then
      if tile_mouse[0] != tile_from[0] or tile_mouse[1] != tile_from[1] then
        tile_line(t, l, tile_from, tile_mouse)
        tile_from = tile_mouse
      end
    end
  end
  if tile_works and not button[1] then
    if tile_tool == "rect" and tile_mouse != null then
      var b = tile_box(tile_from, tile_mouse)
      for y in range(clamp(b[1], 0, l.h), clamp(b[3] + 1, 0, l.h)) then
        for x in range(clamp(b[0], 0, l.w), clamp(b[2] + 1, 0, l.w)) then
          one_tile(t, l, x, y)
        end
      end
    end
    tile_works = false
    keep_land(l)
  end
  return true
end
fn tile_keys() then                        # called by level_keys, true when a key was for the brushes
  if held[352] or held[354] or held[353] or active_tab == "Project" then
    return false
  end
  if was_hit(fresh, "esc") and tile_tool != "" then
    tile_tool = ""
    return true
  end
  for b in TILE_TOOLS then
    if was_hit(fresh, b[3]) then
      tile_tool = b[0]
      return true
    end
  end
  return false
end
fn draw_tile_tools(t) then                 # the frame of the map, its grid and the tile under the mouse
  var l = tiles_of(t)
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 2929)
  push()
  place_thing(t)
  scale(t.sx, t.sy, t.sz)
  if not l.stand then
    rotate(-90, 1, 0, 0)
  end
  scale(1.0 / l.w, 1.0 / l.h, 1)
  translate(0 - l.w / 2.0, 0 - l.h / 2.0, 0)
  if tile_tool != "" then
    ink([1, 1, 1], 0.10)
    wide_line(1)
    begin_shape(LINES)
    for x in range(1, l.w) then
      vertex(x, 0, 0)
      vertex(x, l.h, 0)
    end
    for y in range(1, l.h) then
      vertex(0, y, 0)
      vertex(l.w, y, 0)
    end
    end_shape()
  end
  ink(C_ORANGE, 0.9)
  wide_line(2)
  tile_frame([0, 0, l.w - 1, l.h - 1])
  if tile_mouse != null then
    var b = [tile_mouse[0], tile_mouse[1], tile_mouse[0], tile_mouse[1]]
    if tile_works and tile_tool == "rect" then
      b = tile_box(tile_from, tile_mouse)
    end
    b = [clamp(b[0], 0, l.w), clamp(b[1], 0, l.h), clamp(b[2], -1, l.w - 1), clamp(b[3], -1, l.h - 1)]
    if b[2] >= b[0] and b[3] >= b[1] then
      ink([1, 1, 1], 0.25)
      begin_shape(QUADS)
      vertex(b[0], b[1], 0)
      vertex(b[2] + 1, b[1], 0)
      vertex(b[2] + 1, b[3] + 1, 0)
      vertex(b[0], b[3] + 1, 0)
      end_shape()
      ink([1, 1, 1], 0.95)
      tile_frame(b)
    end
  end
  pop()
  gl_i("glEnable", 2929)
end
fn tile_frame(b) then
  begin_shape(2)
  vertex(b[0], b[1], 0)
  vertex(b[2] + 1, b[1], 0)
  vertex(b[2] + 1, b[3] + 1, 0)
  vertex(b[0], b[3] + 1, 0)
  end_shape()
end

# ---- the palette ----
fn tile_swatch(l, k, x, y, size) then
  if k[1] == "color" then
    fill(tile_color(k), x, y, size, size)
  elif k[1] == "prefab" then
    fill(C_FIELD, x, y, size, size)
    icon("cube", x + size / 2 - 8, y + size / 2 - 8, 16, C_BLUE)
  else
    fill(shade("7FA6C4"), x, y, size, size)
    if l.tex[0] != 0 then
      sheet_piece(l, tile_part(l, to_int(k[2])), x, y, size, size)
    end
  end
end
fn sheet_piece(l, p, x, y, w, h) then
  gl_i("glEnable", 3553)
  gl_ii("glBindTexture", 3553, l.tex[0])
  ink([1, 1, 1], 1)
  begin_shape(QUADS)
  for q in [[p[0], p[1], 0, 0], [p[2], p[1], w, 0], [p[2], p[3], w, h], [p[0], p[3], 0, h]] then
    c_run(texcoord_f, SIG_FF, [q[0], q[1]])
    vertex(x + q[2], y + q[3], 0)
  end
  end_shape()
  gl_i("glDisable", 3553)
end
fn swatch_frame(x, y, w, h, c) then
  line_2d(x, y, x + w, y, 2)
  line_2d(x, y + h, x + w, y + h, 2)
  line_2d(x, y, x, y + h, 2)
  line_2d(x + w, y, x + w, y + h, 2)
end
fn choose_tile(v) then                     # Shift or Ctrl adds
  if held[353] or held[352] then
    if contains(tile_picks, v) then
      tile_picks = without(tile_picks, v)
    else
      append_list(tile_picks, v)
    end
  else
    tile_picks = [v]
  end
  if tile_tool == "" or tile_tool == "erase" or tile_tool == "pick" then
    tile_tool = "paint"
  end
end
fn free_tile_name(l, word) then
  var name = word
  var n = 2
  while tile_number(l, name) > 0 then
    name = word + " " + to_string(n)
    n = n + 1
  end
  return name
end
fn add_tile(l, k) then
  first_state(l)
  append_list(l.kinds, k)
  tile_picks = [len_of(l.kinds)]
  tile_tool = "paint"
  keep_land(l)
end
fn drop_tile(l, v) then                    # takes a kind out of the palette and off the map
  first_state(l)
  for i in range(0, l.w * l.h) then
    if l.cells[i] == v then
      l.cells[i] = 0
    elif l.cells[i] > v then
      l.cells[i] = l.cells[i] - 1
    end
  end
  l.kinds = without_at(l.kinds, v - 1)
  tile_picks = [1]
  fresh_tiles(model_of(l.name))
  keep_land(l)
end
fn resize_tiles(l, w, h) then              # the lower left corner stays where it is
  w = to_int(clamp(w, 1, TILES_MOST))
  h = to_int(clamp(h, 1, TILES_MOST))
  if w == l.w and h == l.h then
    return 0
  end
  first_state(l)
  var cells = []
  for y in range(0, h) then
    for x in range(0, w) then
      if x < l.w and y < l.h then
        append_list(cells, l.cells[y * l.w + x])
      else
        append_list(cells, 0)
      end
    end
  end
  for t in shape_users(l.name) then
    var k = [t.sx, t.sy, t.sz]
    var up = (h / (l.h + 0.0) - 1) / 2
    var at = to_world(t, k, [(w / (l.w + 0.0) - 1) / 2, [0.0, up][l.stand], [0 - up, 0.0][l.stand]])
    t.x = at[0]
    t.y = at[1]
    t.z = at[2]
    t.sx = t.sx * w / l.w
    if l.stand then
      t.sy = t.sy * h / l.h
    else
      t.sz = t.sz * h / l.h
    end
  end
  l.w = w
  l.h = h
  l.cells = cells
  fresh_tiles(model_of(l.name))
  keep_land(l)
end
fn tile_cards(t) then
  var l = tiles_of(t)
  if card("Tilemap", "grid", null, null, "Choose a tile, then paint in the Scene. Shift takes away. Alt moves the camera.") then
    var w = floor((ins_w - 32) / 5)
    for i in range(0, 5) then
      var b = TILE_TOOLS[i]
      var x = ins_x + 12 + i * (w + 2)
      plate(C_LINE, x, ins_y, w, 42)
      plate([C_BUTTON, C_ON][tile_tool == b[0]], x, ins_y, w, 41)
      icon(b[2], x + w / 2 - 8, ins_y + 5, 16, C_WHITE)
      var words = fit(b[1], w - 4)
      label(words, x + (w - text_width(f_ui, words)) / 2, ins_y + 34, C_TEXT)
      if over(x, ins_y, w, 41) then
        hint("tiles" + b[0], b[1] + ": key " + capital(b[3]) + ". Esc puts it away.")
        if clicked[1] then
          tile_tool = [b[0], ""][tile_tool == b[0]]
          show_tab("Scene")
        end
      end
    end
    ins_y = ins_y + 50
    var size = 30
    var across = clamp(floor((ins_w - 24) / (size + 4)), 1, 100)
    for i in range(0, len_of(l.kinds)) then
      var down = to_int(i / across)
      var x = ins_x + 13 + (i - down * across) * (size + 4)
      var y = ins_y + down * (size + 4)
      tile_swatch(l, l.kinds[i], x, y, size)
      if contains(tile_picks, i + 1) then
        ink(C_ORANGE, 1)
        swatch_frame(x - 1, y - 1, size + 2, size + 2, C_ORANGE)
      end
      if over(x, y, size, size) then
        hint("tile" + to_string(i), l.kinds[i][0] + ["", " (solid)"][l.kinds[i][3] == true])
        if clicked[1] then
          choose_tile(i + 1)
        end
      end
    end
    ins_y = ins_y + (to_int((len_of(l.kinds) + across - 1) / across)) * (size + 4) + 4
    if len_of(tile_picks) > 1 then
      ins_y = ins_y + 2 + paragraph(to_string(len_of(tile_picks)) + " tiles are mixed by chance.", ins_x + 14, ins_y, ins_w - 28, C_DIM)
    else
      ins_y = ins_y + 2 + paragraph("Shift and a click choose several tiles, they are mixed by chance.", ins_x + 14, ins_y, ins_w - 28, C_DIM)
    end
  end
  var v = 0
  if len_of(tile_picks) == 1 then
    v = clamp(tile_picks[0], 0, len_of(l.kinds))
  end
  if v > 0 then
    one_tile_card(l, v)
  end
  if card("More Tiles", "plus", null, null, "Click a tile of the picture to add it to the palette.") then
    var w = ins_w - 24
    if l.tex[0] != 0 then
      var h = w * l.tex[2] / l.tex[1]
      fill(shade("7FA6C4"), ins_x + 12, ins_y, w, h)
      sheet_piece(l, [0, 0, 1, 1], ins_x + 12, ins_y, w, h)
      if over(ins_x + 12, ins_y, w, h) then
        var one = w / (l.tex[1] + 0.0)
        var c = clamp(floor((mouse_x - ins_x - 12) / one / (l.px + l.gap)), 0, sheet_across(l) - 1)
        var r = clamp(floor((mouse_y - ins_y) / one / (l.px + l.gap)), 0, sheet_down(l) - 1)
        ink([1, 1, 1], 1)
        swatch_frame(ins_x + 12 + c * (l.px + l.gap) * one, ins_y + r * (l.px + l.gap) * one, l.px * one, l.px * one, C_WHITE)
        if clicked[1] then
          pick_from_sheet(l, r * sheet_across(l) + c)
        end
      end
      ins_y = ins_y + h + 6
    end
    var half = floor((ins_w - 26) / 2)
    if ui_button("Add a Plain Color", ins_x + 12, ins_y, half, 22) then
      add_tile(l, [free_tile_name(l, "Color"), "color", "0.3,0.6,0.9", true, 1])
    end
    var options = []
    for p in prefabs then
      var short = cut(p, 0, len_of(p) - 7)
      append_list(options, [short, short])
    end
    if len_of(options) > 0 then
      var name = ui_choice("tile prefab", "", "Add a Prefab", options, ins_x + 14 + half, ins_y, half, 22)
      if name != "" then
        add_tile(l, [free_tile_name(l, name), "prefab", name, false, 1])
      end
    end
    ins_y = ins_y + 30
  end
  tile_settings(t, l)
  if l.waits and not button[1] and color_id == "" and focus == "" then      # one undo step per change
    l.waits = false
    keep_land(l)
  end
end
fn pick_from_sheet(l, n) then
  var across = sheet_across(l)
  var r = to_int(n / across)
  for i in range(0, len_of(l.kinds)) then
    var k = l.kinds[i]
    if k[1] == "pic" or k[1] == "auto" then
      var from = to_int(k[2])
      var fr = to_int(from / across)
      var dx = n - r * across - (from - fr * across)
      var wide = [k[4], 4][k[1] == "auto"]
      if dx >= 0 and dx < wide and r >= fr and r < fr + [1, 4][k[1] == "auto"] then
        choose_tile(i + 1)
        return 0
      end
    end
  end
  add_tile(l, [free_tile_name(l, "Tile"), "pic", to_string(n), true, 1])
end
fn one_tile_card(l, v) then
  var k = l.kinds[v - 1]
  if not card("Chosen Tile", "square", null, null, "") then
    return 0
  end
  var new = copy_list(k)
  var p = row("Name", "Scripts use it: set_tile(map, 3, 5, \"" + k[0] + "\")")
  new[0] = trim(ui_text("tile name", k[0], p[0], p[1], p[2], 19))
  if new[0] == "" or (new[0] != k[0] and tile_number(l, new[0]) > 0) then
    say("Every tile needs a name of its own.")
    new[0] = k[0]
  end
  if k[1] == "color" then
    p = row("Color", "")
    var c = ui_color("tile color", tile_color(k), p[0], p[1], p[2], 19)
    new[2] = num(round_to(c[0], 0.001)) + "," + num(round_to(c[1], 0.001)) + "," + num(round_to(c[2], 0.001))
    if c[0] == tile_color(k)[0] and c[1] == tile_color(k)[1] and c[2] == tile_color(k)[2] then
      new[2] = k[2]
    end
  end
  if k[1] != "prefab" then
    p = row("Solid", "The Tile Collider makes it hard.")
    new[3] = ui_check(k[3], p[0], p[1] + 2) == true
  end
  if k[1] == "pic" or k[1] == "auto" then
    p = row("Auto Edges", "Takes the edges from 4 x 4 tiles of the picture that begin here. The manual shows their order.")
    new[1] = ["pic", "auto"][ui_check(k[1] == "auto", p[0], p[1] + 2)]
  end
  if k[1] == "pic" then
    p = row("Pictures", "More than 1: the tiles to the right follow one after the other.")
    new[4] = to_int(clamp(ui_number("tile frames", k[4], 1, p[0], p[1], 60, 19), 1, 16))
  end
  var other = false
  for i in range(0, 5) then
    if new[i] != k[i] then
      other = true
    end
  end
  if other then
    first_state(l)
    l.kinds[v - 1] = new
    l.waits = true
    fresh_tiles(model_of(l.name))
  end
  if ui_button("Remove from the Palette", ins_x + 12, ins_y + 2, ins_w - 24, 22) then
    drop_tile(l, v)
  end
  ins_y = ins_y + 30
end
fn tile_settings(t, l) then
  if not card("Map", "gear", null, null, "") then
    return 0
  end
  var p = row("Tiles Across", "The lower left corner stays where it is.")
  var w = ui_number("tiles w", l.w, 1, p[0], p[1], 60, 19)
  p = row("Tiles Up", "")
  var h = ui_number("tiles h", l.h, 1, p[0], p[1], 60, 19)
  resize_tiles(l, w, h)
  var was = [l.stand, l.sheet, l.px, l.gap, l.speed]
  var cell = [t.sx, l.w * l.cell]
  p = row("Tile Size", "Metres along one side of a tile.")
  var now = round_to(t.sx / l.w, 0.001)
  var new = clamp(ui_number("tile size", now, 0.05, p[0], p[1], 60, 19), 0.01, 1000)
  if new != now then
    var k = new / now
    t.sx = t.sx * k
    if l.stand then
      t.sy = t.sy * k
    else
      t.sz = t.sz * k
    end
  end
  p = row("Lies Flat", "On: a floor. Off: it stands and looks at the camera.")
  var stand = ui_check(not l.stand, p[0], p[1] + 2) == 0
  p = row("Picture", "All tiles come from this one.")
  var options = []
  for f in texture_files then
    append_list(options, [f, f])
  end
  var sheet = ui_choice("tile sheet", l.sheet, l.sheet, options, p[0], p[1], p[2], 18)
  p = row("Tile Pixels", "The size of one tile in the picture.")
  var px = to_int(clamp(ui_number("tile px", l.px, 1, p[0], p[1], 60, 19), 1, 4096))
  p = row("Gap", "Empty pixels between two tiles of the picture.")
  var gap = to_int(clamp(ui_number("tile gap", l.gap, 1, p[0], p[1], 60, 19), 0, 4096))
  p = row("Moving Speed", "Pictures per second of tiles that move.")
  var speed = clamp(ui_slider("tile speed", l.speed, 0, 20, p[0], p[1], p[2], 19), 0, 100) + 0.0
  if stand != was[0] or sheet != l.sheet or px != l.px or gap != l.gap or speed != l.speed then
    first_state(l)
    if stand != was[0] then
      var high = t.sy
      t.sy = t.sz
      t.sz = high
    end
    l.stand = stand
    l.sheet = sheet
    l.px = px
    l.gap = gap
    l.speed = speed
    l.waits = true
    fresh_tiles(model_of(l.name))
  end
  p = row("Tint", "")
  take_color(t, ui_color("color", [t.r, t.g, t.b], p[0], p[1], p[2], 19))
  p = row("Emission", "Shines by itself, also in the dark.")
  t.glow = ui_slider("glow", t.glow, 0, 1, p[0], p[1], p[2], 19)
  var n = len_of(shape_users(t.shape))
  ins_y = ins_y + 2 + paragraph(["", to_string(n) + " objects show this map. "][n > 1] + "File: " + l.name, ins_x + 14, ins_y, ins_w - 28, C_DIM)
  if n > 1 then
    if ui_button("Make an Own Copy", ins_x + 12, ins_y + 2, ins_w - 24, 22) then
      own_copy(t)
    end
    ins_y = ins_y + 30
  end
end
fn tile_hulls_of(t, p) then      # the boxes a Tile Collider will make in the game
  return tile_hulls(t, to_float(value_of(p, "deep", "1")), to_float(value_of(p, "high", "2")), value_of(p, "ground", "true") == "true", null)
end
fn tile_lines(t, p) then         # drawn like the lines of other colliders
  place_thing(t)
  begin_shape(LINES)
  for h in tile_hulls_of(t, p) then
    for a in [[1, 0, 0], [0, 1, 0], [0, 0, 1]] then
      for u in [-1, 1] then
        for v in [-1, 1] then
          for w in [-1, 1] then
            var q = [[w, u, v], [u, w, v], [u, v, w]][a[1] + a[2] * 2]
            vertex(h.cx + q[0] * h.ex, h.cy + q[1] * h.ey, h.cz + q[2] * h.ez)
          end
        end
      end
    end
  end
  end_shape()
end
