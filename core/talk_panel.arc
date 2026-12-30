# The Talk panel: conversations made of blocks, files with the ending .talk. What they do in a game is in talk.arc.
# It borrows the page of the Visual panel like the Shader panel does: talk_enter, then talk_leave.
import "./profiler_panel.arc"

var talks_list = []              # the names of all talks of the project
var talk_on = false              # does viz hold the talk at the moment?
var talk_state = [null, "", [], [60.0, 60.0], 1.0, [0, 0, 0, 0], null, null, [], null, null, null, "", "", 0, 0.0, [], null, 0.0, 0.0, 0, [], null]
var talk_other = null            # what the Visual panel had there
var talk_seen = ""               # the text the mistakes were looked for in
var talk_side_top = 0.0
var TALK_W = 300.0               # the blocks are wider here, for whole sentences
var VIZ_USUAL_W = VIZ_W

fn talk_enter() then             # returns whether it was inside already
  if talk_on then
    return true
  end
  talk_other = viz_state()
  viz_put(talk_state)
  talk_on = true
  VIZ_W = TALK_W
  return false
end
fn talk_leave(was) then
  if talk_on and not was then
    talk_state = viz_state()
    viz_put(talk_other)
    talk_on = false
    VIZ_W = VIZ_USUAL_W
  end
end

# ---- the file ----
fn talk_path(name) then
  return asset_file("talks", name + ".talk")
end
fn talk_text(v) then
  var s = visual_text(v)
  return "talk\t1\n" + cut(s, 9, len_of(s))
end
fn open_talk_name() then         # "" when none is open
  if talk_state[0] == null then
    return ""
  end
  return talk_state[0].name
end
fn open_talk_file(name) then
  var was = talk_enter()
  save_talk_now()
  viz = visual_from(name, read_text(talk_path(name)))
  viz_saved = talk_text(viz)
  viz_sel = []
  viz_drag = null
  viz_link = null
  viz_field = null
  viz_menu = null
  viz_find = null
  viz_box = [0, 0, 0, 0]
  talk_seen = ""
  talk_leave(was)
end
fn save_talk_now() then          # only between talk_enter and talk_leave
  if viz != null then
    var words = talk_text(viz)
    if words != viz_saved then
      viz_saved = words
      write_text(own_file(talk_path(viz.name)), words)
    end
  end
end
fn keep_talk() then              # writes it when it was changed
  if talk_state[0] != null or talk_on then
    var was = talk_enter()
    save_talk_now()
    talk_leave(was)
  end
end
fn put_talk(f) then              # undo: [name, text]
  if f[0] == "" then
    return 0
  end
  if open_talk_name() != f[0] then
    open_talk_file(f[0])
  end
  var was = talk_enter()
  if talk_text(viz) != f[1] then
    viz = visual_from(f[0], f[1])
    viz_sel = []
    viz_field = null
    save_talk_now()
  end
  talk_leave(was)
end
fn close_talk() then             # its file is gone, or somebody else has written it
  var was = talk_enter()
  viz = null
  viz_bad = []
  viz_drag = null
  viz_link = null
  viz_find = null
  viz_field = null
  talk_leave(was)
end
fn read_talks() then             # with refresh_files
  talks_list = asset_names("talk", "")
  var open = open_talk_name()
  if open != "" then
    if not contains(talks_list, open) then
      close_talk()
    elif read_text(talk_path(open)) != talk_state[1] then
      var there = talk_text(visual_from(open, read_text(talk_path(open))))
      if there != talk_state[1] then
        close_talk()
        open_talk_file(open)
      end
    end
  end
end
fn create_talk(name) then
  if contains(talks_list, name) then
    complain("There is already a talk named " + name + ".")
    return 0
  end
  keep_talk()
  write_text(PROJECT + "/" + new_folder + name + ".talk", "talk\t1\nnode\t1\ttalk:start\t0\t0\nnode\t2\ttalk:say\t360\t0\t\tHello, traveller!\nnode\t3\ttalk:choices\t720\t0\tWho are you?\t\tGoodbye.\nflow\t1\t0\t2\nflow\t2\t0\t3\n")
  refresh_files()
  open_talk_file(name)
  show_tab("Talk")
end

# ---- what differs from a visual script ----
fn talk_offers() then
  talk_block("")                 # reads them when that has not happened yet
  for b in talk_blocks then
    if b.id != "talk:start" then
      append_list(viz_offers, [b.id, b.title, b.group, b.color, b.help, [], b])
    end
  end
  append_list(viz_offers, ["note", "Note", "Notes", "8A7A3A", "Words on the page, for yourself and others.", [], block_named("note")])
end
fn talk_check() then             # what cannot be right
  var words = talk_text(viz)
  if words == talk_seen then
    return 0
  end
  talk_seen = words
  viz_bad = []
  var begins = 0
  for n in viz.nodes then
    var v = n.vals
    if n.type == "talk:start" then
      begins = begins + 1
    elif n.type == "talk:choices" then
      for i in [1, 3, 5, 7] then
        talk_check_ask(n.id, v[i])
      end
    elif n.type == "talk:quest" or n.type == "talk:if" then
      if contains(["start", "finish", "fail", "done", "active", "new", "ready"], v[0]) and not table_has("quests", v[1]) then
        append_list(viz_bad, [n.id, "There is no quest " + v[1] + " in the table quests."])
      end
    end
    if cut(shape_of(viz, n).title, 0, 9) == "Missing: " then
      append_list(viz_bad, [n.id, "This block does not exist any more."])
    end
  end
  if begins == 0 and len_of(viz.nodes) > 0 then
    append_list(viz_bad, [viz.nodes[0].id, "The block The Talk Begins is missing. Undo brings it back."])
  end
end
fn talk_check_ask(id, words) then
  var known = []
  for k in ASK_KINDS then
    append_list(known, k[0])
  end
  for one in split_string(words, ",") then
    var w = split_string(trim(one), " ")
    if w[0] == "not" and len_of(w) > 1 then
      remove_at(w, 0)
    end
    if w[0] != "" and not contains(known, w[0]) then
      append_list(viz_bad, [id, "Only If does not know " + w[0] + ". It knows: " + join(known, ", ")])
    end
  end
end
fn talk_action(what) then        # everything the menus can do
  if what == "manual" then
    open_help("game-people.html")
    return 0
  end
  var was = talk_enter()
  if viz != null then
    viz_action(what)
  end
  talk_leave(was)
end
fn talk_window() then            # the window with all blocks lies over everything
  if talk_state[11] != null then
    var was = talk_enter()
    blocks_window()
    talk_leave(was)
  end
end

# ---- the panel ----
fn talk_panel(x, y, w, h) then
  var was = talk_enter()
  if viz == null then
    talk_welcome(x, y, w, h)
  else
    talk_canvas(x, y, w, h)
  end
  talk_leave(was)
end
fn talk_canvas(x, y, w, h) then
  fill(C_PANEL, x, y, w, 27)
  if picked != null then
    if picked[0] == "talk field" and viz_menu != null then
      var n = vnode(viz, viz_menu[0])
      if n != null then
        viz_set(n, viz_menu[1], [picked[1], ""][picked[1] == "(none)"])
      end
      picked = null
      viz_menu = null
    end
  end
  icon("text", x + 8, y + 6, 15, shade("8FB7EC"))
  var cw = clamp(w * 0.2, 90, 170)
  var list = pairs_of(talks_list)
  append_list(list, ["-", ""])
  append_list(list, ["(new)", "New Talk..."])
  var other = ui_choice("talk open", viz.name, viz.name, list, x + 28, y + 4, cw, 19)
  if other == "(new)" then
    do_action("new talk")
  elif other != viz.name then
    open_talk_file(other)
  end
  var bx = x + 34 + cw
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
    open_menu("action", [["talk to selection", "Put on Selection"], ["new talk", "New Talk..."], ["-", ""], ["talk manual", "Manual: People and Quests"]], mouse_x - 200, y + 26, 200)
  end
  y = y + 27
  h = h - 27
  var side = 250 * (w >= 620)
  var first = viz_box[2] == 0
  viz_box = [x + side + (side > 0), y, w - side - (side > 0), h]
  if first then
    viz_frame([])
  end
  viz_graph()
  talk_check()
  if len_of(viz_bad) > 0 then
    var bw = clamp(text_width(f_ui, viz_bad[0][1]) + 44, 60, viz_box[2] - 20)
    plate(shade("5A2320"), viz_box[0] + 10, y + h - 36, bw, 26)
    icon("error", viz_box[0] + 18, y + h - 30, 14, C_RED)
    icon("mark", viz_box[0] + 18, y + h - 30, 14, C_WHITE)
    label(fit(viz_bad[0][1], bw - 40), viz_box[0] + 38, y + h - 19, C_WHITE)
    if over(viz_box[0] + 10, y + h - 36, bw, 26) then
      hint("talk bad", viz_bad[0][1])
      if clicked[1] then
        viz_sel = [viz_bad[0][0]]
        viz_see(viz_bad[0][0])
      end
    end
  end
  if side > 0 then
    talk_side(x, y, side, h)
  end
  viz_keys()
end
fn talk_side(x, y, w, h) then    # the chosen block with room to write
  fill(C_PANEL, x, y, w, h)
  var n = null
  if len_of(viz_sel) == 1 then
    n = vnode(viz, viz_sel[0])
  end
  if n == null then
    bold("Talk", x + 10, y + 19, C_WHITE)
    var used = 0
    for t in things then
      for p in t.parts then
        if p.kind == "conversation" and value_of(p, "talk", "") == viz.name then
          used = used + 1
        end
      end
    end
    var py = y + 30
    py = py + paragraph("Click a block to write its words here. Right-click the page: add a block. Drag from an arrow: what comes next. Wheel: zoom.", x + 10, py, w - 20, C_DIM) + 14
    if used == 0 then
      py = py + paragraph("Nobody in this scene has this talk. Select somebody and press the button: they get the component Conversation.", x + 10, py, w - 20, C_TEXT) + 8
      if ui_button("Put on Selection", x + 10, py, 130, 21) then
        do_action("talk to selection")
      end
    else
      label("In this scene: " + to_string(used) + [" times", " time"][used == 1], x + 10, py + 10, C_TEXT)
    end
    return 0
  end
  var b = shape_of(viz, n)
  bold(fit(b.title, w - 20), x + 10, y + 19, C_WHITE)
  if over(x, y, w, h) then
    talk_side_top = talk_side_top - wheel * 40
  end
  window_clip(x, y + 26, w, h - 26)
  var py = y + 34 - talk_side_top
  for i in range(0, len_of(b.ins)) then
    label(b.ins[i][1], x + 10, py + 10, C_DIM)
    py = py + 15
    var kind = b.ins[i][0]
    var now = n.vals[i]
    if kind == "pick" then
      now = ui_choice("talk side " + to_string(i), now, now, pairs_of(b.ins[i][3]), x + 10, py, w - 20, 20)
    elif viz_has_list(kind) then
      now = ui_pick("talk side " + to_string(i), now, kind, ["thing", "picture", "sound"][(kind == "texture") + (kind == "sound") * 2], x + 10, py, w - 20, 20)
    else
      now = ui_text("talk side " + to_string(i), now, x + 10, py, w - 20, 20)
    end
    if now != n.vals[i] then
      viz_set(n, i, now)
    end
    py = py + 25
    if n.type == "talk:say" and i == 1 then
      var words = n.vals[1]
      if focus == "talk side 1" then
        words = focus_text
      end
      py = py + paragraph(join(split_string(words, "\\n"), " / "), x + 12, py, w - 24, C_TEXT) + 10
    end
  end
  py = py + 6
  py = py + paragraph(b.help, x + 10, py, w - 20, C_DIM)
  talk_side_top = clamp(talk_side_top, 0, clamp(py + talk_side_top - y - h + 10, 0, 99999))
  window_unclip()
end
fn talk_to_selection() then      # whoever is selected gets this talk
  if thing_by_id(sel) == null or open_talk_name() == "" then
    say("Select somebody in the Scene first.")
  else
    give_film(thing_by_id(sel), "talk", open_talk_name())
  end
end
fn talk_welcome(x, y, w, h) then
  var mid = x + w / 2
  bold("Talk", mid - text_width(f_bold, "Talk") / 2, y + 40, C_WHITE)
  var words = "What people say and what the player can answer, made of blocks."
  label(fit(words, w - 20), mid - text_width(f_ui, fit(words, w - 20)) / 2, y + 60, C_DIM)
  if main_button("New Talk...", mid - 80, y + 74, 160, 26) then
    do_action("new talk")
  end
  var gy = y + 124
  for name in talks_list then
    if gy < y + h - 34 then
      var hot = over(mid - 130, gy, 260, 28)
      plate([shade("2D2D2D"), C_ROW][hot], mid - 130, gy, 260, 28)
      icon("text", mid - 120, gy + 7, 14, shade("8FB7EC"))
      label(fit(name, 210), mid - 98, gy + 19, [C_TEXT, C_WHITE][hot])
      if hot and clicked[1] then
        open_talk_file(name)
        return 0
      end
      gy = gy + 33
    end
  end
end
