# Keyboard, mouse and window events.
import "./render.arc"

var held = []                  # held[key] is 1 while the key is down
for i in range(0, 512) then
  append_list(held, 0)
end
var hits = []                  # keys pressed since the last frame, including auto-repeat
var fresh = []                 # the same without auto-repeat
var typed = ""                 # text typed since the last frame
var mouse_x = 0.0
var mouse_y = 0.0
var look_x = 0.0
var look_y = 0.0
var wheel = 0
var button = [0, 0, 0, 0, 0, 0]       # 1 left, 2 middle, 3 right
var clicked = [0, 0, 0, 0, 0, 0]
var released = [0, 0, 0, 0, 0, 0]
var clicks = 0
var quit = false
var events = 0

var KEY_NAMES = [["enter", 13], ["esc", 27], ["backspace", 8], ["tab", 9], ["space", 32], ["delete", 127],
  ["right", 207], ["left", 208], ["down", 209], ["up", 210], ["home", 202], ["pageup", 203], ["end", 205], ["pagedown", 206],
  ["ctrl", 352], ["shift", 353], ["alt", 354], ["f2", 187], ["f3", 188], ["f5", 190], ["f6", 191], ["f7", 192], ["f11", 196],
  ["f1", 186], ["f4", 189], ["f8", 193], ["f9", 194], ["f10", 195], ["f12", 197], ["mouse1", 501], ["mouse2", 502], ["mouse3", 503]]
var ACTIONS = []               # [name, key]: names the project gives to keys
# "jump=space;fire=mouse1" -> ACTIONS
fn read_actions(words) then
  ACTIONS = []
  var list = []
  for one in split_string(words, ";") then
    var p = split_string(one, "=")
    if len_of(p) == 2 then
      if is_key(p[1]) then
        append_list(list, [p[0], key_number(p[1])])
      end
    end
  end
  ACTIONS = list
end
fn is_key(name) then
  if len_of(name) == 1 then
    return char_at(name, 0) > 32 and char_at(name, 0) < 127
  end
  for k in KEY_NAMES then
    if k[0] == name then
      return 1
    end
  end
  return 0
end
fn key_word(number) then         # the name of a key, "" when it has none
  for k in KEY_NAMES then
    if k[1] == number then
      return k[0]
    end
  end
  if number > 32 and number < 127 then
    return char_to_string(number)
  end
  return ""
end
fn key_number(name) then
  if name == "" then               # an empty key field means: no key. Number 0 is never pressed.
    return 0
  end
  if len_of(name) == 1 then
    return char_at(name, 0)
  end
  for k in KEY_NAMES then
    if k[0] == name then
      return k[1]
    end
  end
  for a in ACTIONS then
    if a[0] == name then
      return a[1]
    end
  end
  RuntimeError("Unknown key: " + name)
end

var ev = alloc(64)
var ev_text = offset(ev, 12)
var ev_16 = offset(ev, 16)
var ev_20 = offset(ev, 20)
var ev_24 = offset(ev, 24)
var ev_28 = offset(ev, 28)
var ev_32 = offset(ev, 32)
var poll_f = __dl_sym(sdl, "SDL_PollEvent")
var POLL_SIG = [I, P]

# ---- the game inside the editor: both programs look at the same piece of memory ----
# whole numbers at: 0 width, 4 height, 8 paused, 12 steps, 16 events sent, 32 pictures drawn, 36 their width,
# 40 their height, 44 wants the mouse, 52 last picture shown. Events start at 4096, pictures at 1 MB.
var share_mem = null
var share_seen = 0
var SHARE_W = 2560
var SHARE_H = 1600
var SHARE_BYTES = 1048576 + 2560 * 1600 * 4 * 2
var MEMCPY_SIG = [P, P, P, I]
fn open_share(path) then
  var fd = call(libc, "open", [I, S, I, I], [path, 66, 384])
  if fd < 0 then
    RuntimeError("Could not open shared memory.")
  end
  call(libc, "ftruncate", [I, I, I], [fd, SHARE_BYTES])
  share_mem = call(libc, "mmap", [P, P, I, I, I, I, I], [null, SHARE_BYTES, 3, 1, fd, 0])
  call(libc, "close", [I, I], [fd])
end
fn share_get(at) then
  return int_at(offset(share_mem, at))
end
fn share_set(at, v) then
  put_int(offset(share_mem, at), v)
end
fn event_slot(n) then
  return offset(share_mem, 4096 + (n - to_int(n / 1024) * 1024) * 64)
end
fn picture_slot(n) then
  return offset(share_mem, 1048576 + (n - to_int(n / 2) * 2) * SHARE_W * SHARE_H * 4)
end
fn next_event() then
  if not remote then
    return c_run(poll_f, POLL_SIG, [ev])
  end
  if share_seen >= share_get(16) then
    return 0
  end
  call(libc, "memcpy", MEMCPY_SIG, [ev, event_slot(share_seen), 56])
  share_seen = share_seen + 1
  return 1
end
var remote = false             # true inside a game that the editor shows
var tap = false                # true in the editor while the game gets the keyboard and mouse
var tap_x = 0.0
var tap_y = 0.0
var tap_scale = 1.0
fn send_event() then
  var n = share_get(16)
  var slot = event_slot(n)
  call(libc, "memcpy", MEMCPY_SIG, [slot, ev, 56])
  var kind = int_at(ev)
  if kind == 1024 or kind == 1025 or kind == 1026 then
    put_int(offset(slot, 20), to_int((int_at(ev_20) / UI_SCALE - tap_x) * tap_scale))
    put_int(offset(slot, 24), to_int((int_at(ev_24) / UI_SCALE - tap_y) * tap_scale))
  end
  share_set(16, n + 1)
end
var focused = true
var dropped = []               # files dropped onto the window

fn read_events() then
  dropped = []
  hits = []
  fresh = []
  typed = ""
  look_x = 0.0
  look_y = 0.0
  wheel = 0
  events = 0
  for i in range(0, 6) then
    clicked[i] = 0
    released[i] = 0
  end
  while next_event() then
    events = events + 1
    var kind = int_at(ev)
    if tap then
      if (kind >= 768 and kind <= 769) or (kind >= 1024 and kind <= 1027) then
        send_event()
      end
    end
    if kind == 1024 then
      mouse_x = int_at(ev_20) / UI_SCALE
      mouse_y = int_at(ev_24) / UI_SCALE
      look_x = look_x + int_at(ev_28)
      look_y = look_y + int_at(ev_32)
    elif kind == 768 or kind == 769 then
      var code = int_at(ev_20)
      if code > 1000000000 then
        code = code - 1073741824 + 128
      end
      if code > 0 and code < 512 then
        held[code] = kind == 768
        if kind == 768 then
          append_list(hits, code)
          if byte_at(ev, 13) == 0 then
            append_list(fresh, code)
          end
        end
      end
    elif kind == 771 then
      typed = typed + string_at(call(libc, "strdup", [P, P], [ev_text]))
    elif kind == 1025 or kind == 1026 then
      var n = byte_at(ev, 16)
      if n < 6 then
        button[n] = kind == 1025
        if kind == 1025 then
          clicked[n] = 1
          clicks = byte_at(ev, 18)
        else
          released[n] = 1
        end
        if n > 0 and n < 4 then            # so a mouse button can be asked for like a key
          held[500 + n] = button[n]
          if button[n] then
            append_list(fresh, 500 + n)
          end
        end
        mouse_x = int_at(ev_20) / UI_SCALE
        mouse_y = int_at(ev_24) / UI_SCALE
      end
    elif kind == 1027 then
      wheel = wheel + int_at(ev_20)
    elif kind == 4096 then
      var file = pointer_at(offset(ev, 8))
      append_list(dropped, string_at(call(libc, "strdup", [P, P], [file])))
    elif kind == 256 then
      quit = true
    elif kind == 512 then
      var what = byte_at(ev, 12)
      if what == 6 then
        read_window_size()
      elif what == 12 then
        focused = true
      elif what == 13 then             # the window lost the keyboard: let go of everything
        focused = false
        for i in range(0, 512) then
          held[i] = 0
        end
        for i in range(0, 6) then
          button[i] = 0
        end
      end
    end
  end
end
fn was_hit(list, name) then
  var k = key_number(name)
  for h in list then
    if h == k then
      return 1
    end
  end
  return 0
end
# Typing mode must be off while a game runs: otherwise some desktops keep held letters
# such as a, s and d for themselves to offer accents.
fn typing(on) then
  if on then
    call(sdl, "SDL_StartTextInput", [V], [])
  else
    call(sdl, "SDL_StopTextInput", [V], [])
  end
end
var grab_want = 0              # what the game asked for last
var grab_off = false           # a menu needs the mouse
fn free_mouse(yes) then
  if yes != grab_off then
    grab_off = yes
    grab_mouse(grab_want)
  end
end
fn grab_mouse(on) then
  grab_want = on
  on = 0 + (on and not grab_off)
  if remote then
    share_set(44, on)
    return 0
  end
  call(sdl, "SDL_SetRelativeMouseMode", [I, I], [on])
end
fn show_frame() then
  call(sdl, "SDL_GL_SwapWindow", [V, P], [window])
end
