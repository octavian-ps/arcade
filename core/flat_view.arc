# The 2D mode of the Scene view: straight on, moving in the plane, a grid, choosing with a box, dropping pictures.
# The camera of the editor then really stands 10 km away and looks through a very narrow angle, so all its tools work as they are.

var flat_view = false
var flat_size = 7.0              # metres from the middle of the view to its upper edge
var flat_home = null             # where the 3D view was
var flat_box = null              # where a box to choose with began, in pixels, what was chosen before, and the background under the mouse
var flat_way = 0.0               # how far the mouse went with the right button
fn flat_mode(on) then
  if on == flat_view then
    return 0
  end
  flat_view = on
  grab = null
  if on then
    flat_home = [cam.x, cam.y, cam.z, cam.rx, cam.ry, cam_dist]
    cam.look = "flat"
    flat_eye()
  else
    cam.x = flat_home[0]
    cam.y = flat_home[1]
    cam.z = flat_home[2]
    cam.rx = flat_home[3]
    cam.ry = flat_home[4]
    cam_dist = flat_home[5]
    cam.look = "plain"
    apply_all()                  # the angle of view, in setup.arc
  end
end
fn flat_eye() then               # before every picture: other parts of the editor move the camera, too
  if flat_view then
    cam.z = FLAT_FAR
    cam.rx = 0.0
    cam.ry = 0.0
    cam_dist = FLAT_FAR
    VIEW_TAN = flat_size / FLAT_FAR
  end
end
# A scene whose camera is flat opens in 2D, seen the way the camera sees it.
fn flat_open_scene() then
  for t in things then
    if t.shape == "camera" and t.on then
      flat_mode(is_flat(t))
      if flat_view then
        cam.x = t.x
        cam.y = t.y
        flat_size = clamp(t.sy * t.sx * 0.6, 0.5, 500)
        flat_eye()
      end
      return 0
    end
  end
  flat_mode(false)
end
fn view_scale() then             # handles are as large on the screen in both modes
  if flat_view then
    return VIEW_TAN / HALF_TAN
  end
  return 1.0
end
fn turn_ways() then              # around which axes the tool Rotate turns
  if flat_view then
    return [2]
  end
  return [0, 1, 2]
end
fn flat_mouse() then             # the place under the mouse
  var k = flat_size / (view[3] / 2.0)
  return [cam.x + (mouse_x - view[0] - view[2] / 2.0) * k, cam.y - (mouse_y - view[1] - view[3] / 2.0) * k]
end
fn drive_flat(inside) then
  var k = flat_size / (view[3] / 2.0)
  if inside and clicked[3] then
    steer = "menu"
    flat_way = 0.0
  elif inside and (clicked[2] or (clicked[1] and (tool == "hand" or held[32]))) then
    steer = "pan"
  end
  if steer != "" then
    if steer == "menu" and not button[3] then
      steer = ""
      if flat_way < 6 and setting("scene_menu") then
        scene_menu()
      end
    elif steer == "pan" and not button[1] and not button[2] then
      steer = ""
    else
      cursor = 9
      flat_way = flat_way + abs(look_x) + abs(look_y)
      cam.x = cam.x - look_x * k
      cam.y = cam.y + look_y * k
    end
  elif inside and wheel != 0 then
    var at = flat_mouse()
    flat_size = clamp(flat_size * 0.88 ^ (wheel * setting("zoom_speed") * [1, -1][setting("zoom_flip")]), 0.2, 2000)
    var now = flat_mouse()
    cam.x = cam.x + at[0] - now[0]
    cam.y = cam.y + at[1] - now[1]
  end
  flat_eye()
end
fn flat_frame(list) then         # moves the view so that all of these can be seen
  var x0 = 1000000.0
  var y0 = 1000000.0
  var x1 = -1000000.0
  var y1 = -1000000.0
  for t in list then
    for c in flat_corners(t) then
      x0 = clamp(c[0], -1000000, x0)
      y0 = clamp(c[1], -1000000, y0)
      x1 = clamp(c[0], x1, 1000000)
      y1 = clamp(c[1], y1, 1000000)
    end
  end
  cam.x = (x0 + x1) / 2
  cam.y = (y0 + y1) / 2
  flat_size = clamp([(y1 - y0) / 2, (x1 - x0) / 2 * view[3] / clamp(view[2], 1, 100000)][(x1 - x0) * view[3] > (y1 - y0) * view[2]] * 1.4, 1.5, 2000)
  flat_eye()
end

# ---- sprites in the editor ----
fn flat_corners(t) then          # of a sprite or of anything else, in the world
  var f = flat_of(t)
  var w = abs(t.sx)
  var h = abs(t.sy)
  var p = [0.5, 0.5]
  if f != null then
    if f.pic == null then
      return [[t.x, t.y]]
    end
    var size = sprite_size(f)
    w = size[0]
    h = size[1]
    p = pivot_of(f)
  elif is_marker(t) then
    w = 1.0
    h = 1.0
  end
  var c = cos(t.rz * PI / 180)
  var s = sin(t.rz * PI / 180)
  var out = []
  for q in box_corners(0 - p[0] * w, 0 - p[1] * h, (1 - p[0]) * w, (1 - p[1]) * h) then
    append_list(out, [t.x + q[0] * c - q[1] * s, t.y + q[0] * s + q[1] * c])
  end
  return out
end
fn has_sprite(t) then
  return part_of(t, "sprite") != null
end
# The sprite in front of all others under the mouse: [thing, distance, place in the order] or null. d: the ray of the mouse
fn flat_under_mouse(d) then      # shortcut: the whole rectangle counts, also where the picture is empty; look at its pixels when that gets in the way
  if abs(d[2]) < 0.000001 then
    return null
  end
  for i in range(1, len_of(flat_items) + 1) then
    var at = len_of(flat_items) - i
    var f = flat_items[at]
    var t = f.t
    if f.kind == "sprite" and f.pic != null and t.on and t.visible and not t.gone then
      var far = (t.z - cam.z) / d[2]
      if far > 0 then
        var dx = cam.x + d[0] * far - t.x
        var dy = cam.y + d[1] * far - t.y
        var c = cos(t.rz * PI / 180)
        var s = sin(t.rz * PI / 180)
        var size = sprite_size(f)
        var p = pivot_of(f)
        var u = (dx * c + dy * s) / (size[0] + 0.0000001) + p[0]
        var v = (dy * c - dx * s) / (size[1] + 0.0000001) + p[1]
        if u >= 0 and u <= 1 and v >= 0 and v <= 1 then
          return [t, far, at]
        end
      end
    end
  end
  return null
end
# Decides between that sprite and what was found already: [thing, distance]
fn flat_nearer(found, d) then
  var s = flat_under_mouse(d)
  if s == null then
    return found
  end
  if found[0] != null then
    if found[1] < s[1] - 0.05 then
      return found
    end
    var f = found[0].flat
    if f != null then            # a tilemap in a layer in front of the sprite
      for i in range(s[2] + 1, len_of(flat_items)) then
        if flat_items[i].t.id == found[0].id then
          return found
        end
      end
    end
  end
  return [s[0], s[1]]
end
fn flat_outline(list) then       # around chosen sprites
  use_program(0)
  gl_i("glDisable", 2929)
  ink(C_ORANGE, 1)
  call(gl, "glLineWidth", SIG_F, [1.8 * setting("line_width") * win_w / (ui_w + 0.0)])
  for t in list then
    if t.on and (has_sprite(t) or (t.shape == "empty" and len_of(t.parts) == 0 and flat_view)) then
      begin_shape(2)
      for c in flat_corners(t) then
        vertex(c[0], c[1], t.z)
      end
      end_shape()
    end
  end
  gl_i("glEnable", 2929)
end

# ---- dragging, choosing, dropping ----
fn drag_flat(t) then             # grab: ["plane", place of the thing, place of the mouse, mouse x, mouse y, moved]
  if abs(mouse_x - grab[3]) + abs(mouse_y - grab[4]) > 6 then
    grab[5] = true
  end
  if grab[5] and tool == "move" then
    var at = flat_mouse()
    t.x = snapped(grab[1][0] + at[0] - grab[2][0], SNAP_FINE)
    t.y = snapped(grab[1][1] + at[1] - grab[2][1], SNAP_FINE)
  end
end
fn flat_choose() then            # a box, while the mouse is down
  if flat_box == null then
    return 0
  end
  var x0 = clamp(mouse_x, 0, flat_box[0])
  var y0 = clamp(mouse_y, 0, flat_box[1])
  var x1 = clamp(mouse_x, flat_box[0], 100000)
  var y1 = clamp(mouse_y, flat_box[1], 100000)
  if button[1] then
    if x1 - x0 + y1 - y0 > 6 then
      ink(C_ACCENT, 0.18)
      rect(x0, y0, x1 - x0, y1 - y0)
      ink(C_ACCENT, 0.9)
      for e in [[x0, y0, x1, y0], [x1, y0, x1, y1], [x1, y1, x0, y1], [x0, y1, x0, y0]] then
        line_2d(e[0], e[1], e[2], e[3], 1)
      end
    end
    return 0
  end
  var ids = flat_box[2]
  if x1 - x0 + y1 - y0 > 6 then
    var m = axes(0, 0, 0)
    for t in things then
      if t.on and t.visible and (has_mesh(t) or is_marker(t) or len_of(t.parts) > 0) and part_of(t, "parallax") == null then
        var p = on_screen(m, t.x, t.y, t.z)
        if p[0] > x0 and p[0] < x1 and p[1] > y0 and p[1] < y1 then
          var top = prefab_root(t)
          if top == null or not WHOLE_PREFAB then
            top = t
          end
          if not contains(ids, top.id) then
            append_list(ids, top.id)
          end
        end
      end
    end
  elif flat_box[3] != 0 then
    ids = [flat_box[3]]
  end
  pick_these(ids)
  flat_box = null
end
fn flat_spot() then              # where something dropped into the 2D view lands
  var at = flat_mouse()
  if snap_on or held[352] or setting("snap_place") then
    return [round_to(at[0], snap_size), round_to(at[1], snap_size), 0.0]
  end
  return [round_to(at[0], 0.05), round_to(at[1], 0.05), 0.0]
end
fn put_sprite(file, at) then     # a picture was dropped into the scene
  var word = split_string(last_name(file), ".")[0]
  var t = new_thing(free_name(nice_name(word)), "empty")
  t.x = at[0]
  t.y = at[1]
  t.z = at[2]
  var p = add_part(t, "sprite")
  set_val(p, "picture", file)
  if setting("pixels_2d") != 32 then
    set_val(p, "pixels", num(setting("pixels_2d")))
  end
  if len_of(flat_pic(file).moves) > 0 then
    add_part(t, "sprite_animation")
  end
  link_things()
  sel = t.id
  also = []
  look_file = null
  active_tab = "Scene"
  return t
end
fn flat_grid() then
  use_program(0)
  gl_i("glEnable", 3042)
  gl_ii("glBlendFunc", 770, 771)
  gl_i("glDisable", 2929)
  call(gl, "glLineWidth", SIG_F, [1.0])
  var unit = clamp(setting("grid_step"), 0.01, 1000)
  var pixel = flat_size / (view[3] / 2.0)
  while unit < pixel * 10 then
    unit = unit * GRID[2]
  end
  var k = setting("grid_strong")
  var wide = flat_size * view[2] / view[3]
  begin_shape(LINES)
  for way in [0, 1] then
    var mid = [cam.x, cam.y][way]
    var half = [wide, flat_size][way]
    for i in range(floor((mid - half) / unit), floor((mid + half) / unit) + 2) then
      var strong = 0.07
      if i == 0 then
        strong = 0.5
      elif i - floor(i / GRID[2]) * GRID[2] == 0 then
        strong = 0.2
      end
      ink(GRID[0], clamp(strong * k, 0, 1))
      if way == 0 then
        vertex(i * unit, cam.y - flat_size, 0)
        vertex(i * unit, cam.y + flat_size, 0)
      else
        vertex(cam.x - wide, i * unit, 0)
        vertex(cam.x + wide, i * unit, 0)
      end
    end
  end
  end_shape()
  gl_i("glEnable", 2929)
end
# Lines around what belongs to 2D: water, dark areas, the picture of a flat camera and the edge it stays in.
fn flat_reach(t) then
  if part_of(t, "water_2d") != null or part_of(t, "dark_area") != null then
    ink([0.45, 0.75, 1.0], 0.8)
    push()
    place_thing(t)
    flat_frame_lines(abs(t.sx) / 2, abs(t.sy) / 2)
    pop()
  end
  var p = part_of(t, "camera_2d")
  if p != null then
    var room = find_thing(flat_text(p, "limits", ""))
    if room != null then
      ink([1.0, 0.7, 0.35], 0.8)
      push()
      translate(room.x, room.y, room.z)
      flat_frame_lines(abs(room.sx) / 2, abs(room.sy) / 2)
      pop()
    end
  end
end
fn flat_frame_lines(a, b) then
  lines_3d([[0 - a, 0 - b, 0, a, 0 - b, 0], [a, 0 - b, 0, a, b, 0], [a, b, 0, 0 - a, b, 0], [0 - a, b, 0, 0 - a, 0 - b, 0]])
end
fn flat_hull_lines(t, p) then    # a Collider 2D, called by collider_lines, inside push and pop
  var s = flat_shape_of(p)
  place_thing(t)
  for ring2 in poly_shapes(t, p) then
    begin_shape(2)
    for c in ring2 then
      vertex(c[0], c[1], 0)
    end
    end_shape()
  end
  if s.one_way then              # little arrows: from below one can pass
    var f = flat_form(t, s)
    for k in [-0.5, 0, 0.5] then
      var x = f[1] + f[3] * k
      var y = f[2] + f[4] + 0.1
      lines_3d([[x, y, 0, x, y + 0.35, 0], [x - 0.1, y + 0.22, 0, x, y + 0.35, 0], [x + 0.1, y + 0.22, 0, x, y + 0.35, 0]])
    end
  end
end

# ---- the menu GameObject > 2D ----
var FLAT_MENU = [["-", ""], ["", "2D"], ["kit flat_sprite", "Sprite"], ["kit flat_map", "Tilemap"], ["kit flat_player", "Platformer Player"], ["kit flat_walker", "Top Down Player"], ["kit flat_camera", "2D Camera"], ["kit flat_way", "One-Way Platform"], ["kit flat_lamp", "2D Lamp"], ["kit flat_dark", "Dark Area"], ["kit flat_water", "2D Water"], ["window Sprites", "Cut and Animate Pictures..."]]
fn flat_ready(name) then         # a picture that comes with the engine, copied into the project so that it can be painted over
  for e in [".png", "_n.png", ".frames"] then
    if exists(ROOT + "/core/" + name + e) and file_named(name + e) == "" then
      set_env("ASSET", ROOT + "/core/" + name + e)
      set_env("ASSET_TO", asset_file("textures", name + e))
      system("cp -- \"$ASSET\" \"$ASSET_TO\"")
    end
  end
  refresh_files()
end
fn flat_place(t) then            # new things in the 2D view lie in the plane, in the middle of the picture
  t.x = round_to(cam.x, 0.5)
  t.y = round_to(cam.y, 0.5)
  t.z = 0.0
  if t.shape == "camera" then
    t.rx = 0.0
    t.ry = 0.0
    make_flat(t)
  end
end
fn make_flat(t) then             # a camera without perspective
  t.look = "flat"
  t.rx = 0.0
  t.ry = 0.0
  t.z = 10.0
  t.sx = 1.0
  t.sy = 12.0
  t.sz = 1.0
end
fn first_camera() then
  for t in things then
    if t.shape == "camera" and t.on then
      return t
    end
  end
  return null
end
fn flat_kit(what) then
  flat_mode(true)
  if what == "flat_map" then
    new_tilemap(true)            # in tile_panel.arc
    return 0
  elif what == "flat_camera" then
    var t = first_camera()
    if t == null then
      t = add_thing("camera")
    end
    make_flat(t)
    if part_of(t, "camera_2d") == null then
      add_part(t, "camera_2d")
    end
    sel = t.id
    return 0
  end
  if (what == "flat_player" or what == "flat_walker") and find_thing("Player") != null then
    complain("There is already a Player in this scene.")
    return 0
  end
  var t = add_thing("empty")
  if what == "flat_sprite" then
    t.name = free_name("Sprite")
    flat_ready("ready_square")
    set_val(add_part(t, "sprite"), "picture", "ready_square.png")
  elif what == "flat_player" or what == "flat_walker" then
    t.name = "Player"
    flat_ready("ready_hero")
    set_val(add_part(t, "sprite"), "picture", "ready_hero.frames")
    add_part(t, "sprite_animation")
    add_part(t, "physics_body")
    var c = add_part(t, "collider_2d")
    set_val(c, "shape", "capsule")
    set_val(c, "width", "0.7")
    set_val(c, "height", ["1.3", "0.7"][what == "flat_walker"])
    if what == "flat_walker" then
      set_val(t.parts[2], "gravity", "0.0")
      add_part(t, "top_down_2d")
    else
      add_part(t, "platformer_2d")
    end
    add_part(t, "sprite_states")
    var eye = first_camera()
    if eye != null then
      if not is_flat(eye) or part_of(eye, "camera_2d") == null then
        make_flat(eye)
        if part_of(eye, "camera_2d") == null then
          add_part(eye, "camera_2d")
        end
      end
    end
  elif what == "flat_way" then
    t.name = free_name("One-Way Platform")
    flat_ready("ready_square")
    var p = add_part(t, "sprite")
    set_val(p, "picture", "ready_square.png")
    set_val(p, "color", "0.62,0.45,0.3")
    t.sx = 3.0
    t.sy = 0.3
    set_val(add_part(t, "collider_2d"), "one_way", "true")
  elif what == "flat_lamp" then
    t.name = free_name("2D Lamp")
    add_part(t, "lamp_2d")
    var any = false
    for o in things then
      any = any or part_of(o, "mood_2d") != null
    end
    if not any then
      var o = add_thing("empty")
      o.name = free_name("2D Mood")
      o.y = o.y + 2.0
      add_part(o, "mood_2d")
      say("Also added a 2D Mood: it makes everything darker, so that lamps can be seen.")
    end
  elif what == "flat_dark" then
    t.name = free_name("Dark Area")
    t.sx = 8.0
    t.sy = 5.0
    add_part(t, "dark_area")
  elif what == "flat_water" then
    t.name = free_name("2D Water")
    t.sx = 8.0
    t.sy = 2.0
    add_part(t, "water_2d")
    set_val(add_part(t, "collider_2d"), "trigger", "true")
  end
  sel = t.id
end
