# The code editor: text with cursor, selection, undo, colours and line numbers.
import "./dock.arc"

var KEYWORDS = ["var", "fn", "then", "end", "if", "elif", "else", "while", "for", "in", "return", "class", "and", "or", "not", "null", "true", "false", "try", "catch", "break", "continue", "import"]
var HELP = [
  ["fn start(self, me) then", "runs once at the beginning"],
  ["fn update(self, me, dt) then", "runs every frame"],
  ["fn touch(self, me, other) then", "when me touches something"],
  ["fn leave(self, me, other) then", "when it stops touching"],
  ["fn late(self, me, dt) then", "after physics, for cameras"],
  ["fn signal(self, me, name, value) then", "when another component calls send"],
  ["part(other, \"health\").points", "values of any component"],
  ["send(other, \"hurt\", 25)", "send a signal to an object"],
  ["send_to(\"Door\", \"on\", 0)", "send a signal by name"],
  ["shove(me, 0, 5, 0)", "push a body: x, y, z"],
  ["me.speed_y = 8", "speed of a body: speed_x, y, z"],
  ["explode(x, y, z, 5, 12)", "throw bodies away: reach, power"],
  ["ray(x, y, z, dx, dy, dz, 50, me)", "first thing in a direction: thing, far, x, y, z"],
  ["look_ray(me, 50)", "what is in front of it"],
  ["burst(x, y, z, 20, 5, 1, 0.6, 0.2)", "sparks: count, speed, r, g, b"],
  ["stamp_decal(\"bullet\", x, y, z, nx, ny, nz, 0.2, 30)", "a mark on a surface: what, place, direction, size, seconds"],
  ["play_effect(\"explosion\", x, y, z)", "an effect of the Particles panel"],
  ["stop_effect(effect)", "ends what play_effect gave back"],
  ["show_screen(\"menu\")", "a screen of the UI panel"],
  ["hide_screen(\"menu\")", "screen_open(name) tells if it is open"],
  ["ui_set(\"name\", \"Kim\")", "{name} on a screen shows it, ui_get reads"],
  ["if ui_pressed(\"Play\") then", "this button was just clicked"],
  ["ground_height(x, z)", "how high the terrain is there"],
  ["tile_at(\"Tilemap\", 3, 5)", "name of the tile in column 3, row 5, or \"\""],
  ["set_tile(\"Tilemap\", 3, 5, \"Crate\")", "changes a tile, \"\" takes it away"],
  ["tile_of_place(\"Tilemap\", x, y, z)", "[column, row] of a place, or null"],
  ["shake = 0.5", "shake the camera"],
  ["camera_shake(me.x, me.y, me.z, 1, 0.5)", "weaker from far away: strength, secs"],
  ["use_camera(\"Name\")", "show a Virtual Camera, \"\" lets it go"],
  ["live_camera()", "name of the Virtual Camera that is seen"],
  ["set_material(me, \"speed\", 2)", "a property of its Shader Graph material"],
  ["material_value(me, \"speed\")", "what that property is now"],
  ["time_scale = 0.5", "slow motion"],
  ["save_number(\"best\", 12)", "keep a number for next time"],
  ["load_number(\"best\", 0)", "read it again, or 0"],
  ["change_setting(\"volume_music\", 0.5)", "a project setting, setting(name) reads"],
  ["save_text(\"name\", \"Kim\")", "keep words, load_text reads them"],
  ["find_path(me.x, me.z, x, z)", "the way around walls: list of [x, z]"],
  ["far_place(x, z, 12)", "a free spot at least that far away"],
  ["nav_go(me, x, y, z)", "a NavMesh Agent walks there, over stairs too"],
  ["nav_follow(me, other)", "it follows an object, nav_stop(me) ends it"],
  ["if nav_arrived(me) then", "the agent is where it should go"],
  ["find_way(ax, ay, az, bx, by, bz)", "the way on the NavMesh: list of [x, z, y]"],
  ["can_see(me, 0.5, other, 0)", "nothing in between? With heights"],
  ["make_noise(x, y, z, 10)", "Stalkers this near will hear it"],
  ["if looking_at(me, 3) then", "the camera points at it, reach 3"],
  ["if can_use(me, 2) then", "looked at more than anything else"],
  ["animate(me, \"walk\", 1)", "movement of a Blender model, speed"],
  ["play_clip(me, \"open\")", "plays a clip from the Animation panel"],
  ["animate_part_once(me, \"shoot\", \"spine\", 1)", "a movement from one bone on, over the rest"],
  ["play_back(me)", "the clip runs backwards"],
  ["if clip_done(me) then", "a clip that plays once has ended"],
  ["set_anim(me, \"jump\", 1)", "changes a param of the Animator"],
  ["anim_state(me)", "the state the Animator is in"],
  ["glide(me, \"y\", 3, 0.5, \"bounce\")", "softly to a goal: what, where, secs, how"],
  ["give(\"Key\", 1)", "put into the bag"],
  ["if take(\"Key\", 1) then", "take out, has(name) counts"],
  ["after(2, \"Door\", \"on\", 1)", "send a signal later: secs, object"],
  ["towards(now, goal, step)", "one step closer, never past it"],
  ["turn_towards(now, goal, step)", "the same for angles"],
  ["say(\"Who is there?\", 3)", "words at the bottom, seconds"],
  ["fade(0, 0, 0, 1, 2)", "cover the screen: r, g, b, to, secs"],
  ["fade_to_scene(\"level2\", 1)", "dark, next scene, light again"],
  ["screen_effects().grain = 0.1", "corners, fringe, tear, contrast"],
  ["show_picture(\"map.png\", 50, 50, 40, 40)", "from Textures: x, y, w, h"],
  ["play_sprite(me, \"run\")", "a movement of a sprite, also sprite_done(me)"],
  ["show_sprite(\"hearts.frames\", \"full\", 5, 6, 7)", "a part of a cut picture: x, y, height"],
  ["sound_at(\"ding.wav\", x, y, z, 1, 20)", "3D sound: loud, reach"],
  ["loop_at(\"hum.wav\", x, y, z, 1, 12)", "the same, again and again"],
  ["echo(0.5, 2)", "echo of the room: strength, secs"],
  ["mixer_volume(\"Music\", 0.5, 1)", "a group of the Mixer: loud, secs"],
  ["mixer_snapshot(\"Underwater\", 1)", "blend the Mixer, \"Normal\" goes back"],
  ["sound_in(\"Voices\", \"hello.wav\")", "a sound in a group of the Mixer"],
  ["ragdoll(me)", "goes limp and falls, stand_up(me) ends it"],
  ["ragdoll_push(me, 0, 3, -8)", "the same with a push: x, y, z"],
  ["show_bar(3, 93, 24, 2, 0.5)", "a bar: x, y, width, height, part"],
  ["me.x = me.x + 1 * dt", "position: x, y, z"],
  ["me.ry = me.ry + 90 * dt", "rotation: rx, ry, rz"],
  ["me.sy = 2.0", "scale: sx, sy, sz"],
  ["me.r = 1.0", "color: r, g, b, and glow"],
  ["me.visible = 0", "hide it"],
  ["me.casts = 0", "it throws no shadow"],
  ["me.active = 0", "switch it and its children off"],
  ["if key(\"w\") then", "key is held"],
  ["if key_hit(\"space\") then", "key was just pressed"],
  ["if mouse_hit() then", "left mouse button"],
  ["axis(\"move_x\")", "keys or stick, -1 to 1. Also move_y, look_x, look_y"],
  ["rumble(0.5, 0.2)", "shake the gamepad: strength, secs"],
  ["rebind(\"jump\", \"j\")", "another key, kept for next time"],
  ["binding_of(\"jump\")", "words for its key: Space"],
  ["look_x", "mouse movement, also look_y"],
  ["grab_mouse(true)", "capture the mouse"],
  ["move(me, 0, 0, -3 * dt)", "move, stops at walls"],
  ["walk(me, 3 * dt, 0)", "walk where it is facing"],
  ["jump(me, 8)", "jump (needs a Physics Body)"],
  ["if me.on_ground then", "is standing on something"],
  ["turn_to(me, x, z)", "face a point"],
  ["find(\"Name\")", "find an object"],
  ["find_all(\"Name\")", "all objects with this name"],
  ["distance(me, other)", "distance in meters"],
  ["same(a, b)", "is it the same object?"],
  ["other.name == \"Player\"", "who is touching?"],
  ["other.brain.lives", "values of its first own script"],
  ["spawn(\"Prefab\", x, y, z)", "create a prefab"],
  ["ready_prefab(\"Prefab\")", "reads its models before the first spawn"],
  ["copy_of(t, x, y, z)", "copy an object"],
  ["remove(me)", "destroy it and its children"],
  ["for k in me.kids then", "all children"],
  ["show(\"Hello\", 50, 10, 5)", "text: x%, y%, size"],
  ["show_color(1, 0, 0)", "color for show"],
  ["tone(400, 800, 0.2, 0.5)", "beep: from, to, secs, loud"],
  ["sound(\"coin\")", "built-in sound, or a .wav from Sounds"],
  ["random(0, 10)", "random number"],
  ["camera.x", "the camera is an object too"],
  ["share(\"score\", 5)", "all scripts know it, shared(\"score\", 0) reads"],
  ["nearest(\"Enemy\", me)", "the closest one, or null"],
  ["walk_towards(me, goal, 3, 1.5, dt)", "speed, how near. Around walls: hunt_towards"],
  ["face_object(me, goal, 180 * dt)", "turns towards an object"],
  ["spawn_ahead(\"Ball\", me, 1, 20)", "shoots a prefab: distance, speed"],
  ["push_away(other, me, 8)", "throws it back"],
  ["random_of(list)", "also shuffled, sorted, sum_of"],
  ["load_scene(\"main\")", "open or restart a scene"],
  ["load_area(\"Cave\")", "loads a World Area and keeps it"],
  ["leave_area(\"Cave\")", "takes it away, auto_area: by distance"],
  ["if area_here(\"Cave\") then", "is it loaded completely?"],
  ["other.stays = 1", "does not go when its World Area goes"],
  ["quit_game()", "end the game"],
  ["save_game(\"game 1\")", "the whole game, also load_game"],
  ["table_value(\"items\", \"sword\", \"price\")", "from the Tables panel"],
  ["start_talk(\"miller\", me)", "a file of the Talk panel"],
  ["start_quest(\"wolves\")", "also quest_state, finish_quest"],
  ["hurt(other, 20, \"fire\", me)", "with armor and resistances"],
  ["affect(other, \"burning\")", "an effect over time"],
  ["use_ability(me, \"slash\", null)", "from the table abilities"],
  ["print(\"Hello\")", "write to the Console"]
]
var API = ["set_material", "material_value", "key", "key_hit", "mouse_hit", "move", "walk", "jump", "turn_to", "find", "find_all", "distance", "same", "copy_of", "spawn", "ready_prefab", "load_area", "leave_area", "auto_area", "area_here", "stamp_decal", "remove", "show", "show_color", "tone", "sound", "random", "load_scene", "quit_game", "print", "find_path", "far_place", "nav_go", "nav_follow", "nav_stop", "nav_arrived", "find_way", "nav_high", "nav_random", "nav_around", "can_see", "make_noise", "looking_at", "can_use", "animate", "animate_mix", "animate_soft", "animate_part", "animate_part_once", "animate_part_stop", "bone_place", "play_clip", "play_back", "stop_clip", "clip_done", "set_anim", "anim_state", "glide", "give", "take", "has", "save_game", "load_game", "load_last", "new_game", "is_saved", "delete_save", "table_value", "table_or", "table_has", "table_rows", "table_where", "pick_up_item", "use_item", "wear", "take_off", "is_worn", "drop_items", "craft", "can_make", "do_effects", "is_true", "tell_news", "open_page", "close_page", "page_open", "open_shop", "start_quest", "finish_quest", "fail_quest", "quest_state", "quest_event", "start_talk", "end_talk", "is_talking", "hurt", "affect", "cure", "has_effect", "use_ability", "ability_wait", "stat_of", "give_points", "make_friends", "hostile", "mind_attack", "mind_calm", "mind_go", "mind_state", "set_language", "tr", "after", "towards", "turn_towards", "say", "fade", "fade_to_scene", "screen_effects", "show_picture", "show_sprite", "play_sprite", "sprite_done", "add_sprite", "face_to", "sound_at", "loop_at", "echo", "mixer_volume", "mixer_mute", "mixer_snapshot", "sound_in", "voice_group", "ragdoll", "ragdoll_push", "is_limp", "stand_up", "leave_body", "save_text", "load_text", "grab_mouse", "clamp", "abs", "sin", "cos", "sqrt", "camera", "look_x", "look_y", "game_time", "play_effect", "stop_effect", "show_screen", "hide_screen", "screen_open", "ui_set", "ui_get", "ui_pressed", "ground_height", "tile_at", "set_tile", "tile_of_place", "to_string", "to_int", "len_of", "append_list", "range", "share", "shared", "nearest", "walk_towards", "hunt_towards", "face_object", "angle_to", "spawn_ahead", "push_away", "sees", "usable", "random_whole", "random_of", "shuffled", "sorted", "sum_of", "smaller", "larger", "remainder", "mixed", "wave", "rounded", "entry_in", "put_entry", "take_out", "place_of", "words_of", "list_words", "axis", "gamepad", "rumble", "rebind", "binding_of", "forget_keys", "use_camera", "live_camera", "camera_shake", "me", "self", "other", "dt"]

var code_file = ""             # path of the open script
var lines = [""]
var cur_l = 0                  # cursor: line and column
var cur_c = 0
var sel_l = 0                  # the other end of the selection
var sel_c = 0
var code_top = 0
var code_dirty = false
var code_undo = []             # [lines, line, column]
var code_redo = []
var undo_kind = ""
var bad_line = -1
var bad_words = ""              # what is wrong there
var LINE_H = 20
var CODE_TAB = 2                 # these come from the settings
var CODE_NUMBERS = 1
var CODE_LINE = 1
var CODE_INDENT = 1
var CODE_DOTS = 0
var CODE_PAIRS = 0
var CODE_GUIDES = 0
var CODE_RULE = 0
var CODE_SAME = 1
var CODE_CURSOR = 2
var CODE_WHEEL = 3
var CODE_BACK = [0.122, 0.122, 0.122]
var code_selecting = false

# Remembers the text before a change. Letters typed in a row count as one change.
fn remember(kind) then
  if kind != undo_kind or kind == "" then
    append_list(code_undo, [copy_list(lines), cur_l, cur_c])
  end
  undo_kind = kind
  code_redo = []
  code_dirty = true
end
fn step_back(from, to) then
  if len_of(from) > 0 then
    append_list(to, [lines, cur_l, cur_c])
    var s = from[len_of(from) - 1]
    pop_list(from)
    lines = s[0]
    set_cursor(s[1], s[2], false)
    undo_kind = ""
    code_dirty = true
  end
end
fn set_cursor(l, c, keep) then
  cur_l = clamp(l, 0, len_of(lines) - 1)
  cur_c = clamp(c, 0, len_of(lines[cur_l]))
  if not keep then
    sel_l = cur_l
    sel_c = cur_c
  end
end
fn see_cursor(rows) then
  if cur_l < code_top then
    code_top = cur_l
  elif cur_l > code_top + rows - 2 then
    code_top = cur_l - rows + 2
  end
end
# the selection in reading order: [line, column, line, column]
fn selection() then
  if sel_l < cur_l or (sel_l == cur_l and sel_c <= cur_c) then
    return [sel_l, sel_c, cur_l, cur_c]
  end
  return [cur_l, cur_c, sel_l, sel_c]
end
fn has_selection() then
  return sel_l != cur_l or sel_c != cur_c
end
fn selected_text() then
  var s = selection()
  if s[0] == s[2] then
    return cut(lines[s[0]], s[1], s[3])
  end
  var out = cut(lines[s[0]], s[1], len_of(lines[s[0]]))
  for i in range(s[0] + 1, s[2] + 1) then
    if i < s[2] then
      out = out + "\n" + lines[i]
    elif i == s[2] then
      out = out + "\n" + cut(lines[i], 0, s[3])
    end
  end
  return out
end
# Every change goes through here: puts text in place of the selection.
fn replace_selection(words) then
  var s = selection()
  var before = cut(lines[s[0]], 0, s[1])
  var after = cut(lines[s[2]], s[3], len_of(lines[s[2]]))
  var put = split_string(before + words, "\n")
  var end_c = len_of(put[len_of(put) - 1])
  put[len_of(put) - 1] = put[len_of(put) - 1] + after
  var out = []
  for i in range(0, s[0]) then
    append_list(out, lines[i])
  end
  for p in put then
    append_list(out, p)
  end
  if s[2] + 1 < len_of(lines) then
    for i in range(s[2] + 1, len_of(lines)) then
      append_list(out, lines[i])
    end
  end
  lines = out
  bad_line = -1
  set_cursor(s[0] + len_of(put) - 1, end_c, false)
end
fn indent_of(s) then
  var n = 0
  for c in s then
    if c != " " then
      break
    end
    n = n + 1
  end
  return n
end
fn new_line() then
  var here = cut(lines[cur_l], 0, cur_c)
  var n = clamp(indent_of(lines[cur_l]), 0, cur_c)
  var t = trim(here)
  if ends_with(t, " then") or t == "else" or t == "try" or cut(t, 0, 6) == "class " then
    n = n + CODE_TAB
  end
  replace_selection("\n" + spaces(n * CODE_INDENT))
end
fn spaces(n) then
  var out = ""
  for i in range(0, n) then
    out = out + " "
  end
  return out
end
# the line where the function around line l begins, or -1
fn function_at(l) then
  while l >= 0 then
    if cut(lines[l], 0, 5) == "  fn " then
      return l
    elif cut(lines[l], 0, 5) == "  end" or cut(lines[l], 0, 3) == "end" then
      return -1
    end
    l = l - 1
  end
  return -1
end
# Puts a command from the list where it makes sense, so that a click never breaks a script.
fn insert_command(words) then
  remember("")
  if cut(words, 0, 3) == "fn " then
    var last = -1
    for l in range(0, len_of(lines)) then
      if trim(lines[l]) == words then               # it is there already: go to it
        set_cursor(l, 999999, false)
        return 0
      elif trim(lines[l]) == "end" and indent_of(lines[l]) == 0 then
        last = l
      end
    end
    if last > 0 then
      set_cursor(last - 1, 999999, false)
      replace_selection("\n\n  " + words + "\n    \n  end")
      set_cursor(cur_l - 1, 4, false)
      return 0
    end
  end
  if function_at(cur_l) < 0 then                     # the cursor stands outside: use the function update
    for l in range(0, len_of(lines)) then
      if cut(lines[l], 0, 12) == "  fn update(" then
        set_cursor(l, 999999, false)
      end
    end
  end
  if trim(lines[cur_l]) == "" then
    if cur_c == 0 and function_at(cur_l) >= 0 then
      set_cursor(cur_l, 999999, false)
      replace_selection(spaces(clamp(4 - cur_c, 0, 4)))
    end
  elif cur_c >= len_of(lines[cur_l]) or cur_c <= indent_of(lines[cur_l]) then
    set_cursor(cur_l, 999999, false)
    new_line()
  end
  replace_selection(words)
  if ends_with(words, " then") then
    var n = indent_of(lines[cur_l])
    replace_selection("\n" + spaces(n + 2) + "\n" + spaces(n) + "end")
    set_cursor(cur_l - 1, n + 2, false)
  end
end
# "end", "else" and "elif" slide back to where their block began
fn slide_back() then
  var t = trim(lines[cur_l])
  if t == "end" or t == "else" or t == "elif" then
    if cur_l > 0 then
      var above = cur_l - 1
      while above > 0 and trim(lines[above]) == "" then
        above = above - 1
      end
      var a = trim(lines[above])
      var want = indent_of(lines[above]) - CODE_TAB
      if ends_with(a, " then") or a == "else" or cut(a, 0, 6) == "class " then
        want = want + CODE_TAB
      end
      if want >= 0 and want == indent_of(lines[cur_l]) - CODE_TAB then
        lines[cur_l] = spaces(want) + t
        set_cursor(cur_l, want + len_of(t), false)
      end
    end
  end
end
fn is_letter(c) then
  var b = char_at(c, 0)
  return (b >= 97 and b <= 122) or (b >= 65 and b <= 90) or (b >= 48 and b <= 57) or b == 95
end
fn word_step(way) then
  var s = lines[cur_l]
  var c = cur_c
  if way < 0 then
    c = c - 1
    while c > 0 then
      if not is_letter(s[c - 1]) then
        break
      end
      c = c - 1
    end
  else
    c = c + 1
    while c < len_of(s) then
      if not is_letter(s[c]) then
        break
      end
      c = c + 1
    end
  end
  return c
end
fn code_text() then
  var s = ""
  for i in range(0, len_of(lines)) then
    if i > 0 then
      s = s + "\n"
    end
    s = s + lines[i]
  end
  return s
end
fn open_code(path) then
  code_file = path
  lines = split_string(read_text(path), "\n")
  if len_of(lines) == 0 then
    lines = [""]
  end
  code_undo = []
  code_redo = []
  undo_kind = ""
  code_dirty = false
  code_top = 0
  bad_line = -1
  set_cursor(0, 0, false)
end

fn code_keys(rows) then
  var ctrl = held[352]
  var shift = held[353]
  var moved = false
  for k in hits then
    var line = lines[cur_l]
    if ctrl and k < 128 then
      var c = char_to_string(k)
      if c == "a" then
        sel_l = 0
        sel_c = 0
        set_cursor(len_of(lines) - 1, 999999, true)
      elif (c == "c" or c == "x") and has_selection() then
        clipboard_set(selected_text())
        if c == "x" then
          remember("")
          replace_selection("")
        end
      elif c == "v" then
        var paste = ""
        for part in split_string(clipboard_get(), "\t") then
          if paste != "" then
            paste = paste + spaces(CODE_TAB)
          end
          paste = paste + part
        end
        remember("")
        replace_selection(paste)
        moved = true
      elif c == "z" then
        step_back(code_undo, code_redo)
        moved = true
      elif c == "y" then
        step_back(code_redo, code_undo)
        moved = true
      end
    end
    var page = rows - 2
    if k >= 200 or k == 127 or k < 32 then
      moved = true
    end
    if k == 208 then
      if ctrl then
        set_cursor(cur_l, word_step(-1), shift)
      elif cur_c == 0 and cur_l > 0 then
        set_cursor(cur_l - 1, 999999, shift)
      else
        set_cursor(cur_l, cur_c - 1, shift)
      end
    elif k == 207 then
      if ctrl then
        set_cursor(cur_l, word_step(1), shift)
      elif cur_c == len_of(line) and cur_l < len_of(lines) - 1 then
        set_cursor(cur_l + 1, 0, shift)
      else
        set_cursor(cur_l, cur_c + 1, shift)
      end
    elif k == 210 then
      set_cursor(cur_l - 1, cur_c, shift)
    elif k == 209 then
      set_cursor(cur_l + 1, cur_c, shift)
    elif k == 203 then
      set_cursor(cur_l - page, cur_c, shift)
    elif k == 206 then
      set_cursor(cur_l + page, cur_c, shift)
    elif k == 202 then
      if cur_c == indent_of(line) then
        set_cursor(cur_l, 0, shift)
      else
        set_cursor(cur_l, indent_of(line), shift)
      end
    elif k == 205 then
      set_cursor(cur_l, 999999, shift)
    elif k == 13 then
      remember("")
      if has_selection() then
        replace_selection("")
      end
      new_line()
    elif k == 9 then
      remember("")
      replace_selection(spaces(CODE_TAB))
    elif k == 8 or k == 127 then
      remember("delete")
      if not has_selection() then
        if k == 8 then
          if cur_c > 0 then
            var back = 1
            if indent_of(line) >= cur_c and cur_c >= CODE_TAB then
              back = CODE_TAB
            end
            sel_c = cur_c - back
          elif cur_l > 0 then
            sel_l = cur_l - 1
            sel_c = len_of(lines[sel_l])
          end
        else
          if cur_c < len_of(line) then
            sel_c = cur_c + 1
          elif cur_l < len_of(lines) - 1 then
            sel_l = cur_l + 1
            sel_c = 0
          end
        end
      end
      replace_selection("")
    end
  end
  var add = plain(typed)
  if add != "" and not ctrl then
    remember("type")
    var closes = index_in(["(", "[", "\""], add)
    if CODE_PAIRS and has_selection() == 0 and cut(lines[cur_l], cur_c, cur_c + 1) == add and contains([")", "]", "\""], add) then
      set_cursor(cur_l, cur_c + 1, false)              # it stands there already: step over it
    elif CODE_PAIRS and closes >= 0 then
      replace_selection(add + selected_text() + [")", "]", "\""][closes])
      set_cursor(cur_l, cur_c - 1, false)
    else
      replace_selection(add)
    end
    slide_back()
    moved = true
  end
  if moved then
    see_cursor(rows)
  end
end

fn in_list(l, w) then
  for x in l then
    if x == w then
      return 1
    end
  end
  return 0
end
var S_WORD = [0.42, 0.63, 0.93]
var S_API = [0.40, 0.80, 0.72]
var S_TEXT = [0.84, 0.62, 0.50]
var S_NUM = [0.71, 0.82, 0.66]
var S_NOTE = [0.45, 0.60, 0.40]
# Cuts a line into coloured pieces: [column, text, colour]
fn color_line(s) then
  var out = []
  var i = 0
  var n = len_of(s)
  while i < n then
    var c = s[i]
    var a = i
    var tint = C_TEXT
    if c == "#" then
      i = n
      tint = S_NOTE
    elif c == "\"" then
      i = i + 1
      while i < n then
        if s[i] == "\"" then
          break
        end
        if s[i] == "\\" then
          i = i + 1
        end
        i = i + 1
      end
      i = clamp(i + 1, 0, n)
      tint = S_TEXT
    elif is_letter(c) then
      while i < n then
        if not is_letter(s[i]) then
          break
        end
        i = i + 1
      end
      var w = cut(s, a, i)
      if char_at(c, 0) < 58 then
        tint = S_NUM
      elif in_list(KEYWORDS, w) then
        tint = S_WORD
      elif in_list(API, w) then
        tint = S_API
      end
    else
      i = i + 1
    end
    if c != " " then
      append_list(out, [a, cut(s, a, i), tint])
    end
  end
  return out
end
var painted = []               # colour pieces per line text, so unchanged lines cost nothing
fn pieces_for(row, s) then
  while len_of(painted) <= row then
    append_list(painted, ["", []])
  end
  if painted[row][0] != s then
    painted[row] = [s, color_line(s)]
  end
  return painted[row][1]
end

fn word_here() then             # the word the cursor stands in, or ""
  var s = lines[cur_l]
  var a = cur_c
  while a > 0 then
    if not is_letter(s[a - 1]) then
      break
    end
    a = a - 1
  end
  var b = cur_c
  while b < len_of(s) then
    if not is_letter(s[b]) then
      break
    end
    b = b + 1
  end
  var w = cut(s, a, b)
  if len_of(w) < 2 or in_list(KEYWORDS, w) then
    return ""
  end
  return w
end
fn code_view(x, y, w, h) then
  var cw = f_code.adv[48]
  var rows = to_int(h / LINE_H)
  var left = x + 14 + (4 * cw + 9) * CODE_NUMBERS
  var base = to_int(LINE_H * 0.75)
  fill(CODE_BACK, x, y, w, h)
  if focus == "" and active_tab == "Script" then
    code_keys(rows)
  end
  # mouse
  var at_l = clamp(code_top + to_int((mouse_y - y) / LINE_H), 0, len_of(lines) - 1)
  var at_c = floor((mouse_x - left) / cw + 0.5)
  if over(x, y, w, h) then
    cursor = 1
    if clicked[1] then
      code_selecting = true
      undo_kind = ""
      set_cursor(at_l, at_c, held[353])
      if clicks == 2 then                      # a double click selects the word
        var s = lines[cur_l]
        while sel_c > 0 then
          if not is_letter(s[sel_c - 1]) then
            break
          end
          sel_c = sel_c - 1
        end
        while cur_c < len_of(s) then
          if not is_letter(s[cur_c]) then
            break
          end
          cur_c = cur_c + 1
        end
        code_selecting = false
      end
    end
    code_top = clamp(code_top - wheel * CODE_WHEEL, 0, clamp(len_of(lines) - 3, 0, 999999))
  end
  if code_selecting then
    if button[1] then
      if not clicked[1] then
        set_cursor(at_l, at_c, true)
      end
    else
      code_selecting = false
    end
  end
  if len_of(lines) * LINE_H > h then
    code_top = to_int(scrollbar("code bar", x + w - BAR_W, y, h, (len_of(lines) + rows - 3) * LINE_H, code_top * LINE_H) / LINE_H + 0.5)
    w = w - BAR_W
  end
  # drawing
  clip(x, y, w, h)
  var s = selection()
  var same = ""
  if CODE_SAME then
    same = word_here()
  end
  if CODE_RULE > 0 then
    fill(C_ROW, left + CODE_RULE * cw, y, 1, h)
  end
  for row in range(0, rows + 1) then
    var l = code_top + row
    if l < len_of(lines) then
      var top = y + row * LINE_H
      if l == bad_line then
        ink(C_RED, 0.28)
        rect(x, top, w, LINE_H)
      elif l == cur_l and CODE_LINE then
        ink(C_BUTTON, 0.22)
        rect(x, top, w, LINE_H)
      end
      if has_selection() and l >= s[0] and l <= s[2] then
        var a = 0
        var b = len_of(lines[l]) + 1
        if l == s[0] then
          a = s[1]
        end
        if l == s[2] then
          b = s[3]
        end
        ink(C_SELECT, 0.8)
        rect(left + a * cw, top, (b - a) * cw, LINE_H)
      end
      if CODE_GUIDES then
        var deep = indent_of(lines[l])
        var step = CODE_TAB
        while step < deep then
          fill(C_BUTTON, left + step * cw, top, 1, LINE_H)
          step = step + CODE_TAB
        end
      end
      if same != "" then
        for p in pieces_for(row, lines[l]) then
          if p[1] == same then
            ink(C_ACCENT, 0.30)
            rect(left + p[0] * cw, top, len_of(same) * cw, LINE_H)
          end
        end
      end
      if CODE_NUMBERS then
        ink(C_DIM, 0.6)
        var number = to_string(l + 1)
        text(f_code, number, left - 14 - len_of(number) * cw, top + base)
      end
      if CODE_DOTS then
        for i in range(0, indent_of(lines[l])) then
          fill(C_BUTTON, left + (i + 0.5) * cw - 1, top + LINE_H / 2, 2, 2)
        end
      end
      for p in pieces_for(row, lines[l]) then
        ink(p[2], 1)
        text(f_code, p[1], left + p[0] * cw, top + base)
      end
      if l == bad_line and bad_words != "" then       # what is wrong, behind the line
        ink(C_RED, 1)
        text(f_ui, bad_words, left + (len_of(lines[l]) + 3) * cw, top + base)
      end
      if l == cur_l and focus == "" and active_tab == "Script" then
        fill(C_WHITE, left + cur_c * cw - 1, top + 2, CODE_CURSOR, LINE_H - 4)
      end
    end
  end
  unclip()
end
