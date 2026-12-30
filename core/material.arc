# Materials made of blocks in the Shader panel: files with the ending .mat. Only used through render.arc, which imports this file.
# Every block stands for a little GLSL (shaders/graph.txt). All materials a game uses are put into one copy of the scene
# shader, and into one of the shadow shader when they move corners or have holes. Without such a material the usual
# shaders stay as they are. Numbers and colours in the fields are not part of the shader: they are sent to it, so
# changing one is free.

class GraphBlock                 # has the same form as Block in visual.arc, the panel shows both
  var id = ""
  var title = ""
  var kind = "value"
  var ins = []                   # [kind, label, usual, options]
  var outs = []                  # [kind, label, GLSL]
  var ways = []
  var code = ""                  # what is worked out first
  var help = ""
  var group = ""
  var color = ""
end
class Material
  var name = ""                  # "Lava.mat"
  var text = null
  var nodes = []                 # [number, type, what is written in the fields]
  var wires = []                 # [from, output, to, input]
  var error = ""                 # what is wrong, and which block
  var error_at = 0
  var error_field = -1
  var look = 20                  # its number in the shader
  var alone = false              # only for small pictures, not for things in a scene
  var vals = []                  # the numbers that are sent, four belong together
  var pics = []                  # names of pictures
  var props = []                 # [name, kind, place in vals or pics, usual, from, to]
  var chance = -1                # where the number of the object goes, for Random per Object
  var sheer = false              # one can see through it
  var cuts = false               # it has holes
  var parts = ["", "", "", ""]   # GLSL: surface, bump, opacity, move
  var bump = ""                  # GLSL for how high the bumps are
  var bent = false               # it has a direction of its own
  var flat = false               # no light falls on it
  var lists = [0, 0]             # commands that send the numbers, for the scene and the shadow shader
  var turn = 0                   # counts its changes
  var small = null               # the shader of its small picture: [program, places of uG, uEye, uTime]
end
var GRAPH_ROOM = 96              # so many groups of four numbers can a material have
var GRAPH_PICS = 4
var graph_blocks = []
var graph_groups = []            # [title, colour, help]
var graph_list = []              # every material that was used so far
var graph_dirty = false          # the shaders have to be made again
var graph_stale = []             # materials whose numbers changed
var graph_now = -1               # whose numbers the card has at the moment
var graph_prog = 0               # and in which program
var graph_note = ""              # what went wrong, for the Console
var graph_next = null            # shaders the driver is still working on: [scene, shadow]
var GRAPH_WAIT = true            # a game waits for them once, at its start. The editor goes on meanwhile
var graph_hold = false           # the editor shows no scene, so it can wait
var graph_since = 0.0            # when something changed last: the driver needs a second or two for them, so the editor lets you finish first
var graph_all = false            # all materials of the project have been read
var graph_plain = null           # the usual two programs
var graph_places = [[], []]      # where the groups of numbers are in the two programs
var graph_shadow_u = [0, 0, 0]
var graph_white = 0
var uniform4f_f = glf("glUniform4f")
var SIG_IFFFF = [V, I, F, F, F, F]

fn graph_block(id) then
  if len_of(graph_blocks) == 0 then
    load_graph_blocks()
  end
  for b in graph_blocks then
    if b.id == id then
      return b
    end
  end
  return null
end
fn graph_split(words) then       # "any:A=0, 1" -> [kind, label, rest]
  var at = find_in(words, ":")
  var rest = cut(words, at + 1, len_of(words))
  var eq = find_in(rest, "=")
  return [trim(cut(words, 0, at)), cut(rest, 0, eq), trim(cut(rest, eq + 1, len_of(rest)))]
end
fn graph_columns(line) then
  var out = []
  for w in split_string(line, "|") then
    append_list(out, trim(w))
  end
  return out
end
fn load_graph_blocks() then
  var group = null
  for line in split_string(read_text(ROOT + "/shaders/graph.txt"), "\n") then
    if cut(line, 0, 3) == "== " then
      group = graph_columns(cut(line, 3, len_of(line)))
      append_list(graph_groups, group)
    elif line != "" and cut(line, 0, 1) != "#" then
      var p = graph_columns(line)
      var b = GraphBlock()
      b.id = p[0]
      b.title = p[1]
      b.ins = []
      b.outs = []
      b.ways = []
      if p[2] != "" then
        for w in split_string(p[2], "; ") then
          var i = graph_split(w)
          var options = []
          if cut(i[0], 0, 5) == "bare " then
            options = split_string(cut(i[0], 5, len_of(i[0])), ",")
            i[0] = "bare"
          end
          append_list(b.ins, [i[0], i[1], i[2], options])
        end
      end
      if p[3] != "" then
        for w in split_string(p[3], "; ") then
          append_list(b.outs, graph_split(w))
        end
      end
      b.code = p[4]
      b.help = p[5]
      b.group = group[0]
      b.color = group[1]
      append_list(graph_blocks, b)
    end
  end
end

# ---- from the file to GLSL ----
fn read_graph(m, text) then
  m.nodes = []
  m.wires = []
  for line in split_string(join(split_string(text, "\r"), ""), "\n") then
    var p = split_string(line, "\t")
    if p[0] == "node" and len_of(p) > 4 then
      if whole_number(p[1]) then
        var vals = []
        for i in range(5, len_of(p)) then
          append_list(vals, p[i])
        end
        append_list(m.nodes, [to_int(p[1]), join(split_string(p[2], "mat:"), ""), vals])
      end
    elif p[0] == "wire" and len_of(p) == 5 then
      if whole_number(p[1]) and whole_number(p[2]) and whole_number(p[3]) and whole_number(p[4]) then
        append_list(m.wires, [to_int(p[1]), to_int(p[2]), to_int(p[3]), to_int(p[4])])
      end
    end
  end
end
fn graph_node(m, id) then
  for n in m.nodes then
    if n[0] == id then
      return n
    end
  end
  return null
end
fn graph_wire(m, id, i) then
  for w in m.wires then
    if w[2] == id and w[3] == i then
      var from = graph_node(m, w[0])
      if from != null then
        var b = graph_block(from[1])
        if b != null then
          if w[1] < len_of(b.outs) then
            return w
          end
        end
      end
    end
  end
  return null
end
fn graph_field(n, b, i) then     # what is written there
  if i < len_of(n[2]) then
    return trim(n[2][i])
  end
  return b.ins[i][2]
end
fn graph_numbers(words, many) then       # "1, 0.5" -> three numbers, or one
  var p = split_string(words, ",")
  var out = []
  for i in range(0, many) then
    if i < len_of(p) then
      append_list(out, to_float(trim(p[i])))
    elif len_of(p) == 1 then
      append_list(out, out[0])
    else
      append_list(out, 0.0)
    end
  end
  return out
end
class GraphMaker                 # what is known while one material is translated
  var m = null
  var out = []                   # lines of GLSL
  var done = []                  # blocks that are in it already
  var way = []                   # blocks that are being worked out: one of them again means a circle
  var places = []                # [block, input, place in vals]
  var wide = []                  # [block, is it a vector]
  var named = []                 # properties that were found
end
fn graph_fail(c, id, words) then
  if c.m.error == "" then
    c.m.error = words
    c.m.error_at = id
  end
  return "0.0"
end
fn graph_is_wide(c, n, b) then   # blocks for any value: one vector among the inputs makes all of it vectors
  for w in c.wide then
    if w[0] == n[0] then
      return w[1]
    end
  end
  var out = false
  if contains(c.way, n[0]) then
    return false
  end
  append_list(c.way, n[0])
  for i in range(0, len_of(b.ins)) then
    if b.ins[i][0] == "any" and not out then
      var w = graph_wire(c.m, n[0], i)
      if w != null then
        var from = graph_node(c.m, w[0])
        out = graph_out_wide(c, from, graph_block(from[1]), w[1])
      else
        out = find_in(graph_field(n, b, i), ",") >= 0
      end
    end
  end
  c.way = without(c.way, n[0])
  append_list(c.wide, [n[0], out])
  return out
end
fn graph_out_wide(c, n, b, i) then
  var kind = b.outs[i][0]
  if kind == "any" then
    return graph_is_wide(c, n, b)
  end
  return kind != "number"
end
fn graph_place(c, n, i, numbers) then    # room for a number or three, returns how the shader calls it
  var m = c.m
  var at = -1
  for p in c.places then
    if p[0] == n and p[1] == i then
      at = p[2]
    end
  end
  if at < 0 then
    if len_of(numbers) == 3 then         # three have to be in the same group of four
      while len_of(m.vals) - to_int(len_of(m.vals) / 4) * 4 > 1 then
        append_list(m.vals, 0.0)
      end
    end
    at = len_of(m.vals)
    append_list(c.places, [n, i, at])
    for v in numbers then
      append_list(m.vals, v)
    end
  end
  var in_it = at - to_int(at / 4) * 4
  return "uG[" + to_string(to_int(at / 4)) + "]." + [["x", "y", "z", "w"][in_it], ["xyz", "yzw", "", ""][in_it]][len_of(numbers) == 3]
end
fn graph_picture(c, name) then
  for i in range(0, len_of(c.m.pics)) then
    if c.m.pics[i] == name then
      return i
    end
  end
  append_list(c.m.pics, name)
  return len_of(c.m.pics) - 1
end
fn graph_in(c, n, b, i, wide) then       # GLSL for one input. wide: a vector is wanted
  var w = graph_wire(c.m, n[0], i)
  if w != null then
    var from = graph_node(c.m, w[0])
    graph_emit(c, from)
    var word = "n" + to_string(w[0]) + "_" + to_string(w[1])
    var has = graph_out_wide(c, from, graph_block(from[1]), w[1])
    if has and not wide then
      return "dot(" + word + ", vec3(1.0 / 3.0))"
    elif wide and not has then
      return "vec3(" + word + ")"
    end
    return word
  end
  var words = graph_field(n, b, i)
  if b.ins[i][0] == "place" then
    var at = index_in(["uv", "object", "world", "side"], words)
    if at >= 0 then
      return ["gUv", "gLocal", "gWorld", "gOnSide(gLocal)"][at]
    end
  end
  return graph_place(c, n[0], i, graph_numbers(words, [1, 3][wide]))
end
fn graph_emit(c, n) then         # writes the lines for a block and for everything it needs
  if contains(c.done, n[0]) then
    return 0
  end
  if contains(c.way, n[0]) then
    graph_fail(c, n[0], "The lines go round in a circle here.")
    return 0
  end
  var b = graph_block(n[1])
  if b == null then
    graph_fail(c, n[0], "There is no block called " + n[1] + " any more.")
    return 0
  end
  var wide = graph_is_wide(c, n, b)
  append_list(c.way, n[0])
  var ins = []
  for i in range(0, len_of(b.ins)) then
    var kind = b.ins[i][0]
    if kind == "picture" then
      var k = graph_picture(c, [graph_field(n, b, i), "=" + graph_field(n, b, 0)][n[1] == "prop_picture"])       # a property has a place of its own
      append_list(ins, "uGp" + to_string(clamp(k, 0, GRAPH_PICS - 1)))
      if k >= GRAPH_PICS then
        graph_fail(c, n[0], "A material can use " + to_string(GRAPH_PICS) + " different pictures, this is one more.")
      end
    elif kind == "text" or kind == "bare" then
      append_list(ins, graph_field(n, b, i))
    else
      append_list(ins, graph_in(c, n, b, i, kind == "color" or kind == "vector" or kind == "place" or (kind == "any" and wide)))
    end
  end
  c.way = without(c.way, n[0])
  append_list(c.done, n[0])
  graph_property(c, n, b)
  var own = "k" + to_string(n[0])
  var type = ["float", "vec3"][wide]
  if b.code == "formula" then
    append_list(c.out, type + " " + own + "; { " + type + " a = " + ins[1] + ", b = " + ins[2] + "; float c = " + ins[3] + ";\n#line " + to_string(n[0] * 10) + "\n" + own + " = " + type + "(" + ins[0] + ");\n#line 1\n}")
  elif b.code != "" then
    append_list(c.out, graph_fill(b.code, ins, own, type))
  end
  for i in range(0, len_of(b.outs)) then
    var code = b.outs[i][2]
    if find_in(code, "#random") >= 0 then
      code = join(split_string(code, "#random"), graph_place(c, 0, 0, [0.5]))
      for p in c.places then
        if p[0] == 0 then
          c.m.chance = p[2]
        end
      end
    end
    append_list(c.out, ["float", "vec3"][graph_out_wide(c, n, b, i)] + " n" + to_string(n[0]) + "_" + to_string(i) + " = " + graph_fill(code, ins, own, type) + ";")
  end
end
fn graph_fill(code, ins, own, type) then
  var out = join(split_string(join(split_string(code, "@"), own), "%"), type)
  for i in range(0, len_of(ins)) then
    out = join(split_string(out, "$" + to_string(i + 1)), ins[i])
  end
  return out
end
fn graph_property(c, n, b) then
  var kind = index_in(["prop_number", "prop_color", "prop_picture"], n[1])
  if kind < 0 or contains(c.named, n[0]) then
    return 0
  end
  append_list(c.named, n[0])
  var name = graph_field(n, b, 0)
  for p in c.m.props then
    if p[0] == name then
      graph_fail(c, n[0], "Two properties are called " + name + ".")
      return 0
    end
  end
  if name == "" then
    graph_fail(c, n[0], "This property needs a name.")
  end
  for sign in ["=", "&", "?"] then
    if find_in(name, sign) >= 0 then
      graph_fail(c, n[0], "The name of a property cannot have a " + sign + " in it.")
    end
  end
  if kind == 2 then
    append_list(c.m.props, [name, "picture", graph_picture(c, "=" + name), graph_field(n, b, 1), 0, 0])
  else
    var at = 0
    for p in c.places then
      if p[0] == n[0] and p[1] == 1 then
        at = p[2]
      end
    end
    if kind == 0 then
      append_list(c.m.props, [name, "number", at, graph_field(n, b, 1), to_float(graph_field(n, b, 2)), to_float(graph_field(n, b, 3))])
    else
      append_list(c.m.props, [name, "color", at, graph_field(n, b, 1), 0, 0])
    end
  end
end
# One stage of the material: the blocks that lead to these inputs, then the ending.
fn graph_part(c, n, b, wanted, ending) then
  c.out = []
  c.done = []
  c.way = []
  var ins = []
  for w in wanted then
    append_list(ins, graph_in(c, n, b, w, contains(["color", "vector"], b.ins[w][0])))
  end
  append_list(c.out, graph_fill(ending, ins, "", ""))
  return join(c.out, "\n") + "\n"
end
fn compile_graph(m, text) then           # fills the Material. Its error says what is wrong
  var before = join(m.parts, "|") + m.bump + to_string(m.sheer) + to_string(m.cuts) + to_string(m.flat) + to_string(m.bent) + m.error
  m.text = text
  read_graph(m, text)
  m.error = ""
  m.error_at = 0
  m.vals = []
  m.pics = []
  m.props = []
  m.chance = -1
  m.parts = ["", "", "", ""]
  m.bump = ""
  var out = null
  for n in m.nodes then
    if n[1] == "output" then
      out = n
    end
  end
  if out == null then
    m.error = "It has no block Material."
  else
    var c = GraphMaker()
    c.m = m
    var b = graph_block("output")
    # 0 color 1 glow 2 power 3 rough 4 metal 5 bump 6 bump power 7 normal 8 opacity 9 move 10 where thin 11 light
    var holes = graph_wire(m, out[0], 8) != null or to_float(graph_field(out, b, 8)) < 1
    m.sheer = holes and graph_field(out, b, 10) == "see-through"
    m.cuts = holes and not m.sheer
    m.flat = graph_field(out, b, 11) == "not lit"
    m.bent = graph_wire(m, out[0], 7) != null
    m.parts[0] = graph_part(c, out, b, [0, 1, 2, 3, 4], "color = $1; glow = pow(max($2, 0.0), vec3(2.2)) * $3; rough = clamp($4, 0.03, 1.0); metal = clamp($5, 0.0, 1.0);")
    if m.bent then
      m.parts[0] = m.parts[0] + "{\n" + graph_part(c, out, b, [7], "N = gNormalize($1);") + "}\n"
    end
    if graph_wire(m, out[0], 5) != null then
      m.parts[1] = graph_part(c, out, b, [5], "return $1;")
      m.bump = graph_in(c, out, b, 6, false)
      if graph_wire(m, out[0], 6) != null then                 # shortcut: the strength of bumps is the same everywhere, put a Multiply before Bump instead
        graph_fail(c, out[0], "Bump Power cannot come through a line. Multiply Bump by it instead.")
      end
    end
    if holes then
      m.parts[2] = graph_part(c, out, b, [8], "return $1;")
    end
    if graph_wire(m, out[0], 9) != null then
      m.parts[3] = graph_part(c, out, b, [9], "return $1;")
    end
    while len_of(m.vals) - to_int(len_of(m.vals) / 4) * 4 != 0 then
      append_list(m.vals, 0.0)
    end
    if len_of(m.vals) > GRAPH_ROOM * 4 then
      graph_fail(c, out[0], "There are too many blocks with numbers in one material.")
    end
    if m.error == "" and find_in(join(m.parts, ""), "#line") >= 0 then
      graph_try(m)
    end
  end
  m.turn = m.turn + 1
  graph_now = -1
  if before != join(m.parts, "|") + m.bump + to_string(m.sheer) + to_string(m.cuts) + to_string(m.flat) + to_string(m.bent) + m.error then
    if not m.alone then
      graph_dirty = true
      graph_since = perf_counter()
    end
    if m.small != null then
      gl_i("glDeleteProgram", m.small[0])
      m.small = null
    end
    for t in things then                 # they may have to be drawn in another way now
      if find_in(t.look, m.name) == 0 then
        t.look_was = ""
        crowd_stale = true
      end
    end
  elif not graph_dirty and not m.alone then
    append_list(graph_stale, m)
  end
end
# A formula somebody wrote is tried alone first, so that a mistake in it breaks nothing else.
fn graph_try(m) then
  var words = ""
  try
    var sh = compile_text(35632, "#version 130\n" + graph_head(true) + "vec3 uSunDir = vec3(0.0, 1.0, 0.0); float uSun = 1.0; uniform vec3 uEye; uniform float uTime; float gInSun() { return 1.0; }\n" + graph_shared() + graph_functions(m) + "void main() { gl_FragColor = vec4(1.0); }\n", m.name)
    gl_i("glDeleteShader", sh)
  catch p then
    words = "" + p
  end
  if words != "" then
    m.error = "Own Formula: the graphics card does not understand it."
    m.error_at = 0
    for l in split_string(words, "\n") then             # "0:7(12): error: ..." or "0(7) : error ...": the line is ten times the number of the block, or one more
      if find_in(l, "error") >= 0 and m.error_at == 0 then
        var at = find_in(l, "0:")
        var mark = "("
        if at < 0 then
          at = find_in(l, "0(")
          mark = ")"
        end
        var rest = cut(l, at + 2, len_of(l))
        var number = trim(split_string(split_string(rest, mark)[0], ":")[0])
        if whole_number(number) then
          m.error_at = to_int(to_int(number) / 10)
        end
        var why = cut(l, find_in(l, "error") + 5, len_of(l))
        if find_in(why, ":") < 8 then                    # behind the number some cards write
          why = cut(why, find_in(why, ":") + 1, len_of(why))
        end
        m.error = "Own Formula: " + trim(why)
      end
    end
  end
end

# ---- the two shaders with all materials in them ----
fn graph_head(pixels) then
  var out = "uniform vec4 uG[" + to_string(GRAPH_ROOM) + "];\n"
  for i in range(0, GRAPH_PICS) then
    out = out + "uniform sampler2D uGp" + to_string(i) + ";\n"
  end
  if pixels then
    return out + "#define gAA(x) fwidth(x)\n#define gTex(s, uv) texture2D(s, uv)\nin vec3 gAt, gSize;\n"
  end
  return out + "#define gAA(x) ((x) * 0.0 + 0.001)\n#define gTex(s, uv) texture2DLod(s, uv, 0.0)\nout vec3 gAt, gSize;\n"
end
fn graph_shared() then
  return read_text(ROOT + "/shaders/graph.glsl") + "vec3 gBent(sampler2D s, vec2 uv, float k) {\n#ifdef GRAPH_PIXELS\n  vec3 a = dFdx(gWorld), b = dFdy(gWorld), b2 = cross(b, gN), a2 = cross(gN, a); vec2 u = dFdx(uv), v = dFdy(uv);\n  vec3 T = b2 * u.x + a2 * v.x, B = b2 * u.y + a2 * v.y; float big = max(dot(T, T), dot(B, B)); vec3 t = gTex(s, uv).rgb * 2.0 - 1.0; t.xy *= k;\n  if (big > 0.0) { float i = inversesqrt(big); return normalize(T * i * t.x - B * i * t.y + gN * max(t.z, 0.2)); }\n#endif\n  return gN;\n}\n"
end
fn graph_functions(m) then
  var n = to_string(m.look)
  var out = "void gSurface" + n + "(out vec3 color, out vec3 glow, out float rough, out float metal, inout vec3 N) {\n" + m.parts[0] + "}\n"
  if m.parts[1] != "" then
    out = out + "float gBump" + n + "() {\n" + m.parts[1] + "}\n"
  end
  if m.parts[2] != "" then
    out = out + "float gOpen" + n + "() {\n" + m.parts[2] + "}\n"
  end
  return out
end
fn graph_mover(m) then
  return "vec3 gMove" + to_string(m.look) + "() {\n" + m.parts[3] + "}\n"
end
fn good_graphs() then
  var out = []
  for m in graph_list then
    if m.error == "" and m.text != null then
      append_list(out, m)
    end
  end
  return out
end
var GRAPH_BEGIN = "gWorld = vPos; gLocal = vLocal; gUv = vec3(uPics > 0.5 ? vUv : gFlat(vLocal / max(gSize, vec3(0.0001)), vFlat) + 0.5, 0.0);"
fn graph_pixels(list) then       # [functions, surface]
  var code = "#define GRAPH_PIXELS\n" + graph_head(true) + graph_shared() + "float gInSun() { return uSun > 0.0 ? sunOpen(vPos, dot(gN, uSunDir)) * max(dot(gN, uSunDir), 0.0) : 0.0; }\n"
  code = code + "vec3 gRaise(vec3 N, vec3 d1, vec3 d2, float h, float h1, float h2, float k) { vec3 r1 = cross(d2, N), r2 = cross(N, d1); float det = dot(d1, r1);\n  return normalize(abs(det) * N - k * 0.05 * sign(det) * ((h1 - h) * r1 + (h2 - h) * r2) + N * 1e-12); }\n"
  var surface = "vec3 gShine = vec3(0.0); float gUnlit = 0.0;\n  if (look >= 20 && look < 90) {\n    " + GRAPH_BEGIN + " gN = N; gV = V; gBase = pow(max(col, 0.0), vec3(1.0 / 2.2)); gEmit = vMat.x; vec3 gc = gBase; float gr = 0.6, gm = 0.0;\n    vec3 w1 = dFdx(vPos), w2 = dFdy(vPos), l1 = dFdx(vLocal), l2 = dFdy(vLocal), t1 = dFdx(gUv), t2 = dFdy(gUv);\n"
  for m in list then
    var n = to_string(m.look)
    code = code + graph_functions(m)
    surface = surface + "    if (look == " + n + ") {\n"
    if m.cuts then
      surface = surface + "      if (gOpen" + n + "() < 0.5) discard;\n"
    elif m.sheer then
      surface = surface + "      clear = clamp(gOpen" + n + "(), 0.0, 1.0);\n"
    end
    surface = surface + "      gSurface" + n + "(gc, gShine, gr, gm, N);\n"
    if m.parts[1] != "" then
      surface = surface + "      float h = gBump" + n + "(); vec3 w = gWorld, l = gLocal, u = gUv; gWorld = w + w1; gLocal = l + l1; gUv = u + t1; float h1 = gBump" + n + "(); gWorld = w + w2; gLocal = l + l2; gUv = u + t2; float h2 = gBump" + n + "();\n      N = gRaise(N, w1, w2, h, h1, h2, " + m.bump + ");\n"
    end
    if m.flat then
      surface = surface + "      gUnlit = 1.0;\n"
    end
    surface = surface + "    }\n"
  end
  return [code, surface + "    col = pow(max(gc, 0.0), vec3(2.2)); gloss = exp2(1.0 + 8.5 * (1.0 - gr)); spec = mix(0.05, 0.9, gm) * (gloss + 6.0) / 30.0; metal = gm;\n  }\n"]
end
fn graph_corners(list, head) then        # functions for the corners, and one that chooses among them
  var code = graph_head(false) + head + "float gInSun() { return 1.0; }\n" + graph_shared()
  var choose = "vec3 gMove(int look) {\n"
  for m in list then
    if m.parts[3] != "" then
      code = code + graph_mover(m)
      choose = choose + "  if (look == " + to_string(m.look) + ") return gMove" + to_string(m.look) + "();\n"
    end
  end
  return code + choose + "  return vec3(0.0);\n}\n"
end
# Moves the corner at v. The surface is tilted along: two places right beside it are moved too.
var GRAPH_CORNER = "  gAt = oPlace[3].xyz; int look = int(oLook.y + 0.5);\n  if (uLand < 0.5 && look >= 20 && look < 90) {\n    CORNER gN = normalize(oTurn * n); gV = normalize(uEye - vPos); gBase = oTint; gEmit = oLook.x; BEGIN\n    vec3 at = gMove(look);\n"
var GRAPH_TILT = "    if (dot(at, at) > 0.0) {\n      vec3 w = gWorld, l = gLocal, a = normalize(cross(gN, abs(gN.y) < 0.9 ? vec3(0.0, 1.0, 0.0) : vec3(1.0, 0.0, 0.0))), b = cross(gN, a); mat3 back = mat3(normalize(oPlace[0].xyz), normalize(oPlace[1].xyz), normalize(oPlace[2].xyz)); const float e = 0.02;\n      gWorld = w + a * e; gLocal = l + a * e * back; vec3 p1 = a * e + gMove(look) - at; gWorld = w + b * e; gLocal = l + b * e * back; vec3 p2 = b * e + gMove(look) - at;\n      vec3 t = cross(p1, p2); if (dot(t, t) > 0.0) vNormal = normalize(t) * sign(dot(t, gN) + 1e-9);\n      v.xyz += at; vPos = v.xyz;\n    }\n  }\n"
fn graph_text(path, code, place) then
  var out = read_text(ROOT + "/shaders/" + path)
  out = shader_parts(out)
  return join(split_string(join(split_string(out, "//GRAPH_CODE"), code), "//GRAPH_PLACE"), place)
end
fn graph_ready() then            # before a picture: makes the shaders again when that is needed
  if graph_hold then
    return 0
  end
  if graph_dirty and (GRAPH_WAIT or perf_counter() - graph_since > 1.2) then
    graph_dirty = false
    graph_stale = []
    graph_build(good_graphs())
  end
  if graph_next != null then
    if GRAPH_WAIT or (graph_is_done(graph_next[0]) and graph_is_done(graph_next[1])) then
      graph_swap()
    end
  end
  if len_of(graph_stale) > 0 and graph_next == null then
    for m in graph_stale then
      graph_lists(m)
    end
    graph_stale = []
  end
end
fn graph_is_done(prog) then      # drivers that work in the background say so, the others are finished at once
  put_int(size_buf, 1)
  call(gl, "glGetProgramiv", [V, I, I, P], [prog, 37297, size_buf])
  call(gl, "glGetError", [I], [])
  return int_at(size_buf) != 0
end
fn graph_build(list) then
  if graph_plain == null then
    graph_plain = [scene_prog, shadow_prog]
    for e in ["ARB", "KHR"] then         # lets the driver work on shaders while the editor goes on
      if call(sdl, "SDL_GL_ExtensionSupported", [I, S], ["GL_" + e + "_parallel_shader_compile"]) then
        c_run(call(sdl, "SDL_GL_GetProcAddress", [P, S], ["glMaxShaderCompilerThreads" + e]), [V, I], [4])
      end
    end
  end
  if graph_next != null then     # something newer has come
    graph_drop(graph_next)
  end
  graph_next = copy_list(graph_plain)
  if len_of(list) > 0 then
    try
      graph_next = graph_make(list)
    catch p then
      graph_note = "" + p
      print("The materials made of blocks could not be used: " + graph_note)
    end
  end
end
fn graph_drop(progs) then
  for p in progs then
    if not contains(graph_plain, p) then
      gl_i("glDeleteProgram", p)
    end
  end
end
fn graph_swap() then             # from now on the new shaders draw everything
  var old = [scene_prog, shadow_prog]
  var new = graph_next
  graph_next = null
  graph_note = ""
  for p in new then
    call(gl, "glGetProgramiv", [V, I, I, P], [p, 35714, size_buf])
    if int_at(size_buf) == 0 then
      var log = alloc(4096)
      call(gl, "glGetProgramInfoLog", [V, I, I, P, P], [p, 4095, null, log])
      graph_note = string_at(log)
      call(libc, "free", [V, P], [log])
    end
  end
  if graph_note != "" then       # shortcut: then none of them is shown. Too many materials for a weak card, for example
    print("The materials made of blocks could not be used: " + graph_note)
    graph_drop(new)
    new = graph_plain
  end
  scene_prog = new[0]
  shadow_prog = new[1]
  graph_drop(old)
  land_uniforms = []             # its places belong to the old programs
  scene_places()
  light_sent = send_settings(scene_prog, LIGHT_NAMES)
  if shadow_prog != graph_plain[1] then
    use_program(shadow_prog)
    graph_samplers(shadow_prog)
  end
  graph_shadow_u = [uniform(shadow_prog, "uTime"), uniform(shadow_prog, "uEye"), uniform(shadow_prog, "uPics")]
  use_program(scene_prog)
  if scene_prog != graph_plain[0] then
    graph_samplers(scene_prog)
  end
  graph_places = [[], []]
  for i in range(0, GRAPH_ROOM) then
    append_list(graph_places[0], uniform(scene_prog, "uG[" + to_string(i) + "]"))
    append_list(graph_places[1], uniform(shadow_prog, "uG[" + to_string(i) + "]"))
  end
  for m in good_graphs() then
    graph_lists(m)
  end
  graph_stale = []
  graph_now = -1
  gi_live = null                 # their commands speak of the old programs
  if gi_bake != null then
    gi_bake.list = compile_scenery(scenery_list(), gi_bake.list)
  end
end
fn graph_samplers(prog) then     # shortcut: 19 to 22 need a card that reads more than 16 pictures at once, all since 2010 do
  for i in range(0, GRAPH_PICS) then
    gl_ii("glUniform1i", uniform(prog, "uGp" + to_string(i)), 19 + i)
  end
end
fn graph_corner() then
  return join(split_string(GRAPH_CORNER, "BEGIN"), join(split_string(GRAPH_BEGIN, "vFlat"), "gl_Normal"))
end
fn graph_scene_vert(list) then
  var place = join(split_string(graph_corner(), "CORNER"), "") + GRAPH_TILT
  return graph_text("scene.vert", graph_corners(list, "uniform float uTime, uPics; uniform vec3 uEye, uSunDir; uniform float uSun;\n"), "gSize = size;\n" + place)
end
fn graph_make(list) then         # two programs. The driver may go on with them in the background
  var out = copy_list(graph_plain)
  var moves = false
  var cuts = false
  for m in list then
    moves = moves or m.parts[3] != ""
    cuts = cuts or m.cuts
  end
  var parts = graph_pixels(list)
  var text = graph_text("scene.frag", parts[0], "")
  text = join(split_string(text, "//GRAPH_SURFACE"), parts[1])
  var holes = ""                 # these have to be worked out before one knows what is cut out of them
  for m in list then
    if m.cuts or m.sheer then
      holes = holes + " && look != " + to_string(m.look)
    end
  end
  text = join(split_string(text, "/*GRAPH_HOLES*/"), holes)
  text = join(split_string(text, "/*GRAPH_BOUNCE*/"), " + gShine * 3.0 * glow_times * bounce_glow")
  text = join(split_string(text, "//GRAPH_GLOW"), "c += gShine * glow_times; if (gUnlit > 0.5) c = col + gShine * glow_times;")
  out[0] = link_later(compile_text(35633, graph_scene_vert(list), "scene.vert"), compile_text(35632, text, "scene.frag"))
  if moves or cuts then
    var varied = "vec3 vLocal, vFlat; vec2 vUv;"
    var body = "gSize = vec3(length(oPlace[0].xyz), length(oPlace[1].xyz), length(oPlace[2].xyz)); vLocal = place.xyz * gSize; vUv = gl_MultiTexCoord1.xy; vFlat = gl_Normal; if (uFig < 0.5) n = gl_Normal; gLook = oLook; vWorld = rel + uCenter; vTurned = oTurn * n; vTint = oTint;\n" + join(split_string(graph_corner(), "CORNER"), "vec3 vPos = rel + uCenter;") + "    rel += at;\n  }\n"
    var vert = graph_text("shadow.vert", graph_corners(list, "uniform float uTime, uPics, uSun; uniform vec3 uEye; out vec3 vLocal, vFlat, vWorld, vTurned, vTint; out vec2 vUv; flat out vec2 gLook;\n"), body)
    text = "#version 130\n#define GRAPH_PIXELS\n" + graph_head(true) + "uniform sampler2D uCutPic; uniform float uCut; in vec2 vCut; uniform float uTime, uPics, uSun; uniform vec3 uEye, uSunDir; in vec3 vLocal, vFlat, vWorld, vTurned, vTint; in vec2 vUv; flat in vec2 gLook; float gInSun() { return 1.0; }\n" + graph_shared()
    var choose = ""
    for m in list then
      if m.cuts then
        text = text + "float gOpen" + to_string(m.look) + "() {\n" + m.parts[2] + "}\n"
        choose = choose + "  if (look == " + to_string(m.look) + ") { if (gOpen" + to_string(m.look) + "() < 0.5) discard; }\n"
      end
    end
    text = text + "void main() {\n  if (uCut > 0.0) if (texture2D(uCutPic, vCut).a < uCut) discard;\n  int look = int(gLook.y + 0.5); if (look < 20 || look >= 90) return;\n  vec3 vPos = vWorld; " + GRAPH_BEGIN + " gN = normalize(vTurned); gV = normalize(uEye - vPos); gBase = vTint; gEmit = gLook.x;\n" + choose + "}\n"
    out[1] = link_later(compile_text(35633, vert, "shadow.vert"), compile_text(35632, text, "shadow.frag"))
  end
  return out
end
fn graph_shadows(cam) then       # what moves with the time throws a shadow that moves
  if graph_plain != null then
    if shadow_prog != graph_plain[1] then
      set1(graph_shadow_u[0], scene_time)
      set3(graph_shadow_u[1], cam.x, cam.y, cam.z)
    end
  end
end
fn graph_textures(m) then
  var pics = []
  for name in m.pics then
    var path = ""
    if cut(name, 0, 1) == "=" then
      for p in m.props then
        if "=" + p[0] == name then
          name = p[3]
        end
      end
    end
    append_list(pics, graph_texture(name))
  end
  return pics
end
fn graph_lists(m) then           # one command per program that sends all numbers and pictures of a material
  if m.error != "" then
    return 0
  end
  for i in [0, 1] then
    if m.lists[i] == 0 then
      m.lists[i] = next_list
      next_list = next_list + 1
    end
  end
  var pics = graph_textures(m)
  for i in [0, 1] then
    use_program([scene_prog, shadow_prog][i])
    gl_ii("glNewList", m.lists[i], 4864)
    for k in range(0, to_int(len_of(m.vals) / 4)) then
      if graph_places[i][k] >= 0 then
        c_run(uniform4f_f, SIG_IFFFF, [graph_places[i][k], m.vals[k * 4], m.vals[k * 4 + 1], m.vals[k * 4 + 2], m.vals[k * 4 + 3]])
      end
    end
    for k in range(0, len_of(pics)) then
      bind_texture(19 + k, pics[k])
    end
    gl_i("glActiveTexture", 33984)
    end_list()
  end
  use_program(scene_prog)
end
fn graph_texture(name) then
  if graph_white == 0 then
    var dot = alloc(4)
    put_int(dot, -1)
    graph_white = gen("glGenTextures")
    gl_i("glActiveTexture", 33984)
    gl_ii("glBindTexture", 3553, graph_white)
    call(gl, "glTexImage2D", [V, I, I, I, I, I, I, I, I, P], [3553, 0, 32856, 1, 1, 0, 6408, 5121, dot])
    tex_filter(9729, 9729)
  end
  if name == "" then
    return graph_white
  end
  var tex = picture_named(asset_file("textures", name))
  return [graph_white, tex][tex > 0]
end

# ---- the small picture ----
fn draw_sample(m, shape, vx, vy, vw, vh, turn) then
  if m.error != "" or m.text == null then
    return 0
  end
  gl_i("glDisable", 3042)
  if m.small == null then
    var parts = graph_pixels([m])
    var text = join(split_string(read_text(ROOT + "/shaders/graph.frag"), "//GRAPH_CODE"), join(split_string(join(split_string(parts[0], "#define GRAPH_PIXELS\n"), ""), "sunOpen(vPos, dot(gN, uSunDir))"), "1.0"))
    text = join(split_string(text, "//GRAPH_SURFACE"), parts[1])
    var prog = 0
    try
      prog = link_program(compile_text(35633, graph_scene_vert([m]), "scene.vert"), compile_text(35632, text, "graph.frag"), "graph.frag")
    catch p then
      m.error = "" + p
      return 0
    end
    m.small = [prog, [], uniform(prog, "uEye"), uniform(prog, "uTime")]
    for i in range(0, to_int(len_of(m.vals) / 4)) then
      append_list(m.small[1], uniform(prog, "uG[" + to_string(i) + "]"))
    end
    use_program(prog)
    graph_samplers(prog)
    set1(uniform(prog, "uBlend"), -1)
  end
  use_program(m.small[0])
  for k in range(0, len_of(m.small[1])) then
    if m.small[1][k] >= 0 then
      c_run(uniform4f_f, SIG_IFFFF, [m.small[1][k], m.vals[k * 4], m.vals[k * 4 + 1], m.vals[k * 4 + 2], m.vals[k * 4 + 3]])
    end
  end
  var pics = graph_textures(m)
  for k in range(0, len_of(pics)) then
    bind_texture(19 + k, pics[k])
  end
  gl_i("glActiveTexture", 33984)
  call(gl, "glViewport", [V, I, I, I, I], [vx, vy, vw, vh])
  gl_i("glEnable", 2929)
  gl_i("glClear", 256)
  var a = axes(-22, turn, 0)
  var far = 2 * [[2.4, 3.6][shape == "box"], 3.0][shape == "sheet"]
  var at = [a[2][0] * far, a[2][1] * far, a[2][2] * far]
  set3(m.small[2], at[0], at[1], at[2])
  set1(m.small[3], scene_time)
  matrix_mode(5889)
  call(gl, "glFrustum", [V, D, D, D, D, D, D], [-0.025 * vw / (vh + 0.0), 0.025 * vw / (vh + 0.0), -0.025, 0.025, 0.1, 50])
  rotate(22, 1, 0, 0)
  rotate(0 - turn, 0, 1, 0)
  translate(-at[0], -at[1], -at[2])
  matrix_mode(5888)
  color(0.8, 0.8, 0.8)
  material(0, m.look)
  if m.sheer then
    gl_i("glEnable", 3042)
    gl_ii("glBlendFunc", 770, 771)
  end
  scale(2, 2, 2)
  draw_list(mesh_for(shape))
  gl_i("glDisable", 3042)
  gl_i("glUseProgram", 0)
end

# ---- things that wear one ----
fn material_named(name) then     # "Lava.mat"
  if not graph_all then          # the first one brings all others of the project along: making the shaders once is enough then
    graph_all = true
    if len_of(project_files) == 0 then
      read_files(PROJECT)
    end
    for f in project_files then
      if ends_with(f, ".mat") then
        material_named(last_name(f))
      end
    end
  end
  for m in graph_list then
    if m.name == name then
      return m
    end
  end
  var m = Material()
  m.name = name
  m.look = 20 + len_of(graph_list)
  append_list(graph_list, m)
  if m.look > 89 then            # shortcut: 70 materials made of blocks at once
    m.error = "Too many different materials."
  else
    m.turn = 0
    read_material(m)
  end
  return m
end
fn read_material(m) then
  var path = asset_file("materials", m.name)
  if exists(path) then
    compile_graph(m, read_text(path))
  else
    m.text = null
    m.error = "There is no file " + m.name + "."
    m.turn = m.turn + 1
    for t in things then
      if find_in(t.look, m.name) == 0 then
        t.look_was = ""
        crowd_stale = true
      end
    end
  end
  if m.error != "" then
    print("The material " + m.name + " cannot be used: " + m.error)
  end
end
# look: "Lava.mat", or with values of this object behind it: "Lava.mat?speed=2&tint=1, 0, 0"
fn look_file_of(look) then
  return split_string(look, "?")[0]
end
fn look_values(look) then        # [[name, words], ...]
  var out = []
  var p = split_string(look, "?")
  if len_of(p) > 1 then
    for w in split_string(p[1], "&") then
      var eq = find_in(w, "=")
      if eq > 0 then
        append_list(out, [cut(w, 0, eq), cut(w, eq + 1, len_of(w))])
      end
    end
  end
  return out
end
fn look_with(look, name, words, usual) then      # changes one of them, or takes it out when it is as in the material
  var out = []
  for v in look_values(look) then
    if v[0] != name then
      append_list(out, v[0] + "=" + v[1])
    end
  end
  if words != usual then
    append_list(out, name + "=" + words)
  end
  if len_of(out) == 0 then
    return look_file_of(look)
  end
  return look_file_of(look) + "?" + join(out, "&")
end
fn dress_graph(t) then           # called by dress()
  var m = material_named(look_file_of(t.look))
  t.look_n = 0
  if m.error == "" then
    t.mat = m
    t.look_n = m.look
    t.sheer = m.sheer
    graph_own_values(t)
  end
end
fn graph_own_values(t) then      # which groups of numbers differ from the material: [turn, [[group, a, b, c, d], ...], [[unit, texture], ...]]
  var m = t.mat
  var set = look_values(t.look)
  if t.mat_set != null then
    for v in t.mat_set then
      append_list(set, v)
    end
  end
  var out = [m.turn, [], []]
  if m.chance >= 0 then
    var k = t.id * 0.6180339887
    graph_own(m, out, m.chance, [k - floor(k)])
  end
  for v in set then
    for p in m.props then
      if p[0] == v[0] then
        if p[1] == "picture" then
          append_list(out[2], [19 + p[2], graph_texture(v[1])])
        else
          graph_own(m, out, p[2], graph_values(v[1], [1, 3][p[1] == "color"]))
        end
      end
    end
  end
  t.mat_over = out
end
fn graph_values(v, many) then    # from words, a number or a list
  if typeof(v) == "string" then
    return graph_numbers(v, many)
  elif typeof(v) == "list" then
    return v
  elif many == 1 then
    return [v + 0.0]
  end
  return [v + 0.0, v + 0.0, v + 0.0]
end
fn graph_own(m, out, at, numbers) then
  for i in range(0, len_of(numbers)) then
    var k = to_int((at + i) / 4)
    var row = null
    for r in out[1] then
      if r[0] == k then
        row = r
      end
    end
    if row == null then
      row = [k, m.vals[k * 4], m.vals[k * 4 + 1], m.vals[k * 4 + 2], m.vals[k * 4 + 3]]
      append_list(out[1], row)
    end
    row[1 + at + i - k * 4] = numbers[i] + 0.0
  end
end
# Before a thing is drawn: sends the numbers of its material, unless the card has them already.
fn use_graph(t) then
  var m = t.mat
  if prog_now != graph_prog then
    graph_prog = prog_now
    graph_now = -1
  end
  var side = 0
  if prog_now == shadow_prog then
    if m.parts[3] == "" and not m.cuts then
      return 0
    end
    side = 1
    set1(graph_shadow_u[2], t.model.pic != 0)
  end
  var o = t.mat_over
  if o[0] != m.turn then
    graph_own_values(t)
    o = t.mat_over
  end
  if graph_now == m.look and len_of(o[1]) == 0 and len_of(o[2]) == 0 then
    return 0
  end
  if m.lists[side] == 0 then     # this material is new, the next picture has it
    return 0
  end
  c_run(calllist_f, SIG_I, [m.lists[side]])
  graph_now = m.look
  if len_of(o[1]) > 0 or len_of(o[2]) > 0 then
    graph_now = -1
    for r in o[1] then
      var at = graph_places[side][r[0]]
      if at >= 0 then
        c_run(uniform4f_f, SIG_IFFFF, [at, r[1], r[2], r[3], r[4]])
      end
    end
    for r in o[2] then
      bind_texture(r[0], r[1])
    end
    gl_i("glActiveTexture", 33984)
  end
end

# ---- commands for scripts ----
# Changes a property of the material an object wears: set_material(me, "speed", 2), a colour as [1, 0.5, 0]. Only for this object, and cheap enough for every frame.
fn set_material(t, name, value) then
  if t.mat_set == null then
    t.mat_set = []
  end
  var row = null
  for v in t.mat_set then
    if v[0] == name then
      row = v
    end
  end
  if row == null then
    append_list(t.mat_set, [name, value])
    if t.look == t.look_was and t.mat != null then
      var known = []
      for p in t.mat.props then
        append_list(known, p[0])
      end
      if not contains(known, name) then
        print("The material " + t.mat.name + " has no property " + name + ". It has: " + join(known, ", "))
      end
    end
  else
    row[1] = value
  end
  if t.mat != null then
    graph_own_values(t)
  end
end
fn material_value(t, name) then  # what a property is now: a number, or a list of three for a colour. null when there is none
  if t.mat_set != null then
    for v in t.mat_set then
      if v[0] == name then
        return v[1]
      end
    end
  end
  if find_in(t.look, ".mat") < 0 then
    return null
  end
  for p in material_named(look_file_of(t.look)).props then
    if p[0] == name then
      var words = p[3]
      for v in look_values(t.look) then
        if v[0] == name then
          words = v[1]
        end
      end
      if p[1] == "picture" then
        return words
      elif p[1] == "color" then
        return graph_numbers(words, 3)
      end
      return to_float(words)
    end
  end
  return null
end
