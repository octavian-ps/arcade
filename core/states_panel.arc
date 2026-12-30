# The Animator panel: states as boxes, the ways between them as arrows.
import "./timeline.arc"

var plan = null                  # the States that are open
var plan_saved = ""
var plan_of = 0                  # the object whose Animator was opened last
var plan_sel = null              # ["state", number], ["way", number] or ["any", 0]
var plan_link = null             # a new way is being drawn from this state
var plan_shift = [0.0, 0.0]
var plan_drag = null
var plan_spot = [0.0, 0.0]       # where the right mouse button was pressed, for a new state
var BOX_W = 138
var BOX_H = 38
var ANY_INK = shade("3F8F7A")

fn keep_plan() then
  if plan != null then
    var words = states_text(plan)
    if words != plan_saved then
      write_text(own_file(states_path(plan.name)), words)
      plan_saved = words
    end
  end
end
fn open_plan(name) then
  keep_plan()
  plan_sel = null
  plan_link = null
  plan_drag = null
  plan_shift = [0.0, 0.0]
  plan = null
  if name != "" and exists(states_path(name)) then
    plan = states_from(name, read_text(states_path(name)))
    plan_saved = states_text(plan)
  end
end
fn follow_plan() then            # another object with an Animator was chosen
  var t = anim_thing(thing_by_id(sel))
  if t == null or plan_drag != null then
    return 0
  end
  if t.id != plan_of then
    plan_of = t.id
    var p = part_of(t, "animator")
    if p != null then
      open_plan(value_of(p, "states", ""))
    end
  end
end
fn free_state(word) then         # a name no other state has
  var name = word
  var n = 1
  while state_named(plan, name) != null then
    n = n + 1
    name = word + " " + to_string(n)
  end
  return name
end
fn add_state(clip) then
  var word = nice_name(clip)
  if clip == "" then
    word = "State"
  end
  append_list(plan.states, [free_state(word), clip, 1.0, plan_spot[0], plan_spot[1]])
  if len_of(plan.states) == 1 then
    plan.first = plan.states[0][0]
  end
  plan_sel = ["state", len_of(plan.states) - 1]
  plan_spot = [plan_spot[0] + 24, plan_spot[1] + 56]
end
fn plan_action(what) then
  if plan == null then
    return 0
  end
  var w = split_string(what + " -", " ")
  var rest = cut(what, len_of(w[0]) + 1, len_of(what))
  if w[0] == "new" then
    add_state(rest)
  elif w[0] == "param" then
    var word = rest
    var n = 1
    while param_named(plan, word) != null then
      n = n + 1
      word = rest + to_string(n)
    end
    append_list(plan.params, [word, rest, 0.0])
  elif plan_sel == null then
    return 0
  elif w[0] == "link" then
    plan_link = plan_name(plan_sel)
  elif w[0] == "first" then
    plan.first = plan.states[plan_sel[1]][0]
  elif w[0] == "clip" then
    show_clip(plan.states[plan_sel[1]][1])
  elif w[0] == "delete" then
    drop_plan_sel()
  end
end
fn show_clip(name) then
  if name != "" and exists(clip_path(name)) then
    if thing_by_id(anim_root) == null then
      anim_root = plan_of
    end
    open_clip(name)
    show_tab("Animation")
  end
end
fn plan_name(s) then
  if s[0] == "any" then
    return "*"
  end
  return plan.states[s[1]][0]
end
fn drop_plan_sel() then
  var left = []
  if plan_sel[0] == "way" then
    for i in range(0, len_of(plan.ways)) then
      if i != plan_sel[1] then
        append_list(left, plan.ways[i])
      end
    end
    plan.ways = left
  elif plan_sel[0] == "state" then
    var name = plan.states[plan_sel[1]][0]
    for w in plan.ways then
      if w[0] != name and w[1] != name then
        append_list(left, w)
      end
    end
    plan.ways = left
    var kept = []
    for s in plan.states then
      if s[0] != name then
        append_list(kept, s)
      end
    end
    plan.states = kept
    if plan.first == name then
      plan.first = ""
      if len_of(kept) > 0 then
        plan.first = kept[0][0]
      end
    end
  end
  plan_sel = null
end
fn rename_state(old, name) then
  name = trim(name)
  if name == "" or name == "*" or state_named(plan, name) != null then
    return 0
  end
  state_named(plan, old)[0] = name
  for w in plan.ways then
    for i in [0, 1] then
      if w[i] == old then
        w[i] = name
      end
    end
  end
  if plan.first == old then
    plan.first = name
  end
end
fn rename_param(p, name) then
  var clean = ""
  for c in name then
    if is_letter(c) then
      clean = clean + c
    end
  end
  if clean == "" or param_named(plan, clean) != null then
    return 0
  end
  for w in plan.ways then
    for c in w[4] then
      if c[0] == p[0] then
        c[0] = clean
      end
    end
  end
  p[0] = clean
end
# Everything a state can play: clips, and the movements of the Blender models on the object.
fn play_options() then
  var out = [["(none)", "Nothing"], ["-", ""], ["", "Clips"]]
  for f in clips then
    append_list(out, [cut(f, 0, len_of(f) - 5), cut(f, 0, len_of(f) - 5)])
  end
  var t = thing_by_id(plan_of)
  if t != null then
    if has_sprite(t) then
      append_list(out, ["", "Movements of the Sprite"])
      for m in flat_pic(flat_text(part_of(t, "sprite"), "picture", "")).moves then
        append_list(out, [m.name, m.name])
      end
    end
    for b in branch(t) then
      if ends_with(b.shape, ".mesh") then
        append_list(out, ["", "Movements of " + b.name])
        for m in model_of(b.shape).moves then
          append_list(out, [m[0], m[0]])
        end
      end
    end
  end
  return out
end
fn box_at(name) then             # the middle of a box on screen
  var p = plan.any
  if name != "*" then
    var s = state_named(plan, name)
    if s == null then
      return null
    end
    p = [s[3], s[4]]
  end
  return [plan_box[0] + plan_shift[0] + p[0] + BOX_W / 2.0, plan_box[1] + plan_shift[1] + p[1] + BOX_H / 2.0]
end
var plan_box = [0, 0, 1, 1]
fn way_line(w) then              # [x0, y0, x1, y1], a little to the side, so that there and back do not cover each other
  var a = box_at(w[0])
  var b = box_at(w[1])
  if a == null or b == null then
    return null
  end
  var dx = b[0] - a[0]
  var dy = b[1] - a[1]
  var far = (dx * dx + dy * dy) ^ 0.5 + 0.001
  var sx = 0 - dy / far * 8
  var sy = dx / far * 8
  return [a[0] + sx, a[1] + sy, b[0] + sx, b[1] + sy]
end
fn off_line(l, px, py) then      # how far a point is from it
  var dx = l[2] - l[0]
  var dy = l[3] - l[1]
  var k = clamp(((px - l[0]) * dx + (py - l[1]) * dy) / (dx * dx + dy * dy + 0.001), 0, 1)
  return ((l[0] + dx * k - px) ^ 2 + (l[1] + dy * k - py) ^ 2) ^ 0.5
end
fn draw_way(l, c) then
  ink(c, 1)
  line_2d(l[0], l[1], l[2], l[3], 1.6)
  var dx = l[2] - l[0]
  var dy = l[3] - l[1]
  var far = (dx * dx + dy * dy) ^ 0.5 + 0.001
  dx = dx / far * 7
  dy = dy / far * 7
  var mx = (l[0] + l[2]) / 2
  var my = (l[1] + l[3]) / 2
  begin_shape(9)
  vertex(mx + dx, my + dy, 0)
  vertex(mx - dx - dy, my - dy + dx, 0)
  vertex(mx - dx + dy, my - dy - dx, 0)
  end_shape()
end
fn animator_panel(x, y, w, h) then
  follow_plan()
  if plan == null then
    no_animator(x, y, w)
    return 0
  end
  var side = clamp(floor(w * 0.22), 170, 230)
  var info = clamp(floor(w * 0.28), 220, 300)
  if w < 560 then                  # narrow: the graph is worth more than the lists
    side = 0
  end
  plan_params(x, y, side, h)
  plan_box = [x + side + 1, y, w - side - info - 2, h]
  plan_graph()
  fill(C_LINE, x + w - info, y, 1, h)
  window_clip(x + w - info + 1, y, info - 1, h)
  plan_details(x + w - info + 10, y + 8, info - 20)
  window_unclip()
end
fn no_animator(x, y, w) then
  var t = thing_by_id(sel)
  if t == null then
    label("Select an object to give it an Animator.", x + 14, y + 26, C_DIM)
    return 0
  end
  label("An Animator for " + fit(t.name, 200), x + 14, y + 22, C_TEXT)
  if ui_button("Create Animator...", x + 14, y + 34, 150, 24) then
    do_action("new animator")
  end
  paragraph("An Animator switches between clips by itself: from stand to walk when the object moves, to jump when a script or another object sends the signal jump.", x + 14, y + 70, clamp(w - 28, 60, 520), C_DIM)
end
fn plan_params(x, y, w, h) then
  if w == 0 then
    return 0
  end
  window_clip(x, y, w, h)
  bold("Params", x + 10, y + 20, C_WHITE)
  if ui_choice("action", "", "Add", param_menu(), x + w - 68, y + 5, 60, 20) != "" then
    picked = null
  end
  y = y + 32
  var gone = null
  for i in range(0, len_of(plan.params)) then
    var p = plan.params[i]
    var name = ui_text("param name " + to_string(i), p[0], x + 8, y, w - 92, 19)
    if name != p[0] then
      rename_param(p, name)
    end
    if p[1] == "number" then
      p[2] = ui_number("param " + to_string(i), p[2], 0.1, x + w - 80, y, 50, 19)
    elif p[1] == "switch" then
      p[2] = 0.0 + (ui_check(p[2] != 0, x + w - 80, y + 2) != 0)
    else
      ink(C_DIM, 1)
      text(f_small, ["signal", "measured"][p[1] != "signal"], x + w - 80, y + 13)
    end
    if icon_button("close", x + w - 26, y, 20, 19, false, "Remove") then
      gone = p[0]
    end
    y = y + 23
  end
  if len_of(plan.params) == 0 then
    paragraph("Params decide when the arrows are followed. Speed over Ground, for example, tells whether it walks.", x + 10, y, w - 20, C_DIM)
  end
  if gone != null then
    var left = []
    for p in plan.params then
      if p[0] != gone then
        append_list(left, p)
      end
    end
    plan.params = left
    for v in plan.ways then
      var conds = []
      for c in v[4] then
        if c[0] != gone then
          append_list(conds, c)
        end
      end
      v[4] = conds
    end
  end
  window_unclip()
end
fn param_menu() then
  var out = []
  for k in PARAM_KINDS then
    append_list(out, ["plan param " + k[0], k[1]])
  end
  return out
end
fn plan_graph() then
  var x = plan_box[0]
  var y = plan_box[1]
  var w = plan_box[2]
  var h = plan_box[3]
  fill(shade("2A2A2A"), x, y, w, h)
  window_clip(x, y, w, h)
  ink([1, 1, 1], 0.035)
  var gx = plan_shift[0] - floor(plan_shift[0] / 24.0) * 24
  while gx < w then
    rect(x + gx, y, 1, h)
    gx = gx + 24
  end
  var gy = plan_shift[1] - floor(plan_shift[1] / 24.0) * 24
  while gy < h then
    rect(x, y + gy, w, 1)
    gy = gy + 24
  end
  var inside = over(x, y, w, h)
  # what is under the mouse: boxes first
  var hot = null
  if inside then
    for i in range(0, len_of(plan.ways)) then
      var l = way_line(plan.ways[i])
      if l != null then
        if off_line(l, mouse_x, mouse_y) < 6 then
          hot = ["way", i]
        end
      end
    end
    for i in range(-1, len_of(plan.states)) then
      var s = ["state", i]
      if i < 0 then
        s = ["any", 0]
      end
      var p = box_at(plan_name(s))
      if abs(mouse_x - p[0]) < BOX_W / 2 and abs(mouse_y - p[1]) < BOX_H / 2 then
        hot = s
      end
    end
  end
  for i in range(0, len_of(plan.ways)) then
    var l = way_line(plan.ways[i])
    if l != null then
      var c = shade("A8A8A8")
      if is_plan_sel("way", i) then
        c = C_ACCENT
      elif hot != null then
        if hot[0] == "way" and hot[1] == i then
          c = C_WHITE
        end
      end
      draw_way(l, c)
    end
  end
  if plan_link != null then
    var a = box_at(plan_link)
    if a == null then
      plan_link = null
    else
      draw_way([a[0], a[1], mouse_x, mouse_y], C_ACCENT)
      lively = true
    end
  end
  for i in range(-1, len_of(plan.states)) then
    var s = ["state", i]
    var words = "Any State"
    var small = ""
    var c = ANY_INK
    if i < 0 then
      s = ["any", 0]
    else
      words = plan.states[i][0]
      small = plan.states[i][1]
      if mix_of(plan.states[i]) != null then
        small = "mix of " + to_string(len_of(mix_of(plan.states[i])[2]))
      end
      if small == "" then
        small = "nothing yet"
      end
      c = shade("525252")
      if plan.first == words then
        c = shade("B8702A")
      end
    end
    var p = box_at(plan_name(s))
    var bx = floor(p[0] - BOX_W / 2)
    var by = floor(p[1] - BOX_H / 2)
    plate([shade("151515"), C_ACCENT][is_plan_sel(s[0], s[1])], bx - 1.5, by - 1.5, BOX_W + 3, BOX_H + 3)
    plate(c, bx, by, BOX_W, BOX_H)
    words = fit(words, BOX_W - 12)
    label(words, p[0] - text_width(f_ui, words) / 2, by + 16 + 6 * (small == ""), [1, 1, 1])
    ink([1, 1, 1], 0.62)
    text(f_small, small, floor(p[0] - text_width(f_small, small) / 2), by + 30)
  end
  if inside then
    plan_input(hot)
  end
  if plan_drag != null then
    if not button[1] and not button[2] then
      plan_drag = null
    elif plan_drag[0] == "shift" then
      plan_shift = [plan_shift[0] + look_x, plan_shift[1] + look_y]
    else
      var gone_x = plan_drag[1] + mouse_x - plan_drag[3]
      var gone_y = plan_drag[2] + mouse_y - plan_drag[4]
      if not held[352] then
        gone_x = round_to(gone_x, 12.0)
        gone_y = round_to(gone_y, 12.0)
      end
      if plan_drag[0] == "any" then
        plan.any = [gone_x, gone_y]
      else
        plan.states[plan_drag[5]][3] = gone_x
        plan.states[plan_drag[5]][4] = gone_y
      end
    end
  end
  var words = "Right click: new state. Drag empty space to look around."
  if plan_link != null then
    words = "Click the state it leads to. Esc gives up."
  elif len_of(plan.states) == 0 then
    words = "Right-click here to create the first state, or drop a clip from the Project panel."
  end
  ink(C_DIM, 1)
  text(f_small, plan.name + "    " + words, x + 8, y + h - 8)
  window_unclip()
  if carried_over("clip", x, y, w, h) then
    ink(C_ACCENT, 0.15)
    rect(x, y, w, h)
  end
  if dropped_on("clip", x, y, w, h) then
    plan_spot = [mouse_x - x - plan_shift[0] - BOX_W / 2, mouse_y - y - plan_shift[1] - BOX_H / 2]
    add_state(carry[1])
  end
end
fn is_plan_sel(kind, i) then
  if plan_sel == null then
    return 0
  end
  return plan_sel[0] == kind and plan_sel[1] == i
end
fn plan_input(hot) then
  if clicked[1] and plan_link != null then
    if hot != null then
      if hot[0] == "state" and plan_name(hot) != plan_link then
        add_way(plan_link, plan_name(hot))
      end
    end
    plan_link = null
  elif clicked[1] or clicked[3] then
    plan_sel = hot
    if hot == null and clicked[1] then
      plan_drag = ["shift"]
    elif clicked[3] then
      plan_spot = [mouse_x - plan_box[0] - plan_shift[0] - BOX_W / 2, mouse_y - plan_box[1] - plan_shift[1] - BOX_H / 2]
      open_menu("action", graph_menu(hot), mouse_x, mouse_y, 160)
    elif hot[0] == "state" and clicks == 2 then
      show_clip(plan.states[hot[1]][1])
    elif hot[0] == "any" then
      plan_drag = ["any", plan.any[0], plan.any[1], mouse_x, mouse_y, 0]
    elif hot[0] == "state" then
      plan_drag = ["state", plan.states[hot[1]][3], plan.states[hot[1]][4], mouse_x, mouse_y, hot[1]]
    end
  elif clicked[2] then
    plan_drag = ["shift"]
  end
  if active_tab == "Animator" and focus == "" and menu == null and naming == "" and not finder then
    if (was_hit(hits, "delete") or was_hit(hits, "backspace")) and plan_sel != null then
      drop_plan_sel()
    end
    if was_hit(hits, "esc") then
      plan_link = null
    end
  end
end
fn graph_menu(hot) then
  if hot == null then
    var out = [["plan new ", "Create State"], ["-", ""], ["", "State for a Clip"]]
    for f in clips then
      append_list(out, ["plan new " + cut(f, 0, len_of(f) - 5), cut(f, 0, len_of(f) - 5)])
    end
    append_list(out, ["-", ""])
    append_list(out, ["new clip", "New Clip..."])
    return out
  elif hot[0] == "way" then
    return [["plan delete", "Delete Transition"]]
  elif hot[0] == "any" then
    return [["plan link", "Make Transition"]]
  end
  return [["plan link", "Make Transition"], ["plan first", "Start Here"], ["plan clip", "Edit Its Clip"], ["-", ""], ["plan delete", "Delete State"]]
end
fn add_way(from, to) then
  for i in range(0, len_of(plan.ways)) then
    if plan.ways[i][0] == from and plan.ways[i][1] == to then
      plan_sel = ["way", i]
      return 0
    end
  end
  append_list(plan.ways, [from, to, 0.2, 0 + (from != "*"), []])      # without a condition it waits for the end
  plan_sel = ["way", len_of(plan.ways) - 1]
end
fn plan_row(words, x, y, w) then       # [x, y, w] of the field
  label(words, x, y + 14, C_TEXT)
  return [x + 92, y, w - 92]
end
fn plan_details(x, y, w) then
  if plan_sel == null then
    var t = thing_by_id(plan_of)
    bold(plan.name, x, y + 14, C_WHITE)
    var h = 24 + paragraph("Click a state or an arrow to change it. The orange state is the first one.", x, y + 24, w, C_DIM)
    paragraph("A script changes a param with set_anim(me, \"speed\", 2). A signal with the name of a param sets it too, and flips a switch.", x, y + h + 8, w, C_DIM)
    return 0
  end
  if plan_sel[0] == "any" then
    bold("Any State", x, y + 14, C_WHITE)
    paragraph("Its arrows count in every state, for example for a jump or for being hurt. Right-click it to draw one.", x, y + 24, w, C_DIM)
  elif plan_sel[0] == "state" then
    var s = plan.states[plan_sel[1]]
    bold("State", x, y + 14, C_WHITE)
    var q = plan_row("Name", x, y + 24, w)
    var name = ui_text("state name", s[0], q[0], q[1], q[2], 19)
    if name != s[0] then
      rename_state(s[0], name)
    end
    q = plan_row("Plays", x, y + 47, w)
    var shown = s[1]
    if shown == "" then
      shown = "Nothing"
    end
    if mix_of(s) != null then
      label("a mix", q[0], q[1] + 14, C_DIM)
    else
      s[1] = ui_choice("state clip", s[1], shown, play_options(), q[0], q[1], q[2], 18)
    end
    if s[1] == "(none)" then
      s[1] = ""
    end
    q = plan_row("Speed", x, y + 70, w)
    s[2] = ui_number("state speed", s[2], 0.05, q[0], q[1], q[2], 19)
    if mix_of(s) != null then
      blend_details(s, x, y + 98, w)
      return 0
    end
    if ui_button("Make Transition", x, y + 98, w, 21) then
      plan_link = s[0]
    end
    if s[1] != "" and exists(clip_path(s[1])) then
      if ui_button("Edit " + s[1], x, y + 123, w, 21) then
        show_clip(s[1])
      end
    elif ui_button("Mix Several Movements", x, y + 123, w, 21) then
      new_mix(s)
    end
  else
    way_details(plan.ways[plan_sel[1]], x, y, w)
  end
end
# A state that mixes movements of a model with bones by one or two params, see mix_of in motion.arc.
fn mix_params() then
  var out = []
  for p in plan.params then
    if contains(["number", "speed", "ahead", "aside", "rising"], p[1]) then
      append_list(out, [p[0], p[0]])
    end
  end
  return out
end
fn new_mix(s) then
  if len_of(mix_params()) == 0 then
    append_list(plan.params, ["speed", "speed", 0.0])
  end
  var list = []
  if s[1] != "" then
    append_list(list, [s[1], 0.0, 0.0])
  end
  set_mix(s, [mix_params()[0][0], "", list])
end
fn blend_details(s, x, y, w) then
  var mix = mix_of(s)
  var q = plan_row("Mixed by", x, y, w)
  mix[0] = ui_choice("mix x", mix[0], mix[0], mix_params(), q[0], q[1], q[2], 18)
  q = plan_row("And by", x, y + 23, w)
  var second = with_first([["(none)", "Nothing"]], mix_params())
  mix[1] = ui_choice("mix y", mix[1], [mix[1], "Nothing"][mix[1] == ""], second, q[0], q[1], q[2], 18)
  if mix[1] == "(none)" then
    mix[1] = ""
  end
  y = y + 52
  var wide = 46
  var two = mix[1] != ""
  var name = w - 24 - wide * (1 + two)
  var gone = -1
  for i in range(0, len_of(mix[2])) then
    var m = mix[2][i]
    var id = "mix " + to_string(i)
    m[0] = ui_choice(id, m[0], m[0], move_options(), x, y, name - 3, 18)
    m[1] = ui_number(id + " x", m[1], 0.1, x + name, y, wide - 3, 19)
    if two then
      m[2] = ui_number(id + " y", m[2], 0.1, x + name + wide, y, wide - 3, 19)
    end
    if icon_button("close", x + w - 19, y, 19, 19, false, "Remove") then
      gone = i
    end
    y = y + 23
  end
  if gone >= 0 then
    var left = []
    for i in range(0, len_of(mix[2])) then
      if i != gone then
        append_list(left, mix[2][i])
      end
    end
    mix[2] = left
  end
  var some = move_options()
  if len_of(some) == 0 then
    y = y + paragraph("Needs a model with bones on the object.", x, y, w, C_DIM) + 4
  elif ui_button("Add Movement", x, y + 2, w, 21) then
    append_list(mix[2], [some[0][0], len_of(mix[2]) * 2.0, 0.0])
  end
  if ui_button("Play Only One", x, y + 27, w, 21) then
    set_mix(s, null)
  end
  if ui_button("Make Transition", x, y + 52, w, 21) then
    plan_link = s[0]
  end
  paragraph("The number says at which value a movement shows alone. In between it is mixed with its neighbours.", x, y + 80, w, C_DIM)
end
fn move_options() then           # the movements of the models with bones on the object
  var out = []
  var t = thing_by_id(plan_of)
  if t != null then
    for b in branch(t) then
      if ends_with(b.shape, ".mesh") then
        var m = model_of(b.shape)
        if m.kit != null then
          for one in m.moves then
            append_list(out, [one[0], one[0]])
          end
        end
      end
    end
  end
  return out
end
fn way_details(v, x, y, w) then
  bold(fit([v[0], "Any State"][v[0] == "*"] + " to " + v[1], w), x, y + 14, C_WHITE)
  var q = plan_row("Blend", x, y + 24, w)
  v[2] = clamp(ui_number("way blend", v[2], 0.01, q[0], q[1], q[2], 19), 0, 60)
  label("Wait until it has played", x, y + 61, C_TEXT)
  v[3] = 0 + (ui_check(v[3], x + w - 16, y + 48) != 0)
  bold("Only if", x, y + 88, C_WHITE)
  y = y + 96
  var gone = -1
  var names = []
  for p in plan.params then
    append_list(names, [p[0], p[0]])
  end
  for i in range(0, len_of(v[4])) then
    var c = v[4][i]
    var id = "cond " + to_string(i)
    var each = floor((w - 24) / 3)
    var p = param_named(plan, c[0])
    c[0] = ui_choice(id, c[0], c[0], names, x, y, each - 3, 18)
    if p != null then
      if p[1] == "number" or p[1] == "speed" or p[1] == "rising" or p[1] == "ahead" or p[1] == "aside" then
        if c[1] != "<" then
          c[1] = ">"
        end
        c[1] = ui_choice(id + " op", c[1], word_for(STATE_OPS, c[1]), [STATE_OPS[0], STATE_OPS[1]], x + each, y, each + 6, 18)
        c[2] = ui_number(id + " value", c[2], 0.1, x + each * 2 + 9, y, each - 11, 19)
      else
        if c[1] != "off" or p[1] == "signal" then
          c[1] = "on"
        end
        if p[1] != "signal" then
          c[1] = ui_choice(id + " op", c[1], word_for(STATE_OPS, c[1]), [STATE_OPS[2], STATE_OPS[3]], x + each, y, each + 6, 18)
        else
          label("was sent", x + each + 6, y + 14, C_DIM)
        end
      end
    end
    if icon_button("close", x + w - 19, y, 19, 19, false, "Remove") then
      gone = i
    end
    y = y + 23
  end
  if gone >= 0 then
    var left = []
    for i in range(0, len_of(v[4])) then
      if i != gone then
        append_list(left, v[4][i])
      end
    end
    v[4] = left
  end
  if len_of(names) == 0 then
    paragraph("Add a param on the left first. Until then this arrow is followed when the clip has played.", x, y, w, C_DIM)
  elif ui_button("Add Condition", x, y + 2, w, 21) then
    append_list(v[4], [names[0][0], ">", 0.1])
    v[3] = 0
  end
  if len_of(v[4]) == 0 and not v[3] then
    paragraph("Without a condition nobody goes this way.", x, y + 30, w, C_RED)
  end
end
