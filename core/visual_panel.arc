# The Visual panel: scripts made of blocks. The blocks are in blocks.txt, their translation to Arc in visual.arc.
import "./ui_panel.arc"

var viz = null                   # the Visual that is open
var viz_path = ""
var viz_saved = ""
var viz_sel = []                 # numbers of the chosen blocks
var viz_shift = [260.0, 60.0]
var viz_k = 1.0
var viz_box = [0, 0, 1, 1]
var viz_drag = null              # [what, ...]
var viz_link = null              # a line being drawn: [node, "way" "out" "in" or "before", number]
var viz_bad = []                 # [node, what is wrong]
var viz_field = null             # the field being typed into: [node, input]
var viz_menu = null              # the same for a list that is open
var viz_copy = ""
var viz_mx = 0.0                 # the mouse on the canvas
var viz_my = 0.0
var viz_find = null              # the window with all blocks: [x, y, spot x, spot y, line it was opened with or null]
var viz_need = ""
var viz_group = ""
var viz_at = 0
var viz_top = 0.0
var viz_offers = []
var viz_fill = null              # what is over the canvas now
var VIZ_W = 196.0
var VIZ_HEAD = 23.0
var VIZ_ROW = 21.0
var VIZ_LEFT = 72.0              # where the fields begin
var VIZ_INK = [["number", shade("8FD18A")], ["bool", shade("E06C6C")], ["words", shade("B9A2F0")], ["object", shade("F0A45A")], ["list", shade("6FC7CF")], ["way", shade("E8E8E8")]]
var READY_FOLDER = ROOT + "/core/visuals"

fn viz_page() then               # whose blocks are on the page: 0 Visual, 1 Shader, 2 Talk
  return mat_on + 2 * talk_on
end
fn viz_ink(kind) then
  for k in [VIZ_INK, MAT_INK][mat_on] then
    if k[0] == kind then
      return k[1]
    end
  end
  return shade("A8A8A8")
end

# ---- the file ----
fn visual_path(name) then
  return asset_file("", name + ".visual")
end
fn open_visual(name) then
  keep_visual()
  viz_path = visual_path(name)
  viz = visual_from(name, read_text(viz_path))
  viz_saved = visual_text(viz)
  viz_sel = []
  viz_drag = null
  viz_link = null
  viz_field = null
  viz_menu = null
  viz_find = null
  viz_box = [0, 0, 0, 0]         # shows all of it as soon as the size of the panel is known
  viz_check()
end
fn keep_visual() then            # writes it when it was changed
  if viz != null then
    var words = visual_text(viz)
    if words != viz_saved then
      viz_saved = words
      write_text(viz_path, words)
      load_catalog(ROOT, PROJECT)    # the Inspector shows new variables at once
      viz_check()
    end
  end
end
fn put_visual(f) then            # undo: [name, text]
  if f[0] == "" then
    return 0
  end
  if viz == null then
    open_visual(f[0])
  elif viz.name != f[0] then
    open_visual(f[0])
  end
  if visual_text(viz) != f[1] then
    viz = visual_from(f[0], f[1])
    viz_sel = []
    keep_visual()
  end
end
# Asks Arc whether the script made from the blocks is right, and finds the block that is not.
fn viz_check() then
  if len_of(viz.nodes) == 0 then
    viz_bad = []
    return 0
  end
  var path = make_visual(PROJECT, viz_path)
  viz_bad = copy_list(visual_notes(viz_path))
  if len_of(viz_bad) > 0 then
    return 0
  end
  set_env("CHECK_FILE", path)
  system("cd \"$ENGINE_PROJECT\"; \"$ENGINE_ROOT/arc/arc\" -n --skip-evaluation \"$CHECK_FILE\" > .check 2>&1")
  for l in read_messages(read_text(PROJECT + "/.check")) then
    if l[1] != "" then
      var id = block_of_line(read_text(path), l[2])
      if id > 0 then
        append_list(viz_bad, [id, "Arc does not understand what is written here."])
      end
    end
  end
end
fn create_visual(name, start) then
  if entry_of(name) != null then
    if entry_of(name).from == "project" then
      complain("There is already a script named " + name + ".")
      return 0
    end
  end
  keep_visual()
  var path = visual_path(name)
  var v = visual_from(name, "")
  if start != "" then
    v = visual_from(name, read_text(READY_FOLDER + "/" + start + ".visual"))
  else
    v = visual_from(name, "node\t1\tstart\t0\t0\nnode\t2\tupdate\t0\t160\n")
  end
  write_text(path, visual_text(v))
  refresh_files()
  open_visual(name)
  show_tab("Visual")
  if thing_by_id(sel) != null and setting("script_attach") then
    give_component(thing_by_id(sel), name)
    say("Added " + nice_name(name) + " to " + thing_by_id(sel).name + ".")
  end
end
fn ready_visuals() then          # the examples: [file, title, help]
  var out = []
  for f in list_files(READY_FOLDER, ".visual") then
    var about = ""
    for l in split_string(read_text(READY_FOLDER + "/" + f), "\n") then
      if cut(l, 0, 6) == "about\t" then
        about = cut(l, 6, len_of(l))
        break
      end
    end
    append_list(out, [cut(f, 0, len_of(f) - 7), nice_name(cut(f, 0, len_of(f) - 7)), about])
  end
  return out
end
# An error in a game or in the check: opens the script and marks its block.
fn show_block(path, line, words) then
  var id = block_of_line(read_text(path), line)
  var name = split_string(last_name(path), ".")[0]
  if viz == null then
    open_visual(name)
  elif viz.name != name then
    open_visual(name)
  end
  if id > 0 and vnode(viz, id) != null then
    append_list(viz_bad, [id, words])
    viz_sel = [id]
    viz_see(id)
  end
  show_tab("Visual")
end
fn block_title(path, line) then  # what the Console says instead of a line number
  var name = split_string(last_name(path), ".")[0]
  var id = block_of_line(read_text(path), line)
  var e = entry_of(name)
  if e == null then
    return last_name(path)
  end
  var v = visual_from(name, read_text(e.source))
  var n = vnode(v, id)
  if n == null then
    return name + ".visual"
  end
  return name + ".visual, block " + shape_of(v, n).title
end

# ---- where everything is on a block ----
fn viz_wide(b) then
  if b.kind == "note" then
    return 300.0
  end
  return VIZ_W
end
fn viz_named_ways(b) then        # 0 for the single way without a name, which sits in the title
  if len_of(b.ways) == 1 then
    if b.ways[0] == "" then
      return 0
    end
  end
  return len_of(b.ways)
end
fn viz_high(n, b) then
  if b.kind == "note" then
    if len_of(n.vals) > 2 then
      return clamp(to_float(n.vals[2]), 40, 4000)
    end
    return 120.0
  end
  return VIZ_HEAD + (viz_named_ways(b) + len_of(b.outs) + len_of(b.ins)) * VIZ_ROW + 5
end
fn viz_note_wide(n) then
  if len_of(n.vals) > 1 then
    return clamp(to_float(n.vals[1]), 80, 6000)
  end
  return 300.0
end
fn viz_size(n, b) then
  if b.kind == "note" then
    return [viz_note_wide(n), viz_high(n, b)]
  end
  return [VIZ_W, viz_high(n, b)]
end
fn viz_port(n, b, side, i) then  # where a line begins or ends
  if side == "before" then
    return [n.x, n.y + VIZ_HEAD / 2]
  elif side == "way" then
    if viz_named_ways(b) == 0 then
      return [n.x + VIZ_W, n.y + VIZ_HEAD / 2]
    end
    return [n.x + VIZ_W, n.y + VIZ_HEAD + (i + 0.5) * VIZ_ROW]
  elif side == "out" then
    return [n.x + VIZ_W, n.y + VIZ_HEAD + (viz_named_ways(b) + i + 0.5) * VIZ_ROW]
  end
  return [n.x, n.y + VIZ_HEAD + (viz_named_ways(b) + len_of(b.outs) + i + 0.5) * VIZ_ROW]
end
fn viz_takes_line(kind) then     # can a value come through a line?
  return not talk_on and not contains(["bare", "namebare", "variable", "function", "name", "names", "code", "text", "component", "picture"], kind)
end
fn viz_fits(from, to) then       # kinds: does this value make sense there?
  if not viz_takes_line(to) then
    return false
  end
  if from == "any" or to == "any" or from == to or to == "words" then
    return true
  end
  if from == "list" or to == "list" or from == "object" then
    return false
  end
  if to == "object" then
    return from == "words"
  end
  return true
end
fn viz_wired(id, i) then
  return vis_wire_to(viz, id, i) != null
end
# What is at this place of the canvas: [node, part, number], the port that is close enough first
fn viz_what(mx, my) then
  var reach = 9 / clamp(viz_k, 0.3, 1)
  var best = null
  var k = len_of(viz.nodes) - 1
  while k >= 0 then
    var n = viz.nodes[k]
    k = k - 1
    if mx > n.x - 14 and mx < n.x + 14 + VIZ_W and my > n.y - 4 then
      var b = shape_of(viz, n)
      if b.kind != "note" and my < n.y + viz_high(n, b) + 4 then
        var list = []
        if b.kind == "do" then
          append_list(list, ["before", 0])
        end
        for i in range(0, len_of(b.ways)) then
          append_list(list, ["way", i])
        end
        for i in range(0, len_of(b.outs)) then
          append_list(list, ["out", i])
        end
        for i in range(0, len_of(b.ins)) then
          if viz_takes_line(b.ins[i][0]) then
            append_list(list, ["in", i])
          end
        end
        for p in list then
          var at = viz_port(n, b, p[0], p[1])
          if abs(mx - at[0]) < reach and abs(my - at[1]) < reach then
            return [n, p[0], p[1]]
          end
        end
        if mx >= n.x and mx < n.x + VIZ_W and my >= n.y and best == null then
          var row = floor((my - n.y - VIZ_HEAD) / VIZ_ROW) - viz_named_ways(b) - len_of(b.outs)
          if row >= 0 and row < len_of(b.ins) and mx > n.x + VIZ_LEFT then
            best = [n, "field", to_int(row)]
          else
            best = [n, "body", 0]
          end
        end
      end
    end
  end
  if best != null then
    return best
  end
  for n in viz.nodes then          # notes lie under everything
    var b = shape_of(viz, n)
    if b.kind == "note" then
      var s = viz_size(n, b)
      if mx >= n.x and mx < n.x + s[0] and my >= n.y and my < n.y + s[1] then
        if mx > n.x + s[0] - 16 and my > n.y + s[1] - 16 then
          return [n, "corner", 0]
        elif my < n.y + VIZ_HEAD then
          return [n, "body", 0]
        end
      end
    end
  end
  return null
end

# ---- changing it ----
fn viz_add(type, x, y, vals) then
  var n = VNode()
  n.id = viz.next
  viz.next = viz.next + 1
  n.type = type
  n.x = round_to(x, 1.0)
  n.y = round_to(y, 1.0)
  n.vals = copy_list(vals)
  append_list(viz.nodes, n)
  viz_tidy_up()
  viz_sel = [n.id]
  return n
end
fn viz_tidy_up() then
  tidy_visual(viz)
end
fn viz_drop_line(side, id, i) then       # cuts what is connected there
  var left = []
  if side == "way" or side == "before" then
    for f in viz.flows then
      if not ((side == "way" and f[0] == id and f[1] == i) or (side == "before" and f[2] == id)) then
        append_list(left, f)
      end
    end
    viz.flows = left
  else
    for w in viz.wires then
      if not ((side == "out" and w[0] == id and w[1] == i) or (side == "in" and w[2] == id and w[3] == i)) then
        append_list(left, w)
      end
    end
    viz.wires = left
  end
end
fn viz_reaches(from, goal, seen) then    # can one get from one block to another along the ways, without a Wait between?
  if from == goal then
    return true
  end
  if contains(seen, from) then
    return false
  end
  append_list(seen, from)
  if contains(["wait", "wait_until", "during"], vnode(viz, from).type) then
    return false
  end
  for f in viz.flows then
    if f[0] == from then
      if viz_reaches(f[2], goal, seen) then
        return true
      end
    end
  end
  return false
end
fn viz_needs(from, goal, seen) then      # does this value need the other one?
  if from == goal then
    return true
  end
  if contains(seen, from) then
    return false
  end
  append_list(seen, from)
  if shape_of(viz, vnode(viz, from)).kind != "value" then
    return false
  end
  for w in viz.wires then
    if w[2] == from then
      if viz_needs(w[0], goal, seen) then
        return true
      end
    end
  end
  return false
end
# Connects two ports, whichever way around they were chosen. Returns true when that was possible.
fn viz_connect(a, b) then
  if a[1] == "before" or a[1] == "in" then
    var swap = a
    a = b
    b = swap
  end
  var from = vnode(viz, a[0])
  var to = vnode(viz, b[0])
  if from.id == to.id then
    return false
  end
  if a[1] == "way" and b[1] == "before" then
    if viz_reaches(to.id, from.id, []) then
      complain("That would go round in a circle and never end. Put a Wait into the circle, or use a loop block.")
      return false
    end
    viz_drop_line("way", from.id, a[2])
    append_list(viz.flows, [from.id, a[2], to.id])
    return true
  elif a[1] == "out" and b[1] == "in" then
    var kind = shape_of(viz, from).outs[a[2]][0]
    var need = shape_of(viz, to).ins[b[2]][0]
    if not viz_fits(kind, need) then
      complain("A " + viz_kind_word(kind) + " does not fit into a field for a " + viz_kind_word(need) + ".")
      return false
    end
    if viz_needs(from.id, to.id, []) then
      if shape_of(viz, to).kind == "value" then
        complain("This value would need itself.")
        return false
      end
    end
    viz_drop_line("in", to.id, b[2])
    append_list(viz.wires, [from.id, a[2], to.id, b[2]])
    return true
  end
  return false
end
fn viz_kind_word(kind) then
  return word_for([["bool", "yes or no"], ["words", "text"], ["any", "value"], ["number", "number"], ["object", "object"], ["list", "list"]], kind)
end
# The first place on a block where the line fits, for dropping it anywhere on the block.
fn viz_first_fit(link, n) then
  var b = shape_of(viz, n)
  if link[1] == "way" and b.kind == "do" then
    return [n.id, "before", 0]
  elif link[1] == "before" then
    for i in range(0, len_of(b.ways)) then
      if not vis_leads_in(n.id, i) then
        return [n.id, "way", i]
      end
    end
  elif link[1] == "out" then
    var kind = shape_of(viz, vnode(viz, link[0])).outs[link[2]][0]
    for pass in [0, 1] then                  # the same kind first
      for i in range(0, len_of(b.ins)) then
        if viz_fits(kind, b.ins[i][0]) and (pass == 1 or b.ins[i][0] == kind) and not viz_wired(n.id, i) then
          return [n.id, "in", i]
        end
      end
    end
  elif link[1] == "in" then
    var need = shape_of(viz, vnode(viz, link[0])).ins[link[2]][0]
    for pass in [0, 1] then
      for i in range(0, len_of(b.outs)) then
        if viz_fits(b.outs[i][0], need) and (pass == 1 or b.outs[i][0] == need) then
          return [n.id, "out", i]
        end
      end
    end
  end
  return null
end
fn vis_leads_in(id, way) then
  for f in viz.flows then
    if f[0] == id and f[1] == way then
      return true
    end
  end
  return false
end
fn viz_part(ids) then            # these blocks and the lines between them, as the text of a file
  var v = Visual()
  v.vars = []
  v.nodes = []
  v.flows = []
  v.wires = []
  for n in viz.nodes then
    if contains(ids, n.id) then
      append_list(v.nodes, n)
      for i in range(0, len_of(shape_of(viz, n).ins)) then     # the variables they speak of come along
        if shape_of(viz, n).ins[i][0] == "variable" then
          var a = vis_var(viz, n.vals[i])
          if a != null and vis_var(v, n.vals[i]) == null then
            append_list(v.vars, a)
          end
        end
      end
    end
  end
  for f in viz.flows then
    if contains(ids, f[0]) and contains(ids, f[2]) then
      append_list(v.flows, f)
    end
  end
  for w in viz.wires then
    if contains(ids, w[0]) and contains(ids, w[2]) then
      append_list(v.wires, w)
    end
  end
  return visual_text(v)
end
fn viz_insert(text, x, y) then   # puts such a text in, its upper left corner at this place
  var v = visual_from("", text)
  mat_only(v)
  if len_of(v.nodes) == 0 then
    return 0
  end
  var piled = len_of(v.nodes) > 1       # without places, as the manual writes them
  for n in v.nodes then
    piled = piled and n.x == 0 and n.y == 0
  end
  if piled then
    var page = viz
    viz = v
    viz_arrange()
    viz = page
  end
  var left = v.nodes[0].x
  var top = v.nodes[0].y
  for n in v.nodes then
    left = clamp(left, -9999999, n.x)
    top = clamp(top, -9999999, n.y)
  end
  for a in v.vars then
    if vis_var(viz, a[0]) == null then
      append_list(viz.vars, a)
    end
  end
  var ids = []
  var add = viz.next
  for n in v.nodes then
    n.id = n.id + add
    n.block = null
    n.x = n.x - left + x
    n.y = n.y - top + y
    append_list(viz.nodes, n)
    append_list(ids, n.id)
    viz.next = clamp(viz.next, n.id + 1, 9999999)
  end
  for f in v.flows then
    append_list(viz.flows, [f[0] + add, f[1], f[2] + add])
  end
  for w in v.wires then
    append_list(viz.wires, [w[0] + add, w[1], w[2] + add, w[3]])
  end
  viz_tidy_up()
  viz_sel = ids
end
fn viz_delete(ids) then
  var left = []
  for n in viz.nodes then
    if not contains(ids, n.id) or n.type == "mat:output" then
      append_list(left, n)
    end
  end
  # what came before a single deleted block goes on with what came after it
  if len_of(ids) == 1 then
    var gone = vnode(viz, ids[0])
    if gone != null and len_of(left) < len_of(viz.nodes) then
      if len_of(shape_of(viz, gone).ways) == 1 then
        for f in copy_list(viz.flows) then
          if f[0] == ids[0] then
            for g in viz.flows then
              if g[2] == ids[0] then
                g[2] = f[2]
              end
            end
          end
        end
      end
    end
  end
  viz.nodes = left
  viz_sel = []
  viz_field = null
  viz_tidy_up()
end
# Exchanges one name in everything that is written in the fields.
fn viz_rename_word(old, new) then
  for n in viz.nodes then
    var b = shape_of(viz, n)
    for i in range(0, len_of(b.ins)) then
      var kind = b.ins[i][0]
      if kind == "variable" or kind == "function" then
        if n.vals[i] == old then
          n.vals[i] = new
        end
      elif kind != "name" and kind != "names" and kind != "text" and kind != "bare" and kind != "namebare" then
        n.vals[i] = viz_swap_word(n.vals[i], old, new, kind == "words")
      end
    end
  end
  viz_tidy_up()
end
fn viz_swap_word(s, old, new, only_braces) then
  var out = ""
  var word = ""
  var inside = not only_braces
  var quoted = false
  var before = ""
  for c in s + " " then
    if vis_letter(c) then
      word = word + c
    else
      if word == old and inside and not quoted and before != "." then
        word = new
      end
      if word != "" then
        before = ""
      end
      out = out + word + c
      word = ""
      if c != " " then
        before = c
      end
      if c == "\"" and inside then
        quoted = not quoted
      elif c == "{" and only_braces then
        inside = true
      elif c == "}" and only_braces then
        inside = false
      end
    end
  end
  return cut(out, 0, len_of(out) - 1)
end
fn viz_free_var(word) then
  var name = word
  var k = 1
  while vis_var(viz, name) != null then
    k = k + 1
    name = word + to_string(k)
  end
  return name
end

# ---- arranging: events on the left, what follows to the right, values in front of the block that needs them ----
var viz_placed = []
fn viz_arrange() then
  if mat_on then
    mat_arrange()
    return 0
  end
  viz_placed = []
  var y = 0.0
  var first = []
  for n in viz.nodes then
    if shape_of(viz, n).kind == "event" then
      append_list(first, n)
    end
  end
  for n in vis_sorted(first) then
    y = viz_place(n, 0.0, y) + 40
  end
  for n in viz.nodes then
    if not contains(viz_placed, n.id) and shape_of(viz, n).kind != "note" then
      y = viz_place(n, 0.0, y) + 40
    end
  end
end
fn viz_depth(n) then             # how many values stand in front of each other
  var most = 0
  for w in viz.wires then
    if w[2] == n.id then
      var from = vnode(viz, w[0])
      if shape_of(viz, from).kind == "value" and not contains(viz_placed, from.id) then
        most = clamp(most, 1 + viz_depth(from), 99)
      end
    end
  end
  return most
end
fn viz_place(n, x, y) then       # returns where the next one can begin
  if contains(viz_placed, n.id) then
    return y
  end
  x = x + viz_depth(n) * (VIZ_W + 34)
  append_list(viz_placed, n.id)
  n.x = x
  n.y = y
  var b = shape_of(viz, n)
  var low = y + viz_high(n, b)
  low = clamp(low, viz_place_values(n, x, y + 14 * (viz_depth(n) > 0)), 9999999)
  var top = y
  for way in range(0, len_of(b.ways)) then
    for f in viz.flows then
      if f[0] == n.id and f[1] == way and not contains(viz_placed, f[2]) then
        top = viz_place(vnode(viz, f[2]), x + VIZ_W + 44, top) + 24
        low = clamp(low, top - 24, 9999999)
      end
    end
  end
  return low
end
fn viz_place_values(n, x, y) then
  for i in range(0, len_of(shape_of(viz, n).ins)) then
    var w = vis_wire_to(viz, n.id, i)
    if w != null then
      var from = vnode(viz, w[0])
      if shape_of(viz, from).kind == "value" and not contains(viz_placed, from.id) then
        append_list(viz_placed, from.id)
        from.x = x - VIZ_W - 34
        from.y = y
        var low = y + viz_high(from, shape_of(viz, from))
        y = clamp(low, viz_place_values(from, from.x, y), 9999999) + 14
      end
    end
  end
  return y
end
fn viz_bounds(ids) then          # [left, top, right, bottom] of these blocks, of all with an empty list
  var out = null
  for n in viz.nodes then
    if len_of(ids) == 0 or contains(ids, n.id) then
      var s = viz_size(n, shape_of(viz, n))
      if out == null then
        out = [n.x, n.y, n.x + s[0], n.y + s[1]]
      else
        out = [clamp(out[0], -9999999, n.x), clamp(out[1], -9999999, n.y), clamp(out[2], n.x + s[0], 9999999), clamp(out[3], n.y + s[1], 9999999)]
      end
    end
  end
  return out
end
fn viz_frame(ids) then
  var b = viz_bounds(ids)
  if b == null then
    viz_k = 1.0
    viz_shift = [60.0, 60.0]
    return 0
  end
  viz_k = clamp((viz_box[2] - 60) / (b[2] - b[0] + 1.0), 0.45, (viz_box[3] - 60) / (b[3] - b[1] + 1.0))
  viz_k = clamp(viz_k, 0.45, 1)
  viz_shift = [clamp((viz_box[2] - (b[2] - b[0]) * viz_k) / 2, 24, 99999) - b[0] * viz_k, clamp((viz_box[3] - (b[3] - b[1]) * viz_k) / 2, 24, 99999) - b[1] * viz_k]
end
fn viz_see(id) then              # brings a block into the middle
  var n = vnode(viz, id)
  if viz_box[2] < 40 then
    return 0
  end
  viz_k = clamp(viz_k, 0.8, 1.2)
  viz_shift = [viz_box[2] / 2 - (n.x + VIZ_W / 2) * viz_k, viz_box[3] / 2 - (n.y + 40) * viz_k]
end

# ---- everything the menus can do ----
fn viz_action(what) then
  if viz == null then
    return 0
  end
  var w = split_string(what + " -", " ")
  var rest = cut(what, len_of(w[0]) + 1, len_of(what))
  if what == "delete" then
    viz_delete(viz_sel)
  elif what == "copy" and len_of(viz_sel) > 0 then
    viz_copy = viz_part(viz_sel)
    clipboard_set(viz_copy)
    say("Copied " + to_string(len_of(viz_sel)) + " blocks. Ctrl+V puts them in, also in another visual script.")
  elif what == "paste" then
    var text = clipboard_get()     # also from the manual, or from a message of a friend
    if find_in(text, "node\t") < 0 then
      text = viz_copy
    end
    if text == "" then
      say("Copy some blocks first, here or in the manual.")
    else
      viz_insert(text, viz_mx, viz_my)
    end
  elif what == "double" and len_of(viz_sel) > 0 then
    var b = viz_bounds(viz_sel)
    viz_insert(viz_part(viz_sel), b[0] + 30, b[3] + 24)
  elif what == "all" then
    viz_sel = []
    for n in viz.nodes then
      append_list(viz_sel, n.id)
    end
  elif what == "cut" then
    for id in viz_sel then
      viz_cut_off(id)
    end
  elif what == "frame" then
    viz_frame(viz_sel)
  elif what == "arrange" then
    viz_arrange()
    viz_frame([])
  elif what == "add" then
    open_blocks(null)
  elif what == "code" then
    keep_visual()
    save_code()
    open_code(make_visual(PROJECT, viz_path))
    show_tab("Script")
    say("This is what your blocks mean in Arc. Change the blocks, not this file.")
  elif what == "to arc" then
    viz_to_arc()
  elif what == "own" then
    viz_new_own_file()
  elif what == "manual" then
    open_help("visual-scripting.html")
  elif w[0] == "cutport" then
    viz_drop_line(w[1], to_int(w[2]), to_int(w[3]))
  elif w[0] == "drop" then             # a variable was dropped on the canvas: get, set or change it
    viz_add(w[1], viz_drop_at[0], viz_drop_at[1], [w[2]])
  elif w[0] == "newvar" then
    append_list(viz.vars, [viz_free_var(word_for([["number", "number"], ["slider", "speed"], ["bool", "open"], ["words", "words"], ["list", "list"], ["object", "target"], ["prefab", "prefab"], ["sound", "sound"], ["scene", "scene"], ["key", "key"], ["color", "color"], ["vector", "way"]], w[1])), w[1], word_for([["number", "0"], ["slider", "5"], ["bool", "false"], ["color", "1, 0.5, 0.2"], ["vector", "0, 0, 0"], ["object", "Player"], ["key", "e"], ["sound", "coin"]], w[1]), ["", "How fast. (0 to 20)"][w[1] == "slider"]])
    if vis_var(viz, viz.vars[len_of(viz.vars) - 1][0])[2] == w[1] then
      viz.vars[len_of(viz.vars) - 1][2] = ""             # word_for gives back what it does not know
    end
    viz_tidy_up()
    focus_on("viz var " + to_string(len_of(viz.vars) - 1), viz.vars[len_of(viz.vars) - 1][0])
  end
end
var viz_drop_at = [0.0, 0.0]
fn viz_cut_off(id) then
  var flows = []
  for f in viz.flows then
    if f[0] != id and f[2] != id then
      append_list(flows, f)
    end
  end
  viz.flows = flows
  var wires = []
  for w in viz.wires then
    if w[0] != id and w[2] != id then
      append_list(wires, w)
    end
  end
  viz.wires = wires
end
fn viz_to_arc() then             # a copy as a script of its own, for those who want to go on in Arc
  keep_visual()
  var name = viz.name + "_arc"
  var k = 1
  while entry_of(name) != null then
    k = k + 1
    name = viz.name + "_arc" + to_string(k)
  end
  var out = []
  for l in split_string(read_text(make_visual(PROJECT, viz_path)), "\n") then
    if find_in(l, "# @icon") < 0 and find_in(l, "# Written by the engine") < 0 then
      append_list(out, split_string(l, "   #@")[0])
    end
  end
  var path = asset_file("scripts", name + ".arc")
  write_text(path, join(split_string(join(out, "\n"), "class Visual_" + viz.name + "\n"), "class " + class_word(capital(name)) + "\n"))
  refresh_files()
  save_code()
  open_code(path)
  show_tab("Script")
  say("Created " + name + ".arc. It is a script of its own now, the blocks stay as they are.")
end
fn viz_new_own_file() then            # a file for blocks written in Arc
  var name = "my_blocks"
  var k = 1
  while file_named(name + ".arc") != "" then
    k = k + 1
    name = "my_blocks_" + to_string(k)
  end
  var path = asset_file("", name + ".arc")
  write_text(path, "# Every function in this file is a block of Visual Scripting. The comment above it is its help.\n\n# How much is left of a price after a discount.\nfn after_discount(price, percent) then\n  return price * (100 - percent) / 100\nend\n\n# Throws an object up and lets it spin.\nfn toss(object, power) then\n  jump(object, power)\n  spin(object, 0, 360, 0)\nend\n")
  refresh_files()
  save_code()
  open_code(path)
  show_tab("Script")
  say("Both functions are blocks already: look for After Discount and Toss.")
end

# ---- the window with all blocks ----
fn open_blocks(link) then
  var spot = [viz_mx, viz_my]
  if link == null and not in_box(viz_box) then        # from a button: to the right of the chosen block, else in the middle
    spot = [(viz_box[2] / 2 - viz_shift[0]) / viz_k - VIZ_W / 2, (viz_box[3] / 3 - viz_shift[1]) / viz_k]
  end
  if link == null and len_of(viz_sel) == 1 and not in_box(viz_box) then
    var n = vnode(viz, viz_sel[0])
    for i in range(0, len_of(shape_of(viz, n).ways)) then
      if not vis_leads_in(n.id, i) then
        link = [n.id, "way", i]
        spot = [n.x + VIZ_W + 44, n.y + i * 90]
        break
      end
    end
  end
  viz_find = [clamp(mouse_x - 20, 4, clamp(ui_w - 544, 4, 99999)), clamp(mouse_y - 20, 30, clamp(ui_h - 464, 30, 99999)), spot[0], spot[1], link]
  viz_need = ""
  viz_group = ""
  viz_at = 0
  viz_top = 0.0
  viz_make_offers()
  focus_on("viz find", "")
end
# [type, title, group, colour, help, words to put into the fields, Block or null]
fn viz_make_offers() then
  viz_offers = []
  if mat_on then
    mat_offers()
    return 0
  end
  if talk_on then
    talk_offers()
    return 0
  end
  for r in ready_visuals() then
    append_list(viz_offers, ["ready:" + r[0], r[1], "Ready Parts", "2F8F83", r[2], [], null])
  end
  for a in viz.vars then
    append_list(viz_offers, ["get", nice_name(a[0]), "This Script", "9C4F7C", "The value of the variable " + a[0] + ". Its name in any field does the same.", [a[0]], block_named("get")])
    append_list(viz_offers, ["set", "Set " + nice_name(a[0]), "This Script", "9C4F7C", "Gives the variable " + a[0] + " a new value.", [a[0]], block_named("set")])
    if a[1] == "number" or a[1] == "slider" then
      append_list(viz_offers, ["change", "Change " + nice_name(a[0]), "This Script", "9C4F7C", "Adds to the variable " + a[0] + ".", [a[0]], block_named("change")])
    elif a[1] == "bool" then
      append_list(viz_offers, ["flip", "Flip " + nice_name(a[0]), "This Script", "9C4F7C", "True becomes false, false becomes true.", [a[0]], block_named("flip")])
    end
  end
  for f in vis_functions(viz) then
    append_list(viz_offers, ["call", nice_name(f[0]), "This Script", "A8453B", "Your function " + f[0] + ".", [f[0]], block_named("call")])
  end
  for b in own_blocks then
    append_list(viz_offers, [b.id, b.title, b.group, b.color, b.help, [], b])
  end
  for b in block_list then
    append_list(viz_offers, [b.id, b.title, b.group, b.color, b.help, [], b])
  end
  for e in catalog then
    for x in e.vars then
      var words = e.title + ": " + nice_name(x[0])
      append_list(viz_offers, ["of:" + e.kind + "." + x[0], words, "Values of Components", "A0522D", x[3] + " A value of the component " + e.title + ".", [], null])
      append_list(viz_offers, ["to:" + e.kind + "." + x[0], "Set " + words, "Values of Components", "A0522D", x[3] + " A value of the component " + e.title + ".", [], null])
    end
  end
end
fn viz_offer_block(o) then
  if o[6] != null then
    return o[6]
  end
  if cut(o[0], 0, 6) == "ready:" then
    return null
  end
  return component_block(o[0])
end
fn viz_offer_fits(o, link) then  # can this block be put at the end of the line?
  if link == null then
    return true
  end
  if cut(o[0], 0, 6) == "ready:" then
    return false
  end
  var head = cut(o[0], 0, 3)
  if link[1] == "way" then
    if o[6] == null then
      return head == "to:"
    end
    return o[6].kind == "do"
  elif link[1] == "before" then
    if o[6] == null then
      return head == "to:"
    end
    return len_of(o[6].ways) > 0
  end
  if link[1] == "in" and head == "to:" then
    return false
  end
  var b = viz_offer_block(o)
  if link[1] == "out" then
    var kind = shape_of(viz, vnode(viz, link[0])).outs[link[2]][0]
    for i in b.ins then
      if viz_fits(kind, i[0]) and (i[0] != "any" or kind == "any" or b.kind == "do" or mat_on or contains(["Logic", "Words", "Lists"], b.group)) then
        return true
      end
    end
    return false
  end
  var need = shape_of(viz, vnode(viz, link[0])).ins[link[2]][0]
  for p in b.outs then
    if viz_fits(p[0], need) then
      return true
    end
  end
  return false
end
fn viz_matches(o, words) then    # 0 not at all, else how well
  var title = lower(o[1])
  var all = title + " " + lower(o[2]) + " " + lower(o[4])
  var good = 1
  for w in words then
    if find_in(all, w) < 0 then
      return 0
    end
    if find_in(title, w) == 0 then
      good = good + 3
    elif find_in(title, w) > 0 then
      good = good + 2
    end
  end
  return good
end
var viz_rows = []                # what the window shows now, worked out only when something changed
var viz_rows_for = null
fn viz_make_rows() then
  viz_rows = []
  var need = lower(trim(viz_need))
  var link = viz_find[4]
  if need != "" then
    var words = split_string(need, " ")
    var found = [[], [], [], [], [], [], []]
    for o in viz_offers then
      var good = viz_matches(o, words)
      if good > 0 then
        if o[2] == "Values of Components" and good > 1 then
          good = good - 1
        end
        if viz_offer_fits(o, link) then
          append_list(found[clamp(good, 1, 6)], o)
        end
      end
    end
    for k in [6, 5, 4, 3, 2, 1] then
      for o in found[k] then
        if len_of(viz_rows) < 120 then
          append_list(viz_rows, o)
        end
      end
    end
  else
    for o in viz_offers then
      if o[2] == viz_group or (viz_group == "" and link != null and o[2] != "Values of Components") then
        if viz_offer_fits(o, link) then
          append_list(viz_rows, o)
        end
      end
    end
  end
end
fn viz_groups() then
  var out = []
  for o in viz_offers then
    if len_of(out) == 0 then
      append_list(out, [o[2], o[3]])
    elif out[len_of(out) - 1][0] != o[2] then
      append_list(out, [o[2], o[3]])
    end
  end
  return out
end
fn blocks_window() then
  if viz_find == null then
    return 0
  end
  shield = null
  var x = viz_find[0]
  var y = viz_find[1]
  var w = 540
  var h = 430
  var enter = was_hit(hits, "enter") or was_hit(hits, "tab")
  if was_hit(hits, "esc") or ((clicked[1] or clicked[3]) and not in_box([x, y, w, h])) then
    viz_find = null
    viz_link = null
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
  focus = "viz find"
  draw_typing(x + 8, y + 8, w - 16, 24)
  focus = "viz find"
  if focus_text == "" then
    label(["Search all blocks, for example: jump, open door, every second", "Search all blocks, for example: noise, rim, multiply", "Search all blocks, for example: says, choices, give"][viz_page()], x + 16, y + 24, C_DIM)
  end
  if focus_text != viz_need then
    viz_need = focus_text
    viz_at = 0
    viz_top = 0.0
  end
  var groups = viz_groups()
  if viz_group == "" and viz_find[4] == null then
    viz_group = ["Events", "Values", "Talking"][viz_page()]
    if len_of(viz.nodes) > 2 then
      viz_group = ["Flow", "Patterns", "Talking"][viz_page()]
    end
  end
  var key = viz_need + "|" + viz_group
  if viz_rows_for != key + to_string(len_of(viz_offers)) + to_string(viz_find[4] == null) then
    viz_rows_for = key + to_string(len_of(viz_offers)) + to_string(viz_find[4] == null)
    viz_make_rows()
  end
  y = y + 40
  var room = 310
  # groups on the left
  var gy = y
  var each = clamp(room / (len_of(groups) + (viz_find[4] != null) + 0.0), 10, 19)
  if viz_find[4] != null then
    if viz_group_row("What Fits Here", "6B6B75", x, gy, each, viz_group == "") then
      viz_group = ""
    end
    gy = gy + each
  end
  for g in groups then
    if viz_group_row(g[0], g[1], x, gy, each, viz_group == g[0]) then
      viz_group = g[0]
    end
    gy = gy + each
  end
  fill(C_LINE, x + 168, y, 1, room)
  # blocks on the right
  var lx = x + 169
  var lw = w - 169
  var long = len_of(viz_rows) * 24
  if over(lx, y, lw, room) then
    viz_top = viz_top - wheel * 48
  end
  if was_hit(hits, "down") then
    viz_at = clamp(viz_at + 1, 0, clamp(len_of(viz_rows) - 1, 0, 999))
    viz_top = clamp(viz_top, viz_at * 24 + 24 - room, 99999)
  elif was_hit(hits, "up") then
    viz_at = clamp(viz_at - 1, 0, 999)
    viz_top = clamp(viz_top, 0, viz_at * 24)
  end
  viz_top = clamp(viz_top, 0, clamp(long - room, 0, 99999))
  viz_top = scrollbar("viz bar", lx + lw - BAR_W, y, room, long, viz_top)
  var chosen = null
  window_clip(lx, y, lw - BAR_W, room)
  for i in range(0, len_of(viz_rows)) then
    var ry = y + i * 24 - viz_top
    if ry > y - 24 and ry < y + room then
      var o = viz_rows[i]
      if over(lx, ry, lw - BAR_W, 24) then
        if look_x != 0 or look_y != 0 then
          viz_at = i
        end
        if clicked[1] then
          chosen = o
        end
      end
      if i == viz_at then
        fill(C_SELECT, lx + 2, ry, lw - BAR_W - 4, 24)
      end
      plate(shade(o[3]), lx + 10, ry + 6, 11, 11)
      label(fit(o[1], lw - 150), lx + 30, ry + 16, C_TEXT)
      if viz_need != "" or viz_group == "" then
        ink(C_DIM, 1)
        text(f_small, o[2], floor(lx + lw - BAR_W - 10 - text_width(f_small, o[2])), floor(ry + 16))
      end
    end
  end
  window_unclip()
  if len_of(viz_rows) == 0 then
    label("Nothing found. The block " + ["Arc Code", "Own Formula", "Send a Signal"][viz_page()] + " can do everything else.", lx + 14, y + 20, C_DIM)
  end
  fill(C_LINE, x, y + room, w, 1)
  if viz_at < len_of(viz_rows) then
    var o = viz_rows[viz_at]
    bold(o[1], x + 12, y + room + 18, C_WHITE)
    paragraph(o[4], x + 12, y + room + 26, w - 24, C_TEXT)
    if enter then
      chosen = o
    end
  end
  if chosen != null then
    var spot = viz_find
    viz_find = null
    focus = ""
    viz_take(chosen, spot)
  end
  hits = []
  fresh = []
  clicked[1] = 0
  wheel = 0
end
fn viz_group_row(words, color, x, y, h, on) then
  if on and viz_need == "" then
    fill(C_SELECT, x + 3, y, 163, h)
  elif over(x, y, 168, h) then
    fill(C_ROW, x + 3, y, 163, h)
  end
  plate(shade(color), x + 10, y + h / 2 - 4, 8, 8)
  ink(C_TEXT, 1)
  text(f_small, words, x + 25, floor(y + h / 2 + 4))
  if over(x, y, 168, h) and clicked[1] then
    viz_at = 0
    viz_top = 0.0
    focus_text = ""
    focus_at = 0
    focus_from = 0
    viz_need = ""
    return true
  end
  return false
end
fn viz_take(o, spot) then        # puts the chosen block in and connects it
  viz_link = null
  if cut(o[0], 0, 6) == "ready:" then
    viz_insert(read_text(READY_FOLDER + "/" + cut(o[0], 6, len_of(o[0])) + ".visual"), spot[2], spot[3])
    return 0
  end
  var link = spot[4]
  var n = viz_add(o[0], spot[2], spot[3], o[5])
  if link != null then
    var to = viz_first_fit(link, n)
    if link[1] == "in" or link[1] == "before" then
      n.x = n.x - VIZ_W
    end
    if to != null then
      var after = 0
      if link[1] == "way" then               # between two blocks: what came next comes after the new one
        for f in viz.flows then
          if f[0] == link[0] and f[1] == link[2] then
            after = f[2]
          end
        end
      end
      viz_connect(link, to)
      if after > 0 and len_of(shape_of(viz, n).ways) > 0 then
        append_list(viz.flows, [n.id, 0, after])
      end
      var p = viz_port(n, shape_of(viz, n), to[1], to[2])
      n.y = n.y - (p[1] - spot[3]) * (link[1] != "way")
    end
  end
end

# ---- drawing ----
fn viz_curve(a, b, c, thick) then
  ink(c, 1)
  call(gl, "glLineWidth", SIG_F, [thick * clamp(viz_k, 0.6, 1.4) * win_w / (ui_w + 0.0)])
  var bend = clamp(abs(b[0] - a[0]) * 0.5, 24, 160)
  begin_shape(3)
  for i in range(0, 19) then
    var t = i / 18.0
    var u = 1 - t
    vertex(u * u * u * a[0] + 3 * u * u * t * (a[0] + bend) + 3 * u * t * t * (b[0] - bend) + t * t * t * b[0], u * u * u * a[1] + 3 * u * u * t * a[1] + 3 * u * t * t * b[1] + t * t * t * b[1], 0)
  end
  end_shape()
end
fn viz_dot(at, c, full) then
  icon("ball", at[0] - 6, at[1] - 6, 12, shade("1B1B1B"))
  icon("ball", at[0] - 5, at[1] - 5, 10, c)
  if not full then
    icon("ball", at[0] - 3, at[1] - 3, 6, shade("333333"))
  end
end
fn viz_arrow(at, c, full) then
  ink([shade("707070"), c][full], 1)
  begin_shape(9)
  vertex(at[0] - 5, at[1] - 6, 0)
  vertex(at[0] + 6, at[1], 0)
  vertex(at[0] - 5, at[1] + 6, 0)
  end_shape()
end
fn viz_shown(kind, s) then       # what a field shows
  if s == "" and kind == "object" then
    return "nothing"
  end
  return s
end
fn viz_has_list(kind) then
  return contains(["object", "objectname", "signalname", "key", "prefab", "sound", "scene", "clip", "effect", "screen", "texture", "component", "variable", "function", "pick", "bare", "place", "picture", "item", "quest", "talk", "table", "shop", "ability", "status", "recipe", "drop", "page", "language"], kind)
end
fn viz_draw_node(n, bad) then
  var b = shape_of(viz, n)
  var x = n.x
  var y = n.y
  var h = viz_high(n, b)
  var chosen = contains(viz_sel, n.id)
  var edge = shade("151515")
  if bad != "" then
    edge = shade("FF4A3D")
  elif chosen then
    edge = C_ACCENT
  end
  var fat = 1.5 + (chosen or bad != "") * 1.2 / viz_k
  plate(edge, x - fat, y - fat, VIZ_W + fat * 2, h + fat * 2)
  plate(shade("3A3A3A"), x, y, VIZ_W, h)
  plate(shade(b.color), x, y, VIZ_W, VIZ_HEAD)
  fill(shade(b.color), x, y + VIZ_HEAD - 5, VIZ_W, 5)
  bold(fit(b.title, VIZ_W - 34), x + 14, y + 16, [1, 1, 1])
  if b.kind == "do" then
    viz_arrow([x, y + VIZ_HEAD / 2], [1, 1, 1], viz_has_before(n.id))
  end
  var ry = y + VIZ_HEAD
  if viz_named_ways(b) == 0 then
    if len_of(b.ways) == 1 then
      viz_arrow([x + VIZ_W, y + VIZ_HEAD / 2], [1, 1, 1], vis_leads_in(n.id, 0))
    end
  else
    for i in range(0, len_of(b.ways)) then
      label(b.ways[i], x + VIZ_W - 12 - text_width(f_ui, b.ways[i]), ry + 15, C_TEXT)
      viz_arrow([x + VIZ_W, ry + VIZ_ROW / 2], [1, 1, 1], vis_leads_in(n.id, i))
      ry = ry + VIZ_ROW
    end
  end
  for i in range(0, len_of(b.outs)) then
    label(b.outs[i][1], x + VIZ_W - 12 - text_width(f_ui, b.outs[i][1]), ry + 15, C_DIM)
    var used = false
    for w in viz.wires then
      used = used or (w[0] == n.id and w[1] == i)
    end
    viz_dot([x + VIZ_W, ry + VIZ_ROW / 2], viz_ink(b.outs[i][0]), used)
    ry = ry + VIZ_ROW
  end
  for i in range(0, len_of(b.ins)) then
    var kind = b.ins[i][0]
    var wired = viz_wired(n.id, i)
    label(fit(b.ins[i][1], [VIZ_LEFT - 14, VIZ_W - 20][wired]), x + 11, ry + 15, C_TEXT)
    if viz_takes_line(kind) then
      viz_dot([x, ry + VIZ_ROW / 2], viz_ink(kind), wired)
    end
    if not wired then
      viz_draw_field(n, i, kind, x + VIZ_LEFT, ry + 2, VIZ_W - VIZ_LEFT - 8, VIZ_ROW - 4)
    end
    ry = ry + VIZ_ROW
  end
end
fn viz_draw_field(n, i, kind, x, y, w, h) then
  var s = n.vals[i]
  if mat_on then
    if mat_field(kind, s, x, y, w, h) then
      return 0
    end
  end
  if kind == "bool" and (s == "true" or s == "false") then
    plate(C_FIELD_EDGE, x, y + 1, 15, 15)
    plate(C_FIELD, x + 1, y + 2, 13, 13)
    if s == "true" then
      icon("check", x + 0.5, y + 1.5, 14, C_WHITE)
    end
    label(["no", "yes"][s == "true"], x + 22, y + 13, C_DIM)
    return 0
  end
  if kind == "bare" or kind == "pick" or kind == "variable" or kind == "function" then
    plate(C_DROP, x, y, w, h)
  else
    field_plate(x, y, w, h)
  end
  var room = w - 9 - 13 * viz_has_list(kind)
  var c = C_TEXT
  var words = viz_shown(kind, s)
  if words == "nothing" and s == "" then
    c = C_DIM
  end
  label(fit(words, room), x + 5, y + 13, c)
  if viz_has_list(kind) then
    icon("down", x + w - 14, y + 4, 9, C_DIM)
  end
end
fn viz_has_before(id) then
  for f in viz.flows then
    if f[2] == id then
      return true
    end
  end
  return false
end
fn viz_draw_note(n) then
  var s = viz_size(n, shape_of(viz, n))
  var c = shade("D9B65A")
  ink(c, 0.13)
  rect(n.x, n.y, s[0], s[1])
  ink(c, [0.35, 0.7][contains(viz_sel, n.id)])
  rect(n.x, n.y, s[0], VIZ_HEAD)
  if text_width(f_ui, n.vals[0]) < s[0] - 16 then
    label(n.vals[0], n.x + 8, n.y + 16, [1, 1, 1])
  else
    paragraph(n.vals[0], n.x + 8, n.y + VIZ_HEAD + 3, s[0] - 16, C_TEXT)
  end
  ink(c, 0.6)
  begin_shape(9)
  vertex(n.x + s[0], n.y + s[1] - 12, 0)
  vertex(n.x + s[0], n.y + s[1], 0)
  vertex(n.x + s[0] - 12, n.y + s[1], 0)
  end_shape()
end
fn viz_bad_of(id) then
  for b in viz_bad then
    if b[0] == id then
      return b[1]
    end
  end
  return ""
end
fn viz_graph() then
  var x = viz_box[0]
  var y = viz_box[1]
  var w = viz_box[2]
  var h = viz_box[3]
  fill(shade("262626"), x, y, w, h)
  window_clip(x, y, w, h)
  ink([1, 1, 1], 0.03)
  var gap = 24 * viz_k
  if gap > 9 then
    var gx = viz_shift[0] - floor(viz_shift[0] / gap) * gap
    while gx < w then
      rect(x + gx, y, 1, h)
      gx = gx + gap
    end
    var gy = viz_shift[1] - floor(viz_shift[1] / gap) * gap
    while gy < h then
      rect(x, y + gy, w, 1)
      gy = gy + gap
    end
  end
  var inside = over(x, y, w, h)
  viz_mx = (mouse_x - x - viz_shift[0]) / viz_k
  viz_my = (mouse_y - y - viz_shift[1]) / viz_k
  viz_fill = null
  if inside then
    viz_fill = viz_what(viz_mx, viz_my)
  end
  push()
  translate(x + viz_shift[0], y + viz_shift[1], 0)
  scale(viz_k, viz_k, 1)
  for n in viz.nodes then
    if shape_of(viz, n).kind == "note" then
      viz_draw_note(n)
    end
  end
  for f in viz.flows then
    var a = vnode(viz, f[0])
    viz_curve(viz_port(a, shape_of(viz, a), "way", f[1]), viz_port(vnode(viz, f[2]), null, "before", 0), shade("D8D8D8"), 2.4)
  end
  for l in viz.wires then
    var a = vnode(viz, l[0])
    var b = vnode(viz, l[2])
    viz_curve(viz_port(a, shape_of(viz, a), "out", l[1]), viz_port(b, shape_of(viz, b), "in", l[3]), viz_ink(shape_of(viz, a).outs[l[1]][0]), 1.8)
  end
  # only the blocks one can see
  var left = (0 - viz_shift[0]) / viz_k
  var top = (0 - viz_shift[1]) / viz_k
  for n in viz.nodes then
    var b = shape_of(viz, n)
    if b.kind != "note" and n.x < left + w / viz_k + 20 and n.x + VIZ_W > left - 20 and n.y < top + h / viz_k + 20 and n.y + viz_high(n, b) > top - 20 then
      viz_draw_node(n, viz_bad_of(n.id))
    end
  end
  if viz_link != null then
    var n = vnode(viz, viz_link[0])
    if n == null then
      viz_link = null
    else
      var b = shape_of(viz, n)
      var from = viz_port(n, b, viz_link[1], viz_link[2])
      var to = [viz_mx, viz_my]
      if viz_find != null then
        to = [viz_find[2], viz_find[3]]
      end
      var c = viz_ink("way")
      if viz_link[1] == "out" then
        c = viz_ink(b.outs[viz_link[2]][0])
      elif viz_link[1] == "in" then
        c = viz_ink(b.ins[viz_link[2]][0])
      end
      if viz_link[1] == "in" or viz_link[1] == "before" then
        viz_curve(to, from, c, 2.4)
      else
        viz_curve(from, to, c, 2.4)
      end
      lively = true
    end
  end
  if viz_drag != null then
    if viz_drag[0] == "box" then
      ink(C_ACCENT, 0.2)
      rect(clamp(viz_drag[1], -9999999, viz_mx), clamp(viz_drag[2], -9999999, viz_my), abs(viz_mx - viz_drag[1]), abs(viz_my - viz_drag[2]))
    end
  end
  pop()
  if len_of(viz.nodes) == 0 then
    var mid = x + w / 2
    bold("Right-click anywhere to add the first block", mid - 135, y + h / 2 - 20, C_WHITE)
    label("Begin with an event, for example When a Key Is Pressed. Then draw a line from its arrow.", mid - text_width(f_ui, "Begin with an event, for example When a Key Is Pressed. Then draw a line from its arrow.") / 2, y + h / 2 + 4, C_DIM)
  end
  if viz_field != null then
    viz_typing()
  end
  if inside and viz_find == null then
    viz_input()
  end
  viz_dragging()
  viz_drops(x, y, w, h)
  window_unclip()
  if viz_fill != null and viz_drag == null and viz_link == null then
    var n = viz_fill[0]
    var b = shape_of(viz, n)
    if viz_bad_of(n.id) != "" then
      hint("viz" + to_string(n.id), viz_bad_of(n.id))
    elif viz_fill[1] == "field" then
      if len_of(b.ins[viz_fill[2]][1]) > 0 then
        hint("viz" + to_string(n.id) + "f" + to_string(viz_fill[2]), b.ins[viz_fill[2]][1] + ": " + n.vals[viz_fill[2]])
      end
    elif viz_fill[1] == "body" then
      hint("viz" + to_string(n.id), b.help)
    end
  end
end
# The field being typed into is drawn large enough to read, however small the blocks are.
fn viz_typing() then
  var n = vnode(viz, viz_field[0])
  if n == null or focus != ["viz field", "mat field", "talk field"][viz_page()] then
    viz_field = null
    return 0
  end
  var b = shape_of(viz, n)
  var fx = viz_box[0] + viz_shift[0] + (n.x + VIZ_LEFT) * viz_k
  var fy = viz_box[1] + viz_shift[1] + viz_port(n, b, "in", viz_field[1])[1] * viz_k - 10
  var fw = clamp(text_width(f_ui, focus_text) + 30, clamp((VIZ_W - VIZ_LEFT - 8) * viz_k, 90, 999), 460)
  if b.kind == "note" then
    fx = viz_box[0] + viz_shift[0] + n.x * viz_k + 2
    fy = viz_box[1] + viz_shift[1] + n.y * viz_k
    fw = 280
  end
  var tab = was_hit(hits, "tab")
  if draw_typing(fx, fy, fw, 20) == 1 then
    viz_set(n, viz_field[1], focus_text)
    viz_field = null
    if tab then                      # on to the next field
      for i in range(0, len_of(b.ins)) then
        if viz_field == null and i > viz_from_field and i < len_of(b.ins) then
          if not viz_wired(n.id, i) and not contains(["bare", "pick", "variable", "function"], b.ins[i][0]) then
            viz_type_into(n, i)
          end
        end
      end
    end
  end
end
var viz_from_field = 0
fn viz_type_into(n, i) then
  viz_field = [n.id, i]
  viz_from_field = i
  focus_on(["viz field", "mat field", "talk field"][viz_page()], n.vals[i])
end
fn viz_set(n, i, words) then     # writes a field, and what depends on it
  words = vis_plain(words)
  var old = n.vals[i]
  if old == words then
    return 0
  end
  var b = shape_of(viz, n)
  if b.ins[i][0] == "name" then     # a function: all blocks that use it follow
    words = file_name(trim(words))
    if words == "" then
      return 0
    end
    n.vals[i] = words
    for m in viz.nodes then
      if m.type == "call" and m.vals[0] == old then
        m.vals[0] = words
      end
    end
  elif b.kind == "note" then
    n.vals[i] = words
  else
    n.vals[i] = trim(words)
  end
  viz_tidy_up()
end
fn viz_options(kind, b, i) then
  var known = []
  if kind == "place" or kind == "picture" then
    return mat_options(kind)
  end
  if kind == "bare" or kind == "pick" then
    var out = []
    for o in b.ins[i][3] then
      append_list(out, [o, o])
    end
    return out
  elif kind == "variable" then
    var out = []
    for a in viz.vars then
      append_list(out, [a[0], a[0]])
    end
    for f in vis_functions(viz) then
      for w in f[1] then
        append_list(out, [w, w + "   (input of " + f[0] + ")"])
      end
    end
    if len_of(out) == 0 then
      append_list(out, ["", "Make a variable on the left first"])
    end
    return out
  elif kind == "function" then
    var out = []
    for f in vis_functions(viz) then
      append_list(out, [f[0], nice_name(f[0])])
    end
    if len_of(out) == 0 then
      append_list(out, ["", "Add the block Function first, from Events"])
    end
    return out
  elif kind == "object" then
    known = [["me", "This object"], ["other", "The other one, in touch events"], ["camera", "The camera"]]
    for a in viz.vars then
      if a[1] == "object" then
        append_list(known, [a[0], "Variable " + a[0]])
      end
    end
    append_list(known, ["-", ""])
    append_list(known, ["", "In this scene"])
  elif kind == "signalname" then
    var out = []
    for s in ["on", "off", "toggle", "add", "hurt", "heal", "explode", "noise"] then
      append_list(out, [s, s])
    end
    return out
  elif kind == "component" then
    var out = []
    for e in catalog then
      append_list(out, [e.kind, e.title])
    end
    return out
  end
  var list = words_for([kind, "object"][kind == "objectname"])
  for k in range(2, len_of(list)) then
    append_list(known, list[k])
  end
  return known
end
fn viz_click_field(n, i) then
  var b = shape_of(viz, n)
  if viz_wired(n.id, i) then
    return 0
  end
  var kind = b.ins[i][0]
  var fx = viz_mx - n.x - VIZ_LEFT
  if mat_on then
    if mat_click(n, i, kind) then
      return 0
    end
  end
  if kind == "bool" and (n.vals[i] == "true" or n.vals[i] == "false") and fx < 19 then
    viz_set(n, i, ["true", "false"][n.vals[i] == "true"])
    return 0
  end
  if viz_has_list(kind) then
    if contains(["bare", "pick", "variable", "function", "place", "picture"], kind) or fx > VIZ_W - VIZ_LEFT - 24 then
      viz_menu = [n.id, i]
      open_menu(["viz field", "mat field", "talk field"][viz_page()], viz_options(kind, b, i), mouse_x - 20, mouse_y + 10, 130)
      return 0
    end
  end
  viz_type_into(n, i)
end
fn viz_input() then
  var at = viz_fill
  if wheel != 0 then               # towards the mouse
    var k = clamp(viz_k * (1.0 + 0.12 * wheel), 0.25, 2.0)
    viz_shift = [mouse_x - viz_box[0] - viz_mx * k, mouse_y - viz_box[1] - viz_my * k]
    viz_k = k
    wheel = 0
  end
  if clicked[2] then
    viz_drag = ["shift", 0]
  elif clicked[3] then
    viz_drag = ["shift", 1, mouse_x, mouse_y, at]          # a menu, when the mouse does not move
  elif clicked[1] then
    if at == null then
      if held[353] or held[352] then
        viz_drag = ["box", viz_mx, viz_my]
      else
        viz_sel = []
        viz_drag = ["shift", 0]
      end
    elif contains(["way", "out", "in", "before"], at[1]) then
      viz_link = [at[0].id, at[1], at[2]]
      if at[1] == "in" then                                 # takes the end of a line that is there already
        var w = vis_wire_to(viz, at[0].id, at[2])
        if w != null then
          viz_link = [w[0], "out", w[1]]
          viz_drop_line("in", at[0].id, at[2])
        end
      end
      viz_drag = ["link", mouse_x, mouse_y]
    elif at[1] == "corner" then
      viz_drag = ["size", at[0].id]
      viz_sel = [at[0].id]
    else
      var id = at[0].id
      var b = shape_of(viz, at[0])
      if held[353] or held[352] then
        if contains(viz_sel, id) then
          viz_sel = without(viz_sel, id)
        else
          append_list(viz_sel, id)
        end
        return 0
      end
      if at[1] == "field" then
        viz_sel = [id]
        viz_click_field(at[0], at[2])
        return 0
      end
      if clicks == 2 then
        viz_open_node(at[0], b)
        return 0
      end
      if not contains(viz_sel, id) then
        viz_sel = [id]
      end
      var moved = []
      for n in viz.nodes then
        if contains(viz_sel, n.id) then
          append_list(moved, [n, n.x, n.y])
          if shape_of(viz, n).kind == "note" then           # a note takes along what lies on it
            var s = viz_size(n, shape_of(viz, n))
            for m in viz.nodes then
              if not contains(viz_sel, m.id) and m.x >= n.x and m.y >= n.y and m.x < n.x + s[0] and m.y < n.y + s[1] then
                append_list(moved, [m, m.x, m.y])
              end
            end
          end
        end
      end
      viz_drag = ["move", viz_mx, viz_my, moved]
    end
  end
end
fn viz_open_node(n, b) then      # double click
  if b.kind == "note" then
    viz_type_into(n, 0)
  elif n.type == "call" then
    for f in vis_functions(viz) then
      if f[0] == n.vals[0] then
        viz_sel = [f[2].id]
        viz_see(f[2].id)
      end
    end
  elif cut(n.type, 0, 4) == "own:" then
    var name = cut(n.type, 4, len_of(n.type))
    for f in own_files then
      var rows = split_string(read_text(f), "\n")
      for i in range(0, len_of(rows)) then
        if cut(rows[i], 0, len_of(name) + 4) == "fn " + name + "(" then
          save_code()
          open_code(f)
          set_cursor(i, 0, false)
          see_cursor(20)
          show_tab("Script")
        end
      end
    end
  end
end
fn viz_dragging() then
  if viz_drag == null then
    return 0
  end
  var what = viz_drag[0]
  if what == "shift" then
    if button[1] or button[2] or button[3] then
      viz_shift = [viz_shift[0] + look_x, viz_shift[1] + look_y]
    else
      if viz_drag[1] == 1 then
        if abs(mouse_x - viz_drag[2]) + abs(mouse_y - viz_drag[3]) < 5 then
          viz_right_click(viz_drag[4])
        end
      end
      viz_drag = null
    end
  elif what == "move" then
    for m in viz_drag[3] then
      m[0].x = round_to(m[1] + viz_mx - viz_drag[1], [6.0, 1.0][held[352] != 0])
      m[0].y = round_to(m[2] + viz_my - viz_drag[2], [6.0, 1.0][held[352] != 0])
    end
    if not button[1] then
      viz_drag = null
    end
  elif what == "size" then
    var n = vnode(viz, viz_drag[1])
    while len_of(n.vals) < 3 then
      append_list(n.vals, "0")
    end
    n.vals[1] = num(clamp(floor(viz_mx - n.x), 80, 6000))
    n.vals[2] = num(clamp(floor(viz_my - n.y), 40, 4000))
    if not button[1] then
      viz_drag = null
    end
  elif what == "box" then
    if not button[1] then
      var x0 = clamp(viz_drag[1], -9999999, viz_mx)
      var x1 = clamp(viz_drag[1], viz_mx, 9999999)
      var y0 = clamp(viz_drag[2], -9999999, viz_my)
      var y1 = clamp(viz_drag[2], viz_my, 9999999)
      viz_sel = []
      for n in viz.nodes then
        var s = viz_size(n, shape_of(viz, n))
        if n.x < x1 and n.x + s[0] > x0 and n.y < y1 and n.y + s[1] > y0 then
          append_list(viz_sel, n.id)
        end
      end
      viz_drag = null
    end
  elif what == "link" then
    if not button[1] then
      viz_end_link()
    end
  end
end
fn viz_end_link() then           # the line was let go
  var moved = abs(mouse_x - viz_drag[1]) + abs(mouse_y - viz_drag[2]) > 6
  viz_drag = null
  if viz_link == null then
    return 0
  end
  var at = null
  if in_box(viz_box) then
    at = viz_what(viz_mx, viz_my)
  end
  if not moved then
    viz_link = null
    return 0
  end
  if at != null then
    if shape_of(viz, at[0]).kind == "note" then
      at = null
    end
  end
  if at == null and in_box(viz_box) then
    open_blocks(viz_link)
    return 0
  end
  if at != null then
    var to = null
    if (viz_link[1] == "way" and at[1] == "before") or (viz_link[1] == "before" and at[1] == "way") or (viz_link[1] == "out" and at[1] == "in") or (viz_link[1] == "in" and at[1] == "out") then
      to = [at[0].id, at[1], at[2]]
    elif viz_link[1] == "out" and at[1] == "field" then
      if viz_takes_line(shape_of(viz, at[0]).ins[at[2]][0]) then
        to = [at[0].id, "in", at[2]]
      end
    else
      to = viz_first_fit(viz_link, at[0])
    end
    if to != null then
      viz_connect(viz_link, to)
    end
  end
  viz_link = null
end
fn viz_right_click(at) then
  if at == null then
    open_blocks(null)
    return 0
  end
  var id = at[0].id
  if not contains(viz_sel, id) then
    viz_sel = [id]
  end
  var out = []
  if contains(["way", "out", "in", "before"], at[1]) then
    append_list(out, ["viz cutport " + at[1] + " " + to_string(id) + " " + to_string(at[2]), "Remove This Line"])
    append_list(out, ["-", ""])
  end
  append_list(out, ["viz double", "Duplicate", "Ctrl+D"])
  append_list(out, ["viz copy", "Copy", "Ctrl+C"])
  append_list(out, ["viz cut", "Remove All Its Lines"])
  append_list(out, ["viz delete", "Delete", "Del"])
  if mat_on or talk_on then
    for o in out then
      o[0] = join(split_string(o[0], "viz "), ["mat ", "talk "][talk_on])
    end
  end
  open_menu("action", out, mouse_x, mouse_y, 170)
end
fn viz_drops(x, y, w, h) then    # things from the other panels become blocks
  for d in [[["prefab", "spawn", 0], ["sound", "sound", 0], ["thing", "find", 0], ["clip", "clip_play", 1], ["effect", "effect", 0], ["screen", "screen_show", 0], ["scene", "scene", 0], ["picture", "show_picture", 0], ["variable", "", 0]], [["picture", "mat:picture", 0]], [["picture", "talk:say", 2], ["sound", "talk:say", 2], ["thing", "talk:signal", 0]]][viz_page()] then
    if carried_over(d[0], x, y, w, h) then
      ink(C_ACCENT, 0.12)
      rect(x, y, w, h)
    end
    if dropped_on(d[0], x, y, w, h) then
      var words = carry[1]
      if d[0] == "thing" then
        words = thing_by_id(carry[1]).name
      end
      carry = null
      if d[0] == "variable" then
        viz_drop_at = [viz_mx, viz_my]
        var kind = vis_var(viz, words)[1]
        var out = [["viz drop get " + words, "Get " + words], ["viz drop set " + words, "Set " + words]]
        if kind == "number" or kind == "slider" then
          append_list(out, ["viz drop change " + words, "Change " + words])
        elif kind == "bool" then
          append_list(out, ["viz drop flip " + words, "Flip " + words])
        end
        open_menu("action", out, mouse_x, mouse_y, 130)
      elif viz_fill != null and (d[0] == "thing" or d[0] == "prefab" or d[0] == "sound" or mat_on or talk_on) then
        if viz_fill[1] == "field" then
          viz_set(viz_fill[0], viz_fill[2], words)          # onto a field: written into it
        end
      elif d[2] == 2 then
        viz_add(d[1], viz_mx, viz_my, [["", "Hello!", words], ["", "Hello!", "", words]][d[0] == "sound"])
      elif d[2] == 1 then
        viz_add(d[1], viz_mx, viz_my, ["me", words])
      else
        viz_add(d[1], viz_mx, viz_my, [words])
      end
    end
  end
end
fn viz_keys() then
  if active_tab != ["Visual", "Shader", "Talk"][viz_page()] or focus != "" or menu != null or naming != "" or finder or viz_find != null or tap then
    return 0
  end
  if held[352] then
    for k in [["c", "copy"], ["v", "paste"], ["d", "double"], ["a", "all"]] then
      if was_hit(fresh, k[0]) then
        viz_action(k[1])
      end
    end
    if was_hit(fresh, "x") then
      viz_action("copy")
      viz_action("delete")
    end
    return 0
  end
  if was_hit(fresh, "delete") or was_hit(fresh, "backspace") then
    viz_action("delete")
  elif was_hit(fresh, "space") or was_hit(fresh, "tab") then
    open_blocks(null)
    typed = ""
  elif was_hit(fresh, "f") then
    viz_action("frame")
  elif was_hit(fresh, "esc") then
    viz_sel = []
  end
end

# ---- the panel ----
fn visual_panel(x, y, w, h) then
  fill(C_PANEL, x, y, w, 27)
  if viz == null then
    visual_welcome(x, y, w, h)
    return 0
  end
  if picked != null then
    if picked[0] == "viz field" and viz_menu != null then
      var n = vnode(viz, viz_menu[0])
      if n != null then
        viz_set(n, viz_menu[1], [picked[1], ""][picked[1] == "(none)"])
      end
      picked = null
      viz_menu = null
    end
  end
  icon("visual", x + 8, y + 6, 15, shade("8FD18A"))
  var other = ui_choice("viz open", viz.name, viz.name, visual_options(), x + 28, y + 4, clamp(w * 0.2, 90, 170), 19)
  if other != viz.name then
    open_visual(other)
  end
  var bx = x + 34 + clamp(w * 0.2, 90, 170)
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
  if icon_button("dots", x + w - 26, y + 4, 20, 19, false, "") then
    open_menu("action", [["viz code", "Show as Arc Code"], ["viz to arc", "Make an Arc Script of It"], ["-", ""], ["viz own", "Write Your Own Blocks in Arc..."], ["new visual", "New Visual Script..."], ["-", ""], ["viz manual", "Manual: Visual Scripting"]], mouse_x - 200, y + 26, 200)
  end
  if len_of(viz_bad) > 0 then
    var words = [to_string(len_of(viz_bad)) + " problems", "1 problem"][len_of(viz_bad) == 1]
    icon("error", x + w - 126, y + 6, 14, C_RED)
    icon("mark", x + w - 126, y + 6, 14, C_WHITE)
    label(words, x + w - 107, y + 18, C_TEXT)
    if over(x + w - 128, y + 3, 96, 21) then
      hint("viz bad", viz_bad[0][1])
      if clicked[1] then
        if vnode(viz, viz_bad[0][0]) != null then
          viz_sel = [viz_bad[0][0]]
          viz_see(viz_bad[0][0])
        end
      end
    end
  end
  y = y + 27
  h = h - 27
  var side = 226
  if w < 620 then
    side = 0
  end
  var first = viz_box[2] == 0
  viz_box = [x + side + [0, 1][side > 0], y, w - side - [0, 1][side > 0], h]
  if first then
    viz_frame([])
  end
  viz_graph()
  if side > 0 then
    viz_side(x, y, side, h)
  end
  viz_keys()
end
fn visual_options() then
  var out = []
  for f in visuals then
    append_list(out, [cut(f, 0, len_of(f) - 7), cut(f, 0, len_of(f) - 7)])
  end
  return out
end
fn visual_welcome(x, y, w, h) then
  var mid = x + w / 2
  bold("Visual Scripting", mid - 52, y + 50, C_WHITE)
  var words = "Put blocks together instead of writing code. Choose a ready one or begin with an empty page."
  label(words, mid - text_width(f_ui, words) / 2, y + 72, C_DIM)
  if main_button("New Visual Script...", mid - 80, y + 88, 160, 26) then
    do_action("new visual")
  end
  var gy = y + 134
  if len_of(visuals) > 0 then
    label("In this project", mid - 160, gy, C_DIM)
    for f in visuals then
      if gy < y + h - 34 then
        gy = gy + 24
        if list_button("visual", nice_name(cut(f, 0, len_of(f) - 7)), mid - 160, gy - 16, 320) then
          open_visual(cut(f, 0, len_of(f) - 7))
          return 0
        end
      end
    end
    gy = gy + 30
  end
  if gy < y + h - 60 then
    label("Ready ones to begin with", mid - 160, gy, C_DIM)
  end
  var i = 0
  for r in ready_visuals() then
    var bx = mid - 160 + (i - floor(i / 2) * 2) * 164
    var by = gy + 8 + floor(i / 2) * 25
    if by < y + h - 26 then
      if list_button("plus", r[1], bx, by, 156) then
        do_action("new visual " + r[0])
      end
      if over(bx, by, 156, 21) then
        hint(r[0], r[2])
      end
    end
    i = i + 1
  end
end
var VIZ_KINDS = [["number", "Number"], ["slider", "Slider"], ["bool", "Yes or No"], ["words", "Words"], ["list", "List"], ["object", "Object"], ["prefab", "Prefab"], ["sound", "Sound"], ["scene", "Scene"], ["key", "Key"], ["color", "Color"], ["vector", "X Y Z"]]
var viz_side_top = 0.0
fn viz_side(x, y, w, h) then
  fill(C_PANEL, x, y, w, h)
  bold("Variables", x + 10, y + 19, C_WHITE)
  var kinds = []
  for k in VIZ_KINDS then
    append_list(kinds, ["viz newvar " + k[0], k[1]])
  end
  if ui_choice("action", "", "Add", kinds, x + w - 66, y + 5, 58, 19) != "" then
    picked = null
  end
  var full = len_of(viz.vars) * 69
  var low = clamp(h * 0.4, 110, 190)
  if len_of(viz_sel) != 1 then
    low = 74
  end
  var room = h - 32 - low
  y = y + 30
  if over(x, y, w, room) then
    viz_side_top = viz_side_top - wheel * 40
  end
  viz_side_top = clamp(viz_side_top, 0, clamp(full - room, 0, 99999))
  viz_side_top = scrollbar("viz side", x + w - BAR_W, y, room, full, viz_side_top)
  window_clip(x, y, w, room)
  if len_of(viz.vars) == 0 then
    paragraph("A variable remembers something: points, a speed, whether a door is open. Each one appears in the Inspector too.", x + 10, y + 4, w - 20, C_DIM)
  end
  var ry = y - viz_side_top
  var gone = -1
  for i in range(0, len_of(viz.vars)) then
    var a = viz.vars[i]
    var id = "viz var " + to_string(i)
    if icon_button("list", x + 6, ry + 1, 18, 19, false, "Drag it onto the page") then
      pick_up("variable", a[0], a[0])
    end
    var name = ui_text(id, a[0], x + 26, ry, w - 26 - 96, 19)
    if name != a[0] then
      name = file_name(trim(name))
      if name == "" or vis_var(viz, name) != null or contains(["me", "other", "value", "dt", "result", "halt", "waiting", "signal_name", "self", "camera", "end", "if", "then", "for", "while", "not", "and", "or", "fn", "var", "in", "class", "return", "true", "false", "null"], name) or vis_whole(cut(name, 0, 1)) then
        complain("Choose another name. It may be taken, or mean something else already.")
      else
        var old = a[0]
        a[0] = name
        viz_rename_word(old, name)
      end
    end
    var kind = ui_choice(id + " kind", a[1], word_for(VIZ_KINDS, a[1]), VIZ_KINDS, x + w - 92, ry, 64, 18)
    if kind != a[1] then
      a[1] = kind
      a[2] = ""
      viz_tidy_up()
    end
    if icon_button("close", x + w - 27, ry, 16, 19, false, "Remove") then
      gone = i
    end
    ry = ry + 22
    if a[1] == "bool" then
      a[2] = ["false", "true"][ui_check(a[2] == "true", x + 26, ry + 1) != 0]
      label("at the start", x + 48, ry + 13, C_DIM)
    elif contains(["object", "prefab", "sound", "scene", "key"], a[1]) then
      a[2] = ui_pick(id + " value", a[2], a[1], [a[1], "thing"][a[1] == "object"], x + 26, ry, w - 53, 19)
    else
      a[2] = ui_text(id + " value", a[2], x + 26, ry, w - 53, 19)
      if a[2] == "" and focus != id + " value" then
        label(word_for([["list", "empty list"], ["words", "no words yet"], ["number", "0"]], a[1]), x + 31, ry + 14, C_DIM)
      end
    end
    ry = ry + 22
    a[3] = vis_plain(ui_text(id + " help", a[3], x + 26, ry, w - 53, 19))
    if a[3] == "" and focus != id + " help" then
      label(["What it is for", "What it is for (0 to 20)"][a[1] == "slider"], x + 31, ry + 14, C_DIM)
    end
    ry = ry + 25
  end
  if gone >= 0 then
    var left = []
    for i in range(0, len_of(viz.vars)) then
      if i != gone then
        append_list(left, viz.vars[i])
      end
    end
    viz.vars = left
    viz_tidy_up()
  end
  window_unclip()
  y = y + room
  fill(C_LINE, x, y, w, 1)
  window_clip(x, y + 1, w, low)
  if len_of(viz_sel) == 1 then
    var n = vnode(viz, viz_sel[0])
    if n != null then
      var b = shape_of(viz, n)
      bold(fit(b.title, w - 20), x + 10, y + 19, C_WHITE)
      var used = paragraph(b.help, x + 10, y + 26, w - 20, C_TEXT)
      if viz_bad_of(n.id) != "" then
        paragraph(viz_bad_of(n.id), x + 10, y + 32 + used, w - 20, C_RED)
      end
    end
  elif len_of(viz_sel) > 1 then
    label(to_string(len_of(viz_sel)) + " blocks selected", x + 10, y + 19, C_DIM)
  else
    paragraph("Right-click: add a block. Drag from an arrow or dot: connect. Shift and drag: select several. Wheel: zoom.", x + 10, y + 8, w - 20, C_DIM)
  end
  window_unclip()
end
