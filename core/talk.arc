# Talks: files with the ending .talk, made in the Talk panel. They are lists of steps, and every way out leads to the next one.

class TalkStep
  var id = 0
  var kind = ""                  # "say", "choices" and so on, see talk_blocks.txt
  var vals = []
  var ways = []                  # ids of the steps the ways lead to, 0 for none
end
class Talk
  var name = ""
  var steps = []
end
var talk_files = []              # [name, Talk]
var talk_known = []              # the talks that were led to their end
var talk_open = null             # the Talk that goes on
var talk_with = null             # who the player talks to
var talk_step_now = null         # the step one sees: say or choices
var talk_words = ""              # and its words, with the values filled in
var talk_who = ""
var talk_face = 0
var talk_shown = 0.0             # letters that are there already
var talk_answers = []            # [words, step]
var talk_voice = null
var talk_later = []              # effects that open a page: when the talk is over
var TALK_SPEED = 45.0            # letters per second

fn talk_from(name, text) then    # lines it does not understand are left out
  var f = Talk()
  f.name = name
  for line in split_string(join(split_string(text, "\r"), ""), "\n") then
    var p = split_string(line, "\t")
    if p[0] == "node" and len_of(p) > 4 then
      var s = TalkStep()
      s.id = to_int(file_number(p[1]))
      s.kind = cut(p[2], 5, len_of(p[2]))
      for i in range(5, len_of(p)) then
        append_list(s.vals, p[i])
      end
      while len_of(s.vals) < 8 then
        append_list(s.vals, "")
      end
      s.ways = [0, 0, 0, 0]
      append_list(f.steps, s)
    elif p[0] == "flow" and len_of(p) > 3 then
      var s = talk_step_of(f, to_int(file_number(p[1])))
      var way = to_int(file_number(p[2]))
      if s != null and way >= 0 and way < 4 then
        s.ways[way] = to_int(file_number(p[3]))
      end
    end
  end
  return f
end
fn talk_step_of(f, id) then
  for s in f.steps then
    if s.id == id then
      return s
    end
  end
  return null
end
fn talk_named(name) then         # null when there is none
  for f in talk_files then
    if f[0] == name then
      return f[1]
    end
  end
  var f = null
  if name != "" and exists(asset_file("talks", name + ".talk")) then
    f = talk_from(name, read_text(asset_file("talks", name + ".talk")))
  end
  append_list(talk_files, [name, f])
  return f
end
fn is_talking() then
  return talk_open != null
end
# Begins a talk. with: the object that speaks, or null. false when there is no such talk.
fn start_talk(name, with) then
  var f = talk_named(name)
  if f == null then
    print("There is no talk " + name + ".")
    return false
  end
  if talk_open != null then
    return false
  end
  talk_open = f
  talk_with = with
  talk_later = []
  talk_step_now = null
  open_page("conversation")
  for s in f.steps then
    if s.kind == "start" then
      talk_go(s.ways[0])
      return true
    end
  end
  end_talk()
  return true
end
fn talk_go(id) then              # goes on until there is something to read
  talk_step_now = null
  talk_quiet()
  var turns = 0
  while talk_open != null and talk_step_now == null then
    turns = turns + 1
    var s = talk_step_of(talk_open, id)
    if s == null or turns > 500 then         # the end, or a circle without a word in it
      end_talk()
      return 0
    end
    var v = s.vals
    if s.kind == "say" then
      talk_step_now = s
      talk_words = join(split_string(ui_filled(tr(v[1])), "\\n"), "\n")
      talk_shown = 0.0
      talk_answers = []
      talk_who = tr(v[0])
      if v[0] == "" and talk_with != null then
        talk_who = tr(talk_with.name)
      elif v[0] == "You" then
        talk_who = tr("You")
      end
      talk_face = clear_picture(v[2])
      if ends_with(v[3], ".wav") and exists(asset_file("sounds", v[3])) then
        next_group = "Voices"
        talk_voice = wav_flat(asset_file("sounds", v[3]), 1, 0)
        next_group = ""
      else
        sound(v[3])
      end
      # answers that follow at once are shown together with the words
      var next = talk_step_of(talk_open, s.ways[0])
      if next != null then
        if next.kind == "choices" then
          talk_answers = answers_of(next)
        end
      end
    elif s.kind == "choices" then
      talk_answers = answers_of(s)
      if len_of(talk_answers) == 0 then
        id = 0
      else
        talk_step_now = s
        talk_words = ""
      end
    elif s.kind == "if" then
      var what = v[1]
      if v[0] == "said" and what == "" then
        what = talk_open.name
      end
      id = s.ways[0 + not ask_true(v[0], what, file_number(v[2]))]
    elif s.kind == "random" then
      var good = []
      for w in [s.ways[0], s.ways[1], s.ways[2]] then
        if w != 0 then
          append_list(good, w)
        end
      end
      id = 0
      if len_of(good) > 0 then
        id = good[randint(len_of(good))]
      end
    else
      talk_does(s)
      id = s.ways[0]
    end
  end
end
fn talk_does(s) then             # the steps one does not see
  var v = s.vals
  if s.kind == "quest" then
    if v[0] == "finish" then
      finish_quest(v[1])
    elif v[0] == "fail" then
      fail_quest(v[1])
    else
      start_quest(v[1])
    end
  elif s.kind == "signal" then
    if v[0] == "" or v[0] == "(none)" then
      send(talk_with, v[1], file_number(v[2]))
    else
      send_to(v[0], v[1], file_number(v[2]))
    end
  elif s.kind == "do" then
    if v[0] == "shop" or v[0] == "page" or v[0] == "scene" or v[0] == "save" then
      append_list(talk_later, v)
    else
      do_effect(v[0], v[1], v[2], find("Player"))
    end
  end
end
fn answers_of(s) then
  var out = []
  for i in range(0, 4) then
    if s.vals[i * 2] != "" then
      if is_true(s.vals[i * 2 + 1]) then
        append_list(out, [ui_filled(tr(s.vals[i * 2])), s.ways[i]])
      end
    end
  end
  return out
end
fn talk_next(answer) then        # the player has read it, or chosen an answer (from 0 on)
  if talk_step_now == null then
    return 0
  end
  if talk_shown < len_of(talk_words) then
    talk_shown = len_of(talk_words) + 0.0    # first all of the words
  elif len_of(talk_answers) > 0 then
    if answer >= 0 and answer < len_of(talk_answers) then
      talk_go(talk_answers[answer][1])
    end
  else
    talk_go(talk_step_now.ways[0])
  end
end
fn talk_quiet() then
  if talk_voice != null then
    voice_stop(talk_voice)
    talk_voice = null
  end
end
fn end_talk() then
  if talk_open == null then
    return 0
  end
  var f = talk_open
  var t = talk_with
  var later = talk_later
  talk_quiet()
  talk_open = null
  talk_with = null
  talk_step_now = null
  talk_later = []
  if not contains(talk_known, f.name) then
    append_list(talk_known, f.name)
  end
  close_page("conversation")
  var c = part(t, "conversation")
  if c != null then
    c.running = false
    set_anim(t, "talking", 0)
  end
  if t != null then
    quest_event("talk", t.name, 1)
    send(t, "talked", f.name)
  end
  quest_event("talk", f.name, 1)
  for v in later then
    do_effect(v[0], v[1], v[2], find("Player"))
  end
end
