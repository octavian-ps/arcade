# The Navigation panel: bakes the NavMesh of the scene and shows it. The work is done in nav.arc.
import "./lighting.arc"

var nav_top = 0.0
var nav_for = ""                 # the scene whose NavMesh is loaded
var nav_shown = true
var nav_old = false
var nav_checked = 0.0
var nav_list = 0                 # the command that draws it
var nav_list_of = 0              # and the NavMesh it was made for
fn nav_scene_hulls() then        # the colliders of the scene, the way the game would make them
  var keep = [hulls, loose, plant_hulls]
  hulls = []
  plant_hulls = []
  var out = []
  link_things()
  for t in things then
    if t.on then
      for p in t.parts then
        if p.on and contains(COLLIDER_KINDS, p.kind) then
          if p.kind == "tile_collider" then
            if value_of(p, "trigger", "false") != "true" then
              out = with_all(out, tile_hulls_of(t, p))      # in tile_panel.arc
            end
            continue
          end
          var h = hull_of(t, p)
          if h != null then
            h.trigger = value_of(p, "trigger", "false") == "true"
            place_hull(h)
            append_list(out, h)
            if h.land != null and value_of(p, "solid_plants", "true") == "true" then
              add_plants(h)
            end
          end
        end
      end
    end
  end
  out = with_all(out, plant_hulls)
  hulls = keep[0]
  loose = keep[1]
  plant_hulls = keep[2]
  clear_physics()                # the plants left their marks in the grid
  return out
end
fn nav_follow_scene() then
  if nav_for != scene_file and nav_bake == null then
    nav_for = scene_file
    nav_load(scene_file)
    nav_checked = 0.0
  end
end
fn nav_action(what) then
  if what == "bake nav" then
    if inside_prefab != "" then
      say("Go back to the scene first. The NavMesh is baked for whole scenes.")
      return 0
    end
    nav_for = scene_file
    var list = nav_scene_hulls()
    if not nav_start(list, nav_key(list)) then
      complain(nav_note)
    end
  elif what == "delete nav" then
    call(libc, "unlink", [I, S], [nav_path(scene_file)])
    nav_for = ""
    nav_bake = null
    nav_follow_scene()
    say("Deleted the NavMesh of " + scene_file + ".")
  elif what == "show nav" then
    nav_shown = not nav_shown
  elif what == "stop nav" then
    nav_bake = null
    nav_for = ""
  elif what == "nav agent" then
    var t = add_thing("capsule")
    t.name = free_name("Agent")
    t.sx = 0.6
    t.sy = 1.7
    t.sz = 0.6
    t.y = 0.9
    add_part(t, "capsule_collider")
    add_part(t, "nav_agent")
  elif what == "nav link" then
    var t = add_thing("empty")
    t.name = free_name("NavMesh Link")
    var e = add_thing("empty")
    e.name = free_name("Link End")
    e.x = t.x + 3
    e.z = t.z
    set_val(add_part(t, "nav_link"), "to", e.name)
    sel = t.id
  end
end
# Once per picture, also while another panel is open.
fn nav_tick() then
  if nav_bake != null then
    lively = true
    if nav_work(0.04) then
      if nav == null then
        complain(nav_note)
      elif len_of(nav.high) == 0 then
        complain(nav_note)
      elif nav_save(nav_for) then
        refresh_files()
        say("The NavMesh is ready: " + num(round_to(len_of(nav.high) * nav.cell * nav.cell, 1)) + " square metres to walk on.")
      else
        complain("The NavMesh could not be saved next to its scene. Is the disk full?")
      end
      nav_checked = 0.0
    end
  end
end
fn navigation_panel(x, y, w, h) then
  nav_follow_scene()
  if over(x, y, w, h) then
    nav_top = nav_top - wheel * 40
  end
  var inner = w - BAR_W
  window_clip(x, y, inner, h)
  ins_x = x
  ins_w = clamp(inner, 200, 700)
  ins_y = y - nav_top
  if card("Bake", "states", [["delete nav", "Delete the NavMesh"]], null, "Works out where one can walk in this scene.") then
    if nav_bake != null then
      var part = nav_part_done()
      fill(C_LINE, ins_x + 18, ins_y, ins_w - 110, 20)
      fill(C_ACCENT, ins_x + 18, ins_y, floor((ins_w - 110) * part), 20)
      label(to_string(to_int(part * 100)) + " %", ins_x + 26, ins_y + 14, C_WHITE)
      if ui_button("Stop", ins_x + ins_w - 84, ins_y, 70, 20) then
        do_action("stop nav")
      end
      ins_y = ins_y + 28
    else
      if ui_button("Bake NavMesh", ins_x + 18, ins_y, 120, 24) then
        do_action("bake nav")
      end
      nav_shown = ui_check(nav_shown, ins_x + 152, ins_y + 4)
      label("Show in the Scene View", ins_x + 174, ins_y + 16, C_TEXT)
      ins_y = ins_y + 32
      var words = nav_note
      if nav == null and words == "" then
        words = "This scene has no NavMesh yet. Agents then work it out at the start of the game, which takes a moment in large scenes."
      elif nav != null then
        if perf_counter() - nav_checked > 1.0 then
          nav_checked = perf_counter()
          nav_old = nav_key(nav_scene_hulls()) != nav.key
        end
        if nav_old then
          words = "The scene or the settings have changed since it was baked. Bake again."
        elif words == "" then
          words = "Up to date. " + num(round_to(len_of(nav.high) * nav.cell * nav.cell, 1)) + " square metres to walk on, in squares of " + num(round_to(nav.cell, 0.01)) + " m."
        end
      end
      ins_y = ins_y + 6 + paragraph(words, ins_x + 18, ins_y, ins_w - 34, C_DIM)
    end
  end
  if card("Who Walks Here", "person", null, null, "Their size and what they can climb.") then
    for s in all_settings then
      if s.page == "NavMesh" then
        var room = ins_w
        ins_w = ins_w - 20
        setting_row(s)
        ins_w = room
      end
    end
    ins_y = ins_y + 5
  end
  if card("Add", "cube", null, null, "") then
    if ui_button("Agent", ins_x + 18, ins_y, 80, 22) then
      do_action("nav agent")
    end
    if ui_button("Link", ins_x + 104, ins_y, 80, 22) then
      do_action("nav link")
    end
    ins_y = ins_y + 30
    ins_y = ins_y + 6 + paragraph("An object with a NavMesh Agent walks to its target by itself. A NavMesh Obstacle blocks the way while it stands there. NavMesh Area makes an object a wall, or ground that is walked on unwillingly.", ins_x + 18, ins_y, ins_w - 34, C_DIM)
  end
  window_unclip()
  var full = ins_y + nav_top - y + 10
  nav_top = clamp(nav_top, 0, clamp(full - h, 0, 99999))
  nav_top = scrollbar("navigation bar", x + inner, y, h, full, nav_top)
end
# The blue cover on everything one can walk on, inside the 3D picture.
fn draw_nav() then
  if not nav_shown or not is_shown("Navigation") or inside_prefab != "" then
    return 0
  end
  nav_follow_scene()
  if nav == null then
    return 0
  end
  if nav_list == 0 then
    nav_list = next_list
    next_list = next_list + 1
  end
  if nav_list_of != nav.id then
    nav_list_of = nav.id
    nav_make_list()
  end
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  call(gl, "glLineWidth", SIG_F, [1.5 * win_w / (ui_w + 0.0)])
  gl_i("glDepthMask", 0)
  draw_list(nav_list)
  gl_i("glDepthMask", 1)
end
fn nav_corner(s, a, c) then      # the height of a corner of the squares, so slopes look like slopes
  var n = nav
  var sum = 0.0
  var many = 0
  for w in [[a - 1, c - 1], [a, c - 1], [a - 1, c], [a, c]] then
    if w[0] >= 0 and w[1] >= 0 and w[0] < n.nx and w[1] < n.nz then
      var o = nav_beside(n, w[1] * n.nx + w[0], n.high[s])
      if o >= 0 then
        sum = sum + n.high[o]
        many = many + 1
      end
    end
  end
  return sum / clamp(many, 1, 4) + 0.04
end
fn nav_make_list() then
  var n = nav
  gl_ii("glNewList", nav_list, 4864)
  begin_shape(QUADS)
  var many = len_of(n.high)
  var i = 0
  var flat = []
  for s in range(0, many) then   # flat where all neighbours have the same height
    var near = nav_near(n, s)
    var ok = true
    for o in near then
      if n.high[o] != n.high[s] then
        ok = false
      end
    end
    append_list(flat, ok)
  end
  while i < many then
    var c = to_int(n.at[i] / n.nx)
    var a = n.at[i] - c * n.nx
    var long = 1
    if flat[i] then              # one long piece instead of many small ones
      while i + long < many then
        var o = i + long
        if not flat[o] or n.at[o] != n.at[i] + long or n.high[o] != n.high[i] or n.cost[o] != n.cost[i] or a + long >= n.nx then
          break
        end
        long = long + 1
      end
    end
    ink([[0.15, 0.6, 1.0], [1.0, 0.6, 0.15]][n.cost[i] > 1], 0.38)
    for k in [[0, 0], [0, 1], [1, 1], [1, 0]] then
      var y = n.high[i] + 0.04
      if not flat[i] then
        y = nav_corner(i, a + k[0], c + k[1])
      end
      vertex(n.x0 + (a + k[0] * long) * n.cell, y, n.z0 + (c + k[1]) * n.cell)
    end
    i = i + long
  end
  end_shape()
  ink([0.55, 0.85, 1.0], 0.9)    # its borders
  begin_shape(LINES)
  for s in range(0, many) then
    var c = to_int(n.at[s] / n.nx)
    var a = n.at[s] - c * n.nx
    for w in [[-1, 0, 0, 0, 0, 1], [1, 0, 1, 0, 1, 1], [0, -1, 0, 0, 1, 0], [0, 1, 0, 1, 1, 1]] then
      var edge = true
      if a + w[0] >= 0 and a + w[0] < n.nx and c + w[1] >= 0 and c + w[1] < n.nz then
        edge = nav_beside(n, (c + w[1]) * n.nx + a + w[0], n.high[s]) < 0
      end
      if edge then
        vertex(n.x0 + (a + w[2]) * n.cell, nav_corner(s, a + w[2], c + w[3]) + 0.01, n.z0 + (c + w[3]) * n.cell)
        vertex(n.x0 + (a + w[4]) * n.cell, nav_corner(s, a + w[4], c + w[5]) + 0.01, n.z0 + (c + w[5]) * n.cell)
      end
    end
  end
  end_shape()
  end_list()
end
