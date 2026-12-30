# Turns every setting that is meant to be seen, and looks whether the picture changes. Then tries the others. Run it with ./check.sh
import "./game.arc"

var bad = 0
fn expect(ok, what) then
  if not ok then
    bad = bad + 1
    print("FAILED:", what)
  end
end
fn near(a, b) then
  return abs(a - b) < 0.02 * (1 + abs(b))
end
# stand-ins for what build.arc writes for a real project
class Listener
  var heard = []
  fn signal(self, me, name, value) then
    append_list(self.heard, [name, value])
  end
end
fn make_brain(name) then
  return Listener()
end
fn script_hooks(name) then
  return [0, 0, 0, 0, 0, 1]
end
fn set_var(script, brain, name, value) then
  return 0
end

win_w = 480
win_h = 270
open_window("check", false)
win_w = 480
win_h = 270
ui_w = 480
ui_h = 270
setup_scene_drawing()
note_font = make_font(font_path("sans-serif:bold"), 48)
open_sound()

fn put(name, shape, x, y, z, sx, sy, sz, c, look) then
  var t = new_thing(name, shape)
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  t.sx = sx + 0.0
  t.sy = sy + 0.0
  t.sz = sz + 0.0
  t.r = c[0]
  t.g = c[1]
  t.b = c[2]
  t.look = look
  return t
end
world.bloom = 0.8
world.fog = 0.02
put("Ground", "box", 0, -0.5, 0, 60, 1, 60, [0.3, 0.6, 0.25], "grass")
put("Water", "box", 3, 0.05, -2, 4, 0.1, 4, [0.2, 0.4, 0.8], "water")
put("Metal", "ball", -2, 1, -3, 2, 2, 2, [0.8, 0.8, 0.85], "metal")
put("Wood", "box", 0.3, 0.75, -4, 1.5, 1.5, 1.5, [0.8, 0.5, 0.3], "wood")
put("Glass", "box", -0.6, 0.5, -1.5, 0.8, 1, 0.8, [0.6, 0.8, 0.9], "glass")
put("Shining", "ball", 1.7, 1.7, -5, 0.8, 0.8, 0.8, [1, 0.3, 0.1], "plain").glow = 1.0
put("Tiny", "ball", -1, 2.6, -20, 0.1, 0.1, 0.1, [1, 0, 0], "plain").glow = 1.0
var torch = put("Torch", "spot", 1, 4, 1, 0.25, 2, 0.8, [1, 0.9, 0.7], "plain")
torch.rx = -50.0
put("Lamp", "light", -3, 2, -5, 2, 1.5, 1, [0.4, 0.5, 1], "plain")
camera = put("Camera", "camera", 0, 1.7, 3.5, 1, 1, 1, [1, 1, 1], "plain")
camera.rx = -2.0
link_things()
beam = 0.25
world.sun_turn = 20.0
world.sun_height = 12.0
bit(-1, 2, -1, 0, 0, 0, 1, 0.4, 1, 0.8, 0.2, 0, 1)

var size = win_w * win_h * 3
var before = alloc(size)
var after_it = alloc(size)
fn look(into) then
  step_game(0)
  camera.rx = -2.0
  show("Words", 30, 15, 8)
  show_bar(3, 88, 24, 3, 0.6)
  draw_game()
  if AO_STRONG > 0 then             # dark corners come from the picture before
    draw_game()
  end
  gl_ii("glPixelStorei", 3333, 1)
  call(gl, "glReadPixels", [V, I, I, I, I, I, I, P], [0, 0, win_w, win_h, 6407, 5121, into])
end
fn differs() then
  return call(libc, "memcmp", [I, P, P, I], [before, after_it, size]) != 0
end
# A value that is as far as possible from the usual one.
fn other_value(s) then
  if s.key == "max_lights" then
    return "0"
  elif s.kind == "bool" then
    return ["true", "false"][s.usual == "true"]
  elif s.kind == "slider" then
    if to_float(s.usual) == s.options[1] then
      return num(s.options[0])
    end
    return num(s.options[1])
  elif s.kind == "choice" then
    return s.options[(s.usual == s.options[0])]
  elif s.kind == "color" then
    return "0.9,0.1,0.5"
  elif s.kind == "text" then
    return "Arcade"
  end
  return num(to_float(s.usual) * 0.5 + 3)
end
fn back_to_usual() then
  for s in all_settings then
    s.now = s.usual
  end
end
# settings that need another one to be seen
var TOGETHER = [["corner_color", "corners", "1"], ["corner_size", "corners", "0.6"], ["grain_size", "grain", "0.5"], ["miniature_at", "miniature", "1"], ["line_ink", "drawn_lines", "1"], ["halftone_size", "halftone", "1"], ["scan_count", "scanlines", "1"], ["scan_roll", "scanlines", "1"], ["ink_dark", "two_inks", "1"], ["ink_light", "two_inks", "1"], ["underwater_speed", "underwater", "1"], ["fog_height", "fog_ground", "1"], ["fog_color", "fog_own", "true"], ["edge_color", "edge_light", "2"], ["cloud_size", "clouds", "1"], ["cloud_speed", "clouds", "1"], ["cross_kind", "cross_color", "1,0,0"], ["cross_size", "cross_kind", "circle"], ["cross_color", "cross_kind", "dot"], ["facts_at", "clock_on", "true"], ["title_secs", "title_words", "Hello"], ["pixel_look", "render_scale", "0.3"], ["dust_on", "beam_times", "2"], ["tiny_out", "bloom_on", "false"], ["air_sun", "air_light", "1"], ["air_lamps", "air_light", "1"], ["air_color", "air_light", "1"], ["air_forward", "air_light", "1"], ["air_far", "air_light", "0.2"], ["air_steps", "air_light", "1"], ["air_height", "air_light", "1"], ["air_uneven", "air_light", "1"], ["air_flow", "air_uneven", "1"], ["air_scale", "air_uneven", "1"], ["ao_reach", "ao_strong", "1"], ["ao_direct", "ao_strong", "1"]]
# seen by other checks further down, or only while something moves
var NOT_HERE = ["shadow_every", "bits_max", "decals_max", "anisotropic", "smooth_pics", "effects_on", "msaa", "fade_in", "fade_color", "say_size", "say_high", "say_box", "hud_font", "shadow_size", "view_far", "title_secs", "lamp_renew", "land_grass", "land_grass_far", "land_wind", "tree_far", "occlusion", "lod_auto", "depth_first", "shadow_turns", "eyes_adapt", "eyes_dark", "eyes_bright"]
var turned = 0
game_time = 7.3
back_to_usual()
apply_project()
look(before)
look(after_it)
expect(not differs(), "the same settings give the same picture")
for page in ["Graphics", "Light and Sky", "Volumetric Light", "Shadows and Shading", "Surfaces", "Colors", "Filters", "Display"] then
  for s in all_settings then
    if s.page == page and s.own and not contains(NOT_HERE, s.key) then
      back_to_usual()
      for t in TOGETHER then
        if t[0] == s.key then
          setting_named(t[1]).now = t[2]
          if t[1] == "air_uneven" then
            setting_named("air_light").now = "1"
          end
        end
      end
      apply_project()
      look(before)
      s.now = other_value(s)
      expect(checked(s, s.now) == s.now, s.key + " allows " + s.now)
      apply_project()
      look(after_it)
      expect(differs(), "the picture changes with " + s.key)
      turned = turned + 1
      if getenv("TEST_PICTURES") != "" then
        screenshot(getenv("TEST_PICTURES") + "/look_" + s.key + ".ppm")
      end
    end
  end
end
fn with(key, value) then        # everything as usual, only this one differs
  back_to_usual()
  setting_named(key).now = value
  apply_project()
end
fn changes(key, value) then     # for the ones that need something special in the picture
  look(before)
  setting_named(key).now = value
  apply_project()
  look(after_it)
  expect(differs(), "the picture changes with " + key)
end
# these two only make it faster
with("depth_first", "true")
look(after_it)
back_to_usual()
apply_project()
look(before)
expect(not differs(), "the picture stays the same with depth_first")
setting_named("sun_parts").now = "3"
apply_project()
look(before)
setting_named("shadow_turns").now = "true"
apply_project()
look(after_it)
expect(not differs(), "the picture stays the same with shadow_turns")
back_to_usual()
apply_project()
# grass and trees need a terrain
system("mkdir -p \"$ENGINE_PROJECT/models\"")
write_text(PROJECT + "/models/hills.land", read_text(ROOT + "/core/check_play/models/hills.land"))
var hills = put("Hills", "hills.land", 0, 1, 0, 60, 6, 60, [1, 1, 1], "plain")
link_things()
for l in [["land_grass", "false"], ["land_grass_far", "10"], ["land_wind", "4"], ["tree_far", "4"]] then
  back_to_usual()
  apply_project()
  changes(l[0], l[1])
end
hills.visible = 0
hills.active = 0
for one in [["say_size", "2"], ["say_high", "50"], ["say_box", "true"]] then
  with("hud_on", "true")
  spoken = ["Who is there?", 5.0]
  changes(one[0], one[1])
end
spoken = ["", 0.0]
with("hud_on", "true")
screen_effects().contrast = 2.0
changes("effects_on", "false")
effects = null
with("view_far", "6")
expect(drawn > 0, "something is drawn")
with("hud_on", "true")
changes("shadow_size", "512")
with("bits_max", "1")
bit(0, 1, 0, 0, 0, 0, 1, 1, 1, 1, 1, 0, 0)
expect(len_of(bits) == 1, "bits_max")
with("shadow_every", "3")
look(before)
things[2].y = 3.0
look(after_it)
expect(sun_age == 1, "shadows are kept for a while")
look(after_it)
look(after_it)
expect(sun_age == 0, "and renewed later")
things[2].y = 1.0

# exactly 64 entries: Arc once lost the first
var long_list = [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27, 28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53, 54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64]
expect(long_list[0] == 1 and long_list[63] == 64, "a list with 64 entries")

# ---- one press uses one thing ----
back_to_usual()
apply_project()
camera.x = 0.0
camera.y = 1.7
camera.z = 40.0
camera.rx = 0.0
camera.ry = 0.0
var lever = put("Lever", "box", 0.1, 1.7, 38.5, 0.2, 0.2, 0.2, [1, 1, 1], "plain")
var letter = put("Letter", "box", 0.5, 1.7, 38.5, 0.2, 0.2, 0.2, [1, 1, 1], "plain")
fn usable() then
  return [can_use(letter, 2), can_use(lever, 2)]
end
usable()
step_game(0)
var which = usable()
expect(looking_at(letter, 2) and which[0] == 0 and which[1] == 1, "only the thing in the middle can be used")
lever.x = 90.0
step_game(0)
usable()
step_game(0)
expect(usable()[0] == 1, "and the other one when that is gone")

# ---- the player and the others ----
back_to_usual()
apply_project()
var hero = put("Player", "capsule", 10, 1, 10, 1, 2, 1, [1, 1, 1], "plain")
var foe = put("Foe", "capsule", 14, 1, 10, 1, 2, 1, [1, 1, 1], "plain")
add_part(hero, "listener")
add_part(foe, "listener")
wake_things([hero, foe])
fn went(t) then
  var from = t.z
  walk(t, 1, 0)
  return from - t.z
end
fn hears(t, name, value) then
  part(t, "listener").heard = []
  send(t, name, value)
  if len_of(part(t, "listener").heard) == 0 then
    return -1
  end
  return part(t, "listener").heard[0][1]
end
expect(near(went(hero), 1) and near(went(foe), 1), "one metre is one metre")
with("player_pace", "2")
expect(near(went(hero), 2) and near(went(foe), 1), "player_pace")
with("other_pace", "3")
expect(near(went(hero), 1) and near(went(foe), 3), "other_pace")
with("player_jump", "2")
jump(hero, 5)
jump(foe, 5)
expect(hero.speed_y == 10 and foe.speed_y == 5, "player_jump")
with("hurt_player", "3")
expect(hears(hero, "hurt", 10) == 30 and hears(foe, "hurt", 10) == 10, "hurt_player")
with("hurt_others", "3")
expect(hears(hero, "hurt", 10) == 10 and hears(foe, "hurt", 10) == 30, "hurt_others")
with("god_mode", "true")
expect(hears(hero, "hurt", 10) == -1 and hears(foe, "hurt", 10) == 10, "god_mode")
with("heal_times", "2")
expect(hears(hero, "heal", 10) == 20, "heal_times")
for one in [["extra_jumps", "2"], ["late_jump", "0.4"], ["view_swing", "2"], ["cam_back", "2"], ["other_sight", "2"], ["spawn_rate", "2"], ["spawn_most", "2"], ["countdown_rate", "2"], ["score_times", "2"], ["gun_rate", "2"]] then
  with(one[0], one[1])
  var now = [EXTRA_JUMPS, LATE_JUMP, VIEW_SWING, CAM_BACK, OTHER_SIGHT, SPAWN_RATE, SPAWN_MOST, COUNTDOWN_RATE, SCORE_TIMES, GUN_RATE]
  expect(contains(now, to_float(one[1])), one[0])
end

# ---- keys and mouse ----
fn press(names) then
  fresh = []
  for i in range(0, 400) then
    held[i] = 0
  end
  for n in names then
    held[key_number(n)] = 1
    append_list(fresh, key_number(n))
  end
end
with("walk_keys", "zqsd")
press(["z"])
expect(key("w") == 1 and key_hit("w") == 1 and key("a") == 0, "walk_keys")
with("arrows_walk", "true")
press(["up"])
expect(key("w") == 1 and key_hit("w") == 1 and key("s") == 0, "arrows_walk")
with("always_run", "true")
press([])
expect(key("shift") == 1, "always_run")
press(["shift"])
expect(key("shift") == 0, "and Shift walks")
with("run_stays", "true")
step_game(0)
press([])
expect(key("shift") == 1, "run_stays")
press(["shift"])
step_game(0)
expect(key("shift") == 0, "and back")
with("duck_stays", "true")
press(["ctrl"])
step_game(0)
press([])
expect(key("ctrl") == 1, "duck_stays")
fn looks(key, value) then          # what 10 steps of the mouse become
  with(key, value)
  soft_x = 0.0
  soft_y = 0.0
  look_x = 10.0
  look_y = 10.0
  step_game(0.01)
  return [look_x, look_y]
end
expect(near(looks("mouse_times", "2")[0], 20), "mouse_times")
expect(looks("mouse_flip", "true")[1] == -10 and look_x == 10, "mouse_flip")
expect(looks("mouse_flip_x", "true")[0] == -10 and look_y == 10, "mouse_flip_x")
expect(near(looks("mouse_high", "2")[1], 20) and look_x == 10, "mouse_high")
expect(near(looks("mouse_soft", "0.5")[0], 5), "mouse_soft")
press(["right"])
expect(near(looks("look_keys", "1000")[0], 20), "look_keys")
press([])
wheel = 1
with("wheel_times", "3")
step_game(0)
expect(wheel == 3, "wheel_times")
with("wheel_flip", "true")
step_game(0)
expect(wheel == -3, "wheel_flip")
wheel = 0

# ---- the game itself ----
with("p_pauses", "true")
press(["p"])
step_game(0.1)
var stood = game_time
press([])
step_game(0.1)
expect(resting and game_time == stood, "p_pauses")
press(["p"])
step_game(0.1)
expect(game_time > stood, "and goes on")
press([])
with("shake_times", "0")
look(before)
shake = 1.0
look(after_it)
expect(not differs(), "shake_times")
shake = 0.0
with("shake_times", "2")
shake = 1.0
look(after_it)
expect(differs(), "shaking is seen")
with("shake_fade", "30")
shake = 1.0
step_game(0.02)
expect(near(shake, 0.4), "shake_fade")
shake = 0.0
with("demo_minutes", "0.001")
game_clock = 1.0
step_game(0)
expect(quit, "demo_minutes")
quit = false
with("f12_picture", "true")
press(["f12"])
look(before)
press([])
expect(exists(PROJECT + "/pictures/picture1.png") and picture_named(PROJECT + "/pictures/picture1.png") != 0, "f12_picture")
expect(facts_of(picture_named(PROJECT + "/pictures/picture1.png"))[1] == win_w, "with its real size")
expect(time_words(83.42) == "1:23.4" and time_words(5) == "0:05.0", "the playing time")
write_text(PROJECT + "/bare.scene", "world\t40\t50\t1\t0.6\t0.7\t0.9\t0.6\t0.01\t20\t0.3\n")
with("fade_in", "2")
setting_named("fade_color").now = "0.5,0,0"
apply_project()
var level = scene_text()
open_scene("bare")
step_game(0.01)
expect(screen_effects().covered > 0.9 and near(screen_effects().cover[0], 0.5), "fade_in and fade_color")
with("f10_again", "true")
press(["f10"])
var times = scene_count
step_game(0)
press([])
expect(scene_count == times + 1, "f10_again")

# ---- physics ----
class Body                          # what physics_body.arc would be
  var mass = 1.0
  var gravity = 1.0
  var drag = 0.0
  var spin_drag = 0.0
  var stay_upright = false
  var hold_x = false
  var hold_y = false
  var hold_z = false
  var start_asleep = false
end
fn falling(key, value) then         # one body in empty space, a second later
  with(key, value)
  open_scene("bare")
  effects = null
  fading = null
  var t = put("Stone", "ball", 100, 50, 0, 1, 1, 1, [1, 1, 1], "plain")
  make_rig(t, Body())
  link_things()
  for i in range(0, 60) then
    step_physics(1 / 60.0, true)
  end
  return t
end
var usual = falling("gravity_times", "1.0")
expect(near(usual.speed_y, -20) and usual.speed_x == 0, "falls as usual")
expect(near(falling("gravity_times", "0.5").speed_y, -10), "gravity_times")
expect(near(falling("top_speed", "5").speed_y, -5), "top_speed")
expect(falling("air_drag", "5").speed_y > -5, "air_drag")
expect(near(falling("wind_x", "5").speed_x, 5), "wind_x")
expect(near(falling("wind_z", "-5").speed_z, -5), "wind_z")
expect(near(falling("body_far", "50").y, 50), "body_far")
rest_x = 90.0
step_physics(1 / 60.0, true)
expect(rigs[0].t.speed_y < 0, "and falls when the camera comes near")
rest_x = 0.0
with("kick_times", "3")
var t = things[len_of(things) - 1]
t.speed_x = 0.0
shove(t, 2, 0, 0)
expect(near(t.speed_x, 6), "kick_times")
fn blown(value) then
  with("blast_times", value)
  t.speed_x = 0.0
  explode(t.x - 1, t.y, t.z, 5, 10)
  return t.speed_x
end
expect(near(blown("2.0"), blown("1.0") * 2), "blast_times")
with("bottom", "30")
t.y = -31.0
step_game(0)
expect(t.gone, "bottom")
with("top_spin", "3")
expect(TOP_SPIN == 3, "top_spin")
with("pile_fast", "false")
expect(PILE_FAST == 0, "pile_fast")

# ---- sound ----
var ding = ROOT + "/templates/dead-circuit/sounds/ding.wav"
var number = alloc(8)
fn al_number(src, what) then         # reads a fraction back from OpenAL, in thousandths
  call(al, "alGetSourcei", [V, I, I, P], [src, what, number])
  return int_at(number)
end
if sound_on then
  with("sound_pitch", "2.0")
  var v = wav_at(ding, 1, 0, 0, 1, 10, 1)
  expect(v != null and v.asked == 1, "a voice plays")
  with("m_mutes", "true")
  press(["m"])
  step_game(0)
  expect(muted, "m_mutes")
  step_game(0)
  press([])
  muted = false
  with("sound_slow", "true")
  time_scale = 0.5
  step_game(0)
  expect(slowed == 0.5, "sound_slow")
  time_scale = 1.0
  step_game(0)
  with("sound_walls", "0")
  v.wall = 1.0
  voice_wall(v, 0.3)
  expect(v.wall == 1, "sound_walls")
  with("sound_fade", "4")
  scene_clock = 1.0
  step_game(0)
  expect(near(fade_volume, 0.25), "sound_fade")
  scene_clock = 9.0
  with("sound_vary", "0.4")
  expect(abs(pitch_of(PLAIN_TRAITS) - 1) + abs(pitch_of(PLAIN_TRAITS) - 1) + abs(pitch_of(PLAIN_TRAITS) - 1) > 0, "sound_vary")
  with("sound_fall", "natural")
  with("sound_ears", "player")
  step_game(0)
  expect(EARS_PLAYER, "sound_ears")
  echo(0.5, 2)
  tone(400, 500, 0.05, 0.4)
  expect(call(al, "alGetError", [I], []) == 0, "no errors from OpenAL")
else
  print("no sound here, those settings were not tried")
end
expect(call(gl, "glGetError", [I], []) == 0, "no graphics errors")
print(turned, "settings seen in the picture")
if bad == 0 then
  print("Looks: all checks passed")
end
