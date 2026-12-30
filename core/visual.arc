# Visual Scripting: reads a .visual file and writes the script it stands for in Arc.
# The game, the Inspector and the error help then treat it like any other script.
import "./clib.arc"

class Block                      # what one kind of block looks like, see blocks.txt
  var id = ""
  var title = ""
  var kind = ""                  # event, do, value or note
  var ins = []                   # [kind, label, usual, options]
  var outs = []                  # [kind, label, Arc code or ""]
  var ways = []                  # labels of the ways out
  var code = []
  var help = ""
  var group = ""
  var color = "6B6B75"
end
class VNode
  var id = 0
  var type = ""
  var x = 0.0
  var y = 0.0
  var vals = []
  var block = null               # its Block, worked out when it is needed
end
class Visual
  var name = ""
  var about = ""
  var vars = []                  # [name, kind, value, help]
  var nodes = []
  var flows = []                 # [from, way, to]
  var wires = []                 # [from, output, to, input]
  var next = 1
end

# ---- the table of blocks ----
var block_list = []
var block_groups = []            # [title, colour, help]
var own_blocks = []              # blocks made from functions in Arc files
fn vis_trimmed(list) then
  var out = []
  for w in list then
    append_list(out, trim(w))
  end
  return out
end
fn vis_input(words) then         # "pick a,b:Label=usual" -> [kind, label, usual, options]
  var at = find_in(words, ":")
  var kind = trim(cut(words, 0, at))
  var rest = cut(words, at + 1, len_of(words))
  var eq = find_in(rest, "=")
  var options = []
  if find_in(kind, " ") > 0 then
    options = split_string(split_string(kind, " ")[1], ",")
    kind = split_string(kind, " ")[0]
  end
  return [kind, cut(rest, 0, eq), trim(cut(rest, eq + 1, len_of(rest))), options]
end
fn load_blocks(path) then
  if len_of(block_list) == 0 then
    read_blocks(path, block_list, block_groups)
  end
end
fn read_blocks(path, block_list, block_groups) then
  var group = null
  for line in split_string(read_text(path), "\n") then
    if cut(line, 0, 3) == "== " then
      group = vis_trimmed(split_string(cut(line, 3, len_of(line)), "|"))
      append_list(block_groups, group)
    elif line != "" and cut(line, 0, 1) != "#" then
      var p = vis_trimmed(split_string(line, "|"))
      var b = Block()
      b.id = p[0]
      b.title = p[1]
      b.kind = p[2]
      b.ins = []
      b.outs = []
      b.ways = []
      if p[3] != "" then
        for w in split_string(p[3], "; ") then
          append_list(b.ins, vis_input(w))
        end
      end
      if p[4] != "" then
        for w in split_string(p[4], "; ") then
          var colon = find_in(w, ":")
          var rest = cut(w, colon + 1, len_of(w))
          var eq = split_string(rest, "=")
          append_list(b.outs, [cut(w, 0, colon), trim(eq[0]), ["", eq[len_of(eq) - 1]][len_of(eq) > 1]])
        end
      end
      if p[5] != "" and p[5] != "-" then
        b.ways = split_string(p[5], ",")
      elif p[5] == "" and (p[2] == "do" or p[2] == "event") then
        b.ways = [""]
      end
      b.code = split_string(p[6], " ;; ")
      b.help = p[7]
      b.group = group[0]
      b.color = group[1]
      append_list(block_list, b)
    end
  end
end
fn block_named(id) then
  for b in block_list then
    if b.id == id then
      return b
    end
  end
  return null
end
fn copy_block(b) then
  var c = Block()
  c.id = b.id
  c.title = b.title
  c.kind = b.kind
  c.ins = copy_list(b.ins)
  c.outs = copy_list(b.outs)
  c.ways = copy_list(b.ways)
  c.code = copy_list(b.code)
  c.help = b.help
  c.group = b.group
  c.color = b.color
  return c
end

# ---- your own blocks: every function of an Arc file without a class ----
fn vis_letter(c) then
  var b = char_at(c, 0)
  return (b >= 97 and b <= 122) or (b >= 65 and b <= 90) or (b >= 48 and b <= 57) or b == 95
end
var OBJECT_WORDS = ["me", "other", "object", "thing", "target", "who", "player", "enemy"]
fn read_own_blocks(path, title) then
  var above = []
  var now = null
  for line in split_string(read_text(path), "\n") then
    if cut(line, 0, 1) == "#" then
      append_list(above, trim(cut(line, 1, len_of(line))))
    elif cut(line, 0, 3) == "fn " and find_in(line, "(") > 0 then
      now = Block()
      var name = trim(cut(line, 3, find_in(line, "(")))
      now.id = "own:" + name
      now.title = nice_name(name)
      now.kind = "do"
      now.group = title
      now.color = "8A4FA3"
      now.ins = []
      now.outs = []
      now.ways = [""]
      var sure = false
      var help = []
      for w in above then
        if w == "@value" then
          now.kind = "value"
        elif w == "@action" then
          sure = true
        else
          append_list(help, w)
        end
      end
      now.help = join(help, " ")
      now.code = [sure]
      var args = []
      for w in split_string(split_string(split_string(line, "(")[1], ")")[0], ",") then
        w = trim(w)
        if w != "" then
          append_list(args, "$" + to_string(len_of(args) + 1))
          if contains(OBJECT_WORDS, w) then
            append_list(now.ins, ["object", nice_name(w), ["me", w][w == "other"], []])
          else
            append_list(now.ins, ["any", nice_name(w), "0", []])
          end
        end
      end
      append_list(now.code, name + "(" + join(args, ", ") + ")")
      append_list(own_blocks, now)
      above = []
    elif now != null and cut(line, 0, 3) == "end" then
      if len_of(now.outs) == 0 and now.kind == "value" then
        append_list(now.outs, ["any", "Result", ""])
      end
      if now.kind == "value" then
        now.ways = []
        now.code = [now.code[1]]
      elif len_of(now.outs) > 0 then
        now.code = ["%1 = " + now.code[1]]
      else
        now.code = [now.code[1]]
      end
      now = null
      above = []
    elif now != null then
      if cut(trim(line), 0, 7) == "return " then
        if len_of(now.outs) == 0 then
          append_list(now.outs, ["any", "Result", ""])
        end
        if not now.code[0] then      # it gives something back: a value, unless @action says it also does something
          now.kind = "value"
        end
      end
    elif trim(line) == "" then
      above = []
    end
  end
end
fn has_functions(code) then
  for line in split_string(code, "\n") then
    if cut(line, 0, 3) == "fn " then
      return true
    end
  end
  return false
end

# ---- the file ----
fn vis_plain(s) then
  return join(split_string(join(split_string(s, "\t"), " "), "\n"), " ")
end
fn visual_text(v) then
  var out = ["visual\t1"]
  if v.about != "" then
    append_list(out, "about\t" + vis_plain(v.about))
  end
  for a in v.vars then
    append_list(out, "var\t" + join([a[0], a[1], vis_plain(a[2]), vis_plain(a[3])], "\t"))
  end
  for n in v.nodes then
    var row = ["node", to_string(n.id), n.type, num(round_to(n.x, 1)), num(round_to(n.y, 1))]
    for w in n.vals then
      append_list(row, vis_plain(w))
    end
    append_list(out, join(row, "\t"))
  end
  for f in v.flows then
    append_list(out, "flow\t" + to_string(f[0]) + "\t" + to_string(f[1]) + "\t" + to_string(f[2]))
  end
  for w in v.wires then
    append_list(out, "wire\t" + to_string(w[0]) + "\t" + to_string(w[1]) + "\t" + to_string(w[2]) + "\t" + to_string(w[3]))
  end
  return join(out, "\n") + "\n"
end
fn vis_whole(s) then             # a number that is whole and not negative
  if s == "" then
    return false
  end
  for c in s then
    if char_at(c, 0) < 48 or char_at(c, 0) > 57 then
      return false
    end
  end
  return true
end
fn visual_from(name, text) then  # lines it does not understand are left out
  var v = Visual()
  v.name = name
  v.vars = []
  v.nodes = []
  v.flows = []
  v.wires = []
  for line in split_string(text, "\n") then
    var p = split_string(line, "\t")
    if p[0] == "about" and len_of(p) > 1 then
      v.about = p[1]
    elif p[0] == "var" and len_of(p) > 3 then
      append_list(v.vars, [p[1], p[2], p[3], ["", p[len_of(p) - 1]][len_of(p) > 4]])
    elif p[0] == "node" and len_of(p) > 4 then
      if vis_whole(p[1]) then
        var n = VNode()
        n.id = to_int(p[1])
        n.type = p[2]
        n.x = to_float(p[3])
        n.y = to_float(p[4])
        n.vals = []
        for i in range(5, len_of(p)) then
          append_list(n.vals, p[i])
        end
        append_list(v.nodes, n)
        if n.id >= v.next then
          v.next = n.id + 1
        end
      end
    elif (p[0] == "flow" and len_of(p) == 4) or (p[0] == "wire" and len_of(p) == 5) then
      var row = []
      for i in range(1, len_of(p)) then
        if vis_whole(p[i]) then
          append_list(row, to_int(p[i]))
        end
      end
      if len_of(row) == len_of(p) - 1 then
        append_list([v.wires, v.flows][p[0] == "flow"], row)
      end
    end
  end
  tidy_visual(v)
  return v
end
# A file got another name: the fields that mean it follow. kind: prefab, scene, sound, clip, effect, screen or picture
fn visual_renamed(text, kind, old, new) then
  var v = visual_from("", text)
  if kind == "picture" then
    kind = "texture"
  end
  var changed = false
  for a in v.vars then
    if a[1] == kind and a[2] == old then
      a[2] = new
      changed = true
    end
  end
  for n in v.nodes then
    var b = shape_of(v, n)
    for i in range(0, len_of(b.ins)) then
      if b.ins[i][0] == kind and n.vals[i] == old then
        n.vals[i] = new
        changed = true
      end
    end
  end
  if changed then
    return visual_text(v)
  end
  return text
end
fn tidy_visual(v) then           # no line may lead to a place that is not there
  for n in v.nodes then
    n.block = null
  end
  for n in v.nodes then
    var b = shape_of(v, n)
    while len_of(n.vals) < len_of(b.ins) then
      append_list(n.vals, b.ins[len_of(n.vals)][2])
    end
  end
  var flows = []
  for f in v.flows then
    var a = vnode(v, f[0])
    var b = vnode(v, f[2])
    if a != null and b != null then
      if f[1] < len_of(shape_of(v, a).ways) and shape_of(v, b).kind == "do" then
        append_list(flows, f)
      end
    end
  end
  v.flows = flows
  var wires = []
  for w in v.wires then
    var a = vnode(v, w[0])
    var b = vnode(v, w[2])
    if a != null and b != null then
      if w[1] < len_of(shape_of(v, a).outs) and w[3] < len_of(shape_of(v, b).ins) then
        append_list(wires, w)
      end
    end
  end
  v.wires = wires
end
fn vnode(v, id) then
  for n in v.nodes then
    if n.id == id then
      return n
    end
  end
  return null
end
fn vis_functions(v) then         # [[name, [inputs], node], ...]
  var out = []
  for n in v.nodes then
    if n.type == "function" and len_of(n.vals) > 1 then
      append_list(out, [n.vals[0], vis_inputs(n.vals[1]), n])
    end
  end
  return out
end
fn vis_inputs(words) then        # "power, from" -> ["power", "from"]
  var out = []
  for w in split_string(words, ",") then
    var clean = ""
    for c in trim(w) then
      if vis_letter(c) then
        clean = clean + c
      elif c == " " then
        clean = clean + "_"
      end
    end
    if clean != "" then
      append_list(out, clean)
    end
  end
  return out
end
fn vis_var(v, name) then
  for a in v.vars then
    if a[0] == name then
      return a
    end
  end
  return null
end
var VAR_INPUT = [["number", "number"], ["slider", "number"], ["bool", "bool"], ["words", "words"], ["list", "list"], ["object", "object"], ["prefab", "prefab"], ["sound", "sound"], ["scene", "scene"], ["key", "key"]]
fn vis_input_kind(var_kind) then
  for k in VAR_INPUT then
    if k[0] == var_kind then
      return k[1]
    end
  end
  return "any"
end
var talk_blocks = []             # for the Talk panel
fn talk_block(type) then
  if len_of(talk_blocks) == 0 then
    read_blocks(ROOT + "/core/talk_blocks.txt", talk_blocks, [])
  end
  for b in talk_blocks then
    if b.id == type then
      return b
    end
  end
  return null
end
# The Block of a node. Some look different depending on what is written in them.
fn shape_of(v, n) then
  if n.block != null then
    return n.block
  end
  var b = block_named(n.type)
  var head = split_string(n.type, ":")
  if b == null and head[0] == "mat" then       # the page of the Shader panel
    b = graph_block(cut(n.type, 4, len_of(n.type)))
  elif b == null and head[0] == "talk" then    # the page of the Talk panel
    b = talk_block(n.type)
  elif b == null and head[0] == "own" then
    for o in own_blocks then
      if o.id == n.type then
        b = o
      end
    end
  elif b == null and (head[0] == "of" or head[0] == "to") then
    b = component_block(n.type)
  elif b != null then
    if n.type == "function" and len_of(n.vals) > 1 then
      b = copy_block(b)
      b.title = "Function " + nice_name(n.vals[0])
      for w in vis_inputs(n.vals[1]) then
        append_list(b.outs, ["any", nice_name(w), "self." + w])
      end
    elif n.type == "call" and len_of(n.vals) > 0 then
      for f in vis_functions(v) then
        if f[0] == n.vals[0] then
          b = copy_block(b)
          b.title = nice_name(f[0])
          for w in f[1] then
            append_list(b.ins, ["any", nice_name(w), "0", []])
          end
          break
        end
      end
    elif (n.type == "get" or n.type == "set") and len_of(n.vals) > 0 then
      var a = vis_var(v, n.vals[0])
      if a != null then
        b = copy_block(b)
        if n.type == "get" then
          b.outs = [[vis_input_kind(a[1]), "Value", ""]]
        else
          b.ins[1] = [vis_input_kind(a[1]), "To", "0", []]
        end
      end
    end
  end
  if b == null then
    b = Block()
    b.id = "?"
    b.title = "Missing: " + n.type
    b.kind = "do"
    b.ins = []
    b.outs = []
    b.ways = [""]
    b.code = []
    b.color = "8C2F2F"
    b.help = "This block does not exist any more. Was its Arc file or its add-on removed?"
  end
  n.block = b
  return b
end
# Every value of every component has a block to read it and one to change it: of:health.points, to:health.points
fn component_block(type) then
  var p = split_string(cut(type, 3, len_of(type)), ".")
  var e = entry_of(p[0])
  if e == null or len_of(p) < 2 then
    return null
  end
  for x in e.vars then
    if x[0] == p[1] then
      var b = Block()
      b.id = type
      b.group = "Component: " + e.title
      b.color = "A0522D"
      b.help = x[3] + " A value of the component " + e.title + "."
      var kind = vis_input_kind([x[1], "words"][x[1] == "text" or x[1] == "choice"])
      b.outs = []
      b.ways = []
      b.ins = [["object", "Object", "me", []]]
      if cut(type, 0, 3) == "of:" then
        b.title = e.title + ": " + nice_name(x[0])
        b.kind = "value"
        b.outs = [[kind, nice_name(x[0]), ""]]
        b.code = ["part($1, \"" + p[0] + "\")." + p[1]]
      else
        b.title = "Set " + e.title + ": " + nice_name(x[0])
        b.kind = "do"
        b.ways = [""]
        append_list(b.ins, [kind, nice_name(x[0]), [x[2], "[" + x[2] + "]"][x[1] == "vector" or x[1] == "color"], []])
        b.code = ["var p# = part($1, \"" + p[0] + "\")", "p#." + p[1] + " = $2"]
      end
      return b
    end
  end
  return null
end

# ---- what is written in a field becomes Arc ----
var VIS_WORDS = ["other", "value", "signal_name", "result"]        # they live in the script itself
fn vis_formula(c, s) then
  var out = string_buffer()
  var i = 0
  var size = len_of(s)
  var quoted = false
  var before = ""
  while i < size then
    var ch = s[i]
    if quoted then
      vis_append(out, ch)
      if ch == "\\" and i + 1 < size then
        i = i + 1
        vis_append(out, s[i])
      elif ch == "\"" then
        quoted = false
      end
      i = i + 1
    elif vis_letter(ch) then
      var from = i
      while i < size then
        if not vis_letter(s[i]) then
          break
        end
        i = i + 1
      end
      var w = cut(s, from, i)
      if before != "." then
        w = vis_word(c, w, s, i)
        if vis_starts(w, "self.f_") then      # a function of this script: its bracket is written already
          i = find_in(cut(s, i, size), "(") + i + 1
        end
      end
      vis_append(out, w)
      before = "a"
    else
      quoted = ch == "\""
      if ch != " " then
        before = ch
      end
      vis_append(out, ch)
      i = i + 1
    end
  end
  return string_finish(out)
end
fn vis_append(out, words) then
  for ch in words then
    append_char(out, ch)
  end
end
fn vis_word(c, w, s, i) then     # one name in a formula
  for f in c.functions then
    if f[0] == w and cut(trim(cut(s, i, len_of(s))), 0, 1) == "(" then
      var rest = trim(cut(s, i, len_of(s)))
      return "self.f_" + w + "(self, me, dt" + [", ", ""][cut(trim(cut(rest, 1, len_of(rest))), 0, 1) == ")"]
    end
  end
  var a = vis_var(c.v, w)
  if a != null then
    if a[1] == "object" then
      return "object_of(self." + w + ")"
    end
    return "self." + w
  end
  if contains(c.names, w) or contains(VIS_WORDS, w) then
    return "self." + w
  end
  return w
end
fn vis_quote(s) then
  return "\"" + join(split_string(join(split_string(s, "\\"), "\\\\"), "\""), "\\\"") + "\""
end
fn vis_sentence(c, s) then       # Points {points} -> "Points " + words_of(self.points)
  if len_of(s) > 1 then          # quotes around it are not needed, and not shown
    if s[0] == "\"" and s[len_of(s) - 1] == "\"" and find_in(cut(s, 1, len_of(s) - 1), "\"") < 0 then
      s = cut(s, 1, len_of(s) - 1)
    end
  end
  if find_in(s, "{") < 0 then
    return vis_quote(s)
  end
  var out = []
  var first = true
  for piece in split_string(s, "{") then
    var close = find_in(piece, "}")
    if first then
      append_list(out, vis_quote(piece))
    elif close < 0 then
      append_list(out, vis_quote("{" + piece))
    else
      append_list(out, "words_of(" + vis_formula(c, cut(piece, 0, close)) + ")")
      if close + 1 < len_of(piece) then
        append_list(out, vis_quote(cut(piece, close + 1, len_of(piece))))
      end
    end
    first = false
  end
  return "(" + join(out, " + ") + ")"
end
fn vis_is_name(s) then
  if s == "" or (char_at(s, 0) >= 48 and char_at(s, 0) <= 57) then
    return false
  end
  for ch in s then
    if not vis_letter(ch) then
      return false
    end
  end
  return true
end
fn vis_known(c, w) then
  return vis_var(c.v, w) != null or contains(c.names, w) or contains(["me", "other", "value", "camera", "dt", "true", "false", "null", "result", "signal_name", "game_time", "scene_name"], w)
end
fn vis_like_formula(s) then      # it has signs that only a formula has
  for ch in ["+", "*", "/", "(", "[", "=", "<", ">", "\"", "^"] then
    if find_in(s, ch) >= 0 then
      return true
    end
  end
  return false
end
# kind: of the field, s: what is written in it
fn vis_value(c, kind, s) then
  s = trim(s)
  if s == "" then
    if kind == "number" then
      return "0"
    elif kind == "list" then
      return "[]"
    elif kind == "bool" then
      return "false"
    elif kind == "any" or kind == "object" or kind == "code" then
      return "null"
    end
    return "\"\""
  end
  if kind == "number" or kind == "bool" or kind == "list" or kind == "code" then
    return "(" + vis_formula(c, s) + ")"
  end
  if s[0] == "=" then
    s = "(" + vis_formula(c, cut(s, 1, len_of(s))) + ")"
    if kind == "object" then
      return "object_of(" + s + ")"
    end
    return s
  end
  if kind == "object" then
    if s == "me" or s == "camera" then
      return s
    elif s == "other" then
      return "self.other"
    elif vis_known(c, s) or vis_like_formula(s) or (find_in(s, ".") >= 0) then
      return "object_of(" + vis_formula(c, s) + ")"
    end
    return "find(" + vis_quote(s) + ")"
  end
  if kind == "any" then
    if is_number(s) or vis_known(c, s) or vis_like_formula(s) or vis_known(c, split_string(s, ".")[0]) then
      return "(" + vis_formula(c, s) + ")"
    end
    return vis_sentence(c, s)
  end
  if kind != "words" and vis_is_name(s) and (vis_var(c.v, s) != null or contains(c.names, s)) then
    return "self." + s           # a variable that holds the name of a prefab, a sound, a key...
  end
  return vis_sentence(c, s)
end

# ---- the translation ----
class VisMaker
  var v = null
  var lines = []
  var deep = 0
  var steps = []                 # nodes that become a function of their own, because several lines lead to them
  var made = []                  # those that are written
  var waits = []
  var fields = []                # [name, first value]
  var kept = []                  # outputs that are read somewhere: a Wait has to remember them
  var functions = []
  var names = []                 # inputs of functions, known like variables
  var notes = []                 # [node, what is wrong]
  var level = 0                  # how many blocks are inside each other
  var stops = false              # is there a Stop block?
  var chain = []                 # value blocks being worked out right now
  var long = false               # is there a loop, or something with an After, that has a Wait inside?
  var longs = []                 # those that are used
end
fn vis_note(c, id, words) then
  append_list(c.notes, [id, words])
end
fn vis_line(c, id, words) then
  var out = ""
  for i in range(0, c.deep) then
    out = out + "  "
  end
  append_list(c.lines, out + words + "   #@" + to_string(id))
end
fn vis_field(c, name, first) then
  for f in c.fields then
    if f[0] == name then
      return name
    end
  end
  append_list(c.fields, [name, first])
  return name
end
fn vis_wire_to(v, id, k) then
  for w in v.wires then
    if w[2] == id and w[3] == k then
      return w
    end
  end
  return null
end
fn vis_from(c, w) then           # the Arc code for what comes through a wire
  var n = vnode(c.v, w[0])
  var b = shape_of(c.v, n)
  var out = b.outs[w[1]]
  if out[2] != "" then
    return vis_formula(c, out[2])
  end
  if b.kind != "value" then
    var name = vis_field(c, "o" + to_string(n.id) + "_" + to_string(w[1] + 1), "null")
    if not contains(c.kept, name) then
      append_list(c.kept, name)
    end
    return "self." + name
  end
  if contains(c.chain, n.id) then
    vis_note(c, n.id, "These values go round in a circle.")
    return "null"
  end
  append_list(c.chain, n.id)
  var code = "null"
  if n.type == "get" then
    code = vis_formula(c, n.vals[0])
    if vis_var(c.v, n.vals[0]) == null and not contains(c.names, n.vals[0]) then
      vis_note(c, n.id, "This script has no variable named " + n.vals[0] + ".")
      code = "null"
    end
  elif n.type == "list_make" then
    var list = []
    for i in range(0, len_of(b.ins)) then
      if trim(n.vals[i]) != "" or vis_wire_to(c.v, n.id, i) != null then
        append_list(list, vis_in(c, n, b, i))
      end
    end
    code = "[" + join(list, ", ") + "]"
  elif len_of(b.code) > w[1] then
    code = "(" + vis_fill(c, n, b, b.code[w[1]]) + ")"
  end
  pop_list(c.chain)
  return code
end
fn vis_in(c, n, b, i) then       # the Arc code for input i
  var kind = b.ins[i][0]
  var w = vis_wire_to(c.v, n.id, i)
  if w != null then
    var from = shape_of(c.v, vnode(c.v, w[0])).outs[w[1]][0]
    var code = vis_from(c, w)
    if kind == "object" and from != "object" then
      return "object_of(" + code + ")"
    elif kind == "words" and from != "words" then
      return "words_of(" + code + ")"
    elif kind == "number" and from == "words" then
      return "to_float(" + code + ")"
    end
    return code
  end
  var s = n.vals[i]
  if kind == "bare" or kind == "namebare" or kind == "component_bare" then
    return s
  elif kind == "variable" then
    if vis_var(c.v, s) == null and not contains(c.names, s) then
      vis_note(c, n.id, "This script has no variable named " + s + ".")
      return "result"
    end
    return s
  elif kind == "function" then
    return s
  elif kind == "code" and b.kind == "do" then
    return vis_formula(c, s)
  end
  return vis_value(c, kind, s)
end
# Puts the inputs, outputs and kept values into one line of a block's code.
fn vis_fill(c, n, b, code) then
  var out = ""
  var i = 0
  var size = len_of(code)
  while i < size then
    var ch = code[i]
    var d = 0
    if i + 1 < size then
      d = char_at(code[i + 1], 0) - 48
    end
    if ch == "$" and d > 0 and d < 10 then
      out = out + vis_in(c, n, b, d - 1)
      i = i + 2
    elif ch == "%" and d > 0 and d < 10 then
      out = out + "self." + vis_field(c, "o" + to_string(n.id) + "_" + to_string(d), "null")
      i = i + 2
    elif ch == "~" and d > 0 and d < 10 then
      out = out + "self." + vis_field(c, "k" + to_string(n.id) + "_" + to_string(d), "0")
      i = i + 2
    elif ch == "#" then
      out = out + to_string(n.id)
      i = i + 1
    else
      out = out + ch
      i = i + 1
    end
  end
  return out
end
fn vis_starts(line, word) then
  return cut(line, 0, len_of(word)) == word
end
fn vis_follow(c, id, way) then   # the block at the end of a way out
  var to = 0
  for f in c.v.flows then
    if f[0] == id and f[1] == way then
      to = f[2]
    end
  end
  if to == 0 then
    return 0
  end
  var ways = 0
  for f in c.v.flows then
    if f[2] == to then
      ways = ways + 1
    end
  end
  if ways > 1 or c.level > 12 then
    vis_line(c, to, "self.step_" + to_string(to) + "(self, me, dt)")
    if not contains(c.steps, to) then
      append_list(c.steps, to)
    end
  else
    vis_do(c, vnode(c.v, to))
  end
end
fn vis_do(c, n) then
  var b = shape_of(c.v, n)
  c.level = c.level + 1
  if b.id == "?" then
    vis_note(c, n.id, "This block does not exist any more: " + n.type)
  elif b.code[0] == "!wait" then
    vis_wait(c, n, b)
  elif n.type == "call" then
    vis_call(c, n, b)
    vis_follow(c, n.id, 0)
  elif vis_is_long(c, n) then
    vis_long(c, n, b)
  else
    vis_code(c, n, b, b.code)
    if b.kind == "do" and join(b.ways, ",") == "" and len_of(b.ways) == 1 then
      vis_follow(c, n.id, 0)
    end
  end
  c.level = c.level - 1
end
# ---- what goes on after a Wait ----
# Everything an event leads to runs as one thread. What still has to be done when a Wait inside is over, the next turn
# of a loop or the way After, lies on the stack self.todo: [number of the block, where it is]. A Wait takes the stack
# along into self.waiting, run_rest works through it.
var LOOPS = ["repeat", "count", "for_each", "while"]
var WAITS = ["wait", "wait_until", "during"]
fn vis_waits(c, id, way, seen) then        # does this way out lead to a Wait? Way -1: any
  for f in c.v.flows then
    if f[0] == id and (f[1] == way or way < 0) then
      if contains(WAITS, vnode(c.v, f[2]).type) then
        return true
      end
      if not contains(seen, f[2]) then
        append_list(seen, f[2])
        if vis_waits(c, f[2], -1, seen) then
          return true
        end
      end
    end
  end
  return false
end
fn vis_after(c, n) then          # the way After, which comes in every case: -1 when the block has none
  var ways = shape_of(c.v, n).ways
  if len_of(ways) < 2 then
    return -1
  end
  return [-1, len_of(ways) - 1][ways[len_of(ways) - 1] == "After"]
end
fn vis_is_long(c, n) then
  if contains(LOOPS, n.type) then
    return vis_waits(c, n.id, 0, [])
  elif n.type == "sequence" then
    return vis_waits(c, n.id, -1, [])
  end
  var last = vis_after(c, n)
  if last > 0 then
    if vis_leads(c, n.id, last) then
      for k in range(0, last) then
        if vis_waits(c, n.id, k, []) then
          return true
        end
      end
    end
  end
  return false
end
fn vis_long(c, n, b) then        # the start of it
  if not contains(c.longs, n.id) then
    append_list(c.longs, n.id)
  end
  if n.type == "repeat" then
    vis_code(c, n, b, ["append_list(self.todo, [#, 0, $1])"])
  elif n.type == "count" then
    vis_code(c, n, b, ["append_list(self.todo, [#, $1, $2, $3])"])
  elif n.type == "for_each" then
    vis_code(c, n, b, ["var l# = copy_list($1)", "append_list(self.todo, [#, 0, len_of(l#), l#])"])
  elif n.type == "while" then
    vis_code(c, n, b, ["append_list(self.todo, [#])"])
  elif vis_after(c, n) > 0 then
    var code = ["append_list(self.todo, [#])"]
    for i in range(0, len_of(b.code) - 1) then       # the last line is the way After
      append_list(code, b.code[i])
    end
    vis_code(c, n, b, code)
  else
    for k in [3, 2, 1, 0] then
      if vis_leads(c, n.id, k) then
        vis_code(c, n, b, ["append_list(self.todo, [#, " + to_string(k) + "])"])
      end
    end
  end
end
fn vis_long_rest(c, n) then      # and how it goes on, w is its entry
  var b = shape_of(c.v, n)
  if n.type == "repeat" then
    vis_code(c, n, b, ["if w[1] < w[2] then", "append_list(self.todo, [#, w[1] + 1, w[2]])", "%1 = w[1] + 1", ">1", "else", ">2", "end"])
  elif n.type == "count" then
    vis_code(c, n, b, ["if (w[3] > 0 and w[1] <= w[2]) or (w[3] < 0 and w[1] >= w[2]) then", "append_list(self.todo, [#, w[1] + w[3], w[2], w[3]])", "%1 = w[1]", ">1", "else", ">2", "end"])
  elif n.type == "for_each" then
    vis_code(c, n, b, ["if w[1] < w[2] then", "append_list(self.todo, [#, w[1] + 1, w[2], w[3]])", "%1 = w[3][w[1]]", "%2 = w[1] + 1", ">1", "else", ">2", "end"])
  elif n.type == "while" then
    vis_code(c, n, b, ["if len_of(w) == 1 and ($1) then", "append_list(self.todo, [#])", ">1", "else", ">2", "end"])
  elif vis_after(c, n) > 0 then
    vis_code(c, n, b, [">" + to_string(vis_after(c, n) + 1)])
  else
    for k in [0, 1, 2, 3] then
      if vis_leads(c, n.id, k) then
        vis_code(c, n, b, ["if w[1] == " + to_string(k) + " then", ">" + to_string(k + 1), "end"])
      end
    end
  end
end
fn vis_thread(c, n, words) then  # around what an event or a function does: it has a stack of its own
  if not (c.long and vis_waits(c, n.id, -1, [])) then
    return false
  end
  if words == "begin" then
    vis_line(c, n.id, "var t" + to_string(n.id) + " = self.todo")
    vis_line(c, n.id, "self.todo = []")
  else
    vis_line(c, n.id, "self.run_rest(self, me, dt)")
    vis_line(c, n.id, "self.todo = t" + to_string(n.id))
  end
  return true
end
fn vis_run_rest(c) then
  vis_open(c, 0, "fn run_rest(self, me, dt) then")
  vis_line(c, 0, "var turns = 0")
  vis_line(c, 0, "while len_of(self.todo) > 0 then")
  if c.stops then
    var loops = []
    for id in c.longs then
      if contains(LOOPS, vnode(c.v, id).type) then
        append_list(loops, to_string(id))
      end
    end
    vis_line(c, 0, "  if self.halt == 2 then")
    vis_line(c, 0, "    self.todo = []")
    vis_line(c, 0, "    break")
    vis_line(c, 0, "  end")
    vis_line(c, 0, "  while self.halt == 1 and len_of(self.todo) > 0 then")
    vis_line(c, 0, "    var stopped = self.todo[len_of(self.todo) - 1]")
    vis_line(c, 0, "    pop_list(self.todo)")
    vis_line(c, 0, "    if contains([" + join(loops, ", ") + "], stopped[0]) then")
    vis_line(c, 0, "      append_list(self.todo, [stopped[0], 1, 0, 1])")
    vis_line(c, 0, "      self.halt = 0")
    vis_line(c, 0, "    end")
    vis_line(c, 0, "  end")
    vis_line(c, 0, "  if len_of(self.todo) == 0 then")
    vis_line(c, 0, "    break")
    vis_line(c, 0, "  end")
  end
  vis_line(c, 0, "  turns = turns + 1")
  vis_line(c, 0, "  if turns > 100000 then")
  vis_line(c, 0, "    RuntimeError(\"A loop never ends: its question stays true, and no Wait comes in between.\")")
  vis_line(c, 0, "  end")
  vis_line(c, 0, "  var w = self.todo[len_of(self.todo) - 1]")
  vis_line(c, 0, "  pop_list(self.todo)")
  for id in c.longs then
    vis_line(c, id, "  if w[0] == " + to_string(id) + " then")
    vis_line(c, id, "    self.more_" + to_string(id) + "(self, me, dt, w)")
    vis_line(c, id, "  end")
  end
  vis_line(c, 0, "end")
  vis_close(c, 0)
end
fn vis_leads(c, id, way) then    # is there a line at this way out?
  for f in c.v.flows then
    if f[0] == id and f[1] == way then
      return true
    end
  end
  return false
end
fn vis_code(c, n, b, code) then
  for k in range(0, len_of(code)) then
    var line = code[k]
    var next = ""
    if k + 1 < len_of(code) then
      next = code[k + 1]
    end
    if line == "else" and cut(next, 0, 1) == ">" then
      if not vis_leads(c, n.id, char_at(next[1], 0) - 49) then
        continue                 # nothing happens there
      end
    end
    if cut(line, 0, 2) == "?>" then
      if not vis_leads(c, n.id, char_at(line[2], 0) - 49) then
        continue
      elif not c.stops then
        line = cut(line, 1, 3)
      end
    end
    if line == "!loop" and not c.stops then
      continue
    end
    if line[0] == ">" then
      vis_follow(c, n.id, char_at(line[1], 0) - 49)
    elif cut(line, 0, 2) == "?>" then      # not after Stop Here
      vis_line(c, n.id, "if self.halt == 0 then")
      c.deep = c.deep + 1
      vis_follow(c, n.id, char_at(line[2], 0) - 49)
      c.deep = c.deep - 1
      vis_line(c, n.id, "end")
    elif line == "!loop" then
      vis_line(c, n.id, "if self.halt > 0 then")
      vis_line(c, n.id, "  if self.halt == 1 then")
      vis_line(c, n.id, "    self.halt = 0")
      vis_line(c, n.id, "  end")
      vis_line(c, n.id, "  break")
      vis_line(c, n.id, "end")
    else
      if vis_starts(line, "end") or vis_starts(line, "else") or vis_starts(line, "elif ") then
        c.deep = c.deep - 1
      end
      var words = vis_fill(c, n, b, line)
      if trim(words) != "" then
        vis_line(c, n.id, words)
      end
      if vis_starts(line, "if ") or vis_starts(line, "while ") or vis_starts(line, "for ") or vis_starts(line, "else") or vis_starts(line, "elif ") then
        c.deep = c.deep + 1
      end
    end
  end
end
fn vis_call(c, n, b) then
  for f in c.functions then
    if f[0] == n.vals[0] then
      var args = ["self", "me", "dt"]
      for i in range(1, len_of(b.ins)) then
        append_list(args, vis_in(c, n, b, i))
      end
      vis_line(c, n.id, "self." + vis_field(c, "o" + to_string(n.id) + "_1", "null") + " = self.f_" + f[0] + "(" + join(args, ", ") + ")")
      return 0
    end
  end
  vis_note(c, n.id, "This script has no function named " + n.vals[0] + ".")
end
fn vis_wait(c, n, b) then        # goes on later, in go_on
  var id = to_string(n.id)
  if not contains(c.waits, n.id) then
    append_list(c.waits, n.id)
  end
  if n.type == "wait_until" then
    vis_line(c, n.id, "append_list(self.waiting, [" + id + ", 0, self.keep_all(self), 0" + [", []", ", self.todo"][c.long != 0] + "])")
  else
    vis_line(c, n.id, "var w" + id + " = " + vis_in(c, n, b, 0))
    vis_line(c, n.id, "append_list(self.waiting, [" + id + ", game_time + w" + id + ", self.keep_all(self), w" + id + [", []", ", self.todo"][c.long != 0] + "])")
  end
  if c.long then
    vis_line(c, n.id, "self.todo = []")
  end
end
fn vis_wait_rest(c, n) then
  var b = shape_of(c.v, n)
  vis_line(c, n.id, "if w[0] == " + to_string(n.id) + " then")
  c.deep = c.deep + 1
  if n.type == "during" then
    vis_line(c, n.id, "self." + vis_field(c, "o" + to_string(n.id) + "_1", "null") + " = clamp(1 - (w[1] - game_time) / clamp(w[3], 0.001, 1000000), 0, 1)")
    vis_follow(c, n.id, 0)
    if c.stops then              # Stop the Loop ends it early
      vis_line(c, n.id, "var early = self.halt == 1")
      vis_line(c, n.id, "self.halt = 0")
    end
    if c.long then
      vis_line(c, n.id, "self.run_rest(self, me, dt)")
    end
  end
  if n.type == "wait_until" then
    vis_line(c, n.id, "if " + vis_in(c, n, b, 0) + " then")
  elif n.type == "during" and c.stops then
    vis_line(c, n.id, "if game_time >= w[1] or early then")
  else
    vis_line(c, n.id, "if game_time >= w[1] then")
  end
  c.deep = c.deep + 1
  if c.long then
    vis_line(c, n.id, "self.todo = w[4]")
  end
  vis_follow(c, n.id, len_of(b.ways) - 1)
  c.deep = c.deep - 1
  vis_line(c, n.id, "else")
  vis_line(c, n.id, "  append_list(self.waiting, w)")
  vis_line(c, n.id, "end")
  c.deep = c.deep - 1
  vis_line(c, n.id, "end")
end
fn vis_sorted(list) then         # events from top to bottom, as one reads them
  for i in range(1, clamp(len_of(list), 1, 999999)) then
    var k = i
    while k > 0 then
      if list[k - 1].y <= list[k].y then
        break
      end
      var swap = list[k]
      list[k] = list[k - 1]
      list[k - 1] = swap
      k = k - 1
    end
  end
  return list
end
var VIS_HOOKS = [["start", "self, me"], ["update", "self, me, dt"], ["late", "self, me, dt"], ["touch", "self, me, other"], ["leave", "self, me, other"], ["signal", "self, me, name, value"]]
fn vis_open(c, id, words) then
  c.deep = 1
  vis_line(c, id, words)
  c.deep = 2
end
fn vis_close(c, id) then
  c.deep = 1
  vis_line(c, id, "end")
end
# Returns [the script in Arc, [[node, what is wrong], ...]]
fn visual_code(v) then
  var c = VisMaker()
  c.v = v
  c.lines = []
  c.steps = []
  c.made = []
  c.waits = []
  c.fields = []
  c.kept = []
  c.notes = []
  c.chain = []
  c.functions = vis_functions(v)
  c.names = []
  for n in v.nodes then
    c.stops = c.stops or contains(["stop_loop", "stop_here", "give_back"], n.type)
  end
  for n in v.nodes then
    c.long = c.long or vis_is_long(c, n)
  end
  var seen = []
  for f in c.functions then
    if contains(seen, f[0]) then
      vis_note(c, f[2].id, "There are two functions named " + f[0] + ".")
    elif not vis_is_name(f[0]) then
      vis_note(c, f[2].id, "The name of a function may only have letters, numbers and _.")
    end
    append_list(seen, f[0])
    for w in f[1] then
      if vis_var(v, w) != null then
        vis_note(c, f[2].id, "The input " + w + " has the same name as a variable. Give one of them another name.")
      elif not contains(c.names, w) then
        append_list(c.names, w)
      end
    end
  end
  var body = []                  # the events first: they decide which other functions are needed
  for h in VIS_HOOKS then
    var events = []
    for n in v.nodes then
      var b = shape_of(v, n)
      if b.kind == "event" and n.type != "function" then
        if b.code[0] == h[0] then
          append_list(events, n)
        end
      end
    end
    if len_of(events) > 0 or h[0] == "update" then
      vis_open(c, 0, "fn " + h[0] + "(" + h[1] + ") then")
      if h[0] == "update" then
        append_list(c.lines, "!waiting")
      elif h[0] == "signal" then
        vis_line(c, 0, "var was = [self.signal_name, self.value]")
        vis_line(c, 0, "self.signal_name = name")
        vis_line(c, 0, "self.value = value")
      elif h[0] == "touch" or h[0] == "leave" then
        vis_line(c, 0, "self.other = other")
      end
      if h[0] != "update" and h[0] != "late" then
        vis_line(c, 0, "var dt = frame_time")
      end
      for n in vis_sorted(events) then
        var b = shape_of(v, n)
        if c.stops then
          vis_line(c, n.id, "self.halt = 0")
        end
        var rest = []
        for i in range(1, len_of(b.code)) then
          append_list(rest, b.code[i])
        end
        vis_thread(c, n, "begin")
        vis_code(c, n, b, rest)
        vis_thread(c, n, "end")
      end
      if h[0] == "signal" then
        vis_line(c, 0, "self.signal_name = was[0]")
        vis_line(c, 0, "self.value = was[1]")
      end
      vis_close(c, 0)
    end
  end
  for f in c.functions then
    var id = f[2].id
    var given = ["self", "me", "dt"]
    for i in range(0, len_of(f[1])) then
      append_list(given, "i" + to_string(i))
    end
    vis_open(c, id, "fn f_" + f[0] + "(" + join(given, ", ") + ") then")
    var was = ["self.halt"]
    for w in f[1] then
      append_list(was, "self." + w)
    end
    vis_line(c, id, "var was = [" + join(was, ", ") + "]")
    for i in range(0, len_of(f[1])) then
      vis_line(c, id, "self." + f[1][i] + " = i" + to_string(i))
    end
    vis_line(c, id, "self.halt = 0")
    vis_line(c, id, "self.result = false")
    vis_thread(c, f[2], "begin")
    vis_follow(c, id, 0)
    vis_thread(c, f[2], "end")
    for i in range(0, len_of(was)) then
      vis_line(c, id, was[i] + " = was[" + to_string(i) + "]")
    end
    vis_line(c, id, "return self.result")
    vis_close(c, id)
  end
  # what several lines lead to, and what comes after a Wait. Both can bring up more of the other.
  var wait_lines = []
  var waits_done = 0
  var steps_done = 0
  var longs_done = 0
  while steps_done < len_of(c.steps) or waits_done < len_of(c.waits) or longs_done < len_of(c.longs) then
    c.level = 0
    if steps_done < len_of(c.steps) then
      var id = c.steps[steps_done]
      steps_done = steps_done + 1
      vis_open(c, id, "fn step_" + to_string(id) + "(self, me, dt) then")
      vis_do(c, vnode(v, id))
      vis_close(c, id)
    elif longs_done < len_of(c.longs) then
      var id = c.longs[longs_done]
      longs_done = longs_done + 1
      vis_open(c, id, "fn more_" + to_string(id) + "(self, me, dt, w) then")
      vis_long_rest(c, vnode(v, id))
      vis_close(c, id)
    else
      var n = vnode(v, c.waits[waits_done])
      waits_done = waits_done + 1
      var keep = c.lines
      c.lines = []
      c.deep = 3
      vis_wait_rest(c, n)
      for l in c.lines then
        append_list(wait_lines, l)
      end
      c.lines = keep
    end
  end
  if c.long then
    vis_run_rest(c)
  end
  if len_of(c.waits) > 0 then
    vis_open(c, 0, "fn go_on(self, me, dt) then")
    vis_line(c, 0, "var list = self.waiting")
    vis_line(c, 0, "self.waiting = []")
    vis_line(c, 0, "for w in list then")
    c.deep = 3
    if c.stops then
      vis_line(c, 0, "self.halt = 0")
    end
    vis_line(c, 0, "self.bring_back(self, w[2])")
    if c.long then
      vis_line(c, 0, "self.todo = []")
    end
    for l in wait_lines then
      append_list(c.lines, l)
    end
    if c.long then
      vis_line(c, 0, "self.run_rest(self, me, dt)")
    end
    c.deep = 2
    vis_line(c, 0, "end")
    vis_close(c, 0)
    var keep = ["self.other", "self.value", "self.signal_name"]
    for k in c.kept then
      append_list(keep, "self." + k)
    end
    for w in c.names then
      append_list(keep, "self." + w)
    end
    vis_open(c, 0, "fn keep_all(self) then")
    vis_line(c, 0, "return [" + join(keep, ", ") + "]")
    vis_close(c, 0)
    vis_open(c, 0, "fn bring_back(self, list) then")
    for i in range(0, len_of(keep)) then
      vis_line(c, 0, keep[i] + " = list[" + to_string(i) + "]")
    end
    vis_close(c, 0)
  end
  # the head: variables with their notes for the Inspector
  var out = ["# " + [vis_plain(v.about), "Made with Visual Scripting."][v.about == ""], "# @icon visual", "# Written by the engine from " + v.name + ".visual. Change the blocks there, changes here are lost.", "class Visual_" + v.name]
  for a in v.vars then
    append_list(out, "  " + vis_declare(a))
  end
  for w in c.names then
    append_list(out, "  var " + w + " = null")
  end
  for w in ["other = null", "value = null", "signal_name = \"\"  # (hidden)", "result = null", "halt = 0  # (hidden)", "waiting = []", "todo = []"] then
    append_list(out, "  var " + w)
  end
  for f in c.fields then
    append_list(out, "  var " + f[0] + " = " + f[1] + ["", "  # (hidden)"][f[1] == "0"])
  end
  for l in c.lines then
    if l != "!waiting" then
      append_list(out, l)
    elif len_of(c.waits) > 0 then
      append_list(out, "    if len_of(self.waiting) > 0 then")
      append_list(out, "      self.go_on(self, me, dt)")
      append_list(out, "    end")
    end
  end
  append_list(out, "end")
  return [join(out, "\n") + "\n", c.notes]
end
fn vis_declare(a) then           # one variable of the class
  var first = a[2]
  var note = a[3]
  var kind = a[1]
  if kind == "number" or kind == "slider" then
    if not is_number(first) then
      first = "0"
    end
    if kind == "slider" then
      note = note + " (0 to " + num(clamp(to_float(first) * 4, 1, 1000000)) + ")"
      if find_in(a[3], " to ") > 0 then
        note = a[3]
      end
    end
  elif kind == "bool" then
    first = ["false", "true"][first == "true"]
  elif kind == "list" then
    if cut(first, 0, 1) != "[" then
      first = "[" + first + "]"
    end
    return "var " + a[0] + " = " + first
  elif kind == "color" or kind == "vector" then
    var p = split_string(first, ",")
    if len_of(p) != 3 then
      p = ["1", "1", "1"]
    end
    first = "[" + join(vis_trimmed(p), ", ") + "]"
    if kind == "color" then
      note = note + " (color)"
    end
  else
    first = "\"" + join(split_string(first, "\""), "'") + "\""
    if kind != "words" then
      note = note + " (" + kind + ")"
    end
  end
  return trim("var " + a[0] + " = " + first + "   # " + trim(note))
end

# ---- keeping the scripts up to date ----
var visual_shelf = []            # [path, text, notes]: what is translated already
fn make_visual(project, path) then   # returns the path of the script
  var name = split_string(path, "/")
  name = name[len_of(name) - 1]
  name = cut(name, 0, len_of(name) - 7)
  var target = project + "/.visual/" + name + ".arc"
  var text = read_text(path)
  var left = []
  for s in visual_shelf then
    if s[0] == path then
      if s[1] == text and exists(target) then
        return target
      end
    else
      append_list(left, s)
    end
  end
  var made = visual_code(visual_from(name, text))
  call(libc, "mkdir", [I, S, I], [project + "/.visual", 493])
  write_text(target, made[0])
  append_list(left, [path, text, made[1]])
  visual_shelf = left
  return target
end
fn visual_notes(path) then
  for s in visual_shelf then
    if s[0] == path then
      return s[2]
    end
  end
  return []
end
# "...   #@12" -> 12, or 0
fn block_of_line(code, line) then
  var rows = split_string(code, "\n")
  if line < 1 or line > len_of(rows) then
    return 0
  end
  var p = split_string(rows[line - 1], "#@")
  if len_of(p) < 2 then
    return 0
  end
  var id = trim(p[len_of(p) - 1])
  if vis_whole(id) then
    return to_int(id)
  end
  return 0
end
