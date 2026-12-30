# What the Profiler panel of the editor wants to know about the running game. Only measured while the panel asks for it.
# In the shared memory at: 256 measure until this picture, 260 pictures told so far, from 320 on ten places of 368 bytes
# that take turns. In each: 16 whole numbers (see prof_tell) and a text with the most expensive components.
var PROF_FROM = 320
var PROF_SIZE = 368
var PROF_SLOTS = 10
var prof_on = false
var prof_turn = 0
var prof_physics = 0.0           # seconds of this picture, set by step_game
var prof_seen_at = 0.0           # when the scene was drawn and the interface began, set by draw_game
var prof_kinds = []              # [kind, seconds, how many of them]
var prof_top = []                # the most expensive parts: [part, thing]
var prof_memory = 0
var prof_buf = alloc(64)
var prof_marks = [0.0, 0.0, 0.0, 0.0]
fn prof_begin() then
  prof_turn = prof_turn + 1
  prof_on = share_get(256) > prof_turn
  prof_physics = 0.0
  if prof_on then
    prof_kinds = []
    prof_top = []
    prof_marks[0] = perf_counter()
  end
end
fn prof_mark(n) then             # 1 the rules are done, 2 the picture is ordered, 3 it is there
  if prof_on then
    prof_marks[n] = perf_counter()
  end
end
fn prof_cost(p, t, secs) then
  var known = null
  for k in prof_kinds then
    if k[0] == p.kind then
      known = k
    end
  end
  if known == null then
    known = [p.kind, 0.0, 0]
    append_list(prof_kinds, known)
  end
  known[1] = known[1] + secs
  if p.cost_turn != prof_turn then
    p.cost_turn = prof_turn
    p.cost = 0.0
    p.cost_top = false
    known[2] = known[2] + 1
  end
  p.cost = p.cost + secs
  if p.cost_top then
    return 0
  end
  if len_of(prof_top) < 5 then
    append_list(prof_top, [p, t])
    p.cost_top = true
    return 0
  end
  var least = prof_top[0]
  for o in prof_top then
    if o[0].cost < least[0].cost then
      least = o
    end
  end
  if p.cost > least[0].cost then
    least[0].cost_top = false
    least[0] = p
    least[1] = t
    p.cost_top = true
  end
end
fn prof_word(s) then             # short, and without the signs that divide the text
  return cut(join(split_string(join(split_string(s, ";"), " "), "|"), " "), 0, 18)
end
fn prof_micro(secs) then
  return to_int(clamp(secs * 1000000, 0, 100000000))
end
# The end of a picture: everything goes to the editor.
fn prof_tell() then
  if not prof_on then
    return 0
  end
  var now = perf_counter()
  if prof_memory == 0 or prof_turn - to_int(prof_turn / 30) * 30 == 0 then
    var f = call(libc, "open", [I, S, I], ["/proc/self/statm", 0])       # read_text needs a size, and this file has none
    var n = call(libc, "read", [I, I, P, I], [f, prof_buf, 60])
    call(libc, "close", [I, I], [f])
    put_int(offset(prof_buf, clamp(n, 0, 60)), 0)
    var parts = split_string(string_at(call(libc, "strdup", [P, P], [prof_buf])), " ")
    if len_of(parts) > 1 then
      prof_memory = to_int(parts[1]) * 4                                  # pages of 4 kilobytes
    end
  end
  var awake = 0
  for g in rigs then
    awake = awake + (g.asleep == 0)
  end
  var a = prof_marks[0]
  var rules = prof_marks[1] - a
  var drawing = prof_seen_at - prof_marks[1] + prof_marks[3] - prof_marks[2]
  var numbers = [prof_turn, prof_micro(now - a), prof_micro(rules - prof_physics), prof_micro(prof_physics), prof_micro(drawing), prof_micro(prof_marks[2] - prof_seen_at), prof_memory, drawn, drawn_not, to_int(drawn_tris), awake, len_of(rigs), len_of(voices), len_of(things), 0, 0]
  var slot = offset(share_mem, PROF_FROM + (prof_turn - to_int(prof_turn / PROF_SLOTS) * PROF_SLOTS) * PROF_SIZE)
  for i in range(0, 16) then
    put_int(offset(slot, i * 4), numbers[i])
  end
  var words = ""
  for i in range(0, 5) then
    var best = null
    for k in prof_kinds then
      if best == null then
        best = k
      elif k[1] > best[1] then
        best = k
      end
    end
    if best != null then
      if best[1] > 0 then
        words = words + prof_word(best[0]) + "|" + to_string(best[2]) + "|" + to_string(prof_micro(best[1])) + ";"
        best[1] = -1.0
      end
    end
  end
  words = words + "#"
  for i in range(0, 5) then
    var best = null
    for o in prof_top then
      if o[0].cost_top then
        if best == null then
          best = o
        elif o[0].cost > best[0].cost then
          best = o
        end
      end
    end
    if best != null then
      words = words + prof_word(best[1].name) + "|" + prof_word(best[0].kind) + "|" + to_string(prof_micro(best[0].cost)) + ";"
      best[0].cost_top = false
    end
  end
  words = cut(words, 0, PROF_SIZE - 65)
  call(libc, "strcpy", [P, P, S], [offset(slot, 64), words])
  share_set(260, prof_turn)
end
