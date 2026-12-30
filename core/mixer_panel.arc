# The Mixer panel: a strip with a fader for every group, and next to them the settings of the one that is selected. The work is done in mixer.arc.
import "./nav_panel.arc"

var mix_sel = "Master"
var mix_left = 0.0               # how far the strips are scrolled
var mix_down = 0.0               # and the settings
var mix_shown = []               # what the meters show: they fall slowly
var MIX_STRIP = 84
var MIX_HEAD = 28

# ---- changing it ----
fn mix_save() then               # writes mixer.txt, and tells the running game
  try
    write_text(mix_file(), mix_text())
  catch problem then
    complain("mixer.txt could not be saved. Is the disk full?")
  end
  mix_look()
  mix_total()
  mix_apply()
  if running then
    mix_tell()
  end
end
fn mix_tell() then
  var bits = 0
  for i in range(0, clamp(len_of(mix_groups), 0, 30)) then
    bits = bits + mix_groups[i].solo * 2 ^ i
  end
  share_set(4040, to_int(bits))
  share_set(4032, share_get(4032) + 1)
end
fn mix_put(g, k, value) then     # one value of a group, in the snapshot that is shown
  var m = mix_mood_named(mix_mood)
  if m == null then
    g.vals[k] = value + 0.0
  else
    var at = null
    for r in m.rows then
      if r[0] == g.name then
        at = r
      end
    end
    if at == null then
      at = [g.name, copy_list(g.vals)]
      append_list(m.rows, at)
    end
    at[1][k] = value + 0.0
  end
  g.now = copy_list(mix_goal(g))
  mix_save()
end
fn mix_differs(g) then           # has the snapshot that is shown own values for it?
  var m = mix_mood_named(mix_mood)
  if m != null then
    for r in m.rows then
      if r[0] == g.name then
        return true
      end
    end
  end
  return false
end
fn mix_same_again(g) then
  var m = mix_mood_named(mix_mood)
  var left = []
  for r in m.rows then
    if r[0] != g.name then
      append_list(left, r)
    end
  end
  m.rows = left
  g.now = copy_list(mix_goal(g))
  mix_save()
end
fn mix_free_name(word) then
  var name = word
  var n = 2
  while mix_group(name) != null or mix_mood_named(name) != null or name == "Normal" then
    name = word + " " + to_string(n)
    n = n + 1
  end
  return name
end
fn mix_plain_name(s) then        # tabs would break the file
  return trim(join(split_string(s, "\t"), " "))
end
fn mix_action(what, name) then
  if what == "add group" then
    if len_of(mix_groups) >= 30 then
      complain("The Mixer has room for 30 groups.")       # shortcut: solo and the meters use a few bytes of shared memory
      return 0
    end
    var g = new_group(mix_free_name("Group"), "Master")
    mix_sel = g.name
    mix_left = 99999
  elif what == "add snapshot" then
    var m = MixMood()
    m.name = mix_free_name("Snapshot")
    append_list(mix_moods, m)
    mixer_snapshot(m.name, 0)
  elif what == "remove snapshot" then
    var left = []
    for m in mix_moods then
      if m.name != mix_mood then
        append_list(left, m)
      end
    end
    mixer_snapshot("Normal", 0)
    mix_moods = left
  elif what == "rename snapshot" then
    name = mix_plain_name(name)
    if name == mix_mood or name == "" then
      return 0
    end
    if name == "Normal" or mix_mood_named(name) != null then
      complain("There is already a snapshot called " + name + ".")
      return 0
    end
    mix_mood_named(mix_mood).name = name
    mix_mood = name
  elif what == "remove group" then
    var g = mix_group(name)
    var left = []
    for o in mix_groups then
      if o.name != name then
        append_list(left, o)
        if o.under == name then
          o.under = g.under
        end
        if o.duck_by == name then
          o.duck_by = ""
        end
      end
    end
    mix_groups = left
    mix_rows_of(name, "")
    mix_sel = g.under
    mix_rebind()
    say("Sounds that used " + name + " now belong to Effects.")
  elif what == "rename group" then
    name = mix_plain_name(name)
    if name == mix_sel or name == "" then
      return 0
    end
    if mix_group(name) != null or contains(["auto", "sounds", "music"], name) then
      complain("There is already a group called " + name + ".")
      return 0
    end
    for o in mix_groups then
      if o.under == mix_sel then
        o.under = name
      end
      if o.duck_by == mix_sel then
        o.duck_by = name
      end
    end
    mix_rows_of(mix_sel, name)
    mix_group(mix_sel).name = name
    say("Components and scripts that say " + mix_sel + " have to say " + name + " now.")
    mix_sel = name
  elif what == "reset" then
    mix_usual()
    mix_mood = "Normal"
    mix_sel = "Master"
    mix_rebind()
  end
  mix_save()
end
fn mix_rows_of(name, now) then   # a group in the snapshots gets another name, or goes
  for m in mix_moods then
    var left = []
    for r in m.rows then
      if r[0] == name then
        r[0] = now
      end
      if r[0] != "" then
        append_list(left, r)
      end
    end
    m.rows = left
  end
end

# ---- drawing it ----
fn mix_high(db) then             # decibels to a place on the fader, 0 to 1: more room where it matters
  return ((clamp(db, MIX_QUIET, MIX_LOUD) - MIX_QUIET) / (MIX_LOUD - MIX_QUIET)) ^ 2
end
fn mix_level(i) then             # what the running game says about a group, 0 to 1
  if not running then
    return mix_groups[i].level
  end
  var word = share_get(4048 + to_int(i / 4) * 4)
  for k in range(0, i - to_int(i / 4) * 4) then
    word = to_int(word / 256)
  end
  return (word - to_int(word / 256) * 256) / 100.0
end
fn mix_strip(g, i, x, y, h, dt) then
  var w = MIX_STRIP - 4
  var chosen = g.name == mix_sel
  plate([C_LIST, C_HEAD][chosen], x, y, w, h)
  if chosen then
    fill(C_ACCENT, x + 3, y, w - 6, 2)
  end
  bold(fit(g.name, w - 14), x + 7, y + 17, [C_TEXT, C_WHITE][chosen])
  if g.under != "" and g.under != "Master" then
    label(fit("in " + g.under, w - 14), x + 7, y + 31, C_DIM)
  end
  var v = mix_goal(g)
  # the meter and the fader
  var top = y + 40
  var long = clamp(h - 40 - 48, 30, 400)
  var level = 20 * call(libm, "log10", [D, D], [clamp(mix_level(i), 0.001, 1) + 0.0])
  while len_of(mix_shown) <= i then
    append_list(mix_shown, MIX_QUIET)
  end
  mix_shown[i] = clamp(level, mix_shown[i] - dt * 40, 0)
  fill(C_GAP, x + 9, top, 8, long)
  var full = mix_high(mix_shown[i]) * long * (mix_shown[i] > -59)
  var a = 0
  for zone in [[-12, [0.35, 0.75, 0.4]], [-3, [0.93, 0.76, 0.25]], [MIX_LOUD, [0.93, 0.36, 0.3]]] then
    var b = clamp(mix_high(zone[0]) * long, 0, full)
    if b > a then
      fill(zone[1], x + 9, top + long - b, 8, b - a)
      a = b
    end
  end
  var rail = x + 48
  fill(C_GAP, rail - 1, top, 3, long)
  for db in [12, 0, -12, -24, -60] then
    var at = floor(top + long - mix_high(db) * long)
    fill(C_LINE, rail - 9, at, 19, 1)
    if long > 70 or db == 0 then
      ink(C_DIM, 1)
      text(f_small, [num(db), "off"][db == -60], x + 21, at + 4)
    end
  end
  if over(rail - 14, top - 6, 34, long + 12) then
    if clicked[1] then
      drag_id = "mix " + g.name
    end
    if clicked[3] then
      clicked[3] = 0
      mix_sel = g.name
      mix_put(g, 0, 0)
    end
    hint("mix fader", "Drag to change the volume. A right click sets it to 0 decibels.")
  end
  if drag_id == "mix " + g.name then
    var new = round_to(MIX_QUIET + clamp((top + long - mouse_y) / (long + 0.0), 0, 1) ^ 0.5 * (MIX_LOUD - MIX_QUIET), 0.5)
    if new != v[0] then
      mix_put(g, 0, new)
      v = mix_goal(g)
    end
    if released[1] then
      drag_id = ""
    end
  end
  var knob = floor(top + long - mix_high(v[0]) * long)
  plate(C_LINE, rail - 12, knob - 5, 25, 11)
  plate([C_BUTTON, C_ACCENT][mix_differs(g) or drag_id == "mix " + g.name], rail - 11, knob - 4, 23, 9)
  fill(C_WHITE, rail - 8, knob, 17, 1)
  # the number, and the two switches
  var words = num(round_to(v[0], 0.1)) + " dB"
  if v[0] <= MIX_QUIET then
    words = "silent"
  end
  label(words, x + (w - text_width(f_ui, words)) / 2, top + long + 19, C_TEXT)
  if mix_switch("M", g.mute, [0.85, 0.35, 0.3], x + 7, y + h - 23, floor(w / 2) - 9, "Mute") then
    g.mute = not g.mute
    mix_save()
  end
  if mix_switch("S", g.solo, [0.85, 0.68, 0.2], x + floor(w / 2) + 2, y + h - 23, floor(w / 2) - 9, "Solo: only this group is heard while you test. It is not saved.") then
    g.solo = 1 - g.solo
    mix_total()
    mix_apply()
    if running then
      mix_tell()
    end
  end
  if over(x, y, w, h) and clicked[1] then
    mix_sel = g.name
  end
end
fn mix_switch(word, on, c, x, y, w, says) then
  var hot = over(x, y, w, 18)
  plate([[C_BUTTON, C_HOVER][hot], c][on != 0], x, y, w, 18)
  bold(word, x + (w - text_width(f_bold, word)) / 2, y + 14, [C_TEXT, C_OVER][on != 0])
  if hot then
    hint("mix " + word, says)
  end
  return hot and clicked[1]
end
fn mix_number(g, k, id, words, says, low, high, usual) then
  var q = row(words, says)
  var now = mix_goal(g)[k]
  var new = clamp(ui_slider("mix " + id + g.name, now, low, high, q[0], q[1], q[2], 19), low, high)
  if abs(new - now) > 0.0001 then
    mix_put(g, k, new)
  end
end
fn mix_details(g, x, y, w, h) then
  if over(x, y, w, h) then
    mix_down = mix_down - wheel * 40
  end
  window_clip(x, y, w - BAR_W, h)
  ins_x = x
  ins_w = w - BAR_W
  ins_y = y + 5 - mix_down
  var own = not contains(MIX_FIRST, g.name)
  if own then
    var q = row("Name", "What components and scripts call it.")
    var new = ui_text("mix name " + g.name, g.name, q[0], q[1], q[2] - 24, 19)
    if icon_button("close", q[0] + q[2] - 20, q[1], 20, 19, false, "Remove this group") then
      mix_action("remove group", g.name)
      window_unclip()
      return 0
    elif new != g.name then
      mix_action("rename group", new)
    end
  else
    bold(g.name, x + 18, ins_y + 14, C_WHITE)
    ins_y = ins_y + 22
  end
  if g.name != "Master" then
    var q = row("Belongs To", "Everything that group does counts for this one too.")
    var list = []
    for o in mix_groups then
      if not mix_is_under(o, g) then
        append_list(list, [o.name, o.name])
      end
    end
    var new = ui_choice("mix under " + g.name, g.under, g.under, list, q[0], q[1], q[2], 18)
    if new != g.under then
      g.under = new
      mix_save()
    end
  end
  mix_number(g, 1, "pitch", "Pitch", "2 is an octave higher and twice as fast.", 0.25, 4, 1)
  mix_number(g, 2, "muffled", "Muffled", "Takes away the high tones: 0.5 is behind a door, 0.9 under water.", 0, 1, 0)
  mix_number(g, 3, "echo", "Echo", "How much of it goes into the echo of the room.", 0, 1, 1)
  if mix_differs(g) then
    if ui_button("Same as Normal", x + 18, ins_y + 2, 130, 20) then
      mix_same_again(g)
    end
    ins_y = ins_y + 27
  end
  if g.name != "Master" then
    var q = row("Quieter While", "It makes way as long as something of the other group is heard.")
    var list = [["(never)", "Never"]]
    for o in mix_groups then
      if not mix_is_under(o, g) and not mix_is_under(g, o) then
        append_list(list, [o.name, o.name + " plays"])
      end
    end
    var shown = "Never"
    if g.duck_by != "" then
      shown = g.duck_by + " plays"
    end
    var new = ui_choice("mix duck " + g.name, g.duck_by, shown, list, q[0], q[1], q[2], 18)
    if new == "(never)" then
      new = ""
    end
    var amount = g.duck_db
    var a = g.duck_in
    var b = g.duck_out
    if g.duck_by != "" then
      q = row("By", "Decibels. -6 is about half as loud.")
      amount = clamp(ui_slider("mix by " + g.name, amount, -40, 0, q[0], q[1], q[2], 19), MIX_QUIET, 0)
      q = row("Down In", "Seconds.")
      a = clamp(ui_slider("mix in " + g.name, a, 0, 3, q[0], q[1], q[2], 19), 0, 20)
      q = row("Back In", "Seconds.")
      b = clamp(ui_slider("mix out " + g.name, b, 0, 5, q[0], q[1], q[2], 19), 0, 20)
    end
    if new != g.duck_by or amount != g.duck_db or a != g.duck_in or b != g.duck_out then
      g.duck_by = new
      g.duck_db = amount
      g.duck_in = a
      g.duck_out = b
      g.duck = 1.0
      mix_save()
    end
  end
  window_unclip()
  var full = ins_y + mix_down - y + 10
  mix_down = clamp(mix_down, 0, clamp(full - h, 0, 99999))
  mix_down = scrollbar("mix bar", x + w - BAR_W, y, h, full, mix_down)
end
fn mixer_panel(x, y, w, h, dt) then
  if mix_for != PROJECT then
    mix_load()
  end
  if mix_group(mix_sel) == null then
    mix_sel = "Master"
  end
  if running then
    share_set(4036, 30)          # the game measures as long as somebody looks
    lively = true
  end
  # the bar on top: the snapshots
  fill(C_HEAD, x, y, w, MIX_HEAD)
  label("Snapshot", x + 10, y + 18, C_DIM)
  var list = [["Normal", "Normal"]]
  for m in mix_moods then
    append_list(list, [m.name, m.name])
  end
  var new = ui_choice("mix mood", mix_mood, mix_mood, list, x + 72, y + 5, 130, 18)
  if new != mix_mood then
    mixer_snapshot(new, 0)
  end
  var at = x + 208
  if icon_button("plus", at, y + 4, 22, 20, false, "New snapshot: other values a script or a component can blend to") then
    mix_action("add snapshot", "")
  end
  at = at + 26
  if mix_mood != "Normal" then
    var name = ui_text("mix mood name", mix_mood, at, y + 5, 110, 19)
    if name != mix_mood then
      mix_action("rename snapshot", name)
    end
    if icon_button("close", at + 114, y + 4, 22, 20, false, "Remove this snapshot") then
      mix_action("remove snapshot", "")
    end
    at = at + 144
  end
  if ui_button("New Group", at + 8, y + 4, 88, 19) then
    mix_action("add group", "")
  end
  at = at + 104
  var words = "Values in this color are different from Normal."
  if mix_mood == "Normal" then
    words = ""
  end
  if running then
    var spot = share_get(4044)
    words = "Playing: Normal"
    if spot > 0 and spot <= len_of(mix_moods) then
      words = "Playing: " + mix_moods[spot - 1].name
    end
  end
  if words != "" and w > at - x + 120 then
    label(fit(words, w - (at - x) - 20), at + 10, y + 18, [C_ACCENT, C_DIM][running])
  end
  # the strips, and the settings on the right
  var side = clamp(floor(w * 0.36), 230, 340)
  var room = w - side
  var top = y + MIX_HEAD
  var deep = h - MIX_HEAD
  if over(x, top, room, deep) then
    mix_left = mix_left - wheel * 60
  end
  mix_left = clamp(mix_left, 0, clamp(len_of(mix_groups) * MIX_STRIP + 8 - room, 0, 99999))
  window_clip(x, top, room, deep)
  var i = 0
  for g in copy_list(mix_groups) then
    var sx = x + 6 + i * MIX_STRIP - mix_left
    if sx > x - MIX_STRIP and sx < x + room then
      mix_strip(g, i, sx, top + 5, deep - 10, dt)
    end
    i = i + 1
  end
  window_unclip()
  fill(C_LINE, x + room, top, 1, deep)
  mix_details(mix_group(mix_sel), x + room + 1, top, side - 1, deep)
end
