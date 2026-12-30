# Looks at thousands of things at once. A script that walks over 20000 things and compares their numbers takes far too long
# for every picture. But all variables of a thing lie next to each other in memory, and C can collect many such pieces with
# one call and compare them with another. A Watch does that: it knows at once which of its things have changed.
# Everything about how Arc keeps its objects is looked at carefully first (peek_ready). When something is not as expected,
# nothing here is used and the engine works through its lists one by one, as it does in small scenes.
import "./clib.arc"

var peek_on = -1                 # -1 not tried yet, 0 no, 1 yes
var peek_box = null              # a list of which we know where it lies
var peek_at = null               # there
var peek_fd = -1                 # reading through a file cannot crash, whatever the address
var writev_f = __dl_sym(libc, "pwritev")
var lseek_f = __dl_sym(libc, "lseek")
var memcmp_f = __dl_sym(libc, "memcmp")
var memcpy_f = __dl_sym(libc, "memcpy")
var wmemset_f = __dl_sym(libc, "wmemset")
var memfd_f = __dl_sym(libc, "memfd_create")
var store_f = __dl_sym(sdl, "SDL_AtomicSetPtr")        # writes an address into memory
var SIG_PPI = [I, P, P, I]
var SIG_PPPI = [P, P, P, I]
var SIG_PPP = [P, P, P]
var SIG_WRITEV = [I, I, P, I, I]
var SIG_LSEEK = [I, I, I, I]
var SIG_PUT = [P, P, I, I]
var FIELD = 24                   # bytes per variable: its name, its kind (2 whole, 3 with a point, 4 an object), its value
var PEEK_NAMES = ["id", "name", "shape", "look", "parent", "active", "gone", "casts", "on", "visible", "x", "y", "z", "rx", "ry", "rz", "sx", "sy", "sz", "r", "g", "b", "glow", "look_n"]
var PEEK_WHO = [0, 8]            # first variable and how many: who it is
var PEEK_HOW = [8, 16]           # how it is drawn
var PEEK_PLACE = [10, 9]          # where it is

fn peek_ready() then
  if peek_on < 0 then
    peek_on = 0
    if memfd_f != null and writev_f != null and store_f != null and getenv("ARCADE_NO_PEEK") == "" then
      peek_on = peek_try()
    end
  end
  return peek_on
end
fn peek_safe(ptr, bytes) then    # may one read there?
  c_run(lseek_f, SIG_LSEEK, [peek_fd, 0, 0])
  return call(libc, "write", [I, I, P, I], [peek_fd, ptr, bytes]) == bytes
end
fn peek_try() then
  peek_fd = c_run(memfd_f, [I, S, I], ["arcade", 0])
  if peek_fd < 0 then
    return 0
  end
  # a list of 24 takes 192 bytes. Memory of that size that has just been given back is handed out again first
  var tries = []
  for i in range(0, 5) then
    append_list(tries, alloc(192))
  end
  for p in tries then
    call(libc, "free", [V, P], [p])
  end
  peek_box = [1.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5, 0.5]
  var one = Thing()
  var two = Thing()
  peek_box[0] = one
  var before = []
  for p in tries then
    append_list(before, [int_at(p), int_at(offset(p, 4)), int_at(offset(p, 8))])
  end
  peek_box[0] = two
  for i in range(0, 5) then
    if int_at(tries[i]) != before[i][0] and int_at(offset(tries[i], 8)) == before[i][2] then
      peek_at = tries[i]
    end
  end
  if peek_at == null then
    return 0
  end
  peek_box[0] = one
  if int_at(peek_at) != before[index_in(tries, peek_at)][0] then
    return 0
  end
  # the thing itself, then the table of its variables, then these
  one.x = 1234.5
  one.look_n = 77
  var p = pointer_at(peek_at)
  if not peek_safe(p, 32) then
    return 0
  end
  if int_at(p) != 13 then
    return 0
  end
  p = pointer_at(offset(p, 24))
  if not peek_safe(p, 40) then
    return 0
  end
  if int_at(offset(p, 24)) < len_of(PEEK_NAMES) or int_at(offset(p, 24)) > 500 then
    return 0
  end
  p = pointer_at(p)
  if not peek_safe(p, FIELD * len_of(PEEK_NAMES)) then
    return 0
  end
  for i in range(0, len_of(PEEK_NAMES)) then
    var name = pointer_at(offset(p, i * FIELD))
    if not peek_safe(name, 1) then
      return 0
    end
    if call(libc, "strcmp", [I, P, S], [name, PEEK_NAMES[i]]) != 0 then
      return 0
    end
  end
  var x = offset(p, 10 * FIELD + 8)
  var n = offset(p, 23 * FIELD + 8)
  if int_at(x) != 3 or int_at(offset(x, 8)) != 0 or int_at(offset(x, 12)) != 1083394560 or int_at(n) != 2 or int_at(offset(n, 8)) != 77 then
    return 0
  end
  peek_box[0] = things           # and a list: where its entries are, and how many
  p = pointer_at(peek_at)
  if not peek_safe(p, 32) then
    return 0
  end
  return int_at(p) == 3 and int_at(offset(p, 24)) == len_of(things)
end
fn peek_fields(t) then           # where the variables of a thing begin
  peek_box[0] = t
  return pointer_at(pointer_at(offset(pointer_at(peek_at), 24)))
end
fn peek_entries(list) then       # where the entries of a list begin, 8 bytes each
  peek_box[0] = list
  return pointer_at(offset(pointer_at(peek_at), 16))
end

# ---- the same variables of many things ----
var WATCH_ROW = 256              # things are looked at in rows of so many
class WatchPart                  # some neighbouring variables
  var from = 0                   # bytes from the first variable
  var bytes = 0
  var now = null                 # how they are, thing after thing. Only right for the rows that watch_look() has given
  var old = null                 # how they were
  var news = []                  # rows in which something is different
end
class Watch
  var parts = []
  var iov = null                 # for C: address and length of every piece. Row after row, and in each part after part
  var fd = -1
  var view = null                # what C has just collected, small enough to stay in the cache
  var step = 1                   # so many rows at a time: C takes no more than 1024 pieces
  var room = 0
  var rows = 0                   # rows in use
  var bytes = 0                  # in a row
  var lost = false
end
var peek_none = null             # stands where nobody is
fn new_watch(parts) then
  if peek_none == null then
    peek_none = Thing()
    peek_none.visible = 0
    peek_none.on = 0
  end
  var w = Watch()
  var size = 0
  for p in parts then
    var part = WatchPart()
    part.from = p[0] * FIELD
    part.bytes = p[1] * FIELD
    size = size + part.bytes
    append_list(w.parts, part)
  end
  w.step = to_int(4 / len_of(parts))
  w.bytes = size * WATCH_ROW
  size = w.bytes * w.step
  w.fd = c_run(memfd_f, [I, S, I], ["arcade", 0])
  call(libc, "ftruncate", [I, I, I], [w.fd, size])
  w.view = call(libc, "mmap", [P, P, I, I, I, I, I], [null, size, 3, 1, w.fd, 0])
  watch_room(w, WATCH_ROW * w.step)
  return w
end
fn watch_room(w, most) then
  var room = clamp(w.room, WATCH_ROW, 1000000000)
  while room < most then
    room = room * 2
  end
  if room == w.room then
    return 0
  end
  w.iov = call(libc, "realloc", [P, P, I], [w.iov, room * 16 * len_of(w.parts)])
  for p in w.parts then
    p.now = call(libc, "realloc", [P, P, I], [p.now, room * p.bytes])
    p.old = call(libc, "realloc", [P, P, I], [p.old, room * p.bytes])
  end
  var none = peek_fields(peek_none)
  for i in range(w.room, room) then
    watch_put(w, i, none)
  end
  w.room = room
end
fn watch_put(w, slot, fields) then       # fields: peek_fields() of the thing in this place
  var n = len_of(w.parts)
  var at = to_int(slot / WATCH_ROW) * WATCH_ROW * (n - 1) + slot
  for p in w.parts then
    var iov = offset(w.iov, at * 16)
    c_run(store_f, SIG_PPP, [iov, offset(fields, p.from)])
    c_run(wmemset_f, SIG_PUT, [offset(iov, 8), p.bytes, 1])
    c_run(wmemset_f, SIG_PUT, [offset(iov, 12), 0, 1])
    at = at + WATCH_ROW
  end
end
# Collects them anew. Afterwards the news of every part are the numbers of the rows in which something is different.
fn watch_look(w) then
  var n = len_of(w.parts)
  for p in w.parts then
    p.news = []
  end
  var k = 0
  while k < w.rows then
    if c_run(writev_f, SIG_WRITEV, [w.fd, offset(w.iov, k * n * WATCH_ROW * 16), clamp(w.rows - k, 0, w.step) * n * WATCH_ROW, 0]) != w.bytes * clamp(w.rows - k, 0, w.step) then
      w.lost = true              # one of the addresses is no longer good. C does not mind, and the owner of the watch looks them up again
    end
    var at = w.view
    for i in range(k, clamp(k + w.step, 0, w.rows)) then
      for p in w.parts then
        var long = WATCH_ROW * p.bytes
        if c_run(memcmp_f, SIG_PPI, [at, offset(p.old, i * long), long]) != 0 then
          c_run(memcpy_f, SIG_PPPI, [offset(p.now, i * long), at, long])
          append_list(p.news, i)
        end
        at = offset(at, long)
      end
    end
    k = k + w.step
  end
end
fn watch_who(p, row, from, bytes) then   # the places in this row that differ, in these bytes
  var out = []
  var slot = row * WATCH_ROW
  for i in range(slot, slot + WATCH_ROW) then
    var at = i * p.bytes + from
    if c_run(memcmp_f, SIG_PPI, [offset(p.now, at), offset(p.old, at), bytes]) != 0 then
      append_list(out, i)
    end
  end
  return out
end
fn watch_keep(p, row) then       # what is now is what was
  var long = WATCH_ROW * p.bytes
  c_run(memcpy_f, SIG_PPPI, [offset(p.old, row * long), offset(p.now, row * long), long])
end
