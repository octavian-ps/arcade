# Says why something went wrong, and what to do about it. The game uses it when a script breaks,
# the editor for mistakes it finds while saving. Nothing is imported here: both have the helpers of clib.arc.

# ---- reading a line of code ----
fn why_word(c) then                # part of a name?
  return (c >= 97 and c <= 122) or (c >= 65 and c <= 90) or (c >= 48 and c <= 57) or c == 95
end
# A line without what stands in quotes, and where its comment begins (or its length): [code, end]
fn why_bare(line) then
  if find_in(line, "\"") < 0 then
    var at = find_in(line, "#")
    if at < 0 then
      return [line, len_of(line)]
    end
    return [cut(line, 0, at), at]
  end
  var out = ""
  var from = 0
  var i = 0
  var n = len_of(line)
  var inside = false
  while i < n then
    var c = line[i]
    if inside then
      if c == "\\" then
        i = i + 1
      elif c == "\"" then
        inside = false
        from = i
      end
    elif c == "\"" then
      inside = true
      out = out + cut(line, from, i + 1)
    elif c == "#" then
      return [out + cut(line, from, i), i]
    end
    i = i + 1
  end
  if not inside then
    out = out + cut(line, from, n)
  end
  return [out, n]
end
fn why_name(s) then                # is it a plain name?
  if s == "" then
    return 0
  end
  for c in s then
    if not why_word(char_at(c, 0)) then
      return 0
    end
  end
  return char_at(s, 0) > 57
end
# Everything like self.target.x or list[i] in a line: [[["self", ".target", ".x"], is it called?], ...]
fn why_chains(bare) then
  var out = []
  var i = 0
  var n = len_of(bare)
  while i < n then
    var c = char_at(bare[i], 0)
    if why_word(c) and c > 57 then
      var parts = []
      var from = i
      var more = true
      while more then
        while i < n and why_word(char_at(bare[clamp(i, 0, n - 1)], 0)) then
          i = i + 1
        end
        append_list(parts, cut(bare, from, i))
        var brackets = true
        while brackets then
          brackets = false
          if i < n then
            if bare[i] == "[" then
              var deep = 1
              from = i
              i = i + 1
              while i < n and deep > 0 then
                if bare[i] == "[" then
                  deep = deep + 1
                elif bare[i] == "]" then
                  deep = deep - 1
                end
                i = i + 1
              end
              append_list(parts, cut(bare, from, i))
              brackets = true
              for inner in why_chains(cut(bare, from + 1, i - 1)) then
                append_list(out, inner)
              end
            end
          end
        end
        more = false
        if i + 1 < n then
          if bare[i] == "." and why_word(char_at(bare[i + 1], 0)) then
            more = true
            from = i
            i = i + 1
          end
        end
      end
      var called = false
      if i < n then
        called = bare[i] == "("
      end
      append_list(out, [parts, called])
    elif why_word(c) then
      while i < n and (why_word(char_at(bare[clamp(i, 0, n - 1)], 0)) or bare[clamp(i, 0, n - 1)] == ".") then
        i = i + 1
      end
    else
      i = i + 1
    end
  end
  return out
end
fn why_indent(line) then
  var i = 0
  while i < len_of(line) then
    if line[i] != " " then
      break
    end
    i = i + 1
  end
  return i
end
# The first line of the function around a line, or -1
fn why_function(lines, at) then
  var i = clamp(at, 0, len_of(lines) - 1)
  while i >= 0 then
    if cut(trim(lines[i]), 0, 3) == "fn " then
      return i
    end
    i = i - 1
  end
  return -1
end

# ---- a copy of a script that remembers where it is ----
var why_cache = []                 # [path, code, result]
# Gives [code, names of the values, fields of the class], or null if the script is better left alone.
# Every line keeps its number. dbg_line is the line, times 1 after the number of the script times 100000.
fn why_trace(path, code, n) then
  for c in why_cache then
    if c[0] == path and c[1] == code and c[3] == n then
      return c[2]
    end
  end
  var keep = [path, code, why_trace_new(code, n), n]
  append_list(why_cache, keep)
  return keep[2]
end
fn why_slot(names, name) then
  var i = index_in(names, name)
  if i < 0 then
    append_list(names, name)
    return len_of(names) - 1
  end
  return i
end
# Code that remembers values. Reading a value that never got one is an error in Arc, so it has to be tried
fn why_keep(list, slots, given) then
  var out = " try"
  for i in range(0, len_of(slots)) then
    out = out + " " + list + "[" + to_string(slots[i]) + "] = " + given[i]
  end
  return out + " catch dbg_e then " + list + "[" + to_string(slots[0]) + "] = null end"
end
fn why_trace_new(code, n) then
  var out = []
  var names = ["self", "me"]
  var fields = []
  var list = "dbg_" + to_string(n)
  var cls = class_name(code)
  var here = ""
  var open = []                    # blocks around this line
  var deep = 0                     # brackets still open
  var goes_on = false
  var number = 0
  for line in split_string(code, "\n") then
    number = number + 1
    var b = why_bare(line)
    var t = trim(b[0])
    var full = trim(cut(line, 0, b[1]))
    if find_in(b[0], ";") >= 0 or find_in(b[0], "\t") >= 0 then
      b[0] = join(split_string(b[0], "\t"), " ")
      t = trim(b[0])
    end
    if t == "" then
      append_list(out, line)
      continue
    end
    var w = split_string(t + "  ", " ")          # with two empty words, so that w[1] and w[2] always exist
    var words = len_of(split_string(t, " "))
    var first = lower(w[0])
    if first == "import" then
      return null
    end
    var whole = deep == 0 and not goes_on
    deep = deep + len_of(split_string(t, "(")) + len_of(split_string(t, "[")) - len_of(split_string(t, ")")) - len_of(split_string(t, "]"))
    var last = lower(w[words - 1])
    goes_on = contains(["and", "or", "not", "=", "+", "-", "*", "/", "^", "<", ">", "<=", ">=", "=="], last) or t[len_of(t) - 1] == ","
    var ends_here = whole and deep == 0 and not goes_on
    var in_fn = contains(open, "fn")
    var mark = "dbg_line = " + to_string(n * 100000 + number) + " "
    var made = line
    if whole and in_fn then
      if first == "elif" or first == "while" then
        if ends_here and last == "then" and len_of(split_string(lower(t), " then")) == 2 then
          made = w[0] + " [dbg_at(" + to_string(n * 100000 + number) + "), (" + cut(full, len_of(w[0]), len_of(full) - 4) + ")][1] then"
        end
      elif not contains(["end", "else", "catch", "class", "fn"], first) then
        made = mark + full
        if ends_here and first == "var" and words > 3 then
          if why_name(w[1]) and w[2] == "=" then
            made = made + why_keep(list, [why_slot(names, w[1])], [w[1]])
          end
        elif ends_here and first == "for" and last == "then" and why_name(w[1]) then
          made = made + why_keep(list, [why_slot(names, w[1])], [w[1]])
        elif ends_here and words > 2 then
          if w[1] == "=" and why_name(w[0]) then
            made = made + why_keep(list, [why_slot(names, w[0])], [w[0]])
          end
        end
      end
    elif whole and first == "fn" and ends_here and last == "then" then
      made = full
      var slots = []
      var given = []
      for p in split_string(split_string(join(split_string(t, ")"), "("), "(")[1], ",") then
        if why_name(trim(p)) then
          append_list(slots, why_slot(names, trim(p)))
          append_list(given, trim(p))
        end
      end
      if len_of(slots) > 0 then
        made = made + why_keep(list, slots, given)
      end
    elif whole and first == "class" and words > 1 then
      here = w[1]
    elif whole and first == "var" and len_of(open) == 1 and here == cls and words > 2 then
      append_list(fields, w[1])
    end
    append_list(out, made)
    for x in split_string(join(split_string(join(split_string(t, "("), " "), ")"), " "), " ") then
      x = lower(x)
      if contains(["if", "for", "while", "fn", "class", "try"], x) then
        append_list(open, x)
      elif x == "end" and len_of(open) > 0 then
        pop_list(open)
      end
    end
  end
  return [join(out, "\n"), names, fields]
end

# ---- what the values were ----
var why_locals = null              # [[name, value], ...] when a game broke, null when nothing ran
var why_fields = []                # the same for self
fn why_look(list, name) then
  for l in list then
    if l[0] == name then
      return [true, l[1]]
    end
  end
  return [false, null]
end
fn why_is_thing(v) then
  if v == null or typeof(v) == "int" or typeof(v) == "float" or typeof(v) == "string" or typeof(v) == "list" then
    return false
  end
  try
    return v.shape != "" and v.parts != null
  catch p then
    return false
  end
end
var WHY_PROPS = ["name", "x", "y", "z", "rx", "ry", "rz", "sx", "sy", "sz", "r", "g", "b", "glow", "look", "shape", "visible", "active", "kids", "parent", "speed_x", "speed_y", "speed_z", "on_ground", "brain", "gone", "id", "casts"]
fn why_prop(t, name) then
  var i = index_in(WHY_PROPS, name)
  if i < 0 then
    return [false, null]
  end
  return [true, [t.name, t.x, t.y, t.z, t.rx, t.ry, t.rz, t.sx, t.sy, t.sz, t.r, t.g, t.b, t.glow, t.look, t.shape, t.visible, t.active, t.kids, t.parent, t.speed_x, t.speed_y, t.speed_z, t.on_ground, t.brain, t.gone, t.id, t.casts][i]]
end
fn why_value(parts, count) then    # the value of the first parts of a chain: [known, value]
  if parts[0] == "null" then
    return [true, null]
  end
  if why_locals == null then
    return [false, null]
  end
  var v = why_look(why_locals, parts[0])
  for i in range(1, count) then
    if not v[0] then
      return v
    end
    var p = parts[i]
    if p[0] == "[" then
      var at = why_simple(cut(p, 1, len_of(p) - 1))
      if not at[0] or typeof(v[1]) != "list" or typeof(at[1]) != "int" then
        return [false, null]
      end
      if at[1] < 0 or at[1] >= len_of(v[1]) then
        return [false, null]
      end
      v = [true, v[1][at[1]]]
    else
      p = cut(p, 1, len_of(p))
      if i == 1 and parts[0] == "self" then
        v = why_look(why_fields, p)
      elif why_is_thing(v[1]) then
        v = why_prop(v[1], p)
      else
        v = [false, null]
      end
    end
  end
  return v
end
fn why_simple(text) then           # a number or a chain
  text = trim(text)
  if is_number(text) then
    if find_in(text, ".") < 0 then
      return [true, to_int(text)]
    end
    return [true, to_float(text)]
  end
  var c = why_chains(text)
  if len_of(c) == 1 then
    if join(c[0][0], "") == text and not c[0][1] then
      return why_value(c[0][0], len_of(c[0][0]))
    end
  end
  return [false, null]
end
fn why_tell(v) then                # a value in a few words
  if v == null then
    return "null, which means nothing"
  end
  var kind = typeof(v)
  if kind == "string" then
    if len_of(v) > 40 then
      v = cut(v, 0, 40) + "..."
    end
    return "the text \"" + v + "\""
  elif kind == "int" or kind == "float" then
    return "the number " + num(v)
  elif kind == "list" then
    return "a list with " + to_string(len_of(v)) + [" entries", " entry"][len_of(v) == 1]
  elif kind == "function" then
    return "a function"
  elif why_is_thing(v) then
    return "the object " + v.name
  end
  return "something made from a class"
end
fn why_short(v) then               # the same for the list of values
  if v == null then
    return "null"
  end
  var kind = typeof(v)
  if kind == "string" then
    if len_of(v) > 40 then
      v = cut(v, 0, 40) + "..."
    end
    return "\"" + v + "\""
  elif kind == "int" or kind == "float" then
    return num(v)
  elif kind == "list" then
    if len_of(v) == 3 then
      if not contains(["list", "object", "string"], typeof(v[0])) then
        return "[" + why_short(v[0]) + ", " + why_short(v[1]) + ", " + why_short(v[2]) + "]"
      end
    end
    return why_tell(v)
  end
  return why_tell(v)
end

fn why_kept(name) then             # o12_1 and k7_1 are what blocks remember for themselves
  if len_of(name) < 4 then
    return false
  end
  return contains(["o", "k"], name[0]) and find_in("0123456789", name[1]) >= 0 and find_in(name, "_") > 0
end

# ---- words that are nearly the same ----
fn why_far(a, b) then              # how many letters differ
  var m = len_of(b)
  var row = []
  for i in range(0, m + 1) then
    append_list(row, i)
  end
  for k in range(0, len_of(a)) then
    var was = row[0]
    row[0] = k + 1
    for i in range(0, m) then
      var best = was + (a[k] != b[i])
      if row[i + 1] + 1 < best then
        best = row[i + 1] + 1
      end
      if row[i] + 1 < best then
        best = row[i] + 1
      end
      was = row[i + 1]
      row[i + 1] = best
    end
  end
  return row[m]
end
fn why_nears(word, list) then      # up to three that are equally similar
  var out = []
  var one = why_near(word, list)
  if one != "" then
    var far = why_far(lower(word), lower(one))
    for l in list then
      if len_of(out) < 3 and abs(len_of(l) - len_of(word)) <= far and not contains(out, l) then
        if why_far(lower(word), lower(l)) == far then
          append_list(out, l)
        end
      end
    end
  end
  return out
end
fn why_near(word, list) then       # the most similar one, or ""
  var best = ""
  var far = 1 + (len_of(word) > 3) + (len_of(word) > 7)
  var small = lower(word)
  for l in list then
    if l != word and abs(len_of(l) - len_of(word)) <= far then
      var d = why_far(small, lower(l))
      if d < far or (d == far and best == "" and d < len_of(word)) then
        best = l
        far = d
      end
    end
  end
  return best
end
# What other languages and engines call it
var WHY_OTHERS = [["position", "me.x, me.y and me.z"], ["pos", "me.x, me.y and me.z"], ["location", "me.x, me.y and me.z"], ["transform", "me.x, me.ry, me.sx and so on, directly on the object"], ["rotation", "me.rx, me.ry and me.rz, in degrees"], ["rot", "me.rx, me.ry and me.rz, in degrees"], ["scale", "me.sx, me.sy and me.sz"], ["size", "me.sx, me.sy and me.sz"], ["velocity", "me.speed_x, me.speed_y and me.speed_z"], ["color", "me.r, me.g and me.b, from 0 to 1"], ["colour", "me.r, me.g and me.b, from 0 to 1"], ["children", "me.kids"], ["enabled", "me.active"], ["grounded", "me.on_ground"], ["is_on_floor", "me.on_ground"], ["length", "len_of(list)"], ["size", "len_of(list)"], ["push", "append_list(list, value)"], ["append", "append_list(list, value)"], ["add", "append_list(list, value)"], ["pop", "pop_list(list)"], ["speed", "me.speed_x, me.speed_y and me.speed_z, or self.speed for a value of the script"], ["health", "part(me, \"health\").points"], ["None", "null"], ["nil", "null"], ["undefined", "null"], ["NULL", "null"], ["this", "self, or me for the object"], ["True", "true"], ["False", "false"], ["len", "len_of(list)"], ["str", "to_string(value)"], ["string", "to_string(value)"], ["int", "to_int(value)"], ["float", "to_float(value)"], ["Input", "key(\"w\") and key_hit(\"space\")"], ["Vector3", "three numbers: x, y, z"], ["vec3", "three numbers: x, y, z"], ["Math", "sin, cos, abs, sqrt and random directly"], ["math", "sin, cos, abs, sqrt and random directly"], ["Time", "dt, or game_time"], ["time", "game_time"], ["delta", "dt"], ["deltaTime", "dt"], ["Instantiate", "spawn(\"prefab\", x, y, z)"], ["instantiate", "spawn(\"prefab\", x, y, z)"], ["create", "spawn(\"prefab\", x, y, z)"], ["Destroy", "remove(thing)"], ["destroy", "remove(thing)"], ["delete", "remove(thing)"], ["GameObject", "find(\"name\")"], ["getComponent", "part(me, \"health\")"], ["GetComponent", "part(me, \"health\")"], ["console", "print(value)"], ["log", "print(value)"], ["Debug", "print(value)"], ["echo", "print(value)"], ["printf", "print(value)"], ["rand", "random(from, to)"], ["randint", "to_int(random(1, 7))"], ["play_sound", "sound(\"name\")"], ["is_key_pressed", "key(\"w\")"], ["keydown", "key(\"w\")"], ["min", "clamp(value, lowest, highest)"], ["max", "clamp(value, lowest, highest)"], ["parent", "thing_by_id(me.parent)"], ["function", "fn name() then ... end"], ["def", "fn name() then ... end"], ["let", "var"], ["const", "var"], ["elseif", "elif"], ["switch", "if and elif"], ["pow", "a ^ b"], ["pi", "PI"], ["wait", "after(seconds, \"Object\", \"signal\", 1)"], ["sleep", "after(seconds, \"Object\", \"signal\", 1). A script must never wait, or the game stands still"]]
fn why_other(word) then
  for o in WHY_OTHERS then
    if o[0] == word then
      return o[1]
    end
  end
  return ""
end
var why_commands = null            # [name, how it is written, what it does]
fn why_command_list() then
  if why_commands == null then
    why_commands = []
    for f in list_files(ROOT + "/core", ".arc") then
      if contains(["clib.arc", "scene.arc", "game.arc", "motion.arc", "physics.arc", "input.arc", "effects.arc", "screens.arc", "land.arc", "sound.arc"], f) then
        var above = ""
        for l in split_string(read_text(ROOT + "/core/" + f), "\n") then
          if cut(l, 0, 3) == "fn " then
            var b = why_bare(l)
            var says = trim(cut(l, b[1] + 1, len_of(l)))
            if says == "" then
              says = above
            end
            append_list(why_commands, [split_string(cut(l, 3, len_of(l)), "(")[0], trim(join(split_string(cut(b[0], 3, len_of(b[0])), " then"), "")), says])
          end
          above = ""
          if cut(l, 0, 2) == "# " then
            above = cut(l, 2, len_of(l))
          end
        end
      end
    end
  end
  return why_commands
end
fn why_command(name) then
  for c in why_command_list() then
    if c[0] == name then
      return c
    end
  end
  return null
end

# ---- where a value came from ----
fn why_origin(lines, at, name) then          # the last line that set it: [line number, what stands behind the =] or null
  var low = why_function(lines, at)
  var from = at - 1
  if cut(name, 0, 5) == "self." then         # may be set anywhere in the script
    low = 0
    from = len_of(lines) - 1
  end
  var i = from
  var found = null
  var start = name
  if low == 0 and cut(name, 0, 5) == "self." then
    start = cut(name, 5, len_of(name))
  end
  while i >= clamp(low, 0, 1000000) then
    var t = trim(lines[i])
    if i != at then
      for head in [name + " = ", "var " + name + " = "] then
        if cut(t, 0, len_of(head)) == head then
          return [i, trim(cut(t, len_of(head), why_bare(t)[1]))]
        end
      end
      var field = "var " + start + " = "
      if start != name and cut(t, 0, len_of(field)) == field then
        found = [i, trim(cut(t, len_of(field), why_bare(t)[1]))]
      end
    end
    i = i - 1
  end
  return found
end
fn why_quoted(s) then              # the first words in quotes
  var p = split_string(s, "\"")
  if len_of(p) > 1 then
    return p[1]
  end
  return ""
end
fn why_from(code) then             # why this can give null: [why, fix], or null
  var name = why_quoted(code)
  if find_in(code, "find(\"") >= 0 then
    var fix = "Check the name in the Hierarchy, big and small letters count."
    if why_locals != null then
      var names = []
      for t in things then
        append_list(names, t.name)
      end
      if contains(names, name) then
        return ["find(\"" + name + "\") found nothing at that moment. The object may be switched off, not there yet, or already removed.", "Look for it again in update, and use it only if it is not null."]
      end
      var near = why_near(name, names)
      if near != "" then
        fix = "There is an object named \"" + near + "\". Did you mean that?"
      end
    end
    return ["find(\"" + name + "\") gives null, because no object in this scene has the name \"" + name + "\".", fix]
  elif find_in(code, "part(") >= 0 then
    return ["part(...) gives null, because the object has no component \"" + name + "\".", "Add the component in the Inspector, or check its name: small letters with _, for example \"physics_body\"."]
  elif find_in(code, "ray(") >= 0 then
    return ["A ray gives null when it hits nothing.", "Ask first if it hit something."]
  elif find_in(code, "\"") >= 0 and find_in(code, "+") >= 0 then
    return ["Words + a number gives null in Arc.", "Turn the number into words first: \"Score: \" + to_string(score)"]
  elif code == "null" then
    return ["It begins as null, and nothing has put a value into it yet.", "Give it a value in fn start, for example with find(\"Player\")."]
  end
  var c = why_chains(why_bare(code)[0])
  if len_of(c) > 0 then
    if c[0][1] and len_of(c[0][0]) == 1 then
      return [c[0][0][0] + "(...) gave nothing back.", "Does the function have a return at its end? Without one it gives null."]
    end
  end
  return null
end
fn why_guard(name) then
  return "Ask first, with a block of its own: if " + name + " != null then ... end"
end

# ---- the answer ----
class Why
  var says = ""                    # what is wrong, in one line
  var notes = []                   # [label, words]: why, fix, value, arc
  var page = ""                    # the place in the manual
end
fn why_note(w, label, words) then
  append_list(w.notes, [label, words])
end
fn why_note_to(notes, label, words) then
  append_list(notes, [label, words])
end
fn why_null(w, lines, at, name) then         # tells where a null came from
  var o = why_origin(lines, at, name)
  if o == null then
    var f = why_function(lines, at)
    if f >= 0 then
      var fname = split_string(cut(trim(lines[f]), 3, 1000), "(")[0]
      if find_in(join(split_string(join(split_string(split_string(lines[f] + "(", "(")[1], ")"), ","), " "), "") + ",", name + ",") >= 0 then
        why_note(w, "why", name + " is handed over by whoever calls " + fname + ". That call gave null.")
        for i in range(0, len_of(lines)) then
          if i != f and find_in(why_bare(lines[i])[0], fname + "(") >= 0 then
            why_note(w, "why", "It is called in line " + to_string(i + 1) + ": " + trim(lines[i]))
          end
        end
      end
    end
    why_note(w, "fix", why_guard(name))
    return 0
  end
  var f = why_from(o[1])
  if f != null then
    why_note(w, "why", "Line " + to_string(o[0] + 1) + " set it: " + name + " = " + o[1])
    why_note(w, "why", f[0])
    why_note(w, "fix", f[1])
  else
    why_note(w, "why", "It got its value in line " + to_string(o[0] + 1) + ": " + o[1])
  end
  why_note(w, "fix", why_guard(name))
end
# message: what Arc says. at: the line, counted from 0
fn explain_error(message, code, at) then
  var w = Why()
  var lines = split_string(code, "\n")
  at = clamp(at, 0, len_of(lines) - 1)
  var line = lines[at]
  var bare = why_bare(line)[0]
  var chains = why_chains(bare)
  w.says = message
  var word = why_quoted(message)
  if find_in(message, "Only instances have properties") >= 0 then
    w.page = "null"
    for c in chains then
      for n in range(1, len_of(c[0])) then
        if c[0][n][0] == "." and w.says == message then
          var v = why_value(c[0], n)
          var holder = join(c[0], "")
          holder = cut(holder, 0, len_of(holder) - len_of(join(why_after(c[0], n), "")))
          if v[0] and (v[1] == null or contains(["int", "float", "string", "list"], typeof(v[1]))) then
            if v[1] == null then
              w.says = holder + " is null, so it has no " + c[0][n]
              why_null(w, lines, at, holder)
            else
              w.says = holder + " is " + why_tell(v[1]) + ", and that has no " + c[0][n]
              why_note(w, "why", "Only objects, and what is made from a class, have values behind a point.")
              if typeof(v[1]) == "list" then
                why_note(w, "fix", "Take one out of the list first: " + holder + "[0]" + c[0][n] + ", or go through all with for one in " + holder + " then")
              elif why_other(cut(c[0][n], 1, 100)) != "" then
                why_note(w, "fix", "Arc writes it like this: " + why_other(cut(c[0][n], 1, 100)))
              end
            end
          end
        end
      end
    end
    if w.says == message and find_in(line, "find(\"") >= 0 then
      var f = why_from(line)
      w.says = "find(\"" + why_quoted(line) + "\") found nothing, so there is nothing behind the point"
      why_note(w, "why", f[0])
      why_note(w, "fix", f[1])
    end
    if w.says == message then
      w.says = "Something in front of a point is null or a plain number"
      why_note(w, "why", "In this line a value has a point behind it, but it is not an object.")
      why_note(w, "fix", "Print it one line before to see what it is, and ask if it is null.")
    end
  elif find_in(message, "has no property") >= 0 then
    w.page = "no-property"
    var owner = "This"
    var options = WHY_PROPS
    for c in chains then
      for n in range(1, len_of(c[0])) then
        if c[0][n] == "." + word then
          owner = join(why_before(c[0], n), "")
        end
      end
    end
    if owner == "self" then
      options = []
      for f in why_class_names(lines) then
        append_list(options, f)
      end
    end
    w.says = owner + " has nothing called \"" + word + "\""
    var near = why_near(word, options)
    if near != "" then
      why_note(w, "fix", "Did you mean " + owner + "." + near + "?")
    elif why_other(word) != "" and owner != "self" then
      why_note(w, "fix", "In Arcade it is called: " + why_other(word))
    end
    if owner == "self" then
      why_note(w, "why", "self only knows the values that stand at the top of the class, and its functions.")
      if contains(WHY_PROPS, word) then
        why_note(w, "fix", "That belongs to the object, not to the script. Write me." + word)
      else
        why_note(w, "fix", "Add it below the line with class: var " + word + " = 0")
      end
    elif contains(why_class_names(lines), word) then
      why_note(w, "fix", "That is a value of the script, not of the object. Write self." + word)
    else
      why_note(w, "why", "An object has x y z, rx ry rz, sx sy sz, r g b, glow, name, visible and some more. The values of a component are reached with part(me, \"health\").points")
    end
  elif find_in(message, "Undefined variable") >= 0 then
    w.page = "unknown-name"
    w.says = "Nothing here is called \"" + word + "\""
    var known_names = copy_list(why_class_names(lines))
    if contains(known_names, word) then
      why_note(w, "why", "It is a value or function of the class, and those need self in front.")
      why_note(w, "fix", "Write self." + word + ["", "(self, ...)"][why_is_method(lines, word)])
    elif contains(["me", "dt", "self"], word) then
      why_note(w, "why", word + " only exists in functions that take it in, such as fn update(self, me, dt) then")
      why_note(w, "fix", "Add " + word + " to the brackets of this function, and hand it over where you call it.")
    elif why_other(word) != "" then
      why_note(w, "fix", "In Arcade you write: " + why_other(word))
    else
      var inner = why_declared(lines, word)
      if inner >= 0 then
        why_note(w, "why", "It is made in line " + to_string(inner + 1) + ", inside another block or function. Outside of that it does not exist.")
        why_note(w, "fix", "Move the line with var in front of the block, or make it a value of the class and write self." + word)
      else
        for l in lines then
          var t = split_string(trim(l), " ")
          if len_of(t) > 1 then
            if t[0] == "var" then
              append_list(known_names, t[1])
            end
          end
        end
        for c in why_command_list() then
          append_list(known_names, c[0])
        end
        var near = why_nears(word, known_names)
        for i in range(0, len_of(near)) then
          var c = why_command(near[i])
          if c != null then
            near[i] = c[1]
          end
        end
        if len_of(near) > 0 then
          why_note(w, "fix", "Did you mean " + join(near, " or ") + "?")
        end
        why_note(w, "why", "Either the name is written differently somewhere, or it was never made with var. Big and small letters count.")
        if find_in(bare, word) >= 0 and len_of(near) == 0 then
          why_note(w, "fix", "If it should be words, put it in quotes: \"" + word + "\". If it is a value, make it first: var " + word + " = 0")
        end
      end
    end
  elif find_in(message, "arguments, got") >= 0 or find_in(message, "argument, got") >= 0 then
    w.page = "wrong-count"
    var p = split_string(message, " ")
    var needs = p[index_in(p, "expects") + 1]
    var got = join(split_string(p[len_of(p) - 1], "."), "")
    w.says = word + "(...) needs " + needs + " values in the brackets, but got " + got
    var sign = ""
    for l in lines then
      if find_in(trim(l), "fn " + word + "(") == 0 then
        sign = trim(split_string(cut(trim(l), 3, 1000), " then")[0])
      end
    end
    if sign != "" then
      why_note(w, "why", "It is made like this: fn " + sign)
      if find_in(sign, "(self") > 0 then
        why_note(w, "fix", "Hand self over as the first value: self." + join(split_string(sign, "(self"), "(self"))
      end
    else
      var c = why_command(word)
      if c != null then
        why_note(w, "fix", "Write it like this: " + c[1])
        if c[2] != "" then
          why_note(w, "why", c[2])
        end
      elif contains(["start", "update", "late", "touch", "leave", "signal"], word) then
        why_note(w, "fix", "The engine hands over: start(self, me)  update(self, me, dt)  late(self, me, dt)  touch(self, me, other)  leave(self, me, other)  signal(self, me, name, value)")
      end
    end
  elif find_in(message, "Index") >= 0 then
    w.page = "index"
    w.says = "The list does not have that many entries"
    for c in chains then
      for n in range(1, len_of(c[0])) then
        var p = c[0][n]
        if p[0] == "[" then
          var v = why_value(c[0], n)
          var i = why_simple(cut(p, 1, len_of(p) - 1))
          var list = join(why_before(c[0], n), "")
          if v[0] and i[0] then
            if typeof(v[1]) == "list" or typeof(v[1]) == "string" then
              if typeof(i[1]) != "int" then
                w.says = "The number in " + list + p + " is " + why_tell(i[1]) + ", but only whole numbers count entries"
                why_note(w, "fix", "Make it whole: " + list + "[to_int(" + cut(p, 1, len_of(p) - 1) + ")]")
              elif i[1] < 0 or i[1] >= len_of(v[1]) then
                if len_of(v[1]) == 0 then
                  w.says = list + " is empty, so there is no " + list + "[" + to_string(i[1]) + "]"
                else
                  w.says = list + " has " + to_string(len_of(v[1])) + " entries, but the line asks for " + list + "[" + to_string(i[1]) + "]"
                  why_note(w, "why", "Counting begins at 0. The last one is " + list + "[" + to_string(len_of(v[1]) - 1) + "].")
                end
                why_note(w, "fix", "Ask first: if " + cut(p, 1, len_of(p) - 1) + " < len_of(" + list + ") then")
              end
            end
          end
        end
      end
    end
    if len_of(w.notes) == 0 then
      why_note(w, "why", "Counting begins at 0. In a list with 3 entries the last one is [2].")
      why_note(w, "fix", "Ask first with len_of(list), or go through it with for one in list then")
    end
  elif find_in(message, "Incompatible types") >= 0 or find_in(message, "must be a number") >= 0 then
    w.page = "types"
    w.says = "This line calculates with something that is not a number"
    for c in chains then
      var v = why_value(c[0], len_of(c[0]))
      if v[0] and not c[1] and w.says == "This line calculates with something that is not a number" then
        var name = join(c[0], "")
        if v[1] == null and name != "null" and find_in(bare, name + " != null") < 0 and find_in(bare, name + " == null") < 0 then
          w.says = name + " is null, and one cannot calculate with nothing"
          why_null(w, lines, at, name)
        elif v[1] != null and typeof(v[1]) != "int" and typeof(v[1]) != "float" and typeof(v[1]) != "string" and name != "self" and find_in(bare, name + "[") < 0 and find_in(bare, name + ".") < 0 then
          w.says = name + " is " + why_tell(v[1]) + ", and one cannot calculate with that"
          if why_is_thing(v[1]) then
            why_note(w, "fix", "Take one of its values, for example " + name + ".x. For how far two objects are apart: distance(a, b)")
          elif typeof(v[1]) == "list" then
            why_note(w, "fix", "Take one entry, " + name + "[0]. To add one to the end: append_list(" + name + ", value)")
          end
        end
      end
    end
    if len_of(w.notes) == 0 then
      why_note(w, "why", "Only numbers can be added, compared and multiplied. null, lists and objects cannot.")
      why_note(w, "fix", "Print the values one line before to see which one it is.")
    end
  elif find_in(message, "used before assignment") >= 0 then
    w.page = "types"
    w.says = "A value in this line never got anything"
    why_arguments(w, chains, lines, at)
    if len_of(w.notes) == 0 then
      why_note(w, "why", "Words + a number gives nothing in Arc, and so does a function without return.")
    end
  elif find_in(message, "Division by zero") >= 0 then
    w.page = "zero"
    w.says = "Something is divided by 0"
    for c in chains then
      var name = join(c[0], "")
      var v = why_value(c[0], len_of(c[0]))
      if v[0] and find_in(join(split_string(bare, " "), ""), "/" + name) >= 0 then
        if typeof(v[1]) == "int" or typeof(v[1]) == "float" then
          if v[1] == 0 then
            w.says = name + " is 0, and nothing can be divided by 0"
            why_note(w, "fix", "Ask first: if " + name + " != 0 then ... end")
          end
        end
      end
    end
    if len_of(w.notes) == 0 then
      why_note(w, "fix", "Ask first if the number below the line is 0, or never let it get that small: clamp(value, 0.001, 1000)")
    end
  elif find_in(message, "not callable") >= 0 then
    w.page = "not-callable"
    w.says = "Something with brackets behind it is not a function"
    for c in chains then
      if c[1] then
        var v = why_value(c[0], len_of(c[0]))
        if v[0] and typeof(v[1]) != "function" then
          w.says = join(c[0], "") + " is " + why_tell(v[1]) + ", not a function"
          why_note(w, "fix", "Take the brackets away: " + join(c[0], ""))
          why_note(w, "why", "A variable with the same name as a command hides the command. Maybe " + c[0][len_of(c[0]) - 1] + " needs another name.")
        end
      end
    end
    if len_of(w.notes) == 0 then
      why_note(w, "why", "A variable may have the same name as a command and hide it.")
      why_note(w, "fix", "Give the variable another name, or take the brackets away.")
    end
  elif find_in(message, "not indexable") >= 0 or find_in(message, "not iterable") >= 0 or find_in(message, "has no length") >= 0 then
    w.page = "not-a-list"
    w.says = "This needs a list, but it is something else"
    for c in chains then
      for n in range(1, len_of(c[0]) + 1) then
        var wants = n == len_of(c[0]) and not c[1]
        if n < len_of(c[0]) then
          wants = c[0][n][0] == "["
        end
        var v = why_value(c[0], n)
        if wants and v[0] and typeof(v[1]) != "list" and typeof(v[1]) != "string" and len_of(w.notes) == 0 then
          var name = join(why_before(c[0], n), "")
          w.says = name + " is " + why_tell(v[1]) + ", but this needs a list"
          if v[1] == null then
            why_null(w, lines, at, name)
          else
            why_note(w, "fix", "To count: for i in range(0, " + name + ") then. For a list: var " + ["list", name][why_name(name)] + " = [1, 2, 3]")
          end
        end
      end
    end
    if len_of(w.notes) == 0 then
      why_note(w, "fix", "To count from 0 to 4 write: for i in range(0, 5) then")
    end
  elif find_in(message, "Call stack overflow") >= 0 then
    w.page = "endless"
    w.says = "A function calls itself again and again without an end"
    var f = why_function(lines, at)
    if f >= 0 then
      why_note(w, "why", trim(lines[f]) + " is called from inside itself, or two functions call each other.")
    end
    why_note(w, "fix", "It needs an if with a return, so that it stops one day.")
  elif find_in(message, "Expected argument") >= 0 then
    w.page = "wrong-kind"
    var kind = split_string(split_string(message + "''''", "type '")[1], "'")[0]
    var got = split_string(split_string(message + "received ''", "received '")[1], "'")[0]
    var said = [["string", "words in quotes"], ["list", "a list"], ["int", "a whole number"], ["object", "nothing (null) or an object"], ["float", "a number"]]
    for s in said then
      if s[0] == kind then
        kind = s[1]
      end
      if s[0] == got then
        got = s[1]
      end
    end
    w.says = "A command got " + got + ", but needs " + kind
    why_arguments(w, chains, lines, at)
    if kind == "words in quotes" then
      why_note(w, "fix", "Turn it into words with to_string(value)")
    end
  elif find_in(message, "Invalid numeric value") >= 0 then
    w.page = "wrong-kind"
    w.says = "These words are not a number"
    why_note(w, "fix", "to_float and to_int only understand digits, like \"12\". Ask first: if is_number(words) then")
  elif find_in(message, "not found: ") >= 0 then
    w.page = "not-found"
    var p = split_string(message, "not found: ")
    var folder = lower(split_string(trim(p[0]), " ")[0]) + "s"
    if folder == "scenes" or folder == "screens" or folder == "prefabs" or folder == "sounds" then
      var there = []
      var ending = [".scene", ".ui", ".prefab", ""][index_in(["scenes", "screens", "prefabs", "sounds"], folder)]
      read_files(PROJECT)
      for f in project_files then
        if ends_with(f, [ending, ".wav"][ending == ""]) then
          append_list(there, cut(last_name(f), 0, len_of(last_name(f)) - len_of(ending)))
        end
      end
      var near = why_near(p[1], there)
      if near != "" then
        why_note(w, "fix", "Did you mean \"" + near + "\"?")
      elif len_of(there) > 0 and len_of(there) < 15 then
        why_note(w, "why", "This project has: " + join(there, ", "))
      else
        why_note(w, "fix", "Look into the Project panel for the right name.")
      end
    end
  elif why_grammar(w, message, lines, at) == 0 then
    why_note(w, "fix", "Look at the line marked red. If it is not clear, take parts of it away until it works.")
  end
  if w.says != message then
    why_note(w, "arc", message)
  end
  return w
end
fn why_before(parts, n) then
  var out = []
  for i in range(0, n) then
    append_list(out, parts[i])
  end
  return out
end
fn why_after(parts, n) then
  var out = []
  for i in range(n, len_of(parts)) then
    append_list(out, parts[i])
  end
  return out
end
fn why_arguments(w, chains, lines, at) then  # a null among the values
  for c in chains then
    if not c[1] then
      var v = why_value(c[0], len_of(c[0]))
      if v[0] and v[1] == null and join(c[0], "") != "null" then
        var name = join(c[0], "")
        w.says = name + " is null, and the command in this line needs something there"
        why_null(w, lines, at, name)
        return 1
      end
    end
  end
  return 0
end
fn why_class_names(lines) then     # values and functions of the class in this script
  var out = []
  var inside = false
  var blocks = 0
  for l in lines then
    var i = why_indent(l)
    var t = split_string(trim(l), " ")
    if t[0] == "class" then
      inside = true
    elif inside and i <= 2 and len_of(t) > 1 then
      if t[0] == "var" then
        append_list(out, t[1])
      elif t[0] == "fn" then
        append_list(out, split_string(t[1], "(")[0])
      end
    end
  end
  return out
end
fn why_is_method(lines, name) then
  for l in lines then
    if find_in(l, "fn " + name + "(") >= 0 then
      return 1
    end
  end
  return 0
end
fn why_declared(lines, name) then
  for i in range(0, len_of(lines)) then
    var t = trim(lines[i])
    if find_in(t, "var " + name + " ") == 0 or find_in(t, "for " + name + " in ") == 0 then
      return i
    end
  end
  return -1
end
fn why_code(line) then             # without its comment
  return trim(cut(line, 0, why_bare(line)[1]))
end
fn why_grammar(w, message, lines, at) then   # mistakes in how it is written
  var bare = why_bare(lines[at])[0]
  var t = trim(bare)
  var first = lower(split_string(t, " ")[0])
  w.page = "written-wrong"
  if find_in(message, "Expected THEN") >= 0 or find_in(message, "Expected 'THEN'") >= 0 then
    w.says = "The word then is missing at the end of this line"
    why_note(w, "why", "if, elif, while, for, fn and catch all end with then.")
    why_note(w, "fix", trim(split_string(why_code(lines[at]), "{")[0]) + " then")
    return 1
  elif find_in(message, "Unterminated string") >= 0 then
    w.says = "A quote \" is opened but never closed"
    why_note(w, "fix", "Put a \" behind the last word. For a quote inside of words write \\\"")
    return 1
  elif find_in(message, "Char literal") >= 0 then
    w.says = "Words need double quotes"
    why_note(w, "fix", "Write \"...\" and not '...'")
    return 1
  elif find_in(message, "Illegal Character") >= 0 then
    var c = split_string(message + "'?'", "'")[1]
    w.says = "Arc does not know the sign " + c
    var other = [["%", "There is no remainder sign. Write: a - to_int(a / b) * b"], ["&", "Write the word and"], ["|", "Write the word or"], [";", "Take it away. A new line is enough"], ["!", "Write the word not, or != for different"], ["{", "Blocks begin with then and stop with end"], ["}", "Write end"], ["@", "Take it away"], ["?", "Use if and else, or [no, yes][question]"], ["$", "Join words with +"]]
    for o in other then
      if o[0] == c then
        why_note(w, "fix", o[1])
      end
    end
    return 1
  end
  # an end too much, or one that is missing
  var open = []                    # [line, how far to the right]
  var bad = -1
  for i in range(0, len_of(lines)) then
    var b = why_bare(lines[i])[0]
    for x in split_string(join(split_string(join(split_string(trim(b), "("), " "), ")"), " "), " ") then
      x = lower(x)
      if contains(["if", "for", "while", "fn", "class", "try"], x) then
        append_list(open, [i, why_indent(b)])
      elif x == "end" then
        if len_of(open) == 0 then
          w.says = "There is one end too many"
          why_note(w, "why", "This end closes nothing. Every if, for, while, fn, class and try has exactly one.")
          why_note(w, "fix", "Take it away, or look above for an end that came too early.")
          why_note(w, "line", to_string(i + 1))
          return 1
        end
        var o = open[len_of(open) - 1]
        if bad < 0 and why_indent(b) < o[1] and i != o[0] then
          bad = o[0]               # an outer block closes, but this one never did
          pop_list(open)
        end
        if len_of(open) > 0 then
          pop_list(open)
        end
      end
    end
  end
  if len_of(open) > 0 and bad < 0 then
    bad = open[len_of(open) - 1][0]
  end
  if bad >= 0 and (find_in(message, "END") >= 0 or find_in(message, "EOF") >= 0 or find_in(message, "xpression") >= 0) then
    w.says = "An end is missing"
    why_note(w, "why", "The block in line " + to_string(bad + 1) + " never stops: " + why_code(lines[bad]))
    why_note(w, "fix", "Write end below its last line, as far to the right as the block began.")
    why_note(w, "line", to_string(bad + 1))
    return 1
  end
  # brackets
  for i in range(0, len_of(lines)) then
    var b = why_bare(lines[i])[0]
    for p in [["(", ")"], ["[", "]"]] then
      var more = len_of(split_string(b, p[0])) - len_of(split_string(b, p[1]))
      if more != 0 and (i == at or find_in(message, "EOF") >= 0) then
        w.says = ["There is one " + p[1] + " too many", "A closing " + p[1] + " is missing"][more > 0]
        why_note(w, "why", "Line " + to_string(i + 1) + " opens and closes a different number of them: " + why_code(lines[i]))
        why_note(w, "line", to_string(i + 1))
        return 1
      end
    end
  end
  for s in ["+=", "-=", "*=", "/=", "++", "--"] then
    if find_in(bare, s) >= 0 then
      var name = trim(split_string(t, s)[0])
      w.says = "Arc does not know " + s
      why_note(w, "fix", "Write it out: " + name + " = " + name + " " + s[0] + " ...")
      return 1
    end
  end
  if contains(["def", "function", "func", "public", "private", "void", "let", "const", "switch", "elseif", "foreach"], first) then
    w.says = "Arc does not know the word " + first
    why_note(w, "fix", ["Write: " + why_other(first), "A function is written: fn name(a, b) then ... end"][why_other(first) == ""])
    return 1
  elif first == "else" and find_in(t, "if") > 0 then
    w.says = "else if is one word in Arc"
    why_note(w, "fix", "Write elif " + trim(cut(t, find_in(t, "if") + 2, len_of(t))))
    return 1
  elif find_in(bare, "{") >= 0 or find_in(bare, "}") >= 0 then
    w.says = "Arc has no curly brackets"
    why_note(w, "fix", "Blocks begin with then and stop with end. For several values use a list: [1, 2, 3]")
    return 1
  elif find_in(message, "xpression") >= 0 or find_in(message, "EOF") >= 0 then
    w.says = "Something is missing in this line, or stands in the wrong place"
    why_note(w, "why", "Arc expected a value here: a number, words in quotes, a name or a bracket.")
    why_note(w, "fix", "Look behind the last + - * / = and or not of the line. Is there something after it?")
    return 1
  end
  return 0
end
# Things Arc says nothing about, although they are nearly always a mistake: [[line, words, fix], ...]
fn why_traps(code) then
  var out = []
  var lines = split_string(code, "\n")
  for i in range(0, len_of(lines)) then
    var b = join(split_string(why_bare(lines[i])[0], "\t"), " ")
    var t = trim(b)
    var first = split_string(t, " ")[0]
    if contains(["if", "elif", "while"], first) then
      var test = join(split_string(join(split_string(join(split_string(join(split_string(t, "=="), ""), "!="), ""), "<="), ""), ">="), "")
      if find_in(test, " = ") >= 0 then
        append_list(out, [i, "This changes the value instead of comparing it", "Write == to ask if two things are the same. One = puts a value in."])
      end
    end
    if find_in(b, "\" + to_int(") >= 0 or find_in(b, "\" + len_of(") >= 0 then
      append_list(out, [i, "Words + a number gives null", "Turn the number into words: \"...\" + to_string(number)"])
    end
  end
  return out
end

# ---- in a game that was started from the editor ----
fn dbg_at(n) then
  dbg_line = n
  return 1
end
fn dbg_print(says, notes, path, line, page) then
  print("Error: " + says)
  if path != "" then
    print("File " + path + ", line " + to_string(line) + ", column 1")
  end
  for n in notes then
    if n[0] != "line" then
      print("  " + n[0] + ": " + n[1])
    end
  end
  if page != "" then
    print("  page: " + page)
  end
end
# Runs a piece of the game. When a script breaks, it says why and gives 0.
fn dbg_run(what, value) then
  try
    if what == "scene" then
      open_scene(value)
    elif what == "draw" then
      draw_game()
    else
      step_game(value)
    end
    return 1
  catch problem then
    if not dbg_tell(problem) then
      return -1
    end
  end
  return 0
end
fn dbg_tell(problem) then
  var n = to_int(dbg_line / 100000)
  var line = dbg_line - n * 100000
  var part_name = ""
  if now_part != null then
    part_name = now_part.kind
  end
  if n == 0 then
    var owner = "The engine stopped"
    var notes = [["arc", problem]]
    if part_name != "" then
      owner = "The component " + part_name + " on " + now_thing.name + " stopped"
      for v in now_part.vals then
        if v != null then
          append_list(notes, ["value", v[0] + " = " + why_short(v[1])])
        end
      end
      append_list(notes, ["fix", "Check its values in the Inspector: an object it names may not exist."])
    end
    var path = ""
    var where = 0
    for t in things then                      # a script may have put nonsense into an object
      for p in ["x", "y", "z", "rx", "ry", "rz", "sx", "sy", "sz", "r", "g", "b", "glow"] then
        var v = why_prop(t, p)[1]
        var kind = typeof(v)
        if kind != "int" and kind != "float" and path == "" then
          owner = t.name + "." + p + " is " + why_tell(v) + ", but it has to be a number"
          why_note_to(notes, "why", "A script has put that in, and now the object cannot be moved or drawn.")
          for f in dbg_files then
            var lines = split_string(read_text(f[0]), "\n")
            for i in range(0, len_of(lines)) then
              if find_in(why_bare(lines[i])[0], "." + p + " = ") >= 0 then
                why_note_to(notes, "why", "Line " + to_string(i + 1) + " of " + f[1] + ".arc sets it: " + why_code(lines[i]))
                path = f[0]
                where = i + 1
              end
            end
          end
        end
      end
    end
    if path != "" then
      dbg_print(owner, notes, path, where, "types")
      return 1
    end
    dbg_print(owner, notes, "", 0, "engine")
    return 0
  end
  var f = dbg_files[n - 1]
  var code = read_text(f[0])
  var lines = split_string(code, "\n")
  var from = why_function(lines, line - 1)
  why_locals = []
  var names = ""
  for i in range(clamp(from, 0, 1000000), line) then          # only what this function has made up to here
    names = names + " " + join(split_string(join(split_string(join(split_string(lines[i], "("), " "), ")"), " "), ","), " ")
  end
  var there = split_string(names, " ")
  for i in range(0, len_of(f[2])) then
    var made_here = find_in(trim(lines[line - 1]), "var " + f[2][i] + " =") == 0 or find_in(trim(lines[line - 1]), "for " + f[2][i] + " in") == 0
    if contains(there, f[2][i]) and not made_here then
      append_list(why_locals, [f[2][i], f[3][i]])
    end
  end
  why_fields = []
  try
    why_fields = dbg_fields(n, f[3][0])
  catch p then
    why_fields = []
  end
  var w = explain_error(problem, code, line - 1)
  if w.page == "null" or w.page == "types" or w.page == "" then             # the mistake may be deep in a command
    if find_in(w.says, " is ") < 0 and find_in(w.says, "found nothing") < 0 then
      why_arguments(w, why_chains(why_bare(lines[line - 1])[0]), lines, line - 1)
    end
  end
  if now_thing != null then
    var place = "the object " + now_thing.name
    if from >= 0 then
      place = place + ", in " + trim(split_string(cut(trim(lines[from]), 3, 1000), "(")[0])
    end
    why_note(w, "who", place)
  end
  for l in why_locals then
    if l[0] != "self" and l[0] != "me" then
      why_note(w, "value", l[0] + " = " + why_short(l[1]))
    end
  end
  for l in why_fields then
    if find_in(f[0], "/.visual/") < 0 then
      why_note(w, "value", "self." + l[0] + " = " + why_short(l[1]))
    elif not contains(["other", "value", "signal_name", "result", "halt", "waiting", "todo"], l[0]) and not why_kept(l[0]) then
      why_note(w, "value", l[0] + " = " + why_short(l[1]))      # as it is called in the blocks
    end
  end
  dbg_print(w.says, w.notes, f[0], line, w.page)
  return 1
end
