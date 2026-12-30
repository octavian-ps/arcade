# Gamepads through SDL, and what several keys for one action need. Used by input.arc and game.arc.
# Every button has a number, like the keys: 512 to 526 the buttons, 540 to 549 sticks and triggers used as buttons.
import "./render.arc"

var PAD_NAMES = [["pad_a", 512, "A"], ["pad_b", 513, "B"], ["pad_x", 514, "X"], ["pad_y", 515, "Y"], ["pad_back", 516, "Back"], ["pad_guide", 517, "Guide"], ["pad_start", 518, "Start"],
  ["pad_l3", 519, "Left Stick Click"], ["pad_r3", 520, "Right Stick Click"], ["pad_lb", 521, "LB"], ["pad_rb", 522, "RB"], ["pad_up", 523, "Pad Up"], ["pad_down", 524, "Pad Down"], ["pad_left", 525, "Pad Left"], ["pad_right", 526, "Pad Right"],
  ["stick_left", 540, "Stick Left"], ["stick_right", 541, "Stick Right"], ["stick_up", 542, "Stick Up"], ["stick_down", 543, "Stick Down"],
  ["look_left", 544, "Right Stick Left"], ["look_right", 545, "Right Stick Right"], ["look_up", 546, "Right Stick Up"], ["look_down", 547, "Right Stick Down"], ["pad_lt", 548, "LT"], ["pad_rt", 549, "RT"]]
var PAD_TITLES = []
for p in PAD_NAMES then
  append_list(PAD_TITLES, p[2])
end
# The keys these buttons press as well, so every game that knows the usual keys can be played with a gamepad
var PAD_KEYS = [[512, 32], [512, 13], [513, 352], [514, 101], [515, 102], [516, 9], [518, 112], [519, 353], [521, 353], [522, 114], [523, 210], [524, 209], [525, 208], [526, 207],
  [540, 97], [541, 100], [542, 119], [543, 115], [548, 503], [549, 501]]
var PAD_ON = false                 # set by apply_project in a game, and by the editor while it waits for a button
var PAD_PLAYS = 1
var PAD_DEAD = 0.18
var PAD_LOOK = 900.0
var PAD_FLIP = 0
var PAD_SHAKES = 1.0
var pads = []                      # open gamepads: [handle, number SDL gave it]
var pad_seen = -1                  # how many devices there were when it was last looked
var pad_look_at = -1.0             # when it was last looked for new ones
var pad_started = false
var pad_held = []                  # like held in input.arc
for i in range(0, 560) then
  append_list(pad_held, 0)
end
var pad_down = []                  # the numbers that are 1 in it
var pad_axis = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]      # left x, left y, right x, right y (up is 1), left and right trigger (0 to 1)
var pad_last = false               # the player used the gamepad last, not the keyboard
var KEY_MORE = false               # keys have to be looked up the long way: a gamepad, or several keys for one action
var KEY_SWAPS = []                 # [key, [keys that count instead]], made by the player
var many_keys = false              # an action has more than one key
var keys_waiting = false           # a menu waits for a key: Esc does not end the game
var PAD_P = [I, P, I]

fn find_pads() then
  if not pad_started then
    pad_started = true
    call(sdl, "SDL_SetHint", [I, S, S], ["SDL_JOYSTICK_ALLOW_BACKGROUND_EVENTS", "1"])      # a game inside the editor has no window of its own
    call(sdl, "SDL_InitSubSystem", [I, I], [8192])
  end
  call(sdl, "SDL_JoystickUpdate", [V], [])
  var n = call(sdl, "SDL_NumJoysticks", [I], [])
  if n == pad_seen then
    return 0
  end
  pad_seen = n
  for i in range(0, n) then
    if call(sdl, "SDL_IsGameController", [I, I], [i]) == 1 then
      var id = call(sdl, "SDL_JoystickGetDeviceInstanceID", [I, I], [i])
      var known = false
      for p in pads then
        known = known or p[1] == id
      end
      if not known then
        var h = call(sdl, "SDL_GameControllerOpen", [P, I], [i])
        if h != null then
          append_list(pads, [h, id])
        end
      end
    end
  end
  key_paths()
end
fn key_paths() then
  KEY_MORE = len_of(pads) > 0 or len_of(KEY_SWAPS) > 0 or many_keys
end
# Reads all gamepads once per picture. Several count as one.
# shortcut: every gamepad steers the same player, give axis() and key() a number when a game for two on one screen needs it
fn read_pads() then
  if perf_counter() - pad_look_at > 1.0 or pad_look_at > perf_counter() then
    pad_look_at = perf_counter()
    find_pads()
  end
  if len_of(pads) == 0 then
    return 0
  end
  call(sdl, "SDL_GameControllerUpdate", [V], [])
  var left = []
  for p in pads then
    if call(sdl, "SDL_GameControllerGetAttached", [I, P], [p[0]]) == 1 then
      append_list(left, p)
    else
      call(sdl, "SDL_GameControllerClose", [V, P], [p[0]])
      pad_seen = -1
    end
  end
  if len_of(left) != len_of(pads) then
    pads = left
    key_paths()
  end
  var raw = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
  var now = []
  for p in pads then
    for i in range(0, 6) then
      var v = call(sdl, "SDL_GameControllerGetAxis", PAD_P, [p[0], i]) / 32767.0
      if abs(v) > abs(raw[i]) then
        raw[i] = v
      end
    end
    for i in range(0, 15) then
      if call(sdl, "SDL_GameControllerGetButton", PAD_P, [p[0], i]) == 1 then
        append_list(now, 512 + i)
      end
    end
  end
  var mine = focused
  if remote then                   # the editor tells who has the keyboard, the gamepad goes with it
    mine = share_get(56) == 1
  end
  if not mine then
    now = []
    raw = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
  end
  var a = pad_stick(raw[0], raw[1])
  var b = pad_stick(raw[2], raw[3])
  pad_axis = [a[0], a[1], b[0], b[1], pad_trigger(raw[4]), pad_trigger(raw[5])]
  for w in [[540, 0 - a[0]], [541, a[0]], [542, a[1]], [543, 0 - a[1]], [544, 0 - b[0]], [545, b[0]], [546, b[1]], [547, 0 - b[1]], [548, pad_axis[4]], [549, pad_axis[5]]] then
    if w[1] > 0.5 - 0.1 * pad_held[w[0]] then
      append_list(now, w[0])
    end
  end
  if PAD_PLAYS then
    var more = []
    for k in PAD_KEYS then
      if contains(now, k[0]) and not contains(more, k[1]) then
        append_list(more, k[1])
      end
    end
    for k in more then
      append_list(now, k)
    end
  end
  for k in now then
    if pad_held[k] == 0 then
      append_list(fresh, k)
    end
  end
  for k in pad_down then
    pad_held[k] = 0
  end
  for k in now then
    pad_held[k] = 1
  end
  pad_down = now
  if len_of(now) > 0 or abs(a[0]) + abs(a[1]) + abs(b[0]) + abs(b[1]) > 0.3 then
    pad_last = true
  end
end
# Nothing happens near the middle, and from its edge on it begins at 0. Never longer than 1 in any direction.
fn pad_stick(x, y) then
  var long = (x * x + y * y) ^ 0.5
  if long <= PAD_DEAD then
    return [0.0, 0.0]
  end
  var k = clamp((long - PAD_DEAD) / (1.001 - PAD_DEAD), 0, 1) / long
  return [x * k, 0 - y * k]
end
fn pad_trigger(v) then
  if v < 0.1 then
    return 0.0
  end
  return clamp((v - 0.1) / 0.9, 0, 1)
end
fn close_pads() then               # lets go of every button
  for k in pad_down then
    pad_held[k] = 0
  end
  pad_down = []
  pad_axis = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
end

# ---- for scripts ----
fn gamepad() then                  # is one connected?
  return len_of(pads) > 0
end
# "move_x" (right is 1), "move_y" (forwards is 1): the walking keys or the left stick. "look_x", "look_y" (up is 1): the right stick.
# "left_trigger", "right_trigger": 0 to 1.
fn axis(name) then
  var i = index_in(["move_x", "move_y", "look_x", "look_y", "left_trigger", "right_trigger"], name)
  if i < 0 then
    RuntimeError("Unknown axis: " + name + ". There are move_x, move_y, look_x, look_y, left_trigger and right_trigger.")
  end
  if i == 0 and pad_axis[0] == 0 and pad_axis[1] == 0 then
    return key("d") - key("a")
  elif i == 1 and pad_axis[0] == 0 and pad_axis[1] == 0 then
    return key("w") - key("s")
  end
  return pad_axis[i]
end
fn rumble(strong, secs) then       # strong: 0 to 1
  var n = to_int(clamp(strong * PAD_SHAKES, 0, 1) * 65535)
  for p in pads then
    call(sdl, "SDL_GameControllerRumble", [I, P, I, I, I], [p[0], n, n, to_int(clamp(secs, 0, 60) * 1000)])
  end
end

# ---- several keys for one name ----
fn codes_of(name) then             # the numbers of all keys that count for this name
  for a in ACTIONS then
    if a[0] == name then
      return a[2]
    end
  end
  var k = key_number(name)
  for s in KEY_SWAPS then
    if s[0] == k then
      return s[1]
    end
  end
  return [k]
end
fn any_key(name, hit) then         # is one of them held, or was one just pressed? 1 or 0
  var codes = codes_of(name)
  var own = false                  # it has a button of its own, so the usual one does not count any more
  for k in codes then
    own = own or k >= 512
  end
  for k in codes then
    var counts = held[k] or (pad_held[k] and (k >= 512 or not own))
    if hit then
      if contains(fresh, k) and (counts or not pad_held[k]) then
        return 1
      end
    elif counts then
      return 1
    end
  end
  return 0
end
fn bind_word(number) then          # like key_word, also for keys without a name
  var w = key_word(number)
  if w == "" and number > 0 and number < 512 then
    return "key" + to_string(number)
  end
  return w
end
fn pretty_name(s) then             # open_door -> Open door
  if len_of(s) > 0 then
    if char_at(s, 0) > 96 and char_at(s, 0) < 123 then
      s = char_to_string(char_at(s, 0) - 32) + cut(s, 1, len_of(s))
    end
  end
  return join(split_string(s, "_"), " ")
end
fn pretty_key(number) then         # what a player reads
  for p in PAD_NAMES then
    if p[1] == number then
      return p[2]
    end
  end
  for p in [[501, "Left Mouse Button"], [502, "Middle Mouse Button"], [503, "Right Mouse Button"], [27, "Esc"], [228, "Ä"], [246, "Ö"], [252, "Ü"], [223, "ß"], [59, ";"], [61, "="], [352, "Ctrl"], [480, "Right Ctrl"]] then
    if p[0] == number then
      return p[1]
    end
  end
  var w = bind_word(number)
  if len_of(w) == 0 then
    return "-"
  end
  return pretty_name(w)
end
fn is_pad_code(k) then
  return k >= 512
end
fn pads_for(number) then           # the buttons that press this key as well
  var out = []
  if PAD_PLAYS then
    for p in PAD_KEYS then
      if p[1] == number then
        append_list(out, p[0])
      end
    end
  end
  return out
end
# What the player has to press for an action or key, in words, for the device used last: "Space", or "A" on a gamepad.
fn binding_of(name) then
  return binding_on(name, pad_last and len_of(pads) > 0)
end
fn binding_on(name, on_pad) then
  var codes = codes_of(name)
  for k in codes then
    if is_pad_code(k) == on_pad then
      return pretty_key(k)
    end
  end
  if on_pad then
    for k in codes then
      if len_of(pads_for(k)) > 0 then
        return pretty_key(pads_for(k)[0])
      end
    end
  end
  if len_of(codes) == 0 then
    return "-"
  end
  return pretty_key(codes[0])
end
fn key_words(words) then           # "Press {jump}" -> "Press Space"
  words = tr(words)
  if find_in(words, "{") < 0 then
    return words
  end
  var out = ""
  for part in split_string(words, "{") then
    var p = split_string(part, "}")
    if len_of(p) == 2 then
      var known = is_key(p[0])
      for a in ACTIONS then
        known = known or a[0] == p[0]
      end
      if known then
        out = out + binding_of(p[0]) + p[1]
      else
        out = out + "{" + part
      end
    elif out == "" and part == split_string(words, "{")[0] then
      out = part
    else
      out = out + "{" + part
    end
  end
  return out
end
# Gives an action or a key of the player another key or button. A new key replaces the keys, a new button the buttons.
fn rebind(name, new) then
  var k = new
  if typeof(new) == "string" then
    if not is_key(new) then
      return false
    end
    k = key_number(new)
  end
  if bind_word(k) == "" then
    return false
  end
  var codes = [k]
  for o in codes_of(name) then
    if is_pad_code(o) != is_pad_code(k) then
      append_list(codes, o)
    elif not is_pad_code(k) then
      for p in pads_for(o) then    # the gamepad goes on as before
        if not contains(codes, p) then
          append_list(codes, p)
        end
      end
    end
  end
  put_binding(name, codes)
  var own = []
  for one in split_string(own_keys, ";") then
    if one != "" and split_string(one, "=")[0] != name then
      append_list(own, one)
    end
  end
  var words = []
  for c in codes then
    append_list(words, bind_word(c))
  end
  append_list(own, name + "=" + join(words, " "))
  own_keys = join(own, ";")
  save_text("own keys", own_keys)
  return true
end
fn put_binding(name, codes) then
  many_keys = many_keys or len_of(codes) > 1
  for a in ACTIONS then
    if a[0] == name then
      a[1] = codes[0]
      a[2] = codes
      key_paths()
      return 0
    end
  end
  if is_key(name) then
    var left = []
    for s in KEY_SWAPS then
      if s[0] != key_number(name) then
        append_list(left, s)
      end
    end
    append_list(left, [key_number(name), codes])
    KEY_SWAPS = left
  end
  key_paths()
end
var own_keys = null                # what this player has chosen, null = not read yet
fn read_own_keys() then
  if own_keys == null then
    own_keys = load_text("own keys", "")
  end
  KEY_SWAPS = []
  for one in split_string(own_keys, ";") then
    var p = split_string(one, "=")
    if len_of(p) == 2 then
      var codes = codes_from(p[1])
      if len_of(codes) > 0 then
        put_binding(p[0], codes)
      end
    end
  end
  key_paths()
end
fn forget_keys() then              # back to what the game came with
  own_keys = ""
  save_text("own keys", "")
  read_actions(setting("actions"))
  read_own_keys()
end
fn codes_from(words) then          # "space pad_a" -> [32, 512]
  var out = []
  for w in split_string(words, " ") then
    if w != "" then
      if is_key(w) then
        append_list(out, key_number(w))
      end
    end
  end
  return out
end
