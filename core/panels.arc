# Hierarchy, Inspector, Project, Console and Commands.
import "./view.arc"
import "./prefs.arc"

var SHAPE_WORDS = [["box", "Cube"], ["ball", "Sphere"], ["capsule", "Capsule"], ["cylinder", "Cylinder"], ["cone", "Cone"], ["ramp", "Ramp"], ["pyramid", "Pyramid"], ["ring", "Ring"]]
var LOOK_WORDS = [["plain", "Plain"], ["metal", "Metal"], ["wood", "Wood"], ["stone", "Stone"], ["grass", "Grass"], ["checks", "Checker"], ["brick", "Brick"], ["concrete", "Concrete"], ["rust", "Rust"], ["tiles", "Tiles"], ["marble", "Marble"], ["water", "Water"], ["glass", "Glass"]]
var texture_files = []           # .png and .webp files in the folder textures
fn word_for(list, value) then
  for o in list then
    if o[0] == value then
      return o[1]
    end
  end
  return value
end

# ---- Hierarchy ----
var folded = []                 # ids of things whose children are hidden
var tree_find = ""
var tree_top = 0
var renaming = 0
var scene_file = "main"
fn tree_rows(list, depth, out) then
  for t in list then
    append_list(out, [t, depth])
    if len_of(t.kids) > 0 and not contains(folded, t.id) then
      tree_rows(t.kids, depth + 1, out)
    end
  end
  return out
end
fn thing_icon(t) then
  if t.shape == "light" or t.shape == "spot" then
    return "light"
  elif t.shape == "camera" then
    return "camera"
  elif t.shape == "empty" then
    if len_of(t.parts) > 0 then
      return "gear"
    elif len_of(t.kids) > 0 then
      return "folder"
    end
    return "local"
  end
  return "cube"
end
fn thing_menu(t) then
  var list = [["rename", "Rename"], ["double", "Duplicate"], ["copy", "Copy"], ["paste", "Paste"], ["delete", "Delete"], ["repeat", "Repeat in a Row..."], ["hide", "Hide in Editor"], ["to ground", "Drop to Ground"], ["-", ""], ["make prefab", "Create Prefab"], ["add child", "Create Empty Child"]]
  if t.parent != 0 then
    append_list(list, ["unparent", "Clear Parent"])
  end
  if prefab_root(t) != null then
    append_list(list, ["-", ""])
    append_list(list, ["apply prefab", "Apply to Prefab"])
    append_list(list, ["revert prefab", "Revert to Prefab"])
    append_list(list, ["unpack prefab", "Unpack Prefab"])
    append_list(list, ["prefab " + prefab_root(t).prefab, "Open Prefab"])
  end
  return with_keys(list)
end
# Writes the shortcuts behind the entries of a menu.
fn with_keys(list) then
  var out = []
  for o in list then
    append_list(out, [o[0], o[1]])
    var k = key_for(o[0])
    if k != "" and o[0] != "" then
      append_list(out[len_of(out) - 1], k)
    end
  end
  return out
end
var ADD_MENU = [["add empty", "Create Empty"], ["-", ""], ["", "3D Object"], ["add box", "Cube"], ["add ball", "Sphere"], ["add capsule", "Capsule"], ["add cylinder", "Cylinder"], ["add cone", "Cone"], ["add ramp", "Ramp"], ["add pyramid", "Pyramid"], ["add ring", "Ring"], ["kit terrain", "Terrain"], ["-", ""], ["", "Effects and UI"], ["effect fire", "Particle Effect"], ["window Particles", "Effects..."], ["window UI", "UI Screens..."], ["-", ""], ["", "Light and Camera"], ["add light", "Point Light"], ["add spot", "Spot Light"], ["kit area", "Area Light"], ["kit mirror", "Reflection Probe"], ["kit volume", "Light Volume"], ["add camera", "Camera"], ["-", ""], ["", "Ready to Play"], ["kit third", "Third Person Player"], ["kit first", "First Person Player"], ["kit crate", "Crate"], ["kit zone", "Trigger Zone"], ["kit fire", "Fire"]]
fn hierarchy_panel(x, y, w, h) then
  if icon_button("plus", x + 4, y + 4, 22, 20, false, "Create") then
    open_menu("action", ADD_MENU, x + 4, y + 26, 170)
  end
  tree_find = ui_search("tree find", tree_find, x + 30, y + 4, w - 36, 20)
  y = y + 29
  h = h - 29
  # the scene itself
  if over(x, y, w, 21) and clicked[1] then
    sel = 0
  end
  if sel == 0 then
    fill(C_SELECT, x, y, w, 21)
  else
    fill(C_ROW, x, y, w, 21)
  end
  icon("down", x + 5, y + 5, 11, C_TEXT)
  icon("scene", x + 19, y + 3, 15, C_WHITE)
  var star = ""
  if scene_text_now != saved then
    star = "*"
  end
  bold([scene_file, "Prefab: " + inside_prefab][inside_prefab != ""] + star, x + 39, y + 15, C_WHITE)
  y = y + 21
  h = h - 21
  var rows = []
  if tree_find == "" then
    var roots = []
    for t in things then
      if t.parent == 0 then
        append_list(roots, t)
      end
    end
    tree_rows(roots, 0, rows)
  else
    for t in things then
      if find_in(lower(t.name), lower(tree_find)) >= 0 then
        append_list(rows, [t, 0])
      end
    end
  end
  var fits = to_int(h / 19)
  if over(x, y, w, h) then
    tree_top = tree_top - wheel * 3
  end
  tree_top = clamp(tree_top, 0, clamp(len_of(rows) - fits, 0, 99999))
  if renaming != 0 and renaming == sel then            # never rename something that is out of sight
    for i in range(0, len_of(rows)) then
      if rows[i][0].id == renaming then
        tree_top = clamp(tree_top, clamp(i - fits + 1, 0, 99999), i)
      end
    end
  end
  tree_top = to_int(scrollbar("tree bar", x + w - BAR_W, y, h, len_of(rows) * 19 + h - fits * 19, tree_top * 19) / 19 + 0.5)
  w = w - BAR_W * (len_of(rows) > fits)
  window_clip(x, y, w, h)
  var on_row = false
  for r in range(0, fits + 1) then
    if tree_top + r < len_of(rows) then
      var t = rows[tree_top + r][0]
      var left = x + 16 + rows[tree_top + r][1] * 14
      var ry = y + r * 19
      var hot = over(x, ry, w, 19)
      if is_picked(t.id) then
        fill(C_SELECT, x, ry, w, 19)
      elif hot then
        fill(C_ROW, x, ry, w, 19)
      end
      var c = C_TEXT
      if prefab_root(t) != null then
        c = C_BLUE
      end
      if not t.on then
        c = shade("747474")
      end
      if len_of(t.kids) > 0 and tree_find == "" then
        var mark = "down"
        if contains(folded, t.id) then
          mark = "right"
        end
        icon(mark, left - 1, ry + 4, 11, C_DIM)
        if over(left - 4, ry, 16, 19) and clicked[1] then
          if contains(folded, t.id) then
            folded = without(folded, t.id)
          else
            append_list(folded, t.id)
          end
          clicked[1] = 0
        end
      end
      icon(thing_icon(t), left + 13, ry + 2, 14, c)
      if renaming == t.id then
        var name = ui_text("rename", t.name, left + 30, ry, w - (left + 34 - x), 19)
        if focus != "rename" then
          renaming = 0
          if name != "" then
            t.name = name
          end
        end
      else
        label(fit(t.name, w - (left - x) - 40), left + 31, ry + 14, c)
      end
      if hot then
        on_row = true
        if clicked[1] and (held[352] or held[353]) then
          toggle_pick(t.id)
          clicked[1] = 0
        elif clicked[1] then
          sel = t.id
          also = []
          if clicks == 2 then
            look_at_thing(t)
          else
            pick_up("thing", t.id, t.name)
          end
        elif clicked[3] then
          if not is_picked(t.id) then
            also = []
          end
          sel = t.id
          forget_gone()
          open_menu("action", thing_menu(t), mouse_x, mouse_y, 180)
        end
      end
      # dropping onto a row
      if carried_over("thing", x, ry, w, 19) or carried_over("prefab", x, ry, w, 19) or carried_over("script", x, ry, w, 19) then
        on_row = true
        ink(C_ACCENT, 0.45)
        rect(x, ry, w, 19)
      end
      if dropped_on("thing", x, ry, w, 19) then
        hang_on(carry[1], t.id)
      elif dropped_on("prefab", x, ry, w, 19) then
        put_asset("prefab", carry[1], [t.x, t.y, t.z])
        thing_by_id(sel).parent = t.id
        link_things()
      elif dropped_on("script", x, ry, w, 19) then
        give_component(t, carry[1])
        sel = t.id
      elif dropped_on("clip", x, ry, w, 19) or dropped_on("animator", x, ry, w, 19) or dropped_on("effect", x, ry, w, 19) or dropped_on("screen", x, ry, w, 19) then
        give_film(t, carry[0], carry[1])
        sel = t.id
      end
    end
  end
  window_unclip()
  if not on_row then
    if dropped_on("thing", x, y, w, h) then
      hang_on(carry[1], 0)
    elif dropped_on("prefab", x, y, w, h) then
      put_asset("prefab", carry[1], spot_ahead())
    elif over(x, y, w, h) and clicked[3] then
      open_menu("action", ADD_MENU, mouse_x, mouse_y, 150)
    elif over(x, y, w, h) and clicked[1] then
      sel = 0
    end
  end
end

# ---- Inspector ----
var closed_cards = []
var look_down = 0.0             # how far the inspector is scrolled
var ins_x = 0
var ins_y = 0
var ins_w = 0
var edit_shape = -1             # the component whose collider has handles in the scene
# The title of a component. part: the component with its switch, or null. Returns true when it is unfolded.
fn card(title, icon_name, menu_items, part, about) then
  fill(C_LINE, ins_x, ins_y, ins_w, 1)
  fill(C_HEAD, ins_x, ins_y + 1, ins_w, 23)
  var open = not contains(closed_cards, title)
  var mark = "down"
  if not open then
    mark = "right"
  end
  icon(mark, ins_x + 6, ins_y + 7, 11, C_TEXT)
  icon(icon_name, ins_x + 22, ins_y + 4, 16, C_TEXT)
  var left = ins_x + 45
  if part != null then
    var was = part.on
    part.on = 0 + (ui_check(part.on, left, ins_y + 5) == true)
    if part.on != was then
      clicked[1] = 0
    end
    left = left + 21
  end
  bold(fit(title, ins_w - (left - ins_x) - 34), left, ins_y + 17, C_WHITE)
  if menu_items != null then
    if icon_button("dots", ins_x + ins_w - 26, ins_y + 3, 20, 19, false, "") then
      open_menu("action", menu_items, mouse_x - 120, ins_y + 24, 140)
    end
  end
  if over(ins_x, ins_y, ins_w - 28, 24) then
    if about != "" then
      hint("card " + title, about)
    end
    if clicked[1] then
      if open then
        append_list(closed_cards, title)
      else
        closed_cards = without(closed_cards, title)
      end
    elif clicked[3] and menu_items != null then
      open_menu("action", menu_items, mouse_x, mouse_y, 140)
    end
  end
  ins_y = ins_y + 29
  return open
end
fn row(words, says) then        # writes the label and returns the place for the field: [x, y, w]
  var left = ins_x + floor(ins_w * 0.38)
  label(fit(words, left - ins_x - 24), ins_x + 18, ins_y + 14, C_TEXT)
  if over(ins_x, ins_y, left - ins_x, 22) then
    if fit(words, left - ins_x - 24) != words then      # cut off: the tip says it in full
      says = words + ". " + says
    end
    if says != "" then
      hint("row " + words, says)
    end
  end
  ins_y = ins_y + 23
  return [left, ins_y - 23, ins_x + ins_w - 10 - left]
end
fn row_xyz(id, words, says, v, step) then
  var p = row(words, says)
  var each = floor(p[2] / 3)
  var out = []
  for i in [0, 1, 2] then
    label(["X", "Y", "Z"][i], p[0] + i * each, p[1] + 14, AXIS_INK[i])
    append_list(out, ui_number(id + to_string(i), v[i], step, p[0] + i * each + 11, p[1], each - 14, 19))
  end
  return out
end
fn inspector_panel(x, y, w, h) then
  if over(x, y, w, h) then
    look_down = look_down - wheel * 40
  end
  var inner = w - BAR_W
  window_clip(x, y, inner, h)
  ins_x = x
  ins_w = inner
  ins_y = y - look_down
  if clicked[1] and (active_tab == "Scene" or active_tab == "Hierarchy") then
    look_file = null                 # the object is wanted again
  end
  file_picture = null
  var t = thing_by_id(sel)
  if look_file != null then
    file_cards(look_file)
  elif t == null then
    world_cards()
  else
    thing_cards(t)
  end
  window_unclip()
  var full = ins_y + look_down - y + 10
  look_down = clamp(look_down, 0, clamp(full - h, 0, 99999))
  look_down = scrollbar("inspector bar", x + inner, y, h, full, look_down)
  if t != null and carried_over("script", x, y, w, h) then
    ink(C_ACCENT, 0.2)
    rect(x, y, w, h)
    if dropped_on("script", x, y, w, h) then
      give_component(t, carry[1])
    end
  end
  if t != null then
    for kind in ["clip", "animator", "effect", "screen"] then
      if dropped_on(kind, x, y, w, h) and carry != null then
        give_film(t, kind, carry[1])
      end
    end
  end
  if file_picture != null then       # a model or prefab in 3D, only the part inside the panel
    var p = file_picture
    var k = win_w / (ui_w + 0.0)
    var top = clamp(p[2], y, 99999)
    var low = clamp(p[2] + p[4], 0, y + h)
    if low > top + 1 then
      gl_i("glEnable", 3089)
      call(gl, "glScissor", [V, I, I, I, I], [to_int(p[1] * k), to_int((ui_h - low) * k), to_int(p[3] * k), to_int((low - top) * k)])
      draw_portrait(p[0], to_int(p[1] * k), to_int((ui_h - p[2] - p[4]) * k), to_int(p[3] * k), to_int(p[4] * k))
      unclip()
      begin_2d()
    end
  end
end
fn world_cards() then
  icon("scene", ins_x + 10, ins_y + 9, 22, C_TEXT)
  bold(scene_file, ins_x + 42, ins_y + 25, C_WHITE)
  ins_y = ins_y + 42
  if card("Sun", "light", null, null, "") then
    var p = row("Direction", "Where the light comes from, in degrees.")
    world.sun_turn = ui_number("sun turn", world.sun_turn, 1, p[0], p[1], p[2], 19)
    p = row("Height", "90 is straight above, 5 is a sunset.")
    world.sun_height = clamp(ui_number("sun height", world.sun_height, 1, p[0], p[1], p[2], 19), 2, 90)
    p = row("Intensity", "")
    world.sun = ui_slider("sun", world.sun, 0, 2, p[0], p[1], p[2], 19)
  end
  var skies = [["", "Ready Skies"]]
  for s in SKIES then
    append_list(skies, ["sky " + s[0], s[0]])
  end
  if card("Environment", "globe", skies, null, "") then
    var p = row("Sky Color", "Also the colour of the fog.")
    var c = ui_color("sky", [world.r, world.g, world.b], p[0], p[1], p[2], 19)
    world.r = c[0]
    world.g = c[1]
    world.b = c[2]
    p = row("Ambient Light", "Light in the shadows.")
    world.ambient = ui_slider("ambient", world.ambient, 0, 2, p[0], p[1], p[2], 19)
    p = row("Fog", "")
    world.fog = ui_slider("fog", world.fog, 0, 0.2, p[0], p[1], p[2], 19)
    p = row("Bloom", "How much bright things shine beyond their edge.")
    world.bloom = ui_slider("bloom", world.bloom, 0, 1.5, p[0], p[1], p[2], 19)
  end
  if card("Physics World", "body", null, null, "") then
    var p = row("Gravity", "Metres per second faster in every second. Real is 9.8, games like 20.")
    world.gravity = ui_number("gravity", world.gravity, 0.5, p[0], p[1], p[2], 19)
  end
end
fn thing_cards(t) then
  # name and switch
  icon(thing_icon(t), ins_x + 9, ins_y + 9, 24, C_TEXT)
  t.active = 0 + (ui_check(t.active, ins_x + 42, ins_y + 10) == true)
  t.name = ui_text("name", t.name, ins_x + 63, ins_y + 7, ins_w - 73, 21)
  if t.name == "" then
    t.name = "GameObject"
  end
  ins_y = ins_y + 36
  var root = prefab_root(t)
  if root != null then
    label("Prefab", ins_x + 18, ins_y + 14, C_BLUE)
    var bx = ins_x + floor(ins_w * 0.38)
    var bw = floor((ins_w * 0.62 - 18) / 3)
    if ui_button("Apply", bx, ins_y, bw, 19) then
      do_action("apply prefab")
    end
    if ui_button("Revert", bx + bw + 4, ins_y, bw, 19) then
      do_action("revert prefab")
    end
    if ui_button("Open", bx + bw * 2 + 8, ins_y, bw, 19) then
      do_action("prefab " + root.prefab)
      return 0
    end
    ins_y = ins_y + 26
  end
  if card("Transform", "move", [["reset place", "Reset"], ["-", ""], ["to ground", "Drop to Ground"]], null, "") then
    var v = row_xyz("pos", "Position", "", [t.x, t.y, t.z], 0.05)
    t.x = v[0]
    t.y = v[1]
    t.z = v[2]
    v = row_xyz("rot", "Rotation", "In degrees.", [t.rx, t.ry, t.rz], 1)
    t.rx = v[0]
    t.ry = v[1]
    t.rz = v[2]
    if not is_marker(t) then
      v = row_xyz("size", "Scale", "In metres.", [t.sx, t.sy, t.sz], 0.05)
      t.sx = clamp(v[0], 0.01, 10000)
      t.sy = clamp(v[1], 0.01, 10000)
      t.sz = clamp(v[2], 0.01, 10000)
    end
  end
  if t.shape == "light" or t.shape == "spot" then
    if card(["Point Light", "Spot Light"][t.shape == "spot"], "light", [["remove mesh", "Remove Component"]], null, "") then
      var p = row("Color", "")
      take_color(t, ui_color("color", [t.r, t.g, t.b], p[0], p[1], p[2], 19))
      p = row("Intensity", "")
      t.sx = ui_slider("power", t.sx, 0, 5, p[0], p[1], p[2], 19)
      p = row("Range", "How strongly the light spreads. 1 is normal.")
      t.sy = ui_slider("range", t.sy, 0.1, 5, p[0], p[1], p[2], 19)
      if t.shape == "spot" then
        p = row("Cone Angle", "Width of the cone in degrees.")
        t.sz = clamp(ui_slider("cone", t.sz * 45, 5, 85, p[0], p[1], p[2], 19), 5, 85) / 45.0
      end
      if part_of(t, "light_settings") == null then
        if ui_button("Shadows, Patterns, Baking...", ins_x + 18, ins_y + 2, 200, 20) then
          add_part(t, "light_settings")
        end
        ins_y = ins_y + 28
      end
    end
  elif t.shape == "camera" then
    if card("Camera", "camera", null, null, "") then
      var p = row("Field of View", "In degrees, from top to bottom.")
      var angle = atan2(HALF_TAN * t.sx, 1.0) * 360 / PI
      var new = clamp(ui_slider("view", round_to(angle, 0.1), 20, 120, p[0], p[1], p[2], 19), 20, 120)
      if abs(new - angle) > 0.06 then
        t.sx = sin(new * PI / 360) / cos(new * PI / 360) / HALF_TAN
      end
      ins_y = ins_y + 2 + paragraph("The game shows the first active camera.", ins_x + 18, ins_y, ins_w - 30, C_DIM)
    end
  elif land_of(t) != null then
    terrain_cards(t)
  elif t.shape != "empty" then
    if card("Mesh Renderer", "mesh", [["remove mesh", "Remove Component"]], null, "The visible form of the object.") then
      var shapes = copy_list(SHAPE_WORDS)
      for s in models then
        append_list(shapes, [s, s])
      end
      var p = row("Mesh", "")
      t.shape = ui_choice("shape", t.shape, word_for(SHAPE_WORDS, t.shape), shapes, p[0], p[1], p[2], 18)
      p = row("Material", "")
      var looks = copy_list(LOOK_WORDS)
      if len_of(texture_files) > 0 then
        append_list(looks, ["-", ""])
      end
      for f in texture_files then
        append_list(looks, [f, f])
      end
      t.look = ui_choice("look", t.look, word_for(LOOK_WORDS, t.look), looks, p[0], p[1], p[2], 18)
      p = row("Color", "")
      take_color(t, ui_color("color", [t.r, t.g, t.b], p[0], p[1], p[2], 19))
      p = row("Emission", "Shines by itself, also in the dark.")
      t.glow = ui_slider("glow", t.glow, 0, 1, p[0], p[1], p[2], 19)
    end
  end
  for i in range(0, len_of(t.parts)) then
    if i < len_of(t.parts) then
      part_card(t, t.parts[i], i)
    end
  end
  fill(C_LINE, ins_x, ins_y, ins_w, 1)
  var bw = clamp(ins_w - 80, 100, 230)
  var bx = ins_x + (ins_w - bw) / 2
  if ui_button("Add Component", bx, ins_y + 12, bw, 24) then
    open_adder("", bx, ins_y + 38)
    clicked[1] = 0
  end
  ins_y = ins_y + 50
end
fn take_color(t, c) then
  t.r = c[0]
  t.g = c[1]
  t.b = c[2]
end
fn part_menu(t, p, i) then
  var n = to_string(i)
  var list = [["part reset " + n, "Reset"], ["part remove " + n, "Remove Component"], ["-", ""], ["part up " + n, "Move Up"], ["part down " + n, "Move Down"], ["-", ""], ["part copy " + n, "Copy Component"]]
  if part_clip != null then
    append_list(list, ["part paste " + n, "Paste Component Values"])
    append_list(list, ["part new " + n, "Paste as New Component"])
  end
  append_list(list, ["-", ""])
  var e = entry_of(p.kind)
  if e != null then
    if e.from == "" then
      append_list(list, ["part own " + n, "Make My Own Version"])
    else
      append_list(list, ["part edit " + n, "Edit Script"])
    end
  end
  return list
end
var part_clip = null            # [kind, values]
fn part_card(t, p, i) then
  var e = entry_of(p.kind)
  if e == null then
    if card(p.kind + " (missing)", "error", part_menu(t, p, i), p, "") then
      ins_y = ins_y + 4 + paragraph("There is no component called " + p.kind + ". Was its script renamed, or its add-on removed?", ins_x + 18, ins_y, ins_w - 30, C_RED)
    end
    return 0
  end
  if not card(e.title, e.icon, part_menu(t, p, i), p, e.about) then
    return 0
  end
  if contains(COLLIDER_KINDS, p.kind) and p.kind != "mesh_collider" and p.kind != "ground_collider" and p.kind != "terrain_collider" then
    var q = row("Edit Shape", "Shows handles in the Scene to pull the collider into shape.")
    if icon_button("scale", q[0], q[1], 28, 20, edit_shape == i, "Pull the green squares in the Scene") then
      if edit_shape == i then
        edit_shape = -1
      else
        edit_shape = i
        tool = "move"
      end
    end
  end
  if e.from == "project" then
    var q = row("Script", "")
    field_plate(q[0], q[1], q[2] - 50, 19)
    label(fit(p.kind + ".arc", q[2] - 62), q[0] + 5, q[1] + 14, C_TEXT)
    if ui_button("Edit", q[0] + q[2] - 46, q[1], 46, 19) then
      do_action("part edit " + to_string(i))
    end
  end
  var shown = 0
  for v in e.vars then
    if v[3] != "" or e.from == "project" then       # without a comment it is for the script itself
      var_row(t, p, v, "var " + to_string(i) + " " + v[0])
      shown = shown + 1
    end
  end
  if shown == 0 then
    ins_y = ins_y + 4 + paragraph(e.about, ins_x + 18, ins_y, ins_w - 30, C_DIM)
  end
  ins_y = ins_y + 3
end
fn value_of(p, name, usual) then
  for v in p.vals then
    if v[0] == name then
      return v[1]
    end
  end
  return usual
end
fn change_value(p, name, new, usual) then
  if new == usual then
    drop_val(p, name)
  else
    set_val(p, name, new)
  end
end
# Whole numbers stay whole and others keep their point, because Arc tells them apart.
fn number_text(new, now, usual) then
  if new == to_float(now) then
    return now
  end
  var s = num(new)
  if find_in(usual, ".") < 0 then
    return to_string(to_int(new))
  elif find_in(s, ".") < 0 then
    return s + ".0"
  end
  return s
end
fn vector_text(v) then
  var out = []
  for n in v then
    append_list(out, num(n))
  end
  return join(out, ",")
end
fn var_row(t, p, v, id) then
  var now = value_of(p, v[0], v[2])
  var new = value_row(id, nice_name(v[0]), v[1], now, v[2], v[3], v[4])
  if new != now then
    change_value(p, v[0], new, v[2])
  end
end
# A row with a field for any kind of value. Values are texts. Gives the new one.
fn value_row(id, words, kind, now, usual, says, options) then
  var new = now
  if kind == "vector" then
    var a = read_numbers(now)
    var b = row_xyz(id, words, says, a, 0.05)
    if a[0] != b[0] or a[1] != b[1] or a[2] != b[2] then
      new = vector_text(b)
    end
  else
    var q = row(words, says)
    if kind == "number" then
      new = number_text(ui_number(id, to_float(now), 0.1 + 0.9 * (find_in(usual, ".") < 0), q[0], q[1], q[2], 19), now, usual)
    elif kind == "slider" then
      new = number_text(clamp(ui_slider(id, to_float(now), options[0], options[1], q[0], q[1], q[2], 19), options[0], options[1]), now, usual)
    elif kind == "bool" then
      new = "false"
      if ui_check(now == "true", q[0], q[1] + 2) then
        new = "true"
      end
    elif kind == "color" then
      var a = read_numbers(now)
      var b = ui_color(id, a, q[0], q[1], q[2], 19)
      if a[0] != b[0] or a[1] != b[1] or a[2] != b[2] then
        new = vector_text(b)
      end
    elif kind == "choice" then
      var list = []
      for o in options then
        append_list(list, [o, capital(o)])
      end
      new = ui_choice(id, now, capital(now), list, q[0], q[1], q[2], 18)
    elif contains(VAR_KINDS, kind) then
      new = ui_pick(id, now, kind, ["thing", kind, "picture"][contains(["prefab", "sound", "clip", "animator", "effect", "screen"], kind) + (kind == "texture") * 2], q[0], q[1], q[2], 19)
    else
      new = ui_text(id, now, q[0], q[1], q[2], 19)
    end
  end
  return new
end
fn read_numbers(s) then
  var out = []
  for w in split_string(s, ",") then
    append_list(out, to_float(w))
  end
  while len_of(out) < 3 then
    append_list(out, 0.0)
  end
  return out
end
# What the little arrow behind a field offers.
var SOUND_WORDS = ["coin", "jump", "hurt", "shot", "laser", "boom", "power", "click", "door", "step", "win", "lose"]
fn words_for(kind) then
  var out = [["(none)", "None"], ["-", ""]]
  if kind == "object" then
    var seen = []
    for t in things then
      if not contains(seen, t.name) then
        append_list(seen, t.name)
        append_list(out, [t.name, t.name])
      end
    end
  elif kind == "prefab" then
    for f in prefabs then
      append_list(out, [cut(f, 0, len_of(f) - 7), cut(f, 0, len_of(f) - 7)])
    end
  elif kind == "scene" then
    for f in scenes then
      append_list(out, [cut(f, 0, len_of(f) - 6), cut(f, 0, len_of(f) - 6)])
    end
  elif kind == "clip" then
    for f in clips then
      append_list(out, [cut(f, 0, len_of(f) - 5), cut(f, 0, len_of(f) - 5)])
    end
  elif kind == "animator" then
    for f in animators then
      append_list(out, [cut(f, 0, len_of(f) - 7), cut(f, 0, len_of(f) - 7)])
    end
  elif kind == "effect" then
    out = with_first(out, effect_options())
  elif kind == "screen" then
    for f in screens_list then
      append_list(out, [cut(f, 0, len_of(f) - 3), cut(f, 0, len_of(f) - 3)])
    end
  elif kind == "texture" then
    for f in texture_files then
      append_list(out, [f, f])
    end
  elif kind == "sound" then
    for f in sounds_list then
      append_list(out, [f, f])
    end
    append_list(out, ["", "Built in"])
    for f in SOUND_WORDS then
      append_list(out, [f, f])
    end
  else
    for a in split_string(setting("actions"), ";") then           # names the project gave to keys
      if find_in(a, "=") > 0 then
        append_list(out, [split_string(a, "=")[0], split_string(a, "=")[0] + "   (" + split_string(a, "=")[1] + ")"])
      end
    end
    for f in split_string("space enter shift ctrl tab up down left right a b c d e f g h i j k l m n o p q r s t u v w x y z 1 2 3 4 5", " ") then
      append_list(out, [f, f])
    end
  end
  return out
end

# ---- giving components ----
fn collider_for(shape) then
  for s in [["box", "box_collider"], ["ball", "ball_collider"], ["capsule", "capsule_collider"], ["cylinder", "drum_collider"], ["cone", "cone_collider"], ["ramp", "ramp_collider"], ["empty", "box_collider"]] then
    if s[0] == shape then
      return s[1]
    end
  end
  return "mesh_collider"
end
fn has_collider(t) then
  for p in t.parts then
    if contains(COLLIDER_KINDS, p.kind) then
      return 1
    end
  end
  return 0
end
# Adds a component and whatever it cannot work without.
fn give_component(t, kind) then
  var e = entry_of(kind)
  if e == null then
    complain("There is no component called " + kind + ".")
    return 0
  end
  if kind == "physics_body" or len_of(e.needs) > 0 then
    if not has_collider(t) then
      var own = collider_for(t.shape)
      for n in e.needs then
        if contains(COLLIDER_KINDS, n) then
          own = n
        end
      end
      add_part(t, own)
      say("Added a " + entry_of(own).title + " too, " + e.title + " needs one.")
    end
    if contains(e.needs, "physics_body") and part_of(t, "physics_body") == null then
      add_part(t, "physics_body")
    end
  end
  if kind == "physics_body" and part_of(t, kind) != null then
    say(t.name + " already has a Physics Body.")
    return 0
  end
  add_part(t, kind)
end

# ---- the window behind Add Component: groups, search, and what each one does ----
var adder = null                # [x, y, group]
var adder_find = ""
var adder_top = 0.0
var adder_at = 0
fn open_adder(group, x, y) then
  adder = [clamp(x, 0, ui_w - 304), clamp(y, 30, clamp(ui_h - 454, 30, 99999)), group]
  adder_find = ""
  adder_top = 0.0
  adder_at = 0
  focus_on("adder", "")
end
fn groups() then
  var out = []
  for g in ["Physics", "Colliders", "Joints", "Movement", "Animation", "Player", "Camera", "Enemies", "Game", "Look", "Sound", "Screen", "Scripts"] then
    append_list(out, g)
  end
  for e in catalog then
    if not contains(out, e.group) then
      append_list(out, e.group)
    end
  end
  return out
end
fn group_icon(g) then
  for p in [["Physics", "body"], ["Colliders", "box"], ["Joints", "joint"], ["Movement", "move"], ["Animation", "film"], ["Player", "person"], ["Camera", "camera"], ["Enemies", "eye"], ["Game", "star"], ["Look", "burst"], ["Sound", "sound"], ["Screen", "text"], ["Scripts", "script"]] then
    if p[0] == g then
      return p[1]
    end
  end
  return "puzzle"
end
fn adder_window() then
  if adder == null then
    return 0
  end
  shield = null
  var x = adder[0]
  var y = adder[1]
  var w = 300
  var h = 430
  if focus != "adder" then           # Enter or a click takes the keyboard away, so look before it is gone
    focus = "adder"
  end
  var enter = was_hit(hits, "enter") or was_hit(hits, "tab")
  if was_hit(hits, "esc") or ((clicked[1] or clicked[3]) and not in_box([x, y, w, h])) then
    adder = null
    focus = ""
    clicked[1] = 0
    clicked[3] = 0
    hits = []
    return 0
  end
  ink([0, 0, 0], 0.35)
  rect(x + 4, y + 5, w, h)
  plate(shade("111111"), x - 1, y - 1, w + 2, h + 2)
  plate(shade("3C3C3C"), x, y, w, h)
  draw_typing(x + 8, y + 8, w - 16, 22)
  focus = "adder"
  if focus_text == "" then
    label("Search all components", x + 16, y + 23, C_DIM)
  end
  if focus_text != adder_find then
    adder_find = focus_text
    adder_at = 0
    adder_top = 0.0
  end
  # rows: [kind of row, name, words, icon, about, from]
  var rows = []
  var title = "Component"
  var need = lower(trim(adder_find))
  if need != "" then
    title = "Search"
    for pass in [0, 1] then                          # names first, then descriptions
      for e in catalog then
        var in_name = find_in(lower(e.title), need) >= 0
        if (pass == 0 and in_name) or (pass == 1 and not in_name and find_in(lower(e.about + " " + e.group), need) >= 0) then
          append_list(rows, ["add", e.kind, e.title, e.icon, e.about, e.from])
        end
      end
    end
  elif adder[2] == "" then
    for g in groups() then
      append_list(rows, ["group", g, g, group_icon(g), "", ""])
    end
  else
    title = adder[2]
    for e in catalog then
      if e.group == adder[2] then
        append_list(rows, ["add", e.kind, e.title, e.icon, e.about, e.from])
      end
    end
  end
  if adder[2] == "Scripts" or need != "" then
    append_list(rows, ["new", "", "New Script...", "plus", "Write a component of your own in Arc.", ""])
  end
  y = y + 37
  fill(C_HEAD, x, y, w, 24)
  bold(title, x + (w - text_width(f_bold, title)) / 2, y + 16, C_WHITE)
  if adder[2] != "" and need == "" then
    if icon_button("left", x + 6, y + 2, 20, 20, false, "Back") then
      adder[2] = ""
      adder_top = 0.0
      adder_at = 0
      return 0
    end
  end
  y = y + 25
  var room = 294
  var long = len_of(rows) * 24
  if over(x, y, w, room) then
    adder_top = adder_top - wheel * 48
  end
  if was_hit(hits, "down") then
    adder_at = clamp(adder_at + 1, 0, len_of(rows) - 1)
    adder_top = clamp(adder_top, adder_at * 24 + 24 - room, 99999)
  elif was_hit(hits, "up") then
    adder_at = clamp(adder_at - 1, 0, 999)
    adder_top = clamp(adder_top, 0, adder_at * 24)
  end
  adder_top = clamp(adder_top, 0, clamp(long - room, 0, 99999))
  adder_top = scrollbar("adder bar", x + w - BAR_W, y, room, long, adder_top)
  var chosen = null
  var about = ""
  window_clip(x, y, w - BAR_W, room)
  for i in range(0, len_of(rows)) then
    var ry = y + i * 24 - adder_top
    if ry > y - 24 and ry < y + room then
      var r = rows[i]
      if over(x, ry, w - BAR_W, 24) then
        if look_x != 0 or look_y != 0 then
          adder_at = i
        end
        if clicked[1] then
          chosen = r
        end
      end
      if i == adder_at then
        fill(C_SELECT, x + 3, ry, w - BAR_W - 5, 24)
        about = r[4]
      end
      icon(r[3], x + 14, ry + 4, 16, C_TEXT)
      label(r[2], x + 40, ry + 16, C_TEXT)
      if r[0] == "group" then
        icon("right", x + w - BAR_W - 20, ry + 7, 10, C_DIM)
      elif r[5] != "" then
        label(r[5], x + w - BAR_W - 12 - text_width(f_ui, r[5]), ry + 16, C_DIM)
      end
    end
  end
  window_unclip()
  if len_of(rows) == 1 and need != "" then
    label("Nothing found.", x + 40, y + 46, C_DIM)
  end
  fill(C_LINE, x, y + room, w, 1)
  paragraph(about, x + 12, y + room + 7, w - 24, C_TEXT)
  if enter and adder_at < len_of(rows) then
    chosen = rows[adder_at]
  end
  if chosen != null then
    if chosen[0] == "group" then
      adder[2] = chosen[1]
      adder_top = 0.0
      adder_at = 0
    else
      adder = null
      focus = ""
      if chosen[0] == "new" then
        do_action("new script")
      else
        give_component(thing_by_id(sel), chosen[1])
      end
    end
  end
  hits = []
  clicked[1] = 0
  wheel = 0
end

# ---- Project ----
var FOLDERS = ["Scenes", "Prefabs", "Scripts", "Models", "Textures", "Sounds", "Animations", "Effects", "Screens"]
var own_scripts = []            # without those of add-ons
var folder = "Assets"
var asset_find = ""
var asset_sel = ""
var thumb = 76.0
var asset_top = 0
var scripts = []
var scenes = []
var models = []
var prefabs = []
var sounds_list = []
var clips = []                  # .anim files in the folder animations
var screens_list = []           # .ui files in the folder screens
var animators = []              # and .states files
fn file_icon(kind) then
  if kind == "clip" then
    return "film"
  elif kind == "animator" then
    return "states"
  elif kind == "effect" then
    return "burst"
  elif contains(["script", "scene", "model", "sound", "screen"], kind) then
    return kind
  end
  return "cube"
end
var portraits = []              # [name, things]
var THUMB_BACK = [0.176, 0.176, 0.176]
fn assets_in(place) then        # [kind, name, words]
  var out = []
  for s in [["Scenes", "scene", scenes, 6], ["Prefabs", "prefab", prefabs, 7], ["Scripts", "script", scripts, 4], ["Models", "model", models, 0], ["Textures", "picture", texture_files, 0], ["Sounds", "sound", sounds_list, 0], ["Animations", "clip", clips, 5], ["Animations", "animator", animators, 7], ["Effects", "effect", effects_list, 3], ["Screens", "screen", screens_list, 3]] then
    if place == s[0] or place == "" then
      for f in s[2] then
        append_list(out, [s[1], cut(f, 0, len_of(f) - s[3]), split_string(f, ".")[0]])
      end
    end
  end
  return out
end
fn read_prefab(name) then       # its things, without putting them into the scene
  var keep = [things, next_id]
  things = []
  var list = things_from(read_text(prefab_path(name)), null)
  things = keep[0]
  next_id = keep[1]
  return list
end
fn portrait_of(kind, name) then
  for p in portraits then
    if p[0] == name then
      return p[1]
    end
  end
  var list = []
  if kind == "model" then
    var t = Thing()
    t.shape = name
    t.look = "plain"
    var real = model_of(name).size
    if real != null then
      var most = clamp(real[0], clamp(real[1], real[2], 1000000), 1000000)
      t.sx = real[0] / most
      t.sy = real[1] / most
      t.sz = real[2] / most
    end
    list = [t]
  else
    list = read_prefab(name)
  end
  append_list(portraits, [name, list])
  return list
end
fn project_panel(x, y, w, h) then
  if icon_button("plus", x + 4, y + 4, 22, 20, false, "Create") then
    open_menu("action", create_menu(folder), x + 4, y + 26, 150)
  end
  var sw = clamp(w * 0.35, 90, 320)
  asset_find = ui_search("asset find", asset_find, x + w - sw - 8, y + 4, sw, 20)
  fill(C_LINE, x, y + 28, w, 1)
  y = y + 29
  h = h - 29
  # folders on the left
  var left = clamp(floor(w * 0.22), 110, 210)
  fill(C_LINE, x + left, y, 1, h)
  window_clip(x, y, left, h)
  var ry = y + 4
  for f in with_first(["Assets"], FOLDERS) then
    var inset = 0
    if f != "Assets" then
      inset = 14
    end
    if folder == f and asset_find == "" then
      fill(C_SELECT, x, ry, left, 19)
    elif over(x, ry, left, 19) then
      fill(C_ROW, x, ry, left, 19)
    end
    if inset == 0 then
      icon("down", x + 5, ry + 4, 11, C_DIM)
    end
    icon("folder", x + 20 + inset, ry + 2, 15, shade("C2C2C2"))
    label(f, x + 40 + inset, ry + 14, C_TEXT)
    if over(x, ry, left, 19) and (clicked[1] or clicked[3]) then
      folder = f
      asset_find = ""
      asset_top = 0
      if clicked[3] then
        open_menu("action", create_menu(f), mouse_x, mouse_y, 150)
      end
    end
    ry = ry + 19
  end
  window_unclip()
  # where we are, and the size of the pictures
  x = x + left + 1
  w = w - left - 1
  var path = "Assets"
  var list = []
  if asset_find != "" then
    path = "Search: " + asset_find
    for a in assets_in("") then
      if find_in(lower(a[2]), lower(asset_find)) >= 0 then
        append_list(list, a)
      end
    end
  elif folder == "Assets" then
    for f in FOLDERS then
      append_list(list, ["folder", f, f])
    end
  else
    path = "Assets / " + folder
    list = assets_in(folder)
  end
  fill(C_ROW, x, y, w, 21)
  label(path, x + 8, y + 15, C_TEXT)
  if w > 260 then
    var sx = x + w - 96
    fill(shade("6A6A6A"), sx, y + 10, 80, 2)
    icon("ball", sx + (thumb - 48) / 64 * 80 - 6, y + 5, 12, shade("B0B0B0"))
    if over(sx - 8, y, 96, 21) and clicked[1] then
      drag_id = "thumb"
    end
    if drag_id == "thumb" then
      thumb = 48 + clamp((mouse_x - sx) / 80.0, 0, 1) * 64
      if released[1] then
        drag_id = ""
        put_setting("thumb_size", num(to_int(thumb)))
      end
    end
  end
  y = y + 21
  h = h - 21
  if over(x, y, w, h) then
    asset_top = asset_top - wheel * 40
    if clicked[1] then
      asset_sel = ""
    end
  end
  if carried_over("thing", x, y, w, h) then
    ink(C_ACCENT, 0.25)
    rect(x, y, w, h)
    if released[1] then
      make_prefab(thing_by_id(carry[1]))
    end
  end
  var cw = floor(thumb + 18)
  var ch = floor(thumb + 30)
  var across = clamp(to_int((w - 8) / cw), 1, 999)
  var full = (to_int((len_of(list) - 1) / across) + 1) * ch + 16
  asset_top = clamp(asset_top, 0, clamp(full - h, 0, 99999))
  asset_top = scrollbar("asset bar", x + w - BAR_W, y, h, full, asset_top)
  w = w - BAR_W * (full > h)
  window_clip(x, y, w, h)
  var pictures = []
  var opened = null
  for i in range(0, len_of(list)) then
    var a = list[i]
    var line = to_int(i / across)
    var ax = x + 8 + (i - line * across) * cw
    var ay = y + 8 + line * ch - asset_top
    if ay > y - ch and ay < y + h then
      var hot = over(ax, ay, cw - 4, ch - 4)
      if asset_sel == a[1] then
        plate(C_SELECT, ax, ay, cw - 4, ch - 4)
      elif hot then
        plate(C_ROW, ax, ay, cw - 4, ch - 4)
      end
      var px = ax + 7
      if a[0] == "folder" then
        icon("folder", px + thumb * 0.08, ay + thumb * 0.08, thumb * 0.84, shade("C2C2C2"))
      else
        plate(THUMB_BACK, px, ay + 5, thumb, thumb - 6)
        if a[0] == "prefab" or a[0] == "model" then
          append_list(pictures, [a, px, ay + 5])
        elif a[0] == "picture" then
          image_2d(picture_named(asset_path(a)), px, ay + 5, thumb, thumb - 6, [1, 1, 1])
        else
          var c = shade("CFCFCF")
          if a[0] == "script" then
            c = shade("8CC7A0")
          elif a[0] == "sound" then
            c = shade("E0A458")
          elif a[0] == "clip" or a[0] == "animator" or a[0] == "screen" then
            c = shade("8FB7EC")
          elif a[0] == "effect" then
            c = shade("F0B45A")
          end
          icon(file_icon(a[0]), px + thumb * 0.22, ay + 2 + thumb * 0.20, thumb * 0.56, c)
        end
      end
      var words = fit(a[2], cw - 8)
      ink(C_TEXT, 1)
      text(f_small, words, floor(ax + (cw - 4 - text_width(f_small, words)) / 2), ay + floor(thumb) + 15)
      if hot then
        if released[1] and asset_sel == a[1] and a[0] != "folder" and carry != null and opened == null then
          if carry[1] == a[1] and carry[3] == 0 then       # a click, not a drag: its settings
            look_file = a
            look_down = 0.0
          end
        end
        if clicked[1] then
          asset_sel = a[1]
          if clicks == 2 or a[0] == "folder" then
            opened = a
          else
            pick_up(a[0], a[1], a[2])
          end
        elif clicked[3] and a[0] == "folder" then
          asset_sel = a[1]
          open_menu("action", with_first([["folder " + a[1], "Open"], ["-", ""]], create_menu(a[1])), mouse_x, mouse_y, 150)
        elif clicked[3] then
          asset_sel = a[1]
          asset_menu = a
          open_menu("action", file_menu(a), mouse_x, mouse_y, 170)
        end
        if a[0] == "prefab" or a[0] == "model" then
          hint(a[1], "Double-click to open it alone, drag it into the Scene")
        elif a[0] == "script" then
          hint(a[1], "Double-click to edit, drag onto an object to use")
        elif a[0] == "effect" or a[0] == "screen" then
          hint(a[1], "Double-click to edit, drag into the Scene to use")
        elif a[0] == "clip" or a[0] == "animator" then
          hint(a[1], "Double-click to edit, drag onto an object to use")
        elif a[0] == "sound" then
          hint(a[1], "Click for its settings, double-click to listen")
        end
      end
    end
  end
  if len_of(list) == 0 then
    label(empty_words(), x + 16, y + 26, C_DIM)
  end
  var k = win_w / (ui_w + 0.0)
  for p in pictures then
    # only the part inside the panel is drawn
    var top = clamp(p[2], y, 99999)
    var low = clamp(p[2] + thumb - 6, 0, y + h)
    if low > top then
      gl_i("glEnable", 3089)
      call(gl, "glScissor", [V, I, I, I, I], [to_int(p[1] * k), to_int((ui_h - low) * k), to_int(thumb * k), to_int((low - top) * k)])
      draw_portrait(portrait_of(p[0][0], p[0][1]), to_int(p[1] * k), to_int((ui_h - p[2] - thumb + 6) * k), to_int(thumb * k), to_int((thumb - 6) * k))
    end
  end
  if len_of(pictures) > 0 then
    begin_2d()
  end
  window_unclip()
  if opened != null then
    open_asset(opened)
  end
  if over(x, y, w, h) and clicked[3] and menu == null then
    open_menu("action", create_menu(folder), mouse_x, mouse_y, 150)
  end
end
var asset_menu = null
fn with_first(a, b) then
  var out = copy_list(a)
  for o in b then
    append_list(out, o)
  end
  return out
end
# What a right click offers in a folder: first what belongs there, then everything else.
fn create_menu(place) then
  var out = []
  if place == "Models" or place == "Textures" or place == "Sounds" then
    out = [["import", "Import " + place + "..."], ["-", ""]]
  end
  append_list(out, ["", "Create"])
  append_list(out, ["new prefab", "Prefab..."])
  if thing_by_id(sel) != null then
    append_list(out, ["make prefab", "Prefab from " + fit(thing_by_id(sel).name, 130)])
  end
  append_list(out, ["new script", "Script..."])
  append_list(out, ["new scene", "Scene..."])
  append_list(out, ["new clip", "Animation Clip..."])
  append_list(out, ["new animator", "Animator..."])
  append_list(out, ["new effect", "Particle Effect..."])
  append_list(out, ["new screen", "UI Screen..."])
  append_list(out, ["-", ""])
  if place != "Models" and place != "Textures" and place != "Sounds" then
    append_list(out, ["import", "Import Files..."])
  end
  append_list(out, ["show folder " + place, "Show in Files"])
  append_list(out, ["refresh", "Refresh"])
  return out
end
# What a right click offers on a file.
fn file_menu(a) then
  var out = []
  var kind = a[0]
  if kind == "prefab" then
    out = [["open asset", "Open Prefab"], ["place asset", "Place in Scene"], ["pick copies", "Select Copies in Scene"]]
  elif kind == "model" then
    out = [["open asset", "Open in Viewer"], ["place asset", "Place in Scene"], ["model prefab", "Create Prefab from This..."]]
  elif kind == "script" then
    out = [["open asset", "Edit"], ["use asset", "Add to Selection"]]
  elif kind == "scene" then
    out = [["open asset", "Open"], ["first scene", "Start the Game Here"]]
  elif kind == "effect" or kind == "screen" then
    out = [["open asset", "Edit"], ["place asset", "Place in Scene"], ["use asset", "Use on Selection"]]
  elif kind == "clip" or kind == "animator" then
    out = [["open asset", "Edit"], ["use asset", "Use on Selection"]]
  elif kind == "sound" then
    out = [["open asset", "Listen"], ["place asset", "Place in Scene"]]
  else
    out = [["open asset", "Open in Viewer"], ["use asset", "Put on Selection"]]
  end
  append_list(out, ["-", ""])
  append_list(out, ["rename asset", "Rename..."])
  if kind != "model" then
    append_list(out, ["double asset", "Duplicate"])
  end
  append_list(out, ["look asset", "Settings in the Inspector"])
  append_list(out, ["copy name", "Copy Name"])
  append_list(out, ["show asset", "Show in Files"])
  append_list(out, ["trash asset", "Move to Trash"])
  append_list(out, ["-", ""])
  append_list(out, ["new prefab", "Create Prefab..."])
  append_list(out, ["new script", "Create Script..."])
  append_list(out, ["new scene", "Create Scene..."])
  return out
end
# What a new prefab can start with: [name of the shape or kit, words]
var PREFAB_STARTS = [["empty", "Empty"], ["box", "Cube"], ["ball", "Sphere"], ["capsule", "Capsule"], ["cylinder", "Cylinder"], ["cone", "Cone"], ["ramp", "Ramp"], ["pyramid", "Pyramid"], ["ring", "Ring"], ["light", "Point Light"], ["spot", "Spot Light"], ["crate", "Crate That Falls"], ["zone", "Trigger Zone"], ["fire", "Fire"]]
fn prefab_menu() then
  var out = [["", "New prefab from"]]
  if thing_by_id(sel) != null then
    append_list(out, ["make prefab", fit(thing_by_id(sel).name, 130) + " (selected)"])
    append_list(out, ["-", ""])
  end
  for s in PREFAB_STARTS then
    append_list(out, ["start prefab " + s[0], s[1] + "..."])
  end
  return out
end
fn empty_words() then
  if folder == "Prefabs" then
    return "Right-click here and choose Prefab, or drag an object from the Hierarchy in here."
  elif folder == "Models" then
    return "Drop .blend, .glb, .fbx or .obj files onto the window to import them."
  elif folder == "Textures" then
    return "Drop .png or .webp files onto the window, then choose them as a Material."
  elif folder == "Sounds" then
    return "Drop .wav files onto the window to import them."
  elif folder == "Animations" then
    return "Select an object and create a clip in the Animation panel."
  elif folder == "Effects" then
    return "Right-click here and choose Particle Effect, or open a ready one in the Particles panel."
  elif folder == "Screens" then
    return "Right-click here and choose UI Screen, or begin with a ready one in the UI panel."
  end
  return "Nothing here."
end

# ---- Console ----
var log_lines = []              # [text, script file or "", line number, is an error, notes]
var log_sel = -1               # the message whose notes are shown below
var show_info = true
var show_errors = true
var log_top = 0
var log_follow = true           # stays at the newest line until someone scrolls up
fn count_log(errors) then
  var n = 0
  for l in log_lines then
    if l[3] == errors then
      n = n + 1
    end
  end
  return n
end
var notes_top = 0.0
var notes_of = -1
var NOTE_WORDS = [["why", "Why"], ["fix", "How to fix it"], ["who", "Where"], ["value", "Values"], ["arc", "What Arc said"]]
fn console_notes(l, x, y, w, h) then          # why it went wrong, below the list
  fill(C_LINE, x, y, w, 1)
  y = y + 1
  h = h - 1
  fill(C_PANEL, x, y, w, h)
  if notes_of != log_sel then
    notes_of = log_sel
    notes_top = 0.0
  end
  if over(x, y, w, h) then
    notes_top = notes_top - wheel * 40
  end
  window_clip(x, y, w - BAR_W, h)
  var at = y + 8 - notes_top
  var bx = x + w - BAR_W - 100
  if ui_button("More Help", bx, at, 92, 20) then
    do_action("error help")
  end
  if l[1] != "" then
    if ui_button("Open Line", bx - 98, at, 92, 20) then
      show_place([l[1], l[2], split_string(l[0], "   (")[0]])
    end
  end
  bold(fit(split_string(l[0], "   (")[0], w - 230), x + 12, at + 15, [C_TEXT, C_RED][l[3]])
  at = at + 30
  for k in NOTE_WORDS then
    var some = false
    for n in l[4] then
      if n[0] == k[0] then
        if not some then
          label(k[1], x + 12, at + 12, C_DIM)
        end
        some = true
        at = at + paragraph(n[1], x + 150, at + 1, w - BAR_W - 165, [C_TEXT, C_WHITE][k[0] == "fix"]) + 3
      end
    end
    if some then
      at = at + 6
    end
  end
  window_unclip()
  var full = at + notes_top - y + 4
  notes_top = clamp(notes_top, 0, clamp(full - h, 0, 99999))
  notes_top = scrollbar("notes bar", x + w - BAR_W, y, h, full, notes_top)
end
fn console_panel(x, y, w, h) then
  if ui_button("Clear", x + 6, y + 4, 52, 19) then
    do_action("clear log")
  end
  var n = to_string(count_log(0))
  if icon_button("info", x + w - 112, y + 3, 24, 21, show_info, "Messages") then
    show_info = not show_info
  end
  label(n, x + w - 85, y + 18, C_TEXT)
  if icon_button("error", x + w - 58, y + 3, 24, 21, show_errors, "Errors") then
    show_errors = not show_errors
  end
  icon("error", x + w - 54, y + 5, 16, C_RED)
  icon("mark", x + w - 54, y + 5, 16, C_WHITE)
  label(to_string(count_log(1)), x + w - 31, y + 18, C_TEXT)
  fill(C_LINE, x, y + 27, w, 1)
  y = y + 28
  h = h - 28
  if log_sel >= 0 and log_sel < len_of(log_lines) then
    if len_of(log_lines[log_sel][4]) > 0 then
      var low = h - clamp(len_of(log_lines) * 22 + 6, 50, clamp(floor(h * 0.38), 50, 9999))
      h = h - low
      console_notes(log_lines[log_sel], x, y + h, w, low)
    end
  end
  fill(shade("323232"), x, y, w, h)
  var list = []
  var numbers = []
  for i in range(0, len_of(log_lines)) then
    var l = log_lines[i]
    if (l[3] and show_errors) or (not l[3] and show_info) then
      append_list(list, l)
      append_list(numbers, i)
    end
  end
  var fits = to_int(h / 22)
  var last_row = clamp(len_of(list) - fits, 0, 9999999)
  if log_follow then
    log_top = last_row
  end
  if over(x, y, w, h) then
    log_top = log_top - wheel * 3
  end
  log_top = clamp(log_top, 0, last_row)
  log_top = to_int(scrollbar("log bar", x + w - BAR_W, y, h, len_of(list) * 22 + h - fits * 22, log_top * 22) / 22 + 0.5)
  log_follow = log_top >= last_row
  var first = clamp(log_top, 0, last_row)
  w = w - BAR_W * (len_of(list) > fits)
  window_clip(x, y, w, h)
  for r in range(0, fits) then
    if first + r < len_of(list) then
      var l = list[first + r]
      var ry = y + r * 22
      if over(x, ry, w, 22) then
        fill(C_SELECT, x, ry, w, 22)
        if clicked[1] then
          log_sel = numbers[first + r]
        end
        if l[1] != "" then
          hint("jump" + l[0], "Click to open this line")
          if clicked[1] then
            show_place([l[1], l[2], split_string(l[0], "   (")[0]])
          end
        end
      elif numbers[first + r] == log_sel then
        fill(C_ROW, x, ry, w, 22)
      elif first + r - to_int((first + r) / 2) * 2 == 1 then
        fill(shade("373737"), x, ry, w, 22)
      end
      if l[3] then
        icon("error", x + 7, ry + 3, 16, C_RED)
        icon("mark", x + 7, ry + 3, 16, C_WHITE)
      else
        icon("info", x + 7, ry + 3, 16, C_TEXT)
      end
      label(fit(l[0], w - 40), x + 31, ry + 16, C_TEXT)
    end
  end
  window_unclip()
end

# ---- Script and Commands ----
fn script_panel(x, y, w, h) then
  fill(C_PANEL, x, y, w, 27)
  if code_file == "" then
    label("Double-click a script in the Project panel, or create one with Assets > Create Script.", x + 14, y + 50, C_DIM)
    return 0
  end
  var parts = split_string(code_file, "/")
  var star = ""
  if code_dirty then
    star = " *"
  end
  icon("script", x + 8, y + 6, 15, shade("8CC7A0"))
  label(parts[len_of(parts) - 1] + star, x + 29, y + 18, C_TEXT)
  if ui_button("Save", x + w - 62, y + 4, 54, 19) then
    do_action("save")
  end
  code_view(x, y + 27, w, h - 27)
end
var help_top = 0
fn commands_panel(x, y, w, h) then
  label("Click a command to put it into your script.", x + 12, y + 18, C_DIM)
  y = y + 27
  h = h - 27
  if over(x, y, w, h) then
    help_top = help_top - wheel * 72
  end
  help_top = clamp(help_top, 0, clamp(len_of(HELP) * 36 - h, 0, 99999))
  help_top = scrollbar("help bar", x + w - BAR_W, y, h, len_of(HELP) * 36, help_top)
  w = w - BAR_W
  window_clip(x, y, w, h)
  var ry = y - help_top
  for i in range(0, len_of(HELP)) then
    if ry > y - 36 and ry < y + h then
      if over(x, ry, w, 35) then
        fill(C_ROW, x, ry, w, 35)
        if clicked[1] and code_file != "" then
          insert_command(HELP[i][0])
          show_tab("Script")
        end
      end
      ink(S_API, 1)
      text(f_code, HELP[i][0], x + 12, ry + 14)
      ink(C_DIM, 1)
      text(f_small, HELP[i][1], x + 12, ry + 29)
    end
    ry = ry + 36
  end
  window_unclip()
end
