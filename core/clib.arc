# The bridge to C: libc, SDL2 (window, input), OpenGL (graphics), OpenAL (3D sound).
# Arc has no graphics of its own, so each C function is looked up by name and called directly.
import "__c_tools"
import "__time"
import "__sys"
import "__random"

var libc = dl_open(null)
var libm = dl_open("libm.so.6")
var sdl = dl_open("libSDL2-2.0.so.0")
var gl = dl_open("libGL.so.1")
var al = dl_open("libopenal.so.1")

# short names for C types
var I = C_INT
var F = C_FLOAT
var D = C_DOUBLE
var P = C_VOID_PTR
var S = C_CHAR_PTR
var V = C_VOID

fn call(lib, name, sig, args) then
  var f = __dl_sym(lib, name)
  if f == null then
    RuntimeError("Missing C function: " + name)
  end
  return c_run(f, sig, args)
end

# Called now and then by everything that reads or builds something large. While an area of a world is loaded during the game
# (stream.arc) the game goes on in between. pause_at: when that is due, 0 = never.
var pause_at = 0.0
fn breathe() then
  if pause_at > 0 then
    if perf_counter() > pause_at then
      area_pause()
    end
  end
end

fn breathe_now() then            # the same, even when there is time left
  if pause_at > 0 then
    area_pause()
  end
end

# ---- memory ----
var calloc_f = __dl_sym(libc, "calloc")
var mempcpy_f = __dl_sym(libc, "mempcpy")
var OFFSET_SIG = [P, P, P, I]

fn alloc(bytes) then
  return c_run(calloc_f, [P, I, I], [bytes, 1])
end
# Arc has no pointer arithmetic. mempcpy returns "destination + n", which does the job.
fn offset(ptr, n) then
  return c_run(mempcpy_f, OFFSET_SIG, [ptr, ptr, n])
end

# ---- maths ----
var sin_f = __dl_sym(libm, "sin")
var cos_f = __dl_sym(libm, "cos")
var atan2_f = __dl_sym(libm, "atan2")
var SIG_D = [D, D]
var SIG_DD = [D, D, D]
var PI = 3.141592653589793

fn sin(x) then
  return c_run(sin_f, SIG_D, [x])
end
fn cos(x) then
  return c_run(cos_f, SIG_D, [x])
end
fn atan2(y, x) then
  return c_run(atan2_f, SIG_DD, [y, x])
end
fn sqrt(x) then
  return x ^ 0.5
end
fn abs(x) then
  if x < 0 then
    return -x
  end
  return x
end
fn clamp(x, lo, hi) then
  if x < lo then
    return lo
  end
  if x > hi then
    return hi
  end
  return x
end
# random float from a up to b
fn between(a, b) then
  return a + randint(1000000) / 1000000.0 * (b - a)
end
fn round_to(x, step) then
  return to_int(floor(x / step + 0.5)) * step
end
fn floor(x) then
  var n = to_int(x)
  if n > x then
    n = n - 1
  end
  return n
end

fn asin(x) then
  return atan2(x, clamp(1 - x * x, 0, 1) ^ 0.5)
end
# writes a whole number into C memory (wmemset fills 4-byte cells)
fn put_int(ptr, v) then
  call(libc, "wmemset", [P, P, I, I], [ptr, v, 1])
end

# ---- text and files ----
fn to_float(s) then
  return call(libc, "atof", [D, S], [s])
end
# 1.500000 -> 1.5
fn is_number(s) then
  if s == "" or s == "-" then
    return 0
  end
  for i in range(0, len_of(s)) then
    var b = char_at(s, i)
    if (b < 48 or b > 57) and s[i] != "." and (i > 0 or s[i] != "-") then
      return 0
    end
  end
  return 1
end
fn num(v) then
  if v != v or v > 1000000000000000.0 or v < -1000000000000000.0 then       # not a number, or too large to write
    return "0"
  end
  var s = to_string(round_to(v, 0.001) + 0.0)
  var n = len_of(s)
  while s[n - 1] == "0" then
    n = n - 1
  end
  if s[n - 1] == "." then
    n = n - 1
  end
  s = cut(s, 0, n)
  if s == "-0" then
    return "0"
  end
  return s
end
# the characters from a up to, but not including, b
fn cut(s, a, b) then
  var out = string_buffer()
  for i in range(clamp(a, 0, len_of(s)), clamp(b, clamp(a, 0, len_of(s)), len_of(s))) then
    append_char(out, s[i])
  end
  return string_finish(out)
end
fn ends_with(s, tail) then
  return cut(s, len_of(s) - len_of(tail), len_of(s)) == tail
end
fn lower(s) then
  var out = string_buffer()
  for c in s then
    var b = char_at(c, 0)
    if b >= 65 and b <= 90 then
      append_char(out, char_to_string(b + 32))
    else
      append_char(out, c)
    end
  end
  return string_finish(out)
end
fn copy_list(l) then
  var out = []
  for x in l then
    append_list(out, x)
  end
  return out
end
fn index_in(list, x) then
  for i in range(0, len_of(list)) then
    if list[i] == x then
      return i
    end
  end
  return -1
end
fn contains(list, x) then
  for y in list then
    if y == x then
      return 1
    end
  end
  return 0
end
fn without(list, x) then
  var out = []
  for y in list then
    if y != x then
      append_list(out, y)
    end
  end
  return out
end
fn join(list, between) then
  var out = string_buffer()
  var first = true
  for w in list then
    if not first then
      for c in between then
        append_char(out, c)
      end
    end
    for c in w then
      append_char(out, c)
    end
    first = false
  end
  return string_finish(out)
end
# where a word starts inside a text, or -1
fn find_in(s, word) then
  if word == "" then
    return 0
  end
  var parts = split_string(s, word)
  if len_of(parts) < 2 then
    return -1
  end
  return len_of(parts[0])
end
fn trim(s) then
  var a = 0
  var b = len_of(s)
  while a < b then
    if s[a] != " " and s[a] != "\t" and s[a] != "\r" then
      break
    end
    a = a + 1
  end
  while b > a then
    if s[b - 1] != " " and s[b - 1] != "\t" and s[b - 1] != "\r" then
      break
    end
    b = b - 1
  end
  return cut(s, a, b)
end
fn exists(path) then
  return access(path, 0) == 0
end
fn read_text(path) then
  if not exists(path) then
    return ""
  end
  var f = open_file(path, "r")
  var s = read_file(f)
  close_file(f)
  return s
end
# Writes to a second file first, so a crash can never leave half a file behind.
fn write_text(path, s) then
  var f = open_file(path + ".new", "w")
  write_file(f, s)
  close_file(f)
  if call(libc, "rename", [I, S, S], [path + ".new", path]) != 0 then
    RuntimeError("Could not save " + path)
  end
end
# all files in a folder with this ending, in alphabetical order
fn list_files(folder, ending) then
  return list_kind(folder, ending, "")
end
fn list_kind(folder, ending, kind) then      # kind: "folders", "files" or "" for both
  var out = []
  var dir = call(libc, "opendir", [P, S], [folder])
  if dir == null then
    return out
  end
  var ent = call(libc, "readdir", [P, P], [dir])
  while ent != null then
    var name = string_at(call(libc, "strdup", [P, P], [offset(ent, 19)]))
    if name[0] != "." and ends_with(name, ending) and (kind == "" or (kind == "folders") == exists(folder + "/" + name + "/.")) then
      append_list(out, name)
      var i = len_of(out) - 1
      while i > 0 then
        if call(libc, "strcmp", [I, S, S], [out[i - 1], out[i]]) <= 0 then
          break
        end
        var swap = out[i]
        out[i] = out[i - 1]
        out[i - 1] = swap
        i = i - 1
      end
    end
    ent = call(libc, "readdir", [P, P], [dir])
  end
  call(libc, "closedir", [I, P], [dir])
  return out
end
fn last_name(path) then
  var p = split_string(path, "/")
  return p[len_of(p) - 1]
end

# ---- the project: its files may lie in any folder, they are found by their names ----
var project_files = []           # "enemies/Bat.prefab", folders on their own in project_folders
var project_folders = []
fn read_files(project) then
  project_files = []
  project_folders = []
  read_folder(project, "")
end
fn read_folder(project, inside) then
  for f in list_kind(project + "/" + inside, "", "files") then
    append_list(project_files, inside + f)
  end
  for f in list_kind(project + "/" + inside, "", "folders") then
    if inside != "" or (f != "addons" and f != "build" and f != "pictures") then
      append_list(project_folders, inside + f)
      read_folder(project, inside + f + "/")
    end
  end
end
fn file_named(name) then         # where in the project a file with this name is, or ""
  for f in project_files then
    if f == name or ends_with(f, "/" + name) then
      return f
    end
  end
  return ""
end
