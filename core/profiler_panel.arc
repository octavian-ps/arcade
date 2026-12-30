# The Profiler panel: where the time of the running game goes. The game measures it, see profile.arc.
import "./shader_panel.arc"

class ProfFrame
  var n = null                   # its 16 numbers: 0 picture, 1 all, 2 scripts, 3 physics, 4 drawing, 5 interface (millionths of
                                 # a second), 6 kilobytes, 7 drawn, 8 hidden, 9 triangles, 10 bodies awake, 11 bodies, 12 sounds, 13 objects
  var costs = null               # the most expensive kinds of components, and the most expensive objects, as text
  var spike = false
end
var PROF_KEEP = 1200
var prof_list = []               # what was recorded
var prof_seen = 0
var prof_recording = true
var prof_pick = -1               # number of the picture that was clicked, -1 = the newest
var prof_shift = 0               # how many pictures the curves are moved back
var prof_game = ""               # the game all of this came from
var prof_scroll = 0.0
var prof_usual = 0.0             # how long the work for a picture usually takes
var PROF_INKS = [shade("3987E5"), shade("D95926"), shade("199E70"), shade("C98500")]
var PROF_NAMES = ["Scripts", "Physics", "Drawing", "Interface", "Waiting"]
var PROF_TIPS = ["Components and scripts.", "Falling, pushing and touching.", "Putting the scene on the picture, with the time the graphics card needs for it.", "Texts, bars and menus.", "Nothing to do until the next picture is due. Much of it is good."]
fn prof_part_of(f, i) then       # milliseconds of one of the five parts
  if i < 4 then
    return f.n[2 + i] / 1000.0
  end
  return clamp((f.n[1] - f.n[2] - f.n[3] - f.n[4] - f.n[5]) / 1000.0, 0, 100000)
end
fn prof_clear() then
  prof_list = []
  prof_pick = -1
  prof_shift = 0
  prof_usual = 0.0
end
# Takes what the game has told since the last time, and asks it to go on for the next second.
fn prof_listen() then
  if not running or share_mem == null then
    return 0
  end
  if prof_game != pid then       # a new game
    prof_game = pid
    prof_seen = 0
    prof_clear()
    prof_recording = true
  end
  if not prof_recording then
    return 0
  end
  var n = share_get(260)
  share_set(256, share_get(32) + 60)
  if n < prof_seen then
    prof_seen = 0
  end
  for k in range(clamp(prof_seen + 1, n - 8, n + 1), n + 1) then       # the oldest place may be written right now
    var slot = offset(share_mem, 320 + (k - to_int(k / 10) * 10) * 368)
    var f = ProfFrame()
    f.n = []
    for i in range(0, 14) then
      append_list(f.n, int_at(offset(slot, i * 4)))
    end
    if f.n[0] == k then
      f.costs = split_string(string_at(call(libc, "strdup", [P, P], [offset(slot, 64)])), "#")
      var work = f.n[1] / 1000.0 - prof_part_of(f, 4)
      f.spike = work > 12 and work > prof_usual * 2 and len_of(prof_list) > 5
      prof_usual = [prof_usual * 0.95 + work * 0.05, work][len_of(prof_list) == 0]
      append_list(prof_list, f)
    end
  end
  prof_seen = n
  if len_of(prof_list) > PROF_KEEP * 1.5 then
    var left = []
    for i in range(len_of(prof_list) - PROF_KEEP, len_of(prof_list)) then
      append_list(left, prof_list[i])
    end
    prof_list = left
  end
end
fn prof_ms(v) then
  return num(round_to(v, [0.1, 0.01][v < 1])) + " ms"
end
fn prof_many(v) then             # 1234567 -> "1.2 M"
  if v >= 1000000 then
    return num(round_to(v / 1000000.0, 0.1)) + " M"
  elif v >= 10000 then
    return to_string(to_int(v / 1000)) + " k"
  end
  return to_string(to_int(v))
end
fn prof_scale(v) then            # the next round number above
  var k = 1.0
  while k * 10 < v then
    k = k * 10
  end
  for s in [1, 2, 3, 4, 5, 6, 8] then
    if k * s >= v then
      return k * s
    end
  end
  return k * 10
end
fn prof_note(words, x, y, c) then       # small letters on the curves
  ink(c, 1)
  text(f_small, words, floor(x), floor(y))
end

fn profiler_panel(x, y, w, h, dt) then
  prof_listen()
  # ---- the row on top ----
  if icon_button(["play", "pause"][prof_recording], x + 8, y + 5, 26, 21, prof_recording, ["Record", "Stop recording"][prof_recording]) then
    prof_recording = not prof_recording
    prof_pick = -1
    prof_shift = 0
  end
  if ui_button("Clear", x + 40, y + 6, 50, 19) then
    prof_clear()
  end
  var side = 0                    # room for the details
  if w > 620 then
    side = 250
  end
  var left = 172
  var px = x + left
  var pw = w - left - side - 20
  var step = 2                    # points per picture
  var many = clamp(to_int(pw / step), 1, 5000)
  var total = len_of(prof_list)
  prof_shift = clamp(prof_shift, 0, clamp(total - many, 0, total))
  var end_at = total - prof_shift
  var from = clamp(end_at - many, 0, total)
  if total == 0 then
    var words = "Press Play while this panel is open. It shows how long each picture of the game takes and what the time goes to."
    if running then
      words = "Waiting for the game."
    end
    paragraph(words, x + 12, y + 44, clamp(w - 24, 60, 460), C_DIM)
    return 0
  end
  var sum = 0.0
  var worst = 0.0
  for i in range(from, end_at) then
    var all = prof_list[i].n[1]
    sum = sum + all
    if all > worst then
      worst = all
    end
  end
  sum = sum / (end_at - from) / 1000.0
  label(fit(to_string(to_int(1000 / clamp(sum, 0.01, 10000) + 0.5)) + " pictures per second, " + prof_ms(sum) + " on average, " + prof_ms(worst / 1000.0) + " at most", w - 120), x + 100, y + 20, C_TEXT)
  y = y + 32
  h = h - 32
  # ---- which picture the numbers on the left belong to ----
  var at = end_at - 1
  var hover = false
  if prof_pick >= 0 then
    at = -1
    for i in range(0, total) then
      if prof_list[i].n[0] == prof_pick then
        at = i
      end
    end
    if at < 0 then
      prof_pick = -1
      at = end_at - 1
    end
  end
  var chosen = prof_list[at]
  if over(px, y, pw, h) then
    if wheel != 0 then
      prof_shift = clamp(prof_shift + wheel * 20, 0, clamp(total - many, 0, total))
      wheel = 0
    end
    var i = from + to_int((mouse_x - px) / step)
    if i < end_at then
      hover = true
      at = i
      if clicked[1] then
        prof_pick = prof_list[i].n[0]
        prof_recording = false
        chosen = prof_list[i]
        clicked[1] = 0
      end
    end
  end
  var f = prof_list[at]
  # ---- the curves, one below the other ----
  var rows = [["Memory", [6], ["Memory"], "What the game holds in the main memory."], ["Objects", [7, 8], ["Drawn", "Hidden"], "Drawn: also those that are only drawn for shadows. Hidden: skipped because they are behind something."], ["Triangles", [9], ["Triangles"], "Of the last picture."], ["Physics Bodies", [10], ["Awake"], "Bodies that move. Those at rest cost almost nothing."], ["Sounds", [12], ["Playing"], "Sounds at the same time."]]
  var low = 50
  var tall = clamp(h - low * 5 - 6, 118, 260)
  var full = tall + low * 5
  window_clip(x, y, w - side, h)
  if over(x, y, left, h) and wheel != 0 then
    prof_scroll = clamp(prof_scroll - wheel * 40, 0, clamp(full - h, 0, 9999))
    wheel = 0
  end
  var cy = y - prof_scroll
  prof_times(x, cy, px, pw, tall - 8, from, end_at, step, f)
  cy = cy + tall
  for r in rows then
    if cy < y + h and cy + low > y then
      prof_curve(r, x, cy, px, pw, low - 8, from, end_at, step, f)
    end
    cy = cy + low
  end
  # the picture under the mouse, and the one that was clicked
  if hover then
    ink(C_WHITE, 0.55)
    rect(px + (at - from) * step, y, 1, h)
  end
  if prof_pick >= 0 then
    for i in range(from, end_at) then
      if prof_list[i].n[0] == prof_pick then
        ink(C_WHITE, 0.9)
        rect(px + (i - from) * step, y, 2, h)
      end
    end
  end
  window_unclip()
  prof_scroll = scrollbar("prof scroll", x + w - side - 11, y, h, full, prof_scroll)
  if side > 0 then
    prof_details([f, chosen][prof_pick >= 0 and not hover], x + w - side + 4, y, side - 10, h)
  end
end
fn prof_swatch(c, x, y) then
  plate(c, x, y - 8, 9, 9)
end
fn prof_times(x, y, px, pw, h, from, to, step, f) then
  bold("Time", x + 12, y + 14, C_TEXT)
  var words = prof_ms(f.n[1] / 1000.0)
  label(words, px - 14 - text_width(f_ui, words), y + 14, C_TEXT)
  var inks = with_all(PROF_INKS, [C_BUTTON])
  for i in range(0, 5) then
    var ly = y + 32 + i * 17
    prof_swatch(inks[i], x + 14, ly)
    label(PROF_NAMES[i], x + 29, ly, C_TEXT)
    words = prof_ms(prof_part_of(f, i))
    label(words, px - 14 - text_width(f_ui, words), ly, C_TEXT)
    if over(x + 12, ly - 12, px - x - 20, 17) then
      hint("prof " + to_string(i), PROF_TIPS[i])
    end
  end
  # The scale fits almost all of them. The few that are higher are cut off and marked, or they would press the rest flat.
  var top = 0.0
  for limit in [6.0, 12.0, 20.0, 40.0, 80.0, 160.0, 400.0, 100000.0] then
    if top == 0 then
      var above = 0
      for i in range(from, to) then
        above = above + (prof_list[i].n[1] > limit * 950)
      end
      if above <= (to - from) * 0.03 then
        top = limit
      end
    end
  end
  fill(C_FIELD, px, y, pw, h)
  var k = h / top
  var floor_y = y + h
  var under = []
  for i in range(from, to) then
    append_list(under, 0.0)
  end
  for s in range(0, 5) then
    ink(inks[s], 1)
    begin_shape(QUADS)
    for i in range(from, to) then
      var a = under[i - from]
      var b = clamp(a + prof_part_of(prof_list[i], s) * k, 0, h)
      under[i - from] = b
      if b - a > 0.2 then
        var qx = px + (i - from) * step
        vertex(qx, floor_y - a, 0)
        vertex(qx + step, floor_y - a, 0)
        vertex(qx + step, floor_y - b, 0)
        vertex(qx, floor_y - b, 0)
      end
    end
    end_shape()
  end
  for l in [[1000 / 60.0, "60 fps"], [1000 / 30.0, "30 fps"]] then
    if l[0] < top then
      var ly = floor(floor_y - l[0] * k)
      ink(C_WHITE, 0.6)
      rect(px, ly, pw, 1)
      prof_tag(l[1] + "  " + num(round_to(l[0], 0.1)) + " ms", px + pw - 4, ly - 3)
    end
  end
  prof_tag(num(top) + " ms", px + 4, 0 - y - 11)
  for i in range(from, to) then
    if prof_list[i].spike then                 # a picture that took much longer than those before
      var qx = px + (i - from) * step + step / 2.0
      ink(C_RED, 1)
      begin_shape(4)
      vertex(qx - 4, y, 0)
      vertex(qx + 4, y, 0)
      vertex(qx, y + 7, 0)
      end_shape()
    end
  end
end
# Small letters on a dark plate. y below zero: they begin at x, otherwise they end there.
fn prof_tag(words, x, y) then
  var w = text_width(f_small, words)
  if y < 0 then
    y = 0 - y
  else
    x = x - w
  end
  ink(C_GAP, 0.6)
  rect(x - 3, y - 10, w + 6, 13)
  prof_note(words, x, y, C_TEXT)
end
fn prof_curve(r, x, y, px, pw, h, from, to, step, f) then
  if len_of(r[1]) == 1 then
    bold(r[0], x + 12, y + 14, C_TEXT)
    var words = prof_value(r[1][0], f)
    label(words, px - 14 - text_width(f_ui, words), y + 14, C_TEXT)
    if r[1][0] == 10 then
      label("of " + to_string(f.n[11]), x + 12, y + 32, C_DIM)
    end
  else
    for i in [0, 1] then
      prof_swatch(PROF_INKS[i], x + 14, y + 14 + i * 17)
      bold(r[2][i], x + 29, y + 14 + i * 17, C_TEXT)
      var words = prof_value(r[1][i], f)
      label(words, px - 14 - text_width(f_ui, words), y + 14 + i * 17, C_TEXT)
    end
  end
  if over(x + 12, y, px - x - 20, h) then
    hint("prof " + r[0], r[3])
  end
  var top = 1.0
  for i in range(from, to) then
    for s in r[1] then
      if prof_list[i].n[s] > top then
        top = prof_list[i].n[s] + 0.0
      end
    end
  end
  var unit = [1.0, 1024.0][r[1][0] == 6]
  top = prof_scale(top / unit * 1.05) * unit
  fill(C_FIELD, px, y, pw, h)
  for i in range(0, len_of(r[1])) then
    var s = r[1][i]
    ink(PROF_INKS[i], 1)
    call(gl, "glLineWidth", SIG_F, [2.0 * win_w / (ui_w + 0.0)])
    begin_shape(3)
    for q in range(from, to) then
      vertex(px + (q - from + 0.5) * step, y + h - 1 - prof_list[q].n[s] / top * (h - 3), 0)
    end
    end_shape()
  end
  prof_tag([prof_many(top), prof_many(top / 1024) + " MB"][unit > 1], px + 4, 0 - y - 11)
end
fn prof_value(s, f) then
  if s == 6 then
    return to_string(to_int(f.n[6] / 1024)) + " MB"
  end
  return prof_many(f.n[s])
end
# What one picture was busy with.
fn prof_details(f, x, y, w, h) then
  window_clip(x, y, w, h)
  bold("Picture " + to_string(f.n[0]), x, y + 14, C_TEXT)
  var words = prof_ms(f.n[1] / 1000.0)
  label(words, x + w - text_width(f_ui, words), y + 14, C_TEXT)
  y = y + 22
  if len_of(f.costs) == 2 then
    y = prof_table("Components", f.costs[0], x, y, w, true)
    y = prof_table("Objects", f.costs[1], x, y + 3, w, false)
  end
  window_unclip()
end
fn prof_table(title, s, x, y, w, kinds) then
  label(title, x, y + 12, C_DIM)
  y = y + 16
  fill(C_LINE, x, y - 1, w, 1)
  var any = false
  for l in split_string(s, ";") then
    var c = split_string(l, "|")
    if len_of(c) == 3 then
      any = true
      var ms = prof_ms(to_int(c[2]) / 1000.0)
      var name = c[0]
      if kinds then
        var e = entry_of(c[0])
        name = [nice_name(c[0]), ""][e != null]
        if e != null then
          name = e.title
        end
        if c[1] != "1" then
          name = name + "  x " + c[1]
        end
      else
        name = name + "  " + nice_name(c[1])
      end
      label(fit(name, w - 62), x, y + 13, C_TEXT)
      label(ms, x + w - text_width(f_ui, ms), y + 13, C_TEXT)
      y = y + 15
    end
  end
  if not any then
    label("None", x, y + 13, C_DIM)
    y = y + 15
  end
  return y
end
