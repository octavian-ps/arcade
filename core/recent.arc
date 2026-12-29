# The list of known projects, shared by the Hub and the editor. One line each: when it was opened, a tab, its folder.
import "./clib.arc"

var CONFIG = getenv("XDG_CONFIG_HOME")
if CONFIG == "" then
  CONFIG = getenv("HOME") + "/.config"
end
CONFIG = CONFIG + "/arcade"
fn read_projects() then         # newest first: [when, folder]
  var out = []
  for l in split_string(read_text(CONFIG + "/projects.txt"), "\n") then
    var p = split_string(l, "\t")
    if len_of(p) == 2 then
      append_list(out, [to_int(p[0]), p[1]])
      var i = len_of(out) - 1
      while i > 0 then
        if out[i - 1][0] >= out[i][0] then
          break
        end
        var swap = out[i]
        out[i] = out[i - 1]
        out[i - 1] = swap
        i = i - 1
      end
    end
  end
  return out
end
fn write_projects(list) then
  call(libc, "mkdir", [I, S, I], [cut(CONFIG, 0, len_of(CONFIG) - len_of("/arcade")), 493])
  call(libc, "mkdir", [I, S, I], [CONFIG, 493])
  var out = ""
  for p in list then
    out = out + to_string(p[0]) + "\t" + p[1] + "\n"
  end
  write_text(CONFIG + "/projects.txt", out)
end
fn now_seconds() then
  return call(libc, "time", [I, P], [null])
end
fn remember_project(path) then
  var list = [[now_seconds(), path]]
  for p in read_projects() then
    if p[1] != path then
      append_list(list, p)
    end
  end
  write_projects(list)
end
fn forget_project(path) then
  var list = []
  for p in read_projects() then
    if p[1] != path then
      append_list(list, p)
    end
  end
  write_projects(list)
end
# Is an editor working on this project right now?
fn is_open(path) then
  var pid = trim(split_string(read_text(path + "/.editor"), "\n")[0])
  if pid == "" then
    return 0
  end
  return find_in(link_target("/proc/" + pid + "/exe"), "/arc/arc") >= 0
end
fn link_target(path) then
  var buf = alloc(4096)
  call(libc, "readlink", [I, S, P, I], [path, buf, 4095])
  var s = string_at(call(libc, "strdup", [P, P], [buf]))
  call(libc, "free", [V, P], [buf])
  return s
end
