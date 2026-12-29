# Sound through OpenAL: simple tones made on the spot, and .wav files.
import "./clib.arc"

var sound_on = false
var BYTES = []
for i in range(0, 256) then
  append_list(BYTES, char_to_string(i))
end
var RATE = 16000
var sounds = []             # [name, source, buffer, traits]
# How a file is used, from its own settings: [volume, pitch, how much the pitch varies, group, echo, reach]
var PLAIN_TRAITS = [1.0, 1.0, 0.0, "auto", 1, 1.0]
var SOUND_ON = 1                # these come from the project settings
var VOL_SOUNDS = 1.0
var VOL_MUSIC = 1.0
var VOL_ALL = 1.0
var REACH_TIMES = 1.0
var VOICES_MAX = 28
var ECHO_ON = 1
var VOL_PLACES = 1.0
var VOL_BEEPS = 1.0
var PITCH_ALL = 1.0
var VARY_ALL = 0.0
var SOUND_SLOW = 0
var SOUND_NEAR = 0.06
var SOUND_WALLS = 1.0
var SOUND_FADE = 0.0
var ECHO_BRIGHT = 0.89
var fade_volume = 1.0           # rises at the start of a scene, see Sound Fades In
var slowed = 1.0                # how slow the game runs, when sounds follow it
var muted = false               # the key M
var loud_now = 1.0              # what a script or menu set last
fn apply_sound() then
  SOUND_ON = setting("sound_play")
  VOL_SOUNDS = setting("volume_sounds")
  VOL_MUSIC = setting("volume_music")
  VOL_ALL = setting("volume_all") * SOUND_ON
  REACH_TIMES = setting("reach_times")
  VOICES_MAX = setting("voices_max")
  ECHO_ON = setting("echo_on")
  VOL_PLACES = setting("volume_places")
  VOL_BEEPS = setting("volume_beeps")
  PITCH_ALL = setting("sound_pitch")
  VARY_ALL = setting("sound_vary")
  SOUND_SLOW = setting("sound_slow")
  SOUND_NEAR = setting("sound_near")
  SOUND_WALLS = setting("sound_walls")
  SOUND_FADE = setting("sound_fade")
  ECHO_BRIGHT = setting("echo_bright")
  if sound_on then
    call(al, "alDistanceModel", [V, I], [[53252, 53250][setting("sound_fall") == "natural"]])
  end
  master_volume(loud_now)
  for v in voices then
    if not v.free then
      voice_volume(v, v.loud)
    end
  end
  retune()
end
fn retune() then                 # the pitch of everything that plays right now
  for v in voices then
    if not v.free then
      voice_pitch(v, v.asked)
    end
  end
end
fn sound_traits(path) then
  var f = mark_name(path)
  return [mark_number(f, "volume", 1.0), mark_number(f, "pitch", 1.0), mark_number(f, "vary", 0.0), mark_of(f, "group", "auto"), mark_of(f, "echo", "true") == "true", mark_number(f, "reach", 1.0)]
end
fn group_volume(traits, music) then
  if traits[3] == "music" or (traits[3] == "auto" and music) then
    return VOL_MUSIC
  end
  return VOL_SOUNDS
end
fn pitch_of(traits) then
  return clamp(traits[1] * (1 + (randint(2000) / 1000.0 - 1) * (traits[2] + VARY_ALL)), 0.1, 4)
end
# The settings of a file changed: it is read again the next time.
fn forget_sound(path) then
  var left = []
  for s in sounds then
    if s[0] == path then
      call(al, "alSourceStop", [V, I], [s[1]])
    else
      append_list(left, s)
    end
  end
  sounds = left
end

fn open_sound() then
  var dev = call(al, "alcOpenDevice", [P, P], [null])
  if dev == null then
    print("No sound device found, the game stays silent.")
    return 0
  end
  var ctx = call(al, "alcCreateContext", [P, P, P], [dev, null])
  call(al, "alcMakeContextCurrent", [I, P], [ctx])
  call(al, "alDistanceModel", [V, I], [53252])            # silent at the end of its reach
  sound_on = true
end
fn sound_source(name, format, data, bytes, rate, data_type) then
  var id = alloc(4)
  call(al, "alGenBuffers", [V, I, P], [1, id])
  var buf = int_at(id)
  call(al, "alBufferData", [V, I, I, data_type, I, I], [buf, format, data, bytes, rate])
  call(al, "alGenSources", [V, I, P], [1, id])
  var src = int_at(id)
  call(al, "alSourcei", [V, I, I, I], [src, 4105, buf])
  call(al, "alSourcei", [V, I, I, I], [src, 514, 1])       # belongs to the ears, not to a place
  append_list(sounds, [name, src, buf, PLAIN_TRAITS])
  return src
end
fn sound_named(name) then
  for s in sounds then
    if s[0] == name then
      return s[1]
    end
  end
  return 0
end
fn start_sound(src, loud) then
  var traits = PLAIN_TRAITS
  for s in sounds then
    if s[1] == src then
      traits = s[3]
    end
  end
  call(al, "alSourcef", [V, I, I, F], [src, 4106, loud * traits[0] * group_volume(traits, false)])
  call(al, "alSourcef", [V, I, I, F], [src, 4099, clamp(pitch_of(traits) * PITCH_ALL * slowed, 0.1, 4)])
  call(al, "alSourcePlay", [V, I], [src])
end

# A beep that slides from one pitch (in hertz) to another.
fn tone(from, to, secs, loud) then
  if not sound_on then
    return 0
  end
  var name = to_string(from) + "/" + to_string(to) + "/" + to_string(secs)
  var src = sound_named(name)
  if src == 0 then
    var n = to_int(RATE * secs)
    var pcm = string_buffer()
    var turn = 0.0
    for i in range(0, n) then
      var part = i / (n + 0.0)
      turn = turn + (from + (to - from) * part) / RATE
      var wave = turn - to_int(turn)
      wave = abs(wave * 4 - 2) - 1                      # a triangle: softer than a square, richer than a sine
      var v = to_int(wave * (1 - part) * clamp(i / 60.0, 0, 1) * 20000)
      if v < 0 then
        v = v + 65536
      end
      var hi = to_int(v / 256)
      append_char(pcm, BYTES[v - hi * 256])
      append_char(pcm, BYTES[hi])
    end
    src = sound_source(name, 4353, string_finish(pcm), n * 2, RATE, S)
  end
  start_sound(src, loud * VOL_BEEPS)
end

# Rushing noise that gets darker: explosions, shots, steps.
fn hiss(name, secs, dark, loud) then
  if not sound_on then
    return 0
  end
  var src = sound_named(name)
  if src == 0 then
    var n = to_int(RATE * secs)
    var pcm = string_buffer()
    var v = 0.0
    for i in range(0, n) then
      var part = i / (n + 0.0)
      v = v + (randint(40000) - 20000 - v) * clamp(dark * (1 - part), 0.01, 1)
      var w = to_int(v * (1 - part) * (1 - part) * clamp(1.2 / (dark + 0.35), 1, 3))
      if w > 32000 then
        w = 32000
      elif w < -32000 then
        w = -32000
      end
      if w < 0 then
        w = w + 65536
      end
      var hi = to_int(w / 256)
      append_char(pcm, BYTES[w - hi * 256])
      append_char(pcm, BYTES[hi])
    end
    src = sound_source(name, 4353, string_finish(pcm), n * 2, RATE, S)
  end
  start_sound(src, loud * VOL_BEEPS)
end
# The built-in sounds.
fn effect(name) then
  if name == "coin" then
    tone(900, 1500, 0.16, 0.4)
  elif name == "jump" then
    tone(260, 540, 0.16, 0.35)
  elif name == "hurt" then
    tone(300, 80, 0.3, 0.6)
  elif name == "shot" then
    hiss("shot", 0.18, 0.7, 0.5)
  elif name == "boom" then
    hiss("boom", 0.9, 0.22, 1.0)
  elif name == "click" then
    tone(700, 650, 0.04, 0.3)
  elif name == "win" then
    tone(400, 1200, 0.8, 0.6)
  elif name == "lose" then
    tone(320, 60, 0.9, 0.6)
  elif name == "laser" then
    tone(1400, 220, 0.14, 0.3)
  elif name == "power" then
    tone(220, 880, 0.4, 0.5)
  elif name == "step" then
    hiss("step", 0.07, 0.3, 0.25)
  elif name == "door" then
    tone(120, 300, 0.5, 0.5)
  else
    print("There is no built-in sound called " + name)
  end
end
fn play_wav(path, loud) then
  if sound_on then
    var src = load_wav(path)
    if src != 0 then
      start_sound(src, loud)
    end
  end
end
# Cuts the ends off and fades them. Gives where it starts now and how many bytes are left.
fn cut_sound(path, data, bytes, rate, frame, bits) then
  var f = mark_name(path)
  frame = to_int(frame)
  var from = to_int(clamp(mark_number(f, "start", 0.0), 0, 100000) * rate) * frame
  var to = bytes - to_int(clamp(mark_number(f, "end", 0.0), 0, 100000) * rate) * frame
  if to - from < frame * 32 then           # nothing would be left
    from = 0
    to = bytes
  end
  data = offset(data, from)
  bytes = to - from
  if bits == 16 then                       # shortcut: 8 bit files do not fade, convert them to 16 bit for that
    var step = 4 / frame                   # two short numbers at once: both ears, or two moments
    for way in [0, 1] then
      var n = clamp(to_int(clamp(mark_number(f, ["fade_in", "fade_out"][way], 0.0), 0, 3) * rate / step), 0, to_int(bytes / 4))
      for i in range(0, n) then
        var at = offset(data, i * 4)
        if way then
          at = offset(data, bytes - 4 - i * 4)
        end
        var v = int_at(at)
        var high = floor(v / 65536.0)
        var low = v - high * 65536
        if low > 32767 then
          low = low - 65536
        end
        var k = i / (n + 0.0)
        low = to_int(low * k)
        if low < 0 then
          low = low + 65536
        end
        put_int(at, to_int(high * k) * 65536 + low)
      end
    end
  end
  return [data, bytes]
end
var bad_sounds = []              # files that cannot be played: said once, silent from then on
fn bad_sound(path, why) then
  append_list(bad_sounds, path)
  print(why + ": " + path)
  return 0
end
fn load_wav(path) then             # 0 when the file cannot be played
  var src = sound_named(path)
  if src == 0 then
    if contains(bad_sounds, path) then
      return 0
    end
    var spec = alloc(64)
    var data = alloc(8)
    var bytes = alloc(8)
    var file = call(sdl, "SDL_RWFromFile", [P, S, S], [path, "rb"])
    if file == null then
      return bad_sound(path, "Sound file not found")
    end
    if call(sdl, "SDL_LoadWAV_RW", [P, P, I, P, P, P], [file, 1, spec, data, bytes]) == null then
      return bad_sound(path, "Not a readable .wav file")
    end
    var info = int_at(offset(spec, 4))                  # 2 bytes sample format, then the channel count
    var bits = info - to_int(info / 256) * 256
    var channels = to_int(info / 65536) - to_int(info / 16777216) * 256
    if (bits != 8 and bits != 16) or channels > 2 then
      return bad_sound(path, "Only 8 or 16 bit .wav files work")
    end
    var part = cut_sound(path, pointer_at(data), int_at(bytes), int_at(spec), channels * bits / 8, bits)
    src = sound_source(path, 4352 + (bits == 16) + (channels - 1) * 2, part[0], part[1], int_at(spec), P)
    sounds[len_of(sounds) - 1][3] = sound_traits(path)
  end
  return src
end

# ---- sounds with a place in the world. Each one takes a voice: 28 can be heard at the same time ----
class Voice
  var src = 0
  var loop = 0
  var loud = 1.0
  var x = 0.0
  var y = 0.0
  var z = 0.0
  var reach = 20.0
  var flat = 0                     # 1 = everywhere the same, for music
  var wall = 1.0                   # below 1 it sounds as if behind something
  var free = 1
  var filter = 0
  var traits = null
  var asked = 1.0                  # what a script asked for with voice_pitch
  var tune = 1.0                   # the pitch from the settings of its file
end
var voices = []
var echo_slot = 0
var echo_effect = 0
var AL_II = [V, I, I, I]
var AL_IF = [V, I, I, F]
fn take_voice(path, loop, loud) then
  if not sound_on then
    return null
  end
  if load_wav(path) == 0 then
    return null
  end
  var buf = 0
  var traits = PLAIN_TRAITS
  for s in sounds then
    if s[0] == path then
      buf = s[2]
      traits = s[3]
    end
  end
  var v = null
  for o in voices then
    if v == null then
      if o.free then
        v = o
      elif not o.loop then
        call(al, "alGetSourcei", [V, I, I, P], [o.src, 4112, al_box])
        if int_at(al_box) != 4114 then
          v = o
        end
      end
    end
  end
  if v == null then
    if len_of(voices) >= VOICES_MAX then
      return null
    end
    v = Voice()
    call(al, "alGenSources", [V, I, P], [1, al_box])
    v.src = int_at(al_box)
    call(al, "alGenFilters", [V, I, P], [1, al_box])
    v.filter = int_at(al_box)
    call(al, "alFilteri", AL_II, [v.filter, 32769, 1])       # lets low tones through
    append_list(voices, v)
  end
  v.free = 0
  v.loop = loop
  v.traits = traits
  v.tune = pitch_of(traits)
  v.flat = 0
  v.loud = loud
  v.wall = 1.0
  call(al, "alSourceStop", [V, I], [v.src])
  call(al, "alSourcei", AL_II, [v.src, 4105, buf])
  call(al, "alSourcei", AL_II, [v.src, 4103, loop])
  voice_volume(v, loud)
  voice_pitch(v, 1.0)
  call(al, "alSourcei", AL_II, [v.src, 131077, 0])
  call(al, "alSource3i", [V, I, I, I, I, I], [v.src, 131078, echo_slot * traits[4], 0, 0])
  return v
end
var al_box = alloc(24)
# Starts a sound at a place. It is loud there and gone after "reach" metres. Gives its voice.
fn wav_at(path, x, y, z, loud, reach, loop) then
  var v = take_voice(path, loop, loud)
  if v == null then
    return null
  end
  reach = reach * REACH_TIMES * v.traits[5]
  v.reach = reach
  call(al, "alSourcei", AL_II, [v.src, 514, 0])
  call(al, "alSourcef", AL_IF, [v.src, 4128, clamp(reach * SOUND_NEAR, 0.3, 50 * SOUND_NEAR)])
  call(al, "alSourcef", AL_IF, [v.src, 4131, reach])
  voice_place(v, x, y, z)
  call(al, "alSourcePlay", [V, I], [v.src])
  return v
end
fn wav_flat(path, loud, loop) then       # the same everywhere: music, wind, a heartbeat
  var v = take_voice(path, loop, loud)
  if v == null then
    return null
  end
  v.flat = 1
  voice_volume(v, loud)
  call(al, "alSourcei", AL_II, [v.src, 514, 1])
  call(al, "alSource3f", [V, I, I, F, F, F], [v.src, 4100, 0, 0, 0])
  call(al, "alSourcePlay", [V, I], [v.src])
  return v
end
fn voice_place(v, x, y, z) then
  if v != null then
    v.x = x
    v.y = y
    v.z = z
    call(al, "alSource3f", [V, I, I, F, F, F], [v.src, 4100, x, y, z])
  end
end
fn voice_volume(v, loud) then
  if v != null then
    v.loud = loud
    call(al, "alSourcef", AL_IF, [v.src, 4106, loud * v.wall * v.traits[0] * group_volume(v.traits, v.flat and v.loop) * [VOL_PLACES, 1.0][v.flat]])
  end
end
fn voice_pitch(v, pitch) then            # 1 = as recorded, 2 = an octave higher
  if v != null then
    v.asked = pitch
    call(al, "alSourcef", AL_IF, [v.src, 4099, clamp(pitch * v.tune * PITCH_ALL * slowed, 0.1, 4)])
  end
end
fn voice_wall(v, open) then              # 1 = nothing in between, 0.3 = behind a thick wall
  if v != null then
    open = clamp(1 - (1 - open) * SOUND_WALLS, 0.02, 1)
    if abs(open - v.wall) > 0.01 then
      v.wall = open
      call(al, "alFilterf", AL_IF, [v.filter, 1, 1])
      call(al, "alFilterf", AL_IF, [v.filter, 2, open * open])
      call(al, "alSourcei", AL_II, [v.src, 131077, v.filter])
      voice_volume(v, v.loud)
    end
  end
end
fn voice_stop(v) then
  if v != null then
    call(al, "alSourceStop", [V, I], [v.src])
    v.free = 1
    v.loop = 0
  end
end
fn stop_voices() then
  for v in voices then
    voice_stop(v)
  end
end
# Where the ears are: the camera. m: its directions, from axes()
fn ears_at(x, y, z, m) then
  if sound_on then
    call(al, "alListener3f", [V, I, F, F, F], [4100, x, y, z])
    if len_of(voices) > 0 then
      for i in [0, 1, 2] then
        call(libc, "wmemset", [P, P, I, I], [offset(al_box, i * 4), float_bits(0 - m[2][i]), 1])
        call(libc, "wmemset", [P, P, I, I], [offset(al_box, 12 + i * 4), float_bits(m[1][i]), 1])
      end
      call(al, "alListenerfv", [V, I, P], [4111, al_box])
    end
  end
end
# The whole number whose bits are this fraction (between -2 and 2) the way C stores it.
fn float_bits(v) then
  if abs(v) < 0.0001 then
    return 0
  end
  var a = abs(v)
  var e = 127
  while a < 1 then
    a = a * 2
    e = e - 1
  end
  while a >= 2 then
    a = a / 2.0
    e = e + 1
  end
  var n = e * 8388608 + to_int((a - 1) * 8388608)
  if v < 0 then
    return n - 2147483648
  end
  return n
end
fn master_volume(loud) then
  loud_now = loud
  if sound_on then
    call(al, "alListenerf", [V, I, F], [4106, loud * VOL_ALL * fade_volume * (not muted)])
  end
end
# How much every placed sound echoes, and for how many seconds. 0 = outdoors.
fn echo(strength, secs) then
  if not sound_on or not ECHO_ON then
    return 0
  end
  if echo_slot == 0 then
    call(al, "alGenEffects", [V, I, P], [1, al_box])
    echo_effect = int_at(al_box)
    call(al, "alEffecti", AL_II, [echo_effect, 32769, 1])
    call(al, "alGenAuxiliaryEffectSlots", [V, I, P], [1, al_box])
    echo_slot = int_at(al_box)
  end
  call(al, "alEffectf", AL_IF, [echo_effect, 5, clamp(secs, 0.1, 20)])
  call(al, "alEffectf", AL_IF, [echo_effect, 3, clamp(strength, 0, 1)])
  call(al, "alEffectf", AL_IF, [echo_effect, 4, ECHO_BRIGHT])
  call(al, "alAuxiliaryEffectSloti", AL_II, [echo_slot, 1, echo_effect])
end
