# The Shader panel: materials made of blocks, files with the ending .mat. How they become GLSL is in material.arc.
# The page with the blocks is that of the Visual panel: before anything is drawn or clicked here, the material steps
# into viz and its companions (mat_enter), afterwards whatever was there comes back (mat_leave).
import "./mixer_panel.arc"

var MATERIAL_FOLDER = ROOT + "/core/materials"
var materials = []               # the .mat files of the project
var mat_on = false               # does viz hold the material at the moment?
var mat_state = [null, "", [], [60.0, 60.0], 1.0, [0, 0, 0, 0], null, null, [], null, null, null, "", "", 0, 0.0, [], null, 0.0, 0.0, 0, [], null]
var mat_other = null             # what the Visual panel had there
var mat_seen = ""                # the text that is on the screen as a material
var mat_begin = ""               # the ready material a new one starts as
var mat_form = "ball"
var mat_turn = 30.0
var mat_drag = false
var mat_moves = 0                # so many small pictures of this frame move by themselves
var mat_made = 0                 # and so many had to be prepared
var MAT_INK = [["number", shade("8FD18A")], ["color", shade("F0D25A")], ["vector", shade("B48CF2")], ["place", shade("6FB4FF")], ["any", shade("BDBDBD")]]

fn mat_enter() then              # returns whether it was inside already
  if mat_on then
    return true
  end
  mat_other = viz_state()
  viz_put(mat_state)
  mat_on = true
  return false
end
fn mat_leave(was) then
  if mat_on and not was then
    mat_state = viz_state()
    viz_put(mat_other)
    mat_on = false
  end
end
fn viz_state() then
  return [viz, viz_saved, viz_sel, viz_shift, viz_k, viz_box, viz_drag, viz_link, viz_bad, viz_field, viz_menu, viz_find, viz_need, viz_group, viz_at, viz_top, viz_offers, viz_fill, viz_mx, viz_my, viz_from_field, viz_rows, viz_rows_for]
end
fn viz_put(s) then
  viz = s[0]
  viz_saved = s[1]
  viz_sel = s[2]
  viz_shift = s[3]
  viz_k = s[4]
  viz_box = s[5]
  viz_drag = s[6]
  viz_link = s[7]
  viz_bad = s[8]
  viz_field = s[9]
  viz_menu = s[10]
  viz_find = s[11]
  viz_need = s[12]
  viz_group = s[13]
  viz_at = s[14]
  viz_top = s[15]
  viz_offers = s[16]
  viz_fill = s[17]
  viz_mx = s[18]
  viz_my = s[19]
  viz_from_field = s[20]
  viz_rows = s[21]
  viz_rows_for = s[22]
end

# ---- the file ----
fn material_text(v) then
  var s = visual_text(v)
  return "material\t1\n" + cut(s, 9, len_of(s))
end
fn open_material_name() then     # "Lava", or "" when none is open
  if mat_state[0] == null then
    return ""
  end
  return mat_state[0].name
end
fn open_material(name) then
  var was = mat_enter()
  save_material_now()
  viz = visual_from(name, read_text(asset_file("materials", name + ".mat")))
  viz_saved = material_text(viz)
  viz_sel = []
  viz_drag = null
  viz_link = null
  viz_field = null
  viz_menu = null
  viz_find = null
  viz_box = [0, 0, 0, 0]
  mat_seen = ""
  mat_leave(was)
end
fn save_material_now() then      # only between mat_enter and mat_leave
  if viz != null then
    var words = material_text(viz)
    if words != viz_saved then
      viz_saved = words
      write_text(own_file(asset_file("materials", viz.name + ".mat")), words)
    end
  end
end
fn keep_material() then          # writes it when it was changed
  if mat_state[0] != null or mat_on then
    var was = mat_enter()
    save_material_now()
    mat_leave(was)
  end
end
fn put_material(f) then          # undo: [name, text]
  if f[0] == "" then
    return 0
  end
  if open_material_name() != f[0] then
    open_material(f[0])
  end
  var was = mat_enter()
  if material_text(viz) != f[1] then
    viz = visual_from(f[0], f[1])
    viz_sel = []
    viz_field = null
    save_material_now()
    mat_show()
  end
  mat_leave(was)
end
fn close_material() then         # its file is gone, or somebody else has written it
  var was = mat_enter()
  viz = null
  viz_bad = []
  viz_drag = null
  viz_link = null
  viz_find = null
  viz_field = null
  mat_leave(was)
end
fn material_renamed(old, new) then           # "Lava.mat"
  for m in graph_list then
    if m.name == old then
      m.name = new
    end
  end
  if open_material_name() + ".mat" == old then
    mat_state[0].name = cut(new, 0, len_of(new) - 4)
  end
end
fn create_material(name, start) then
  if file_named(name + ".mat") != "" then
    complain("There is already a material named " + name + ".")
    return 0
  end
  keep_material()
  write_text(PROJECT + "/" + new_folder + name + ".mat", read_text(MATERIAL_FOLDER + "/" + [start, "Plain"][start == ""] + ".mat"))
  refresh_files()
  open_material(name)
  show_tab("Shader")
end
var mat_ready = []
fn ready_materials() then        # [name, what it is, Material]
  if len_of(mat_ready) == 0 then
    for f in list_files(MATERIAL_FOLDER, ".mat") then
      var m = Material()
      m.name = f
      m.alone = true
      var words = read_text(MATERIAL_FOLDER + "/" + f)
      compile_graph(m, words)
      append_list(mat_ready, [cut(f, 0, len_of(f) - 4), visual_from("", words).about, m])
    end
  end
  return mat_ready
end
fn read_materials() then         # with refresh_files: what another program changed, or what came and went
  materials = asset_names("material", "")
  var open = open_material_name() + ".mat"
  if open != ".mat" and not contains(materials, open) then
    close_material()
  end
  for m in graph_list then
    var path = asset_file("materials", m.name)
    if not exists(path) then
      if m.text != null then
        read_material(m)
      end
    else
      var words = read_text(path)
      if m.name == open and words != mat_state[1] then
        open_material(cut(open, 0, len_of(open) - 4))
        mat_state[1] = words
      elif m.name != open and words != m.text then
        read_material(m)
      end
    end
  end
end
fn mat_show() then               # what is on the page is what one sees, at once
  var words = material_text(viz)
  if words != mat_seen then
    mat_seen = words
    var m = material_named(viz.name + ".mat")
    if m.text != words then
      compile_graph(m, words)
    end
    viz_bad = []
    if m.error != "" then
      append_list(viz_bad, [m.error_at, m.error])
    end
  end
end
# Once in every frame: a dropped error of the last one, the shaders in the background, things that move.
fn materials_tick(dt) then
  mat_leave(false)
  graph_hold = is_shown("Shader") and not is_shown("Scene") and not is_shown("Viewer")
  if (graph_dirty or graph_next != null) and not graph_hold then
    lively = true
  end
  var t = thing_by_id(sel)
  var moves = mat_moves > 0
  if t != null and is_shown("Scene") then              # like the plants of a terrain, a material moves while it is selected
    if t.mat != null then
      moves = moves or graph_moves(t.mat)
    end
  end
  if moves then
    lively = true
    scene_time = scene_time + dt
  end
  mat_moves = 0
  mat_made = 0
end
fn graph_moves(m) then
  return find_in(join(m.parts, ""), "uTime") >= 0
end
# A picture of a material in a place of the window, cut off at the edges of the box around it.
fn material_picture(m, form, x, y, w, h, box, turn) then
  var top = clamp(y, box[1], 99999)
  var low = clamp(y + h, 0, box[1] + box[3])
  if low <= top or m.error != "" then
    return 0
  end
  if m.small == null then
    mat_made = mat_made + 1
    if mat_made > 1 then                     # one new one per frame, so that nothing stands still
      lively = true
      return 0
    end
  end
  var k = win_w / (ui_w + 0.0)
  gl_i("glEnable", 3089)
  call(gl, "glScissor", [V, I, I, I, I], [to_int(x * k), to_int((ui_h - low) * k), to_int(w * k), to_int((low - top) * k)])
  draw_sample(m, form, to_int(x * k), to_int((ui_h - y - h) * k), to_int(w * k), to_int(h * k), turn)
  unclip()
  begin_2d()
end

# ---- what differs from a visual script ----
fn mat_offers() then
  graph_block("output")          # reads the table when that has not happened yet
  for b in graph_blocks then
    if b.id != "output" then
      append_list(viz_offers, ["mat:" + b.id, b.title, b.group, b.color, b.help, [], b])
    end
  end
  append_list(viz_offers, ["note", "Note", "Notes", "8A7A3A", "Words on the page, for yourself and others.", [], block_named("note")])
end
fn mat_only(v) then              # leaves only blocks that belong on this page
  var good = []
  for n in v.nodes then
    if n.type == "note" or (mat_on == (cut(n.type, 0, 4) == "mat:") and talk_on == (cut(n.type, 0, 5) == "talk:") and n.type != "mat:output" and n.type != "talk:start") then
      append_list(good, n)
    end
  end
  if len_of(good) < len_of(v.nodes) then
    v.nodes = good
    tidy_visual(v)
  end
end
fn mat_field(kind, s, x, y, w, h) then       # draws fields the Visual panel does not know. Returns whether it did
  if kind != "color" then
    return false
  end
  field_plate(x, y, w, h)
  fill(graph_numbers(s, 3), x + 2, y + 2, w - 4, h - 4)
  return true
end
fn mat_click(n, i, kind) then
  if kind != "color" then
    return false
  end
  color_id = "mat color " + to_string(n.id) + " " + to_string(i)
  color_now = graph_numbers(n.vals[i], 3)
  color_hsv = to_hsv(color_now)
  color_at = [clamp(mouse_x - 40, 0, ui_w - 236), clamp(mouse_y + 16, 0, ui_h - 260)]
  return true
end
fn mat_options(kind) then
  if kind == "place" then
    return [["uv", "UV, the place on the picture"], ["object", "Object, moves along with it"], ["world", "World, runs on to the next object"], ["side", "World, but flat on every side"]]
  end
  return words_for("texture")
end
# Every block stands left of the ones that need it, about as high as the field it leads to.
fn mat_arrange() then
  var deep = []
  for n in viz.nodes then
    append_list(deep, [n, 0])
  end
  var again = true
  while again then
    again = false
    for w in viz.wires then
      var from = null
      var to = null
      for d in deep then
        if d[0].id == w[0] then
          from = d
        end
        if d[0].id == w[2] then
          to = d
        end
      end
      if from[1] <= to[1] then
        from[1] = to[1] + 1
        again = true
      end
    end
  end
  var column = 0
  var found = true
  while found then
    found = false
    var list = []
    for d in deep then
      if d[1] == column and shape_of(viz, d[0]).kind != "note" then
        var want = null
        for w in viz.wires then
          if w[0] == d[0].id then
            var to = vnode(viz, w[2])
            var y = viz_port(to, shape_of(viz, to), "in", w[3])[1] - VIZ_HEAD - VIZ_ROW
            if want == null then
              want = y
            end
            want = clamp(want, -999999, y)
          end
        end
        d[0].x = 0.0 - column * (VIZ_W + 60)
        if want != null then
          d[0].y = want
        end
        append_list(list, d[0])
      end
    end
    var low = -999999
    for n in vis_sorted(list) then
      found = true
      n.y = clamp(n.y, low, 999999)
      low = n.y + viz_high(n, shape_of(viz, n)) + 22
    end
    column = column + 1
  end
end
fn mat_action(what) then         # everything the menus can do
  var was = mat_enter()
  if viz == null then
    mat_leave(was)
    return 0
  end
  if what == "use" then
    if thing_by_id(sel) == null then
      say("Select an object first.")
    else
      thing_by_id(sel).look = viz.name + ".mat"
      say("Put " + viz.name + " on " + thing_by_id(sel).name + ".")
    end
  elif what == "manual" then
    open_help("shader-graph.html")
  else
    viz_action(what)
  end
  mat_show()
  mat_leave(was)
end
fn mat_window() then             # the window with all blocks lies over everything
  if mat_state[11] != null then
    var was = mat_enter()
    blocks_window()
    mat_show()
    mat_leave(was)
  end
end

# ---- the panel ----
fn shader_panel(x, y, w, h, dt) then
  var was = mat_enter()
  if viz == null then
    material_welcome(x, y, w, h)
  else
    material_page(x, y, w, h)
  end
  mat_leave(was)
end
fn material_page(x, y, w, h) then
  fill(C_PANEL, x, y, w, 27)
  if picked != null then
    if picked[0] == "mat field" and viz_menu != null then
      var n = vnode(viz, viz_menu[0])
      if n != null then
        viz_set(n, viz_menu[1], [picked[1], ""][picked[1] == "(none)"])
      end
      picked = null
      viz_menu = null
    end
  end
  if find_in(color_id, "mat color ") == 0 then
    var p = split_string(color_id, " ")
    var n = vnode(viz, to_int(p[2]))
    if n == null then
      color_id = ""
    elif graph_far(color_now, graph_numbers(n.vals[to_int(p[3])], 3)) then
      n.vals[to_int(p[3])] = color_words(color_now)
    end
  end
  icon("ball", x + 8, y + 6, 15, shade("6FC7CF"))
  var cw = clamp(w * 0.2, 90, 170)
  var list = []
  for f in materials then
    append_list(list, [cut(f, 0, len_of(f) - 4), cut(f, 0, len_of(f) - 4)])
  end
  append_list(list, ["-", ""])
  append_list(list, ["(new)", "New Material..."])
  var other = ui_choice("mat open", viz.name, viz.name, list, x + 28, y + 4, cw, 19)
  if other == "(new)" then
    do_action("new material")
  elif other != viz.name then
    open_material(other)
  end
  var bx = x + 34 + cw
  if ui_button("Add Block", bx, y + 4, 78, 19) then
    open_blocks(null)
  end
  if w > 560 then
    if ui_button("Arrange", bx + 84, y + 4, 66, 19) then
      viz_action("arrange")
    end
    if ui_button("Show All", bx + 156, y + 4, 66, 19) then
      viz_sel = []
      viz_frame([])
    end
  end
  if w > 700 then
    if ui_button("Put on Selection", bx + 228, y + 4, 112, 19) then
      mat_action("use")
    end
  end
  if icon_button("dots", x + w - 26, y + 4, 20, 19, false, "") then
    open_menu("action", [["mat use", "Put on Selection"], ["new material", "New Material..."], ["-", ""], ["mat manual", "Manual: Shader Graph"]], mouse_x - 200, y + 26, 200)
  end
  y = y + 27
  h = h - 27
  var side = 226 * (w >= 560)
  var first = viz_box[2] == 0
  viz_box = [x + side + (side > 0), y, w - side - (side > 0), h]
  if first then
    viz_frame([])
    var b = viz_bounds([])
    if b != null then            # the right end is the important one
      viz_shift[0] = clamp(viz_shift[0], -999999, viz_box[2] - 24 - b[2] * viz_k)
    end
  end
  viz_graph()
  mat_show()
  if len_of(viz_bad) > 0 then
    var bw = clamp(text_width(f_ui, viz_bad[0][1]) + 44, 60, viz_box[2] - 20)
    plate(shade("5A2320"), viz_box[0] + 10, y + h - 36, bw, 26)
    icon("error", viz_box[0] + 18, y + h - 30, 14, C_RED)
    icon("mark", viz_box[0] + 18, y + h - 30, 14, C_WHITE)
    label(fit(viz_bad[0][1], bw - 40), viz_box[0] + 38, y + h - 19, C_WHITE)
    if over(viz_box[0] + 10, y + h - 36, bw, 26) then
      hint("mat bad", viz_bad[0][1])
      if clicked[1] and vnode(viz, viz_bad[0][0]) != null then
        viz_sel = [viz_bad[0][0]]
        viz_see(viz_bad[0][0])
      end
    end
  end
  if side > 0 then
    material_side(x, y, side, h)
  end
  viz_keys()
end
fn graph_far(a, b) then
  return abs(a[0] - b[0]) + abs(a[1] - b[1]) + abs(a[2] - b[2]) > 0.002
end
fn color_words(c) then
  return num(round_to(c[0], 0.001)) + ", " + num(round_to(c[1], 0.001)) + ", " + num(round_to(c[2], 0.001))
end
var mat_side_top = 0.0
fn material_side(x, y, w, h) then
  fill(C_PANEL, x, y, w, h)
  var m = material_named(viz.name + ".mat")
  # the picture
  var side = clamp(h * 0.42, 90, w - 20)
  plate(shade("2D2D2D"), x + 10, y + 10, w - 20, side)
  if m.error == "" then
    material_picture(m, mat_form, x + 10, y + 10, w - 20, side, [x, y, w, h], mat_turn)
    mat_moves = mat_moves + graph_moves(m)
  else
    label("There is a mistake in it.", x + 40, y + 10 + side / 2, C_DIM)
  end
  var k = 0
  for f in [["ball", "ball", "Ball"], ["box", "cube", "Cube"], ["sheet", "grid", "Fine Plane, for waves"]] then
    if icon_button(f[1], x + 14 + k * 26, y + 14, 24, 21, mat_form == f[0], f[2]) then
      mat_form = f[0]
      clicked[1] = 0
    end
    k = k + 1
  end
  if over(x + 10, y + 10, w - 20, side) and clicked[1] then
    mat_drag = true
  end
  mat_drag = mat_drag and button[1]
  if mat_drag then
    mat_turn = mat_turn - look_x * 0.6
  end
  y = y + side + 20
  h = h - side - 20
  # its properties
  var low = clamp(h * 0.4, 74, 150)
  var room = h - low
  bold("Properties", x + 10, y + 14, C_WHITE)
  var full = 30 + 23 * len_of(m.props)
  if over(x, y, w, room) then
    mat_side_top = mat_side_top - wheel * 40
  end
  mat_side_top = clamp(mat_side_top, 0, clamp(full - room, 0, 99999))
  mat_side_top = scrollbar("mat side", x + w - BAR_W, y, room, full, mat_side_top)
  window_clip(x, y + 20, w, room - 20)
  ins_x = x - 8
  ins_y = y + 26 - mat_side_top
  ins_w = w + 10 - BAR_W * (full > room)
  if len_of(m.props) == 0 then
    paragraph("Add the block Number Property, Color Property or Picture Property. Every object can have its own value of it.", x + 10, y + 26, w - 20, C_DIM)
  end
  for n in viz.nodes then
    var kind = index_in(["mat:prop_number", "mat:prop_color", "mat:prop_picture"], n.type)
    if kind >= 0 then
      var p = [n.vals[0], ["number", "color", "picture"][kind], 0, "", 0, 0]
      if kind == 0 then
        p[4] = to_float(n.vals[2])
        p[5] = to_float(n.vals[3])
      end
      n.vals[1] = property_row("mat prop " + to_string(n.id), p, n.vals[1])
    end
  end
  window_unclip()
  # help
  y = y + room
  fill(C_LINE, x, y, w, 1)
  window_clip(x, y + 1, w, low)
  var n = null
  if len_of(viz_sel) == 1 then
    n = vnode(viz, viz_sel[0])
  end
  if n != null then
    var b = shape_of(viz, n)
    bold(fit(b.title, w - 20), x + 10, y + 19, C_WHITE)
    paragraph(b.help, x + 10, y + 26, w - 20, C_TEXT)
  elif len_of(viz_sel) > 1 then
    label(to_string(len_of(viz_sel)) + " blocks selected", x + 10, y + 19, C_DIM)
  else
    paragraph("Right-click: add a block. Drag from a dot: connect. Shift and drag: select several. Wheel: zoom.", x + 10, y + 8, w - 20, C_DIM)
  end
  window_unclip()
end
fn property_row(id, p, now) then             # p: [name, kind, place, usual, from, to], as in Material. Returns the new value
  var kind = ["number", "color", "texture"][index_in(["number", "color", "picture"], p[1])]
  if kind == "number" and p[5] > p[4] then
    kind = "slider"
  end
  if kind == "color" then
    var q = row(nice_name(p[0]), "")
    var a = graph_numbers(now, 3)
    var b = ui_color(id, a, q[0], q[1], q[2], 19)
    if graph_far(a, b) then
      return color_words(b)
    end
    return now
  end
  return value_row(id, nice_name(p[0]), kind, now, "1.0", "", [p[4], p[5]])
end
fn look_rows(t) then             # in the Inspector, under the choice of the material
  if find_in(t.look, ".mat") < 0 then
    return 0
  end
  var name = look_file_of(t.look)
  var m = material_named(name)
  if m.error != "" then
    ins_y = ins_y + 4 + paragraph(m.error, ins_x + 18, ins_y, ins_w - 30, C_RED)
  end
  for p in m.props then
    var now = p[3]
    for v in look_values(t.look) then
      if v[0] == p[0] then
        now = v[1]
      end
    end
    var new = property_row("look " + p[0], p, now)
    if new != now then
      t.look = look_with(t.look, p[0], new, p[3])
    end
  end
  if exists(asset_file("materials", name)) then
    if ui_button("Edit Material", ins_x + 18, ins_y + 1, 110, 20) then
      open_asset(["material", name, cut(name, 0, len_of(name) - 4)])
    end
    ins_y = ins_y + 26
  end
end
fn material_cards(a) then        # the Inspector, when the file is chosen in the Project panel
  var side = clamp(ins_w - 24, 60, 300)
  plate(shade("2D2D2D"), ins_x + 12, ins_y, side, 170)
  var m = material_named(a[1])
  material_picture(m, "ball", ins_x + 12, ins_y, side, 170, clip_box, 30)
  ins_y = ins_y + 178
  if ui_button("Edit", ins_x + 12, ins_y, 90, 21) then
    open_asset(a)
  end
  if ui_button("Put on Selection", ins_x + 108, ins_y, 120, 21) then
    asset_menu = a
    file_action("use asset")
  end
  ins_y = ins_y + 30
  if m.error != "" then
    ins_y = ins_y + 4 + paragraph(m.error, ins_x + 12, ins_y, ins_w - 24, C_RED)
  end
  if card("About This File", "info", null, null, "") then
    fact("Blocks", to_string(len_of(m.nodes)))
    fact("Properties", to_string(len_of(m.props)))
    var n = 0
    for t in things then
      n = n + (look_file_of(t.look) == a[1])
    end
    fact("Objects Here", to_string(n))
  end
end
fn material_welcome(x, y, w, h) then
  var mid = x + w / 2
  bold("Shader Graph", mid - text_width(f_bold, "Shader Graph") / 2, y + 40, C_WHITE)
  var words = "Put blocks together and get a material of your own. Begin with a ready one and change it."
  label(words, mid - text_width(f_ui, words) / 2, y + 60, C_DIM)
  if main_button("New Material...", mid - 80, y + 74, 160, 26) then
    do_action("new material")
  end
  var side = 92
  var across = clamp(to_int((w - 30) / (side + 12)), 1, 6)
  var left = mid - across * (side + 12) / 2 + 6
  var gy = y + 124
  for part in [["In this project", materials], ["Ready ones to begin with", ready_materials()]] then
    if len_of(part[1]) > 0 and gy < y + h - 50 then
      label(part[0], left, gy, C_DIM)
      gy = gy + 8
      var i = 0
      for f in part[1] then
        var name = f
        var m = null
        if typeof(f) == "list" then
          name = f[0]
          m = f[2]
        else
          name = cut(f, 0, len_of(f) - 4)
          m = material_named(f)
        end
        var bx = left + (i - floor(i / across) * across) * (side + 12)
        var by = gy + floor(i / across) * (side + 26)
        if by < y + h - side - 18 then
          var hot = over(bx, by, side, side + 20)
          plate([shade("2D2D2D"), C_ROW][hot], bx, by, side, side + 18)
          material_picture(m, "ball", bx, by, side, side, [x, y, w, h], 30)
          label(fit(nice_name(name), side), bx + (side - clamp(text_width(f_ui, nice_name(name)), 0, side)) / 2, by + side + 12, [C_TEXT, C_WHITE][hot])
          if hot then
            if typeof(f) == "list" then
              hint(name, f[1])
            end
            if clicked[1] then
              if typeof(f) == "list" then
                do_action("new material " + name)
              else
                open_material(name)
              end
              return 0
            end
          end
        end
        i = i + 1
      end
      gy = gy + (floor((len_of(part[1]) - 1) / across) + 1) * (side + 26) + 22
    end
  end
end
