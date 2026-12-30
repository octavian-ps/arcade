# Writes the small start file that ties a project's scripts to the engine.
import "./clib.arc"
import "./visual.arc"

# The name after the word "class" in a script, or "" if there is none.
fn class_name(code) then
  for line in split_string(code, "\n") then
    var w = split_string(trim(line), " ")
    if len_of(w) > 1 then
      if w[0] == "class" or w[0] == "CLASS" then
        return w[1]
      end
    end
  end
  return ""
end
# The variables of a script's class that the inspector can show: [name, kind, value, tip, options]
# The comment behind a variable becomes its tip. A note in brackets at the end chooses the field:
#   (hidden) keeps it out of the Inspector
#   (0 to 1)  (one of: a, b)  (object)  (prefab)  (sound)  (scene)  (key)  (clip)  (animator)  (effect)  (screen)  (texture)  (group)  (snapshot)  (bone)  (layer)  (sprite)
var VAR_KINDS = ["object", "prefab", "sound", "scene", "key", "clip", "animator", "effect", "screen", "texture", "color", "model", "group", "snapshot", "table", "talk", "item", "quest", "shop", "ability", "drop", "bone", "layer", "sprite"]
fn class_vars(code) then
  var out = []
  var inside = false
  for line in split_string(code, "\n") then
    var t = trim(line)
    var w = split_string(t, " ")
    if w[0] == "class" then
      inside = true
    elif w[0] == "fn" then
      return out
    elif inside and w[0] == "var" and len_of(w) > 3 then
      var rest = trim(cut(t, find_in(t, "=") + 1, len_of(t)))
      var quoted = rest[0] == "\""
      var v = rest
      var tip = ""
      if quoted then
        var parts = split_string(rest, "\"")
        v = parts[1]
        tip = trim(cut(rest, len_of(v) + 2, len_of(rest)))
      else
        v = trim(split_string(rest, "#")[0])
        tip = trim(cut(rest, len_of(v), len_of(rest)))
      end
      if len_of(tip) > 0 then
        tip = trim(cut(tip, 1, len_of(tip)))
      end
      var kind = ""
      if quoted then
        kind = "text"
      elif is_number(v) then
        kind = "number"
      elif v == "true" or v == "false" then
        kind = "bool"
      elif is_vector(v) then
        kind = "vector"
        v = join(split_string(cut(v, 1, len_of(v) - 1), ", "), ",")
        if find_in(w[1], "color") >= 0 then
          kind = "color"
        end
      end
      var options = null
      if len_of(tip) > 0 then
        if tip[len_of(tip) - 1] == ")" then
          var pieces = split_string(tip, "(")
          var note = pieces[len_of(pieces) - 1]
          note = cut(note, 0, len_of(note) - 1)
          var known = true
          var range2 = split_string(note, " to ")
          if cut(note, 0, 8) == "one of: " then
            kind = "choice"
            options = split_string(cut(note, 8, len_of(note)), ", ")
          elif contains(VAR_KINDS, note) then
            kind = note
          elif len_of(range2) == 2 and is_number(range2[0]) then
            kind = "slider"
            options = [to_float(range2[0]), to_float(range2[1])]
          elif note == "hidden" then
            kind = ""
          else
            known = false
          end
          if known then
            tip = trim(cut(tip, 0, len_of(tip) - len_of(note) - 2))
          end
        end
      end
      if kind != "" then
        append_list(out, [w[1], kind, v, tip, options])
      end
    end
  end
  return out
end
fn all_vars(code) then           # the names of all variables of the class, also those the Inspector does not show
  var out = []
  var inside = false
  for line in split_string(code, "\n") then
    var w = split_string(trim(line), " ")
    if w[0] == "class" then
      inside = true
    elif w[0] == "fn" and inside then
      return out
    elif inside and w[0] == "var" and len_of(w) > 1 then
      append_list(out, w[1])
    end
  end
  return out
end
fn is_vector(v) then
  if len_of(v) < 7 or v[0] != "[" then
    return 0
  end
  var p = split_string(cut(v, 1, len_of(v) - 1), ",")
  if len_of(p) != 3 then
    return 0
  end
  return is_number(trim(p[0])) and is_number(trim(p[1])) and is_number(trim(p[2]))
end

# ---- the catalogue: every component there is ----
class Entry
  var kind = ""                  # file name without .arc
  var title = ""
  var group = "Scripts"
  var icon = "script"
  var about = ""
  var path = ""
  var source = ""                # the .visual file it was made from
  var from = ""                  # "", "project" or the name of an add-on
  var vars = []
  var needs = []                 # components that come along
end
var catalog = []
fn capital(s) then
  if s == "" then
    return s
  end
  var b = char_at(s, 0)
  if b >= 97 and b <= 122 then
    b = b - 32
  end
  return char_to_string(b) + cut(s, 1, len_of(s))
end
fn nice_name(s) then            # jump_power -> Jump Power
  var out = []
  for w in split_string(s, "_") then
    if w != "" then
      append_list(out, capital(w))
    end
  end
  return join(out, " ")
end
# The lines at the top of a component file:  # Title   # @group Physics   # @icon body   # what it does
fn read_entry(path, file, from) then
  var e = Entry()
  e.kind = cut(file, 0, len_of(file) - 4)
  e.title = nice_name(e.kind)
  e.path = path + "/" + file
  e.from = from
  var code = read_text(e.path)
  if has_functions(code) then
    if class_name(code) == "" then
      return null
    end
  end
  e.vars = class_vars(code)
  var first = true
  var about = []
  for line in split_string(code, "\n") then
    if cut(line, 0, 1) != "#" then
      break
    end
    var words = trim(cut(line, 1, len_of(line)))
    if cut(words, 0, 7) == "@group " then
      e.group = cut(words, 7, len_of(words))
    elif cut(words, 0, 6) == "@icon " then
      e.icon = cut(words, 6, len_of(words))
    elif cut(words, 0, 7) == "@needs " then
      e.needs = split_string(cut(words, 7, len_of(words)), " ")
    elif first and from != "project" then
      e.title = words
    else
      append_list(about, words)
    end
    first = false
  end
  e.about = join(about, " ")
  return e
end
fn addon_folders(project) then
  var out = []
  for name in list_files(project + "/addons", "") then
    if exists(project + "/addons/" + name + "/addon.txt") and not exists(project + "/addons/" + name + "/.off") then
      append_list(out, name)
    end
  end
  return out
end
var good_copies = []
fn good_copy(path, code) then      # writes it, and asks Arc if it can read it
  for g in good_copies then
    if g[0] == path and g[1] == code and exists(path) then
      return g[2]
    end
  end
  call(libc, "setenv", [I, S, S, I], ["CHECK_FILE", path, 1])
  system("mkdir -p \"$(dirname \"$CHECK_FILE\")\"")
  write_text(path, code)
  system("\"$ENGINE_ROOT/arc/arc\" -n --skip-evaluation \"$CHECK_FILE\" > \"$CHECK_FILE.txt\" 2>&1")
  var good = trim(read_text(path + ".txt")) == ""
  append_list(good_copies, [path, code, good])
  return good
end
fn load_catalog(root, project) then
  catalog = []
  load_blocks(root + "/core/blocks.txt")
  own_blocks = []
  own_files = []
  if project != "" then
    read_files(project)
    for f in project_files then
      if ends_with(f, ".arc") then
        add_entry(cut(project + "/" + f, 0, len_of(project + "/" + f) - len_of(last_name(f)) - 1), last_name(f), "project")
      end
    end
    for name in addon_folders(project) then
      add_entries(project + "/addons/" + name + "/components", name)
    end
  end
  add_entries(root + "/core/components", "")
  # the visual scripts come last, because their blocks speak about all the others, and about each other
  var made = []
  for f in project_files then
    if ends_with(f, ".visual") and project != "" then
      append_list(made, visual_entry(project + "/" + f))
    end
  end
  for e in catalog then
    var twice = false
    for m in made then
      twice = twice or m.kind == e.kind
    end
    if not twice then
      append_list(made, e)
    end
  end
  catalog = made
  var known = ""                  # when the blocks of others change, everything is translated again
  for o in own_blocks then
    known = known + o.id + o.kind + to_string(len_of(o.ins)) + " "
  end
  if known != blocks_known then
    visual_shelf = []
    blocks_known = known
  end
  for e in catalog then
    if e.source != "" then
      make_visual(project, e.source)
    end
  end
end
var blocks_known = ""
fn visual_entry(path) then
  var e = Entry()
  var v = visual_from("", read_text(path))
  e.kind = cut(last_name(path), 0, len_of(last_name(path)) - 7)
  e.title = nice_name(e.kind)
  e.icon = "visual"
  e.about = v.about
  e.from = "project"
  e.source = path
  e.path = getenv("ENGINE_PROJECT") + "/.visual/" + e.kind + ".arc"
  var head = ["class V"]
  for a in v.vars then
    append_list(head, vis_declare(a))
  end
  e.vars = class_vars(join(head, "\n"))
  return e
end
fn add_entries(path, from) then
  for file in list_files(path, ".arc") then
    add_entry(path, file, from)
  end
end
var own_files = []               # files with functions instead of a class: they bring blocks for Visual Scripting
fn add_entry(path, file, from) then
  if entry_of(cut(file, 0, len_of(file) - 4)) == null then       # the project's own file wins over one with the same name
    var e = read_entry(path, file, from)
    if e == null then
      append_list(own_files, path + "/" + file)
      read_own_blocks(path + "/" + file, nice_name(cut(file, 0, len_of(file) - 4)))
    else
      append_list(catalog, e)
    end
  end
end
fn entry_of(kind) then
  for e in catalog then
    if e.kind == kind then
      return e
    end
  end
  return null
end

var left_out = []                # messages about scripts the game goes without
# Returns "" when all is well, otherwise what is wrong.
var tracing = false                # the editor wants to know where and why a script breaks
fn build_project(root, project, scene) then
  var imports = "import \"" + root + "/core/game.arc\"\n"
  var brains = ""
  var hooks = ""
  var setters = ""
  var getters = ""
  var savers = ""
  var loaders = ""
  var names = []
  var traced = []
  var fields = ""
  load_catalog(root, project)
  left_out = []
  for f in own_files then
    if good_copy(project + "/.debug/own_" + last_name(f), read_text(f)) then
      imports = imports + "import \"" + f + "\"\n"
    else
      append_list(left_out, last_name(f) + " is left out. It needs functions with a comment above, for own blocks, or a class at the start of a line: class Player ... end")
    end
  end
  for e in catalog then
    var code = read_text(e.path)
    var cls = class_name(code)
    if cls == "" then              # half finished or empty: no reason to stop the whole game
      append_list(left_out, e.kind + ".arc is left out. It needs a class at the start of a line: class Player ... end")
      continue
    end
    if contains(names, cls) then
      return "Two scripts use the class name " + cls + ". Rename one of them (" + e.kind + ".arc)."
    end
    append_list(names, cls)
    if e.from != "" and find_in(code, "stamp_decal(") >= 0 then
      imports = imports + "decals_early = true\n"
    end
    var path = e.path
    if tracing and e.from == "project" then
      var n = len_of(traced) + 1
      var copy = why_trace(path, code, n)
      if copy != null then
        path = project + "/.debug/" + e.kind + ".arc"
        if good_copy(path, copy[0]) then
          var blank = []
          for v in copy[1] then
            append_list(blank, "null")
          end
          imports = imports + "var dbg_" + to_string(n) + " = [" + join(blank, ", ") + "]\n"
          append_list(traced, "[\"" + e.path + "\", \"" + e.kind + "\", [\"" + join(copy[1], "\", \"") + "\"], dbg_" + to_string(n) + "]")
          var list = []
          for v in copy[2] then
            append_list(list, "[\"" + v + "\", b." + v + "]")
          end
          fields = fields + "  if n == " + to_string(n) + " then\n    return [" + join(list, ", ") + "]\n  end\n"
        else
          path = e.path
        end
      end
    end
    imports = imports + "import \"" + path + "\"\n"
    brains = brains + "  if name == \"" + e.kind + "\" then\n    return " + cls + "()\n  end\n"
    setters = setters + "  if script == \"" + e.kind + "\" then\n"
    getters = getters + "  if script == \"" + e.kind + "\" then\n"
    for v in e.vars then
      getters = getters + "    if name == \"" + v[0] + "\" then\n      return brain." + v[0] + "\n    end\n"
      var value = "value"
      if v[1] == "number" or v[1] == "slider" then
        value = "read_number(value)"
      elif v[1] == "bool" then
        value = "value == \"true\""
      elif v[1] == "vector" or v[1] == "color" then
        value = "read_vector(value)"
      end
      setters = setters + "    if name == \"" + v[0] + "\" then\n      brain." + v[0] + " = " + value + "\n    end\n"
    end
    setters = setters + "    return 0\n  end\n"
    getters = getters + "  end\n"
    var all = all_vars(code)       # for saved games, see saving.arc
    savers = savers + "  if script == \"" + e.kind + "\" then\n    return ["
    loaders = loaders + "  if script == \"" + e.kind + "\" then\n"
    for i in range(0, len_of(all)) then
      savers = savers + ["", ", "][i > 0] + "[\"" + all[i] + "\", brain." + all[i] + "]"
      loaders = loaders + "    if name == \"" + all[i] + "\" then\n      brain." + all[i] + " = value\n      return 0\n    end\n"
    end
    savers = savers + "]\n  end\n"
    loaders = loaders + "    return 0\n  end\n"
    var has = []
    for f in ["start", "update", "touch", "leave", "late", "signal"] then
      append_list(has, to_string(find_in(code, "fn " + f + "(") >= 0))
    end
    hooks = hooks + "  if name == \"" + e.kind + "\" then\n    return [" + join(has, ", ") + "]\n  end\n"
  end
  var debug = ""
  if tracing then
    imports = imports + "import \"" + root + "/core/explain.arc\"\n"
    debug = "fn dbg_fields(n, b) then\n" + fields + "  return []\nend\nvar dbg_files = [" + join(traced, ", ") + "]\ndbg_on = true\n"
  end
  write_text(project + "/.run.arc", "# Written by the engine. Changes here are lost.\n" + imports + "fn make_brain(name) then\n" + brains + "  return null\nend\nfn script_hooks(name) then\n" + hooks + "  return null\nend\nfn set_var(script, brain, name, value) then\n" + setters + "end\nfn get_var(script, brain, name) then\n" + getters + "  return null\nend\nfn brain_fields(script, brain) then\n" + savers + "  return []\nend\nfn put_field(script, brain, name, value) then\n" + loaders + "end\n" + debug + "run_game(\"" + scene + "\")\n")
  return ""
end
