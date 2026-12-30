# The Sprites panel: cuts a picture into parts and makes movements of them. The result is a .frames file, see flat.arc.
import "./tile_panel.arc"

var sp_file = ""                 # the .frames file that is open
var sp = null                    # its FlatPic, the same one the Scene view draws
var sp_text = ""                 # what is in the file
var sp_sel = []                  # numbers of the chosen parts, in the order they were clicked
var sp_move = 0                  # the chosen movement
var sp_at = -1                   # and the chosen picture of it
var sp_clock = 0.0
var sp_play = true
var sp_zoom = 0.0                # 0 = all of it fits
var sp_x = 0.0
var sp_y = 0.0
var sp_cut = [8, 1]              # columns and rows
var sp_top = 0.0
var sp_for = null                # [picture, for which one the menu was opened]
var LOOP_WORDS = [["loop", "Again and Again"], ["once", "Once"], ["back", "There and Back"]]
fn open_frames(name) then
  sp_file = name
  sp = flat_pic(name)
  sp_text = frames_text(sp)
  sp_sel = []
  sp_move = 0
  sp_at = -1
  sp_zoom = 0.0
  show_tab("Sprites")
end
# A picture gets its .frames file, or the one it has is opened.
fn frames_for(picture) then
  var word = split_string(last_name(picture), ".")[0]
  for f in project_files then
    if ends_with(f, ".frames") then
      if flat_pic(last_name(f)).file == picture then
        open_frames(last_name(f))
        return 0
      end
    end
  end
  var p = FlatPic()
  p.file = picture
  p.pixels = setting("pixels_2d") + 0.0
  var size = flat_texture(picture)
  append_list(p.cells, [0, 0, size[1], size[2], -1.0, -1.0, ""])
  var name = word + ".frames"
  var i = 2
  while file_named(name) != "" then
    name = word + "_" + to_string(i) + ".frames"
    i = i + 1
  end
  write_text(own_file(PROJECT + "/textures/" + name), frames_text(p))
  refresh_files()
  open_frames(name)
end
fn sp_keep() then                # writes what was changed, and shows it in the scene
  var now = frames_text(sp)
  if now != sp_text then
    sp_text = now
    write_text(own_file(asset_file("textures", sp_file)), now)
    sp.version = sp.version + 1
    for f in flat_items then
      f.picture = "?"
    end
  end
end
fn sp_state() then               # for undo
  if sp == null then
    return ["", ""]
  end
  return [sp_file, sp_text]
end
fn put_sp(name, text) then       # undo
  if name != "" and exists(asset_file("textures", name)) then
    if sp_file != name then
      open_frames(name)
    end
    if text != sp_text then
      frames_from(sp, text)
      flat_dress(sp)
      sp_sel = []
      sp_keep()
    end
  end
end

# ---- cutting ----
fn cell_empty(mem, w, h, c) then               # looks at 256 places of it
  for j in range(0, 16) then
    for i in range(0, 16) then
      if pixel_alpha(mem, w, h, to_int(c[0] + (i + 0.5) * c[2] / 16), to_int(c[1] + (j + 0.5) * c[3] / 16)) > 12 then
        return false
      end
    end
  end
  return true
end
fn cut_grid(p, cols, rows) then
  var out = []
  var w = to_int(p.w / cols)
  var h = to_int(p.h / rows)
  if w < 1 or h < 1 then
    return p.cells
  end
  var px = picture_pixels(asset_file("textures", p.file))
  for y in range(0, rows) then
    for x in range(0, cols) then
      var c = [x * w, y * h, w, h, -1.0, -1.0, ""]
      var empty = false
      if px[0] != null then
        empty = cell_empty(px[0], px[1], px[2], c)
      end
      if not empty then
        append_list(out, c)
      end
    end
  end
  if px[0] != null then
    call(libc, "free", [V, P], [px[0]])
  end
  return out
end
# Finds the single drawings: what hangs together is one part. shortcut: looks at 160 x 160 places, gaps smaller than one of them join
fn cut_auto(p) then
  var px = picture_pixels(asset_file("textures", p.file))
  if px[0] == null then
    return p.cells
  end
  var step = clamp(to_int(([p.w, p.h][p.h > p.w] + 159) / 160), 1, 10000)
  var nx = to_int((p.w + step - 1) / step)
  var ny = to_int((p.h + step - 1) / step)
  var full = []
  for y in range(0, ny) then
    for x in range(0, nx) then
      var a = 0
      for q in [[0.25, 0.25], [0.75, 0.25], [0.25, 0.75], [0.75, 0.75]] then
        a = a + (pixel_alpha(px[0], px[1], px[2], to_int((x + q[0]) * step), to_int((y + q[1]) * step)) > 12)
      end
      append_list(full, a > 0)
    end
  end
  call(libc, "free", [V, P], [px[0]])
  var boxes = []
  for i in range(0, nx * ny) then
    if full[i] then
      full[i] = false
      var todo = [i]
      var x0 = nx
      var y0 = ny
      var x1 = 0
      var y1 = 0
      var n = 0
      while len_of(todo) > 0 then
        var at = todo[len_of(todo) - 1]
        pop_list(todo)
        n = n + 1
        var y = to_int(at / nx)
        var x = at - y * nx
        x0 = to_int(clamp(x, 0, x0))
        y0 = to_int(clamp(y, 0, y0))
        x1 = to_int(clamp(x, x1, nx))
        y1 = to_int(clamp(y, y1, ny))
        for v in range(clamp(y - 1, 0, ny - 1), clamp(y + 1, 0, ny - 1) + 1) then
          for u in range(clamp(x - 1, 0, nx - 1), clamp(x + 1, 0, nx - 1) + 1) then
            if full[v * nx + u] then
              full[v * nx + u] = false
              append_list(todo, v * nx + u)
            end
          end
        end
      end
      if n > 3 then              # not a single speck
        append_list(boxes, [x0, y0, x1 + 1, y1 + 1])
      end
    end
  end
  # in reading order: a new row begins below the middle of the one before
  var out = []
  while len_of(boxes) > 0 then
    var top = boxes[0]
    for b in boxes then
      if b[1] < top[1] then
        top = b
      end
    end
    var line = (top[1] + top[3]) / 2.0
    var row2 = []
    var rest = []
    for b in boxes then
      if b[1] < line then
        append_list(row2, b)
      else
        append_list(rest, b)
      end
    end
    while len_of(row2) > 0 then
      var first = 0
      for i in range(0, len_of(row2)) then
        if row2[i][0] < row2[first][0] then
          first = i
        end
      end
      var b = row2[first]
      append_list(out, [b[0] * step, b[1] * step, clamp(b[2] * step, 0, p.w) - b[0] * step, clamp(b[3] * step, 0, p.h) - b[1] * step, -1.0, -1.0, ""])
      row2 = frames_without(row2, first)
    end
    boxes = rest
  end
  return [out, p.cells][len_of(out) == 0]
end
fn frames_without(list, at) then
  var out = []
  for i in range(0, len_of(list)) then
    if i != at then
      append_list(out, list[i])
    end
  end
  return out
end
fn set_cells(list) then          # movements only keep the numbers that still exist
  sp.cells = list
  sp_sel = []
  for m in sp.moves then
    var good = []
    for q in m.frames then
      if q < len_of(list) then
        append_list(good, q)
      end
    end
    m.frames = good
  end
end
fn drop_cells(list) then         # these parts go, the others get new numbers
  var new = []
  var left = []
  for i in range(0, len_of(sp.cells)) then
    append_list(new, [len_of(left), -1][contains(list, i)])
    if new[i] >= 0 then
      append_list(left, sp.cells[i])
    end
  end
  if len_of(left) == 0 then
    say("One part has to stay.")
    return 0
  end
  sp.cells = left
  sp_sel = []
  for m in sp.moves then
    var good = []
    for q in m.frames then
      if new[q] >= 0 then
        append_list(good, new[q])
      end
    end
    m.frames = good
  end
end

# ---- drawing ----
fn frame_2d(x, y, w, h, thick) then
  line_2d(x, y, x + w, y, thick)
  line_2d(x + w, y, x + w, y + h, thick)
  line_2d(x + w, y + h, x, y + h, thick)
  line_2d(x, y + h, x, y, thick)
end
fn sprites_panel(x, y, w, h, dt) then
  fill(C_HEAD, x, y, w, 28)
  var list = [["", "Cut before"]]
  for a in all_assets then
    if a[0] == "frames" then
      append_list(list, [a[1], a[1]])
    end
  end
  append_list(list, ["", "Cut a picture"])
  for f in texture_files then
    append_list(list, [f, f])
  end
  var new = ui_choice("sp file", sp_file, [sp_file, "Choose a picture"][sp_file == ""], list, x + 8, y + 5, 200, 18)
  if new != sp_file and new != "" then
    if ends_with(new, ".frames") then
      open_frames(new)
    else
      frames_for(new)
    end
  end
  for kind in ["picture", "frames"] then
    if dropped_on(kind, x, y, w, h) then
      if kind == "frames" then
        open_frames(carry[1])
      else
        frames_for(carry[1])
      end
      carry = null
    end
  end
  if sp != null then
    if not exists(asset_file("textures", sp_file)) then
      sp = null
      sp_file = ""
    end
  end
  if sp == null then
    paragraph("Choose a picture above, or drop one here. Cut it into parts, then click the parts of a movement one after the other and press New Movement.", x + 14, y + 50, clamp(w - 28, 60, 520), C_DIM)
    return 0
  end
  if ui_button("Put into Scene", x + 216, y + 5, 100, 18) then
    put_sprite(sp_file, [round_to(cam.x, 0.5), round_to(cam.y, 0.5), 0.0])
    show_tab("Scene")
  end
  label(to_string(len_of(sp.cells)) + " parts, " + to_string(sp.w) + " x " + to_string(sp.h) + " pixels", x + 326, y + 18, C_DIM)
  var side = clamp(floor(w * 0.38), 240, 330)
  sp_sheet(x, y + 29, w - side, h - 29)
  fill(C_LINE, x + w - side, y + 29, 1, h - 29)
  sp_side(x + w - side + 1, y + 29, side - 1, h - 29, dt)
  sp_keep()
end
fn sp_sheet(x, y, w, h) then     # the whole picture with its parts
  fill(shade("242424"), x, y, w, h)
  window_clip(x, y, w, h)
  var fits = clamp([(w - 20) / sp.w, (h - 20) / sp.h][(h - 20) / sp.h < (w - 20) / sp.w], 0.01, 16)
  var inside = over(x, y, w, h)
  if inside and wheel != 0 then
    var k0 = [sp_zoom, fits][sp_zoom == 0]
    var k1 = clamp(k0 * 1.15 ^ wheel, 0.05, 32)
    if sp_zoom == 0 then
      sp_x = (w - sp.w * fits) / 2
      sp_y = (h - sp.h * fits) / 2
    end
    sp_x = mouse_x - x - (mouse_x - x - sp_x) * k1 / k0
    sp_y = mouse_y - y - (mouse_y - y - sp_y) * k1 / k0
    sp_zoom = k1
  end
  if inside and (button[2] or button[3]) and sp_zoom > 0 then
    sp_x = sp_x + look_x
    sp_y = sp_y + look_y
    cursor = 9
  end
  var k = sp_zoom
  var ox = x + sp_x
  var oy = y + sp_y
  if k == 0 then
    k = fits
    ox = x + (w - sp.w * k) / 2
    oy = y + (h - sp.h * k) / 2
  end
  fill(shade("3A3F45"), ox, oy, sp.w * k, sp.h * k)
  cut_2d(sp, [0, 0, sp.w, sp.h], ox, oy, sp.w * k, sp.h * k, [1, 1, 1])
  var hit = -1
  for i in range(0, len_of(sp.cells)) then
    var c = sp.cells[i]
    var chosen = contains(sp_sel, i)
    var cx = ox + c[0] * k
    var cy = oy + c[1] * k
    ink([C_OVER, C_ORANGE][chosen], 0.35 + 0.65 * chosen)
    frame_2d(cx, cy, c[2] * k, c[3] * k, 1 + chosen)
    if c[2] * k > 22 then
      label(to_string(i), cx + 3, cy + 12, [C_DIM, C_ORANGE][chosen])
    end
    if inside and mouse_x >= cx and mouse_x < cx + c[2] * k and mouse_y >= cy and mouse_y < cy + c[3] * k then
      hit = i
    end
  end
  if inside and clicked[1] then
    if hit < 0 then
      sp_sel = []
    elif held[353] or held[352] then           # Shift adds, a second click takes away
      if contains(sp_sel, hit) then
        sp_sel = without(sp_sel, hit)
      else
        append_list(sp_sel, hit)
      end
    else
      sp_sel = [hit]
    end
  end
  window_unclip()
end
fn sp_title(words) then
  fill(C_HEAD, ins_x, ins_y + 2, ins_w, 21)
  bold(words, ins_x + 10, ins_y + 17, C_TEXT)
  ins_y = ins_y + 27
end
fn sp_side(x, y, w, h, dt) then
  var keep = [ins_x, ins_y, ins_w]
  if over(x, y, w, h) and wheel != 0 then
    sp_top = sp_top - wheel * 40
  end
  window_clip(x, y, w, h)
  ins_x = x
  ins_y = y - sp_top
  ins_w = w
  sp_title("Cut")
  var q = row("Columns, Rows", "How many parts lie side by side, and in how many rows.")
  sp_cut[0] = to_int(clamp(ui_number("sp cols", sp_cut[0], 1, q[0], q[1], q[2] / 2 - 3, 19), 1, 256))
  sp_cut[1] = to_int(clamp(ui_number("sp rows", sp_cut[1], 1, q[0] + q[2] / 2, q[1], q[2] / 2, 19), 1, 256))
  if ui_button("Cut into a Grid", x + 16, ins_y + 2, w / 2 - 22, 20) then
    set_cells(cut_grid(sp, sp_cut[0], sp_cut[1]))
  end
  if ui_button("Find the Parts", x + w / 2 + 4, ins_y + 2, w / 2 - 20, 20) then
    set_cells(cut_auto(sp))
  end
  ins_y = ins_y + 30
  q = row("Pixels per Metre", "How large the picture is in the game.")
  sp.pixels = clamp(ui_number("sp pixels", sp.pixels, 1, q[0], q[1], q[2], 19), 1, 10000) + 0.0
  q = row("Normal Map", "A second picture of the same size that says how the surface is bent, for 2D Lamps.")
  sp.bump = ui_pick("sp bump", sp.bump, "texture", "picture", q[0], q[1], q[2], 19)
  if len_of(sp_sel) > 0 then
    var c = sp.cells[sp_sel[0]]
    sp_title([to_string(len_of(sp_sel)) + " Parts", "Part " + to_string(sp_sel[0])][len_of(sp_sel) == 1])
    if len_of(sp_sel) == 1 then
      q = row("Name", "Scripts and the field Part of a Sprite can use it.")
      c[6] = ui_text("sp name", c[6], q[0], q[1], q[2], 19)
      for i in [0, 1, 2, 3] then
        q = row(["Left", "Top", "Width", "Height"][i], "In pixels of the picture.")
        c[i] = to_int(clamp(ui_number("sp cell " + to_string(i), c[i], 1, q[0], q[1], q[2], 19), [0, 0, 1, 1][i], [sp.w - 1, sp.h - 1, sp.w - c[0], sp.h - c[1]][i]))
      end
    end
    q = row("Pivot", "The place that lies on the object, from the lower left corner, 0 to 1. Empty fields of the Sprite count when both are -1.")
    var px = clamp(ui_number("sp pivot x", c[4], 0.05, q[0], q[1], q[2] / 2 - 3, 19), -1, 1) + 0.0
    var py = clamp(ui_number("sp pivot y", c[5], 0.05, q[0] + q[2] / 2, q[1], q[2] / 2, 19), -1, 1) + 0.0
    if px != c[4] or py != c[5] then
      for i in sp_sel then       # for all chosen ones at once
        sp.cells[i][4] = [px, 0.5][px < 0 and py >= 0]
        sp.cells[i][5] = [py, 0.0][py < 0 and px >= 0]
      end
    end
    if ui_button("Remove", x + 16, ins_y + 2, 80, 20) then
      drop_cells(sp_sel)
    end
    if ui_button("New Movement", x + 102, ins_y + 2, 110, 20) then
      new_movement()
    end
    ins_y = ins_y + 30
  end
  sp_movements(x, w, dt)
  sp_top = clamp(sp_top, 0, clamp(ins_y + sp_top - y - h + 20, 0, 100000))
  window_unclip()
  ins_x = keep[0]
  ins_y = keep[1]
  ins_w = keep[2]
end
fn new_movement() then
  var m = FlatMove()
  var n = len_of(sp.moves) + 1
  m.name = "move" + to_string(n)
  while move_named(sp, m.name) != null then
    n = n + 1
    m.name = "move" + to_string(n)
  end
  m.frames = copy_list(sp_sel)
  m.events = []
  append_list(sp.moves, m)
  sp_move = len_of(sp.moves) - 1
  sp_at = -1
  sp_clock = 0.0
end
fn sp_movements(x, w, dt) then
  sp_title("Movements")
  if len_of(sp.moves) == 0 then
    ins_y = ins_y + paragraph("Click the parts of a movement one after the other, with Shift, and press New Movement.", x + 14, ins_y + 4, w - 28, C_DIM) + 8
    return 0
  end
  for i in range(0, len_of(sp.moves)) then
    var m = sp.moves[i]
    if i == sp_move then
      fill(C_ACCENT, x + 6, ins_y, w - 12, 19)
    end
    label(m.name, x + 16, ins_y + 14, C_TEXT)
    label(to_string(len_of(m.frames)) + " pictures", x + w - 90, ins_y + 14, C_DIM)
    if over(x + 6, ins_y, w - 12, 19) and clicked[1] then
      sp_move = i
      sp_at = -1
      sp_clock = 0.0
    end
    ins_y = ins_y + 20
  end
  sp_move = to_int(clamp(sp_move, 0, len_of(sp.moves) - 1))
  var m = sp.moves[sp_move]
  ins_y = ins_y + 6
  # the preview
  var high = 130
  fill(shade("3A3F45"), x + 16, ins_y, w - 32, high)
  var n = len_of(m.frames)
  if sp_play then
    sp_clock = sp_clock + dt
    lively = true
    if m.loop == "once" and sp_clock * m.speed > n + 6 then
      sp_clock = 0.0
    end
  end
  var now = 0
  if n > 0 then
    now = move_place(m, sp_clock)
    if sp_at >= 0 and not sp_play then
      now = clamp(sp_at, 0, n - 1)
    end
    cell_2d(sp, sp.cells[m.frames[now]], x + 20, ins_y + 4, w - 40, high - 8, [1, 1, 1])
  end
  if icon_button(["play", "pause"][sp_play], x + 20, ins_y + 4, 24, 20, false, "Plays the movement") then
    sp_play = not sp_play
  end
  ins_y = ins_y + high + 6
  # its pictures
  var each = 34
  var cols = clamp(floor((w - 32) / each), 1, 100)
  var over_one = -1
  for i in range(0, n) then
    var cx = x + 16 + (i - floor(i / cols) * cols) * each
    var cy = ins_y + floor(i / cols) * each
    fill([shade("2C2C2C"), shade("3F5368")][i == now], cx, cy, each - 2, each - 2)
    cell_2d(sp, sp.cells[m.frames[i]], cx + 1, cy + 1, each - 4, each - 4, [1, 1, 1])
    if i == sp_at then
      ink(C_ORANGE, 1)
      frame_2d(cx, cy, each - 2, each - 2, 1.5)
    end
    for e in m.events then
      if e[0] == i then
        icon("infodisc", cx + each - 12, cy, 9, C_YELLOW)
      end
    end
    if over(cx, cy, each - 2, each - 2) and clicked[1] then
      sp_at = i
      sp_play = false
    end
  end
  ins_y = ins_y + floor((n + cols - 1) / cols) * each + 4
  if len_of(sp_sel) > 0 then
    if ui_button("Add Chosen Parts", x + 16, ins_y, 122, 20) then
      m.frames = with_first(m.frames, sp_sel)
    end
  end
  if sp_at >= 0 and sp_at < n then
    if ui_button("Take Picture Out", x + 144, ins_y, 122, 20) then
      m.frames = frames_without(m.frames, sp_at)
      var left = []
      for e in m.events then
        if e[0] != sp_at then
          append_list(left, [e[0] - (e[0] > sp_at), e[1]])
        end
      end
      m.events = left
      sp_at = -1
      n = n - 1
    end
  end
  ins_y = ins_y + 27
  var q = row("Name", "What play_sprite(me, \"name\") plays.")
  var word = ui_text("sp move name", m.name, q[0], q[1], q[2], 19)
  if word != "" then
    m.name = word
  end
  q = row("Speed", "Pictures per second.")
  m.speed = clamp(ui_number("sp speed", m.speed, 1, q[0], q[1], q[2], 19), 0, 240) + 0.0
  q = row("Repeat", "")
  m.loop = ui_choice("sp loop", m.loop, word_for(LOOP_WORDS, m.loop), LOOP_WORDS, q[0], q[1], q[2], 18)
  if sp_at >= 0 and sp_at < n then
    q = row("Signal", "The chosen picture sends this to its own object, for sounds of steps or the moment of a hit.")
    var old = ""
    for e in m.events then
      if e[0] == sp_at then
        old = e[1]
      end
    end
    var word2 = ui_text("sp event", old, q[0], q[1], q[2], 19)
    if word2 != old then
      var left = []
      for e in m.events then
        if e[0] != sp_at then
          append_list(left, e)
        end
      end
      if word2 != "" then
        append_list(left, [sp_at, word2])
      end
      m.events = left
    end
  end
  if ui_button("Remove Movement", x + 16, ins_y + 4, 130, 20) then
    sp.moves = frames_without(sp.moves, sp_move)
    sp_at = -1
  end
  ins_y = ins_y + 32
end
fn frames_renamed(old, new) then               # the picture of a .frames file has another name now
  for f in project_files then
    if ends_with(f, ".frames") then
      var text = read_text(PROJECT + "/" + f)
      var now = join(split_string(join(split_string(text, "\npicture " + old + "\n"), "\npicture " + new + "\n"), "\nnormal " + old + "\n"), "\nnormal " + new + "\n")
      if now != text then
        write_text(PROJECT + "/" + f, now)
      end
    end
  end
  flat_pics = []
  sp = null
  sp_file = ""
end
