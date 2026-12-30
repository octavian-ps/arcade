# The Audio Mixer: groups with a volume, a pitch, a filter and an echo of their own, moods that blend, and one group that makes way for another.
# Everything is kept in mixer.txt of the project. Without that file, and in its usual state, nothing here changes any sound.
import "./clib.arc"

class MixGroup
  var name = ""
  var under = "Master"             # the group it belongs to
  var vals = [0.0, 1.0, 0.0, 1.0]  # volume in decibels, pitch, muffled 0 to 1, echo 0 to 1
  var mute = 0
  var duck_by = ""                 # it gets quieter while this group is heard
  var duck_db = -12.0
  var duck_in = 0.15               # seconds
  var duck_out = 0.8
  # worked out while the game runs
  var solo = 0
  var now = [0.0, 1.0, 0.0, 1.0]   # between two moods
  var own = 1.0                    # what a script asked for with mixer_volume
  var own_goal = 1.0
  var own_pace = 0.0
  var duck = 1.0                   # 1 = not ducked
  var out = 1.0                    # the numbers its sounds get, with all groups above it
  var tune = 1.0
  var open = 1.0                   # high tones that come through
  var wet = 1.0
  var is_music = 0
  var level = 0.0
end
class MixMood
  var name = ""
  var rows = []                    # [group, values]: what differs from Normal
end
var MIX_FIRST = ["Master", "Music", "Effects", "Voices", "Ambience"]      # these are always there
var MIX_QUIET = -60.0              # decibels that count as silence
var MIX_LOUD = 12.0
var mix_groups = []
var mix_moods = []                 # Normal is not in here
var mix_mood = "Normal"
var mix_from = []                  # the values when the blend began
var mix_part = 1.0                 # how far the blend is
var mix_secs = 0.0
var mix_busy = false               # something has to be worked out in every picture
var mix_ducks = false
var mix_meters = false
var mix_for = ""                   # the project whose mixer.txt was read

fn mix_group(name) then
  for g in mix_groups then
    if g.name == name then
      return g
    end
  end
  return null
end
fn mix_mood_named(name) then
  for m in mix_moods then
    if m.name == name then
      return m
    end
  end
  return null
end
fn new_group(name, under) then
  var g = MixGroup()
  g.name = name
  g.under = under
  append_list(mix_groups, g)
  return g
end
fn mix_usual() then
  mix_groups = []
  mix_moods = []
  for name in MIX_FIRST then
    new_group(name, ["Master", ""][name == "Master"])
  end
  var m = MixMood()                # two moods to begin with
  m.name = "Paused"
  m.rows = [["Music", [-10.0, 1.0, 0.6, 1.0]], ["Effects", [MIX_QUIET, 1.0, 0.0, 1.0]], ["Ambience", [-20.0, 1.0, 0.6, 1.0]]]
  append_list(mix_moods, m)
  m = MixMood()
  m.name = "Underwater"
  m.rows = [["Master", [-3.0, 0.92, 0.92, 1.0]]]
  append_list(mix_moods, m)
end
fn mix_gain(db) then               # decibels to a factor: 0 is 1, -6 is about half
  if db <= MIX_QUIET then
    return 0.0
  end
  return 10 ^ (db / 20.0)
end
fn mix_clean(v) then
  return [clamp(v[0], MIX_QUIET, MIX_LOUD), clamp(v[1], 0.25, 4), clamp(v[2], 0, 1), clamp(v[3], 0, 1)]
end
fn mix_goal(g) then                # its values in the mood that is on
  var m = mix_mood_named(mix_mood)
  if m != null then
    for r in m.rows then
      if r[0] == g.name then
        return r[1]
      end
    end
  end
  return g.vals
end

# ---- the file ----
fn mix_words(v) then
  return num(round_to(v[0], 0.01)) + "\t" + num(round_to(v[1], 0.001)) + "\t" + num(round_to(v[2], 0.001)) + "\t" + num(round_to(v[3], 0.001))
end
fn mix_text() then
  var s = "arcade mixer 1\n"
  for g in mix_groups then
    s = s + "group\t" + g.name + "\t" + g.under + "\t" + mix_words(g.vals) + "\t" + to_string(to_int(g.mute)) + "\t" + g.duck_by + "\t" + num(g.duck_db) + "\t" + num(g.duck_in) + "\t" + num(g.duck_out) + "\n"
  end
  for m in mix_moods then
    s = s + "snapshot\t" + m.name + "\n"
    for r in m.rows then
      s = s + "set\t" + r[0] + "\t" + mix_words(r[1]) + "\n"
    end
  end
  return s
end
fn mix_read(text) then
  mix_usual()
  var rows = split_string(text, "\n")
  if rows[0] == "arcade mixer 1" then
    mix_moods = []
    var mood = null
    for l in rows then
      var p = split_string(l, "\t")
      if p[0] == "group" and len_of(p) >= 12 then
        var g = mix_group(p[1])
        if g == null and p[1] != "" then
          g = new_group(p[1], "Master")
        end
        if g != null then
          g.under = p[2]
          g.vals = mix_clean([to_float(p[3]), to_float(p[4]), to_float(p[5]), to_float(p[6])])
          g.mute = p[7] == "1"
          g.duck_by = p[8]
          g.duck_db = clamp(to_float(p[9]), MIX_QUIET, 0)
          g.duck_in = clamp(to_float(p[10]), 0, 20)
          g.duck_out = clamp(to_float(p[11]), 0, 20)
        end
      elif p[0] == "snapshot" and len_of(p) > 1 then
        mood = MixMood()
        mood.name = p[1]
        append_list(mix_moods, mood)
      elif p[0] == "set" and len_of(p) >= 6 and mood != null then
        append_list(mood.rows, [p[1], mix_clean([to_float(p[2]), to_float(p[3]), to_float(p[4]), to_float(p[5])])])
      end
    end
  end
  mix_group("Master").under = ""
  for g in mix_groups then           # every group has to end at Master, also in a damaged file
    if g.name != "Master" then
      var up = g
      for i in range(0, 20) then
        if up != null then
          up = mix_group(up.under)
        end
        if up == null then
          break
        end
        if up.name == "Master" then
          break
        end
      end
      if up == null then
        g.under = "Master"
      elif up.name != "Master" then
        g.under = "Master"
      end
    end
  end
  if mix_mood != "Normal" and mix_mood_named(mix_mood) == null then
    mix_mood = "Normal"
  end
  for g in mix_groups then
    g.now = copy_list(mix_goal(g))
  end
  mix_part = 1.0
  mix_look()
  mix_total()
end
fn mix_file() then
  return PROJECT + "/mixer.txt"
end
fn mix_load() then                 # also when the file was changed while the game runs
  mix_for = PROJECT
  var old = mix_groups
  var text = ""
  if exists(mix_file()) then
    text = read_text(mix_file())
  end
  mix_read(text)
  for o in old then
    var g = mix_group(o.name)
    if g != null then
      g.own = o.own
      g.own_goal = o.own_goal
      g.own_pace = o.own_pace
      g.duck = o.duck
      g.solo = o.solo
    end
  end
  mix_look()
  mix_total()
  mix_rebind()                     # in sound.arc
end
fn mix_look() then                 # is there anything to do in every picture?
  mix_ducks = false
  var glides = false
  for g in mix_groups then
    if g.duck_by != "" and mix_group(g.duck_by) != null then
      mix_ducks = true
    end
    if g.own != g.own_goal then
      glides = true
    end
  end
  mix_busy = mix_ducks or glides or mix_part < 1 or mix_meters
end

# ---- the numbers ----
fn mix_soloed(g) then              # heard while something is on solo: it, all above it and all below it
  for s in mix_groups then
    if s.solo then
      if mix_is_under(s, g) or mix_is_under(g, s) then
        return true
      end
    end
  end
  return false
end
fn mix_is_under(g, top) then       # g itself counts too
  for i in range(0, 20) then
    if g == null then
      return false
    end
    if g.name == top.name then
      return true
    end
    g = mix_group(g.under)
  end
  return false
end
# The numbers of every group with everything above it. true when one of them has changed.
fn mix_total() then
  var changed = false
  var any_solo = false
  for g in mix_groups then
    any_solo = any_solo or g.solo
  end
  for g in mix_groups then
    var out = 1.0
    var tune = 1.0
    var open = 1.0
    var wet = 1.0
    var up = g
    g.is_music = 0
    for i in range(0, 20) then
      if up == null then
        break
      end
      out = out * mix_gain(up.now[0]) * up.own * up.duck * (not up.mute)
      tune = tune * up.now[1]
      open = open * (1 - up.now[2]) ^ 3
      wet = wet * up.now[3]
      g.is_music = g.is_music or up.name == "Music"
      up = mix_group(up.under)
    end
    if any_solo then
      out = out * mix_soloed(g)
    end
    if abs(out - g.out) > 0.0005 or abs(tune - g.tune) > 0.0005 or abs(open - g.open) > 0.0005 or abs(wet - g.wet) > 0.0005 then
      changed = true
      g.out = out
      g.tune = tune
      g.open = open
      g.wet = wet
    end
  end
  return changed
end
fn mix_bus(name, music) then       # the group a sound belongs to
  if name == "auto" or name == "" then
    name = ["Effects", "Music"][music != 0]
  elif name == "sounds" then
    name = "Effects"
  elif name == "music" then
    name = "Music"
  end
  var g = mix_group(name)
  if g == null then                # its group was removed
    g = mix_group("Effects")
  end
  return g
end
# Once per picture, also while the game rests. Costs nothing as long as nothing moves.
fn mix_update(dt) then
  if not mix_busy then
    return 0
  end
  if mix_part < 1 then
    mix_part = clamp(mix_part + dt / clamp(mix_secs, 0.001, 1000), 0, 1)
    for i in range(0, len_of(mix_groups)) then
      var g = mix_groups[i]
      var goal = mix_goal(g)
      var from = mix_from[i]
      for k in [0, 1, 2, 3] then
        g.now[k] = from[k] + (goal[k] - from[k]) * mix_part
      end
    end
  end
  for g in mix_groups then
    if g.own != g.own_goal then
      var step = g.own_pace * dt
      g.own = g.own + clamp(g.own_goal - g.own, 0 - step, step)
    end
  end
  if mix_ducks then
    for g in mix_groups then
      if g.duck_by != "" then
        var by = mix_group(g.duck_by)
        var goal = 1.0
        if by != null then
          if mix_heard(by) then
            goal = mix_gain(g.duck_db)
          end
        end
        var way = 1 - mix_gain(g.duck_db)
        var step = way * dt / clamp([g.duck_out, g.duck_in][goal < g.duck], 0.001, 100)
        g.duck = g.duck + clamp(goal - g.duck, 0 - step, step)
      end
    end
  end
  if mix_total() then
    mix_apply()                    # in sound.arc
  end
  if mix_meters then
    mix_measure()
  end
  mix_look()
end

# ---- commands for scripts ----
fn mixer_group_or_note(name) then
  var g = mix_group(name)
  if g == null then
    print("The Mixer has no group called " + name + ".")
  end
  return g
end
fn mixer_volume(name, loud, secs) then      # times what the Mixer panel says: 0 silent, 1 as set there
  var g = mixer_group_or_note(name)
  if g != null then
    g.own_goal = clamp(loud, 0, 4) + 0.0
    if secs <= 0 then
      g.own = g.own_goal
      if mix_total() then
        mix_apply()
      end
    else
      g.own_pace = abs(g.own_goal - g.own) / secs
    end
    mix_look()
  end
end
fn mixer_mute(name, on) then
  var g = mixer_group_or_note(name)
  if g != null then
    g.mute = on != 0
    if mix_total() then
      mix_apply()
    end
  end
end
fn mixer_snapshot(name, secs) then          # "Normal" goes back
  if name != "Normal" and mix_mood_named(name) == null then
    print("The Mixer has no snapshot called " + name + ".")
    return 0
  end
  if name == mix_mood and (mix_part >= 1 or secs > 0) then
    return 0
  end
  mix_mood = name
  mix_from = []
  for g in mix_groups then
    append_list(mix_from, copy_list(g.now))
  end
  mix_part = 0.0
  mix_secs = secs
  mix_busy = true
  if secs <= 0 then
    mix_update(1)
  end
end
mix_usual()
