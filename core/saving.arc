# Saved games: the whole state of a game in a file of its own, with a small picture. Several slots, each with the version before it.
# What is saved: the scene with everything in it, or only the objects with the component Saved, and what game_state() knows.
# Whoever imports this has it already, see scene.arc.

var SAVE_VERSION = 1
var SAVE_W = 320                 # the small picture
var SAVE_H = 180
# Components, or single values of them, that begin anew after loading: open menus, and what belongs to the running engine
var SAVE_NOT = ["pause_menu", "key_menu", "virtual_camera", "nav_obstacle", "nav_agent.path", "nav_agent.version", "note.open", "game_pages", "conversation.running", "autosave", "table_values", "saved"]
var zlib = null
var save_wish = null             # [slot, words]: saved at the end of this picture
var load_wish = null             # the text of the scene that is opened next, see open_scene()
var first_game = null            # how the bag, the quests and all that are in a new game
var fresh_game = false           # new_game() was called
var load_state = []              # and the rest of that saved game
var save_scene = ""              # the scene as its file has it
var save_count = 0               # the first so many things came out of the file
var save_names = null            # and their names in saved games: "Wolf#2" is the second Wolf
var scene_memory = []            # [scene, text]: how a scene was left, see the component Saved
var along = []                   # [name, lines]: the values of things that go along into the next scene
var play_secs = 0.0              # how long this game has been played, over all evenings
var save_said = ["", 0.0]        # a line for the corner

# ---- values as text ----
fn save_value(v) then            # null when it cannot be kept, such as a sound that plays
  if v == null then
    return "n"
  end
  var kind = typeof(v)
  if kind == "int" then
    return "i" + to_string(v) + ";"
  elif kind == "float" then
    if v != v or abs(v) > 1000000000000000.0 then
      return "f0;"
    end
    return "f" + to_string(v) + ";"
  elif kind == "string" then
    return "s" + to_string(len_of(v)) + ":" + v
  elif kind == "list" then
    var out = ["["]
    for x in v then
      var one = save_value(x)
      if one == null then
        return null
      end
      append_list(out, one)
    end
    return join(out, "") + "]"
  end
  try
    if v.kids != null and v.hulls != 0 then      # one of the things of the scene
      var k = save_key(v)
      return "t" + to_string(len_of(k)) + ":" + k
    end
  catch p then
    return null
  end
  return null
end
var saved_text = ""
var saved_at = 0
fn saved_until(mark) then
  var from = saved_at
  while saved_at < len_of(saved_text) and saved_text[saved_at] != mark then
    saved_at = saved_at + 1
  end
  saved_at = saved_at + 1
  return cut(saved_text, from, saved_at - 1)
end
fn saved_value(text) then        # the way back
  saved_text = text
  saved_at = 0
  return saved_next(0)
end
fn saved_next(deep) then
  if saved_at >= len_of(saved_text) or deep > 40 then
    return null
  end
  var kind = saved_text[saved_at]
  saved_at = saved_at + 1
  if kind == "i" then
    return to_int(file_number(saved_until(";")))
  elif kind == "f" then
    return file_number(saved_until(";"))
  elif kind == "s" or kind == "t" then
    var n = to_int(file_number(saved_until(":")))
    var s = cut(saved_text, saved_at, saved_at + n)
    saved_at = saved_at + clamp(n, 0, 10000000)
    if kind == "t" then
      return thing_of_key(s)
    end
    return s
  elif kind == "[" then
    var out = []
    while saved_at < len_of(saved_text) and saved_text[clamp(saved_at, 0, len_of(saved_text) - 1)] != "]" then
      append_list(out, saved_next(deep + 1))
    end
    saved_at = saved_at + 1
    return out
  end
  return null
end

# ---- names that survive changes of the scene file ----
fn names_in_scene(text) then
  var out = []
  var shelves = []
  for i in range(0, 64) then
    append_list(shelves, [])
  end
  for line in split_string(text, "\n") then
    var p = split_string(line, "\t")
    if p[0] == "thing" and len_of(p) > 18 then
      var shelf = shelves[table_shelf(p[1])]
      var n = 0
      for s in shelf then
        if s[0] == p[1] then
          s[1] = s[1] + 1
          n = s[1]
          break
        end
      end
      if n == 0 then
        n = 1
        append_list(shelf, [p[1], 1])
      end
      append_list(out, p[1] + "#" + to_string(n))
    end
  end
  return out
end
fn save_key(t) then
  if t.id > save_count then
    return "+" + to_string(t.id)
  end
  if save_names == null then
    save_names = names_in_scene(save_scene)
  end
  return save_names[t.id - 1]
end
var key_shelves = []             # [key, thing] of the scene that was just loaded
fn note_key(key, t) then
  append_list(key_shelves[table_shelf(key)], [key, t])
end
fn thing_of_key(key) then
  if len_of(key_shelves) > 0 then
    for k in key_shelves[table_shelf(key)] then
      if k[0] == key then
        return k[1]
      end
    end
  end
  return null
end

# ---- writing down a scene ----
fn save_marks() then             # [whole scene?, things that are saved]
  var chosen = []
  var any = false
  for t in things then
    var p = part_of(t, "saved")
    if p != null and t.area then
      if area_owns(t) then
        p = null                 # its area remembers everything anyway
      end
    end
    if p != null and not t.gone then
      any = true
      var what = "this object"
      for v in p.vals then
        if v[0] == "what" then
          what = v[1]
        end
      end
      if p.brain != null then
        what = p.brain.what
      end
      if what == "the whole scene" then
        return [true, []]
      elif what == "with its children" then
        for k in branch(t) then
          append_list(chosen, k)
        end
      else
        append_list(chosen, t)
      end
    end
  end
  return [not any, chosen]
end
var save_first = null            # ids of the chosen things when the scene began, null for the whole scene
fn part_lines(t, out) then       # the values of its components
  var n = 0
  for p in t.parts then
    if p.brain != null and not contains(COLLIDER_KINDS, p.kind) and not contains(SAVE_NOT, p.kind) then
      append_list(out, "part\t" + to_string(n) + "\t" + p.kind)
      for f in brain_fields(p.kind, p.brain) then
        if not contains(SAVE_NOT, p.kind + "." + f[0]) then
          var v = save_value(f[1])
          if v != null then
            append_list(out, "f\t" + f[0] + "\t" + table_pack(v))
          end
        end
      end
    end
    n = n + 1
  end
end
fn scene_block() then
  var out = []
  var marks = save_marks()
  var list = marks[1]
  if marks[0] then
    list = things
    var w = [world.sun_turn, world.sun_height, world.sun, world.r, world.g, world.b, world.ambient, world.fog, world.gravity, world.bloom]
    append_list(out, "world\t" + table_pack(save_value(w)))
  end
  var there = []
  for i in range(0, next_id + 1) then
    append_list(there, null)
  end
  for t in things then
    if not t.gone then
      there[t.id] = t
    end
  end
  for i in range(1, save_count + 1) then      # what is not there any more
    if there[i] == null then
      var counts = save_first == null
      if not counts then
        counts = contains(save_first, i)
      end
      if counts then
        if save_names == null then
          save_names = names_in_scene(save_scene)
        end
        append_list(out, "gone\t" + save_names[i - 1])
      end
    end
  end
  var lines = []
  for line in split_string(save_scene, "\n") then
    if cut(line, 0, 6) == "thing\t" and len_of(split_string(line, "\t")) > 18 then
      append_list(lines, line + "\n")
    end
  end
  for t in list then
    var counts = not t.gone
    if t.area then
      counts = counts and not area_owns(t)
    end
    if counts then
      var line = thing_line(t, t.parent)
      var own = []
      part_lines(t, own)
      var same = false
      if t.id <= len_of(lines) then
        same = lines[t.id - 1] == line and len_of(own) == 0 and t.visible == 1
      end
      if not same then
        var up = "-"
        if t.parent != 0 then
          if there[t.parent] != null then
            up = save_key(there[t.parent])
          end
        end
        append_list(out, "is\t" + save_key(t) + "\t" + up + "\t" + table_pack(save_value([t.speed_x, t.speed_y, t.speed_z, t.on_ground, t.visible])))
        append_list(out, cut(line, 0, len_of(line) - 1))
        for o in own then
          append_list(out, o)
        end
      end
    end
  end
  return join(out, "\n") + "\n"
end

# ---- and bringing it back. saving_things() before the things wake up, saving_woken() after it ----
var woken_parts = []             # [thing, number of the component, kind, [[name, text], ...]]
var woken_things = []            # [thing, speeds as text]
var woken_whole = false
fn new_game(scene) then          # forgets the bag, quests, shared values and visited scenes, but no saved game
  fresh_game = true
  load_wish = null
  load_state = []
  next_scene = scene
end
fn saving_things(text) then
  if first_game == null then
    first_game = []
    for s in game_state() then
      if s[0] != "language" then
        append_list(first_game, [s[0], save_value(s[1])])
      end
    end
  elif fresh_game then
    scene_memory = []
    along = []
    put_state(first_game)
  end
  fresh_game = false
  save_scene = text
  save_count = next_id - 1
  save_names = null
  save_first = null
  key_shelves = []
  woken_parts = []
  woken_things = []
  woken_whole = false
  var block = load_wish
  load_wish = null
  if block == null then
    for m in scene_memory then
      if m[0] == scene_name and block == null then
        block = m[1]
      end
    end
  end
  if block != null then
    put_scene_block(block)
  end
  if find_in(text, "saved;") >= 0 then       # rarely used, so rarely looked for
    var marks = save_marks()
    if not marks[0] then
      save_first = []
      for t in marks[1] then
        append_list(save_first, t.id)
      end
    end
  end
  put_state(load_state)
end
fn put_scene_block(block) then
  for i in range(0, 64) then
    append_list(key_shelves, [])
  end
  save_names = names_in_scene(save_scene)
  for i in range(0, clamp(save_count, 0, len_of(things))) then
    note_key(save_names[i], things[i])
  end
  var ups = []                               # [thing, key of its parent]
  var state = null
  var part = null
  var now = null
  for line in split_string(block, "\n") then
    var w = split_string(line, "\t")
    if w[0] == "gone" and len_of(w) > 1 then
      var t = thing_of_key(w[1])
      if t != null then
        t.gone = 1
      end
    elif w[0] == "is" and len_of(w) > 3 then
      state = w
      now = null
    elif w[0] == "thing" and state != null and len_of(w) > 23 then
      now = thing_of_key(state[1])
      var fresh_id = next_id
      var t = thing_from(w)
      if now != null then                    # it takes the place of the one in the scene
        pop_list(things)
        next_id = fresh_id
        t.id = now.id
        t.kids = []
        things[now.id - 1] = t
        for k in key_shelves[table_shelf(state[1])] then
          if k[0] == state[1] then
            k[1] = t
          end
        end
      elif cut(state[1], 0, 1) == "+" then
        note_key(state[1], t)
      else                                   # the scene file does not have it any more
        pop_list(things)
        next_id = fresh_id
        t = null
      end
      now = t
      if t != null then
        append_list(ups, [t, state[2]])
        append_list(woken_things, [t, state[3]])
      end
      state = null
      part = null
    elif w[0] == "part" and now != null and len_of(w) > 2 then
      part = [now, to_int(file_number(w[1])), w[2], []]
      append_list(woken_parts, part)
    elif w[0] == "f" and part != null and now != null and len_of(w) > 2 then
      append_list(part[3], [w[1], w[2]])
    elif w[0] == "world" and len_of(w) > 1 then
      woken_whole = true
      var v = saved_value(unpack(w[1]))
      if typeof(v) == "list" then
        if len_of(v) > 9 then
          world.sun_turn = v[0]
          world.sun_height = v[1]
          world.sun = v[2]
          world.r = v[3]
          world.g = v[4]
          world.b = v[5]
          world.ambient = v[6]
          world.fog = v[7]
          world.gravity = v[8]
          world.bloom = v[9]
        end
      end
    end
  end
  for u in ups then
    u[0].parent = 0
    if u[1] != "-" then
      var up = thing_of_key(u[1])
      if up != null then
        u[0].parent = up.id
      end
    end
  end
  var left = []
  for t in things then
    if not t.gone then
      append_list(left, t)
    end
  end
  things = left
  link_things()
end
fn saving_woken(first_new) then              # first_new: things from this id on were made while the others woke up
  if len_of(key_shelves) > 0 then
    if woken_whole then
      for t in things then
        if t.id >= first_new and not same(t, camera) then
          remove(t)                          # the saved game has them already
        end
      end
    end
    for w in woken_things then
      var v = saved_value(unpack(w[1]))
      if typeof(v) == "list" then
        if len_of(v) > 4 then
          w[0].speed_x = v[0]
          w[0].speed_y = v[1]
          w[0].speed_z = v[2]
          w[0].on_ground = v[3]
          w[0].visible = v[4]
        end
      end
    end
    for p in woken_parts then
      put_fields(p[0], p[1], p[2], p[3])
    end
    time_scale = 1.0                         # it was saved from a menu that lets the game rest
  end
  for a in along then
    var t = find(a[0])
    if t != null then
      for p in a[1] then
        put_fields(t, p[0], p[1], p[2])
      end
    end
  end
  along = []
  put_state(load_state)                      # once more: what the components did while they woke up is over long since
  load_state = []
  woken_parts = []
  woken_things = []
end
fn put_fields(t, at, kind, list) then
  if at < 0 or at >= len_of(t.parts) then
    return 0
  end
  var p = t.parts[at]
  if p.kind != kind then
    p = part_of(t, kind)                     # it has moved up or down since then
  end
  if p != null then
    if p.brain != null then
      for f in list then
        put_field(p.kind, p.brain, f[0], saved_value(unpack(f[1])))
      end
    end
  end
end
# Another scene comes: is this one remembered, and does somebody go along?
fn saving_leave(name) then
  var keep = false
  var left = []
  for m in scene_memory then
    if m[0] != scene_name or load_wish != null then
      append_list(left, m)
    end
  end
  along = []
  if name != scene_name and load_wish == null then
    for t in things then
      var b = part(t, "saved")
      if b != null and not t.gone then
        keep = keep or b.remember
        if b.goes_along then
          var lines = []
          part_lines(t, lines)
          var parts = []
          for l in lines then
            var w = split_string(l, "\t")
            if w[0] == "part" then
              append_list(parts, [to_int(to_float(w[1])), w[2], []])
            else
              append_list(parts[len_of(parts) - 1][2], [w[1], w[2]])
            end
          end
          append_list(along, [t.name, parts])
        end
      end
    end
  end
  if keep then
    append_list(left, [scene_name, scene_block()])
  end
  areas_leave(keep)
  scene_memory = left
end

# ---- what does not belong to a scene ----
fn game_state() then
  var waits = []
  for a in alarms then
    append_list(waits, a)
  end
  return [["clocks", [game_time, scene_clock, play_secs]], ["shared", shared_values], ["ui", ui_values], ["bag", bag], ["alarms", waits], ["places", taken_places],
    ["worn", worn], ["quests", quest_log], ["talk", talk_known], ["stores", stores], ["language", language], ["effects", afflicted], ["teams", team_pairs], ["areas", areas_state()]]
end
fn put_state(list) then
  for s in list then
    var v = saved_value(s[1])
    if v != null then
      if s[0] == "clocks" and len_of(v) == 3 then
        game_time = v[0]
        scene_time = game_time
        scene_clock = v[1]
        play_secs = v[2]
      elif s[0] == "shared" then
        shared_values = v
      elif s[0] == "ui" then
        ui_values = v
      elif s[0] == "bag" then
        bag = v
      elif s[0] == "alarms" then
        alarms = v
      elif s[0] == "places" then
        taken_places = v
      elif s[0] == "worn" then
        worn = v
      elif s[0] == "quests" then
        quest_log = v
      elif s[0] == "talk" then
        talk_known = v
      elif s[0] == "stores" then
        stores = v
      elif s[0] == "teams" then
        team_pairs = v
      elif s[0] == "areas" then
        area_keep = v
        areas_recall()
      elif s[0] == "effects" then
        afflicted = []
        for a in v then
          if a[0] != null then
            append_list(afflicted, a)
          end
        end
      elif s[0] == "language" and v != language then
        set_language(v)
      end
    end
  end
  if len_of(list) > 0 then
    bag_changed()
    quests_changed()
  end
end

# ---- files ----
fn save_folder() then
  return SAVES + "/.saves/"
end
fn save_slot(slot) then          # a name that can be a file
  var out = ""
  for c in slot then
    var b = char_at(c, 0)
    if (b >= 97 and b <= 122) or (b >= 65 and b <= 90) or (b >= 48 and b <= 57) or c == " " or c == "-" then
      out = out + c
    else
      out = out + "_"
    end
  end
  out = trim(cut(out, 0, 60))
  return [out, "game"][out == ""]
end
fn save_sum(words) then          # tells whether a file is whole
  if zlib == null then
    zlib = dl_open("libz.so.1")
  end
  if zlib == null then
    return "0"
  end
  return to_string(call(zlib, "crc32", [I, I, S, I], [0, words, len_of(words)]))
end
# The text of a saved game without its first line, or null. save_trouble says why.
var save_trouble = ""
fn save_read(path) then
  save_trouble = ""
  if not exists(path) then
    return null
  end
  var text = ""
  try
    text = read_text(path)
  catch p then
    save_trouble = "damaged"
    return null
  end
  var at = find_in(text, "\n")
  var head = split_string(cut(text, 0, at), "\t")
  if head[0] != "arcade-save" or len_of(head) < 4 then
    save_trouble = "damaged"
    return null
  end
  if to_float(head[1]) > SAVE_VERSION then
    save_trouble = "newer"
    return null
  end
  var body = cut(text, at + 1, len_of(text))
  if to_string(len_of(body)) != head[3] or (save_sum(body) != head[2] and head[2] != "0") then
    save_trouble = "damaged"
    return null
  end
  return body
end
fn save_body(slot) then          # the slot, or what it was before when that is damaged
  var path = save_folder() + save_slot(slot) + ".save"
  var body = save_read(path)
  if body == null then
    var why = save_trouble
    body = save_read(path + ".bak")
    if why != "" then
      save_trouble = why
    end
  end
  return body
end
fn saves_changed() then
  saves_known = null
end
var saves_known = null
class SavedGame
  var slot = ""
  var words = ""                 # what the player reads
  var scene = ""
  var date = ""
  var at = 0
  var played = 0
  var picture = ""
  var bad = false                # neither the file nor the one before it can be read
end
fn saved_info(slot, body) then
  var g = SavedGame()
  g.slot = slot
  g.words = slot
  g.bad = true
  if body != null then
    var w = split_string(split_string(cut(body, 0, 2000), "\n")[0], "\t")
    if w[0] == "info" and len_of(w) > 5 then
      g.words = unpack(w[1])
      g.scene = unpack(w[2])
      g.at = to_int(file_number(w[3]))
      g.played = file_number(w[4])
      g.date = w[5]
      g.bad = false
    end
  end
  if exists(save_folder() + slot + ".png") then
    g.picture = save_folder() + slot + ".png"
  end
  return g
end
fn saves_list() then             # every saved game, the newest first
  if saves_known != null then
    return saves_known
  end
  var out = []
  var names = []
  for f in list_files(save_folder(), "") then
    for e in [".save", ".save.bak"] then
      if ends_with(f, e) then
        var name = cut(f, 0, len_of(f) - len_of(e))
        if not contains(names, name) then
          append_list(names, name)
        end
      end
    end
  end
  for name in names then
    var g = saved_info(name, save_body(name))
    var at = len_of(out)
    append_list(out, g)
    while at > 0 then
      if out[at - 1].at >= g.at then
        break
      end
      out[at] = out[at - 1]
      out[at - 1] = g
      at = at - 1
    end
  end
  saves_known = out
  return out
end
fn is_saved(slot) then           # is there a game in this slot that can be loaded?
  for g in saves_list() then
    if g.slot == save_slot(slot) then
      return not g.bad
    end
  end
  return false
end

# ---- the commands ----
fn save_game(slot) then          # at the end of this picture, when everybody is done
  save_game_as(slot, "")
end
fn save_game_as(slot, words) then
  if lies_down(find("Player")) then          # nobody wants to begin there again
    return 0
  end
  save_wish = [save_slot(slot), words]
end
fn delete_save(slot) then
  slot = save_slot(slot)
  for e in [".save", ".save.bak", ".png"] then
    if exists(save_folder() + slot + e) then
      call(libc, "unlink", [I, S], [save_folder() + slot + e])
    end
  end
  saves_changed()
end
# Opens a saved game at the end of this picture. false when there is none that can be read: the game goes on then.
fn load_game(slot) then
  var body = save_body(slot)
  if body == null then
    save_note(["There is no saved game " + slot + ".", "This saved game is damaged.", "This saved game comes from a newer version of the game."][(save_trouble == "damaged") + 2 * (save_trouble == "newer")])
    return false
  end
  if save_trouble != "" then
    save_note("This saved game was damaged. The one before it was loaded.")
  end
  var info = split_string(split_string(body, "\n")[0], "\t")
  if len_of(info) < 6 then
    save_note("This saved game is damaged.")
    return false
  end
  var scene = unpack(info[2])
  if not exists(scene_path(scene)) then
    save_note("The scene " + scene + " of this saved game does not exist any more.")
    return false
  end
  var state = []
  var memory = []
  var block = []
  var name = ""
  for line in split_string(body, "\n") then
    var w = split_string(line, "\t")
    if w[0] == "state" and len_of(w) > 2 then
      append_list(state, [w[1], unpack(w[2])])
    elif w[0] == "scene" and len_of(w) > 1 then
      if name != "" then
        append_list(memory, [name, join(block, "\n")])
      end
      name = unpack(w[1])
      block = []
    elif line != "" and w[0] != "info" then
      append_list(block, line)
    end
  end
  load_wish = join(block, "\n")              # the scene one is in comes last
  fresh_game = false
  load_state = state
  scene_memory = memory
  next_scene = scene
  return true
end
fn load_last() then              # the newest one that can be read
  for g in saves_list() then
    if not g.bad then
      return load_game(g.slot)
    end
  end
  return false
end
fn save_note(words) then
  save_said = [tr(words), 3.0]
end
fn save_words() then             # what a saved game is called when nobody says it
  return table_or("levels", scene_name, "title", nice_scene(scene_name))
end
fn nice_scene(name) then
  var out = []
  for w in split_string(join(split_string(name, "-"), "_"), "_") then
    if w != "" then
      var b = char_at(w, 0)
      append_list(out, char_to_string(b - 32 * (b >= 97 and b <= 122)) + cut(w, 1, len_of(w)))
    end
  end
  return join(out, " ")
end
fn save_date() then
  var t = alloc(8)
  var secs = call(libc, "time", [I, P], [t])
  var buf = alloc(64)
  call(libc, "strftime", [I, P, I, S, P], [buf, 60, "%d.%m.%Y  %H:%M", call(libc, "localtime", [P, P], [t])])
  var words = string_at(buf)
  call(libc, "free", [V, P], [t])            # buf belongs to the words now
  return [secs, words]
end
fn saving_step(dt) then          # once per picture, also while the game rests
  play_secs = play_secs + dt
  if save_said[1] > 0 then
    save_said[1] = save_said[1] - dt
    append_list(notes, [save_said[0], 98.5, 96, 2.8, [1, 1, 1], "right"])
  end
  if portrait_waits != "" then
    save_portrait(portrait_waits)
    portrait_waits = ""
  end
  if save_wish != null then
    var w = save_wish
    save_wish = null
    if write_game(w[0], w[1]) then
      save_note("Saved")
    else
      save_note("The game could not be saved. Is the disk full?")
    end
  end
end
fn write_game(slot, words) then
  if words == "" then
    words = save_words()
  end
  var date = save_date()
  var before = saves_list()
  if len_of(before) > 0 then     # two in one second, or a clock that was set back: the last one is the newest all the same
    if before[0].at >= date[0] then
      date[0] = to_int(before[0].at) + 1
    end
  end
  var out = ["info\t" + table_pack(words) + "\t" + table_pack(scene_name) + "\t" + to_string(date[0]) + "\t" + num(play_secs) + "\t" + date[1]]
  for s in game_state() then
    var v = save_value(s[1])
    if v == null then            # something in it cannot be kept: then the rest of it
      var good = []
      for x in s[1] then
        if save_value(x) != null then
          append_list(good, x)
        end
      end
      v = save_value(good)
    end
    append_list(out, "state\t" + s[0] + "\t" + table_pack(v))
  end
  for m in scene_memory then
    if m[0] != scene_name then
      append_list(out, "scene\t" + table_pack(m[0]) + "\n" + m[1])
    end
  end
  append_list(out, "scene\t" + table_pack(scene_name) + "\n" + scene_block())
  var body = join(out, "\n")
  call(libc, "mkdir", [I, S, I], [SAVES + "/.saves", 493])
  var path = save_folder() + slot + ".save"
  saves_changed()
  if save_read(path) != null then            # the good one before stays until the new one is on the disk
    call(libc, "rename", [I, S, S], [path, path + ".bak"])
  end
  try
    write_text(path, "arcade-save\t" + to_string(SAVE_VERSION) + "\t" + save_sum(body) + "\t" + to_string(len_of(body)) + "\n" + body)
  catch p then
    print("Could not save " + path)
  end
  if save_read(path) == null then
    if exists(path + ".bak") then
      call(libc, "rename", [I, S, S], [path + ".bak", path])
    end
    return false
  end
  if portrait_later then
    portrait_waits = save_folder() + slot + ".png"
    portrait_later = false
  else
    save_portrait(save_folder() + slot + ".png")
  end
  return true
end
var portrait_later = false       # an Autosave draws the small picture one picture later, so that nobody feels it
var portrait_waits = ""
fn save_portrait(path) then      # the scene without any menu, drawn small in the corner. The next picture covers it
  if camera == null then
    return 0
  end
  draw_scene(camera, 0, 0, SAVE_W, SAVE_H)
  unclip()
  begin_2d()
  write_png(path, SAVE_W, SAVE_H)
  for p in pictures then                     # the one that was shown until now
    if p[0] == path then
      p[1] = 0
      if exists(path) then
        p[1] = load_texture(path)            # shortcut: the old texture stays on the card, a few hundred kilobytes in an evening
      end
    end
  end
end
