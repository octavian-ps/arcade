# Settings: what can be set, what is set, and where it is kept. Used by the editor and by the finished game.
#   project.txt in the project                 how the game runs          (PROJECT_PAGES)
#   files.txt in the project                   how single files are used  (sounds, pictures, models)
#   settings.txt in ~/.config/arcade           how the editor behaves     (prefs.arc)
# Every line: name, a tab, value. Only what differs from the usual value is written.
import "./recent.arc"

class Setting
  var page = ""
  var key = ""
  var title = ""
  var kind = "bool"              # bool, number, slider, choice, text, color, scene, keys, actions
  var usual = ""                 # values are kept as text, the way components keep theirs
  var tip = ""
  var options = null             # the choices, or [lowest, highest]
  var now = ""
  var own = 0                    # 1 = belongs to the project, 0 = to the editor
end
var all_settings = []
var opt_page = ""
var opt_own = 1
fn opt(key, title, kind, usual, tip, options) then
  var s = Setting()
  s.page = opt_page
  s.own = opt_own
  s.key = key
  s.title = title
  s.kind = kind
  s.usual = usual
  s.now = usual
  s.tip = tip
  s.options = options
  append_list(all_settings, s)
end
var last_asked = 0               # settings are mostly asked for in the order they stand here
fn setting_named(key) then
  var n = len_of(all_settings)
  for i in range(last_asked + 1, n) then
    if all_settings[i].key == key then
      last_asked = i
      return all_settings[i]
    end
  end
  for i in range(0, clamp(last_asked + 1, 0, n)) then
    if all_settings[i].key == key then
      last_asked = i
      return all_settings[i]
    end
  end
  RuntimeError("There is no setting called " + key)
end
fn with_all(a, b) then           # both lists in one
  var out = []
  for l in [a, b] then
    for x in l then
      append_list(out, x)
    end
  end
  return out
end
# The value the way a script wants it: a number, true or false, a colour as a list, or a text.
fn setting(key) then
  return as_value(setting_named(key))
end
fn as_value(s) then
  if s.kind == "bool" then
    return s.now == "true"
  elif s.kind == "number" or s.kind == "slider" then
    if find_in(s.usual, ".") < 0 then
      return to_int(to_float(s.now))
    end
    return to_float(s.now)
  elif s.kind == "color" then
    var out = []
    for w in split_string(s.now, ",") then
      append_list(out, to_float(w))
    end
    return out
  end
  return s.now
end

# ---- everything a project can set ----
opt_page = "Game"
opt("title", "Title", "text", "", "Stands in the title of the window. Empty: the name of the folder.", null)
opt("start_scene", "First Scene", "scene", "main", "The scene the finished game starts with. The editor always plays the open one.", null)
opt("game_speed", "Speed", "slider", "1.0", "0.5 is slow motion, 2 is twice as fast.", [0.1, 3])
opt("esc_quits", "Esc Ends the Game", "bool", "true", "Switch it off when Esc opens a menu of your own.", null)
opt("f11_full", "F11 Switches Fullscreen", "bool", "true", "", null)
opt("f3_costs", "F3 Shows What Is Slow", "bool", "true", "The list of components and their milliseconds.", null)
opt("costs_open", "Show It From the Start", "bool", "false", "The F3 list is open when the game starts.", null)
opt("pause_away", "Pause in the Background", "bool", "false", "The game waits while another window has the keyboard.", null)
opt("hide_mouse", "Hide the Mouse", "bool", "false", "No mouse pointer over the game.", null)
opt("longest_step", "Slowest Step", "slider", "0.05", "Seconds. When a picture takes longer, the game slows down instead of jumping.", [0.02, 0.2])
opt("shake_times", "Camera Shake", "slider", "1.0", "0 for people who feel sick from it.", [0, 3])
opt("shake_fade", "Shake Dies Down", "slider", "6.0", "Larger is quicker.", [1, 30])
opt("p_pauses", "P Pauses", "bool", "false", "The key P stops everything and goes on.", null)
opt("f10_again", "F10 Starts the Scene Again", "bool", "false", "Handy while trying things out.", null)
opt("f12_picture", "F12 Saves a Picture", "bool", "true", "A .png in the folder pictures of the project.", null)
opt("quit_asks", "Esc Asks First", "bool", "false", "The game only ends when Esc is pressed twice.", null)
opt("away_fps", "Pictures in the Background", "number", "0", "Per second, while another window has the keyboard. 0 means as many as usual.", null)
opt("demo_minutes", "Ends After", "number", "0.0", "Minutes. For a demo at a fair. 0 never ends.", null)
opt_page = "Player"
opt("player_pace", "Speed of the Player", "slider", "1.0", "Everything called Player walks so many times as fast.", [0.1, 4])
opt("player_jump", "Jump of the Player", "slider", "1.0", "Times the usual strength.", [0, 3])
opt("extra_jumps", "Extra Jumps in the Air", "slider", "0", "For the Third Person and Side Scroller players.", [0, 5])
opt("late_jump", "Late Jumps Count", "slider", "0.12", "Seconds after the edge in which one can still jump.", [0, 0.6])
opt("view_swing", "Head Movement", "slider", "1.0", "The First Person view swings while walking.", [0, 3])
opt("cam_back", "Camera Distance", "slider", "1.0", "Times what the Follow Camera and Virtual Cameras say.", [0.3, 3])
opt("god_mode", "Cannot Be Hurt", "bool", "false", "For trying out a level.", null)
opt("hurt_player", "Damage to the Player", "slider", "1.0", "", [0, 5])
opt("heal_times", "Healing", "slider", "1.0", "", [0, 5])
opt_page = "Difficulty"
opt("other_pace", "Speed of Everyone Else", "slider", "1.0", "Hunters, Stalkers, Patrols and Wanderers.", [0, 4])
opt("other_sight", "How Far They See", "slider", "1.0", "", [0, 4])
opt("hurt_others", "Damage to Everyone Else", "slider", "1.0", "", [0, 5])
opt("spawn_rate", "Spawners Are Faster", "slider", "1.0", "Times.", [0.1, 5])
opt("spawn_most", "Spawners Make More", "slider", "1.0", "Times the number at once.", [0, 5])
opt("countdown_rate", "Countdowns Run Faster", "slider", "1.0", "Times.", [0, 4])
opt("score_times", "Points", "slider", "1.0", "Every point counts so many times.", [0, 10])
opt("gun_rate", "Guns Shoot Faster", "slider", "1.0", "Times.", [0.1, 5])
opt_page = "Display"
opt("hud_on", "Texts and Bars", "bool", "true", "Off for clean pictures and videos.", null)
opt("hud_size", "Size of Texts", "slider", "1.0", "", [0.4, 2.5])
opt("hud_font", "Font", "text", "sans-serif:bold", "Any font of the computer the game runs on.", null)
opt("hud_shadow", "Shadow Behind Texts", "slider", "0.55", "", [0, 1])
opt("hud_strong", "Visibility of Texts", "slider", "1.0", "", [0.1, 1])
opt("hud_tint", "Tint of Texts", "color", "1,1,1", "", null)
opt("bar_back", "Behind the Bars", "color", "0,0,0", "Health bars and the like.", null)
opt("bar_high", "Height of the Bars", "slider", "1.0", "", [0.3, 4])
opt("say_size", "Size of Speech", "slider", "1.0", "What a script says at the bottom.", [0.5, 3])
opt("say_high", "Place of Speech", "slider", "88", "Percent from the top.", [5, 97])
opt("say_box", "Dark Box Behind Speech", "bool", "false", "Readable on every picture.", null)
opt("cross_kind", "Mark in the Middle", "choice", "none", "In every scene.", ["none", "dot", "cross", "circle"])
opt("cross_size", "Size of the Mark", "slider", "2.0", "Percent of the height.", [0.3, 12])
opt("cross_color", "Color of the Mark", "color", "1,1,1", "", null)
opt("fps_on", "Pictures per Second", "bool", "false", "A small number in a corner.", null)
opt("clock_on", "Playing Time", "bool", "false", "Good for speed runs.", null)
opt("facts_at", "Their Corner", "choice", "bottom left", "", ["top left", "top right", "bottom left", "bottom right"])
opt("mark_words", "Words in the Corner", "text", "", "For example Demo or your name, small at the bottom right.", null)
opt("title_words", "Title at the Start", "text", "", "Shown large when the game starts.", null)
opt("title_secs", "Title Stays", "slider", "3.0", "Seconds.", [0.5, 15])
opt("fade_in", "Scenes Fade In", "slider", "0.0", "Seconds.", [0, 8])
opt("fade_color", "From This Color", "color", "0,0,0", "", null)
opt_page = "Window"
opt("win_width", "Width", "number", "1280", "Of the window, when it is not fullscreen.", null)
opt("win_height", "Height", "number", "720", "", null)
opt("win_full", "Start in Fullscreen", "bool", "false", "", null)
opt("win_resize", "Size Can Be Changed", "bool", "true", "The player can pull the window larger.", null)
opt("win_plain", "Without a Frame", "bool", "false", "No title and no border.", null)
opt("win_top", "Always on Top", "bool", "false", "Stays above other windows, where the desktop allows it.", null)
opt("vsync", "Wait for the Screen", "bool", "true", "No torn pictures. Off: as many pictures as the computer can make.", null)
opt("max_fps", "Most Pictures per Second", "number", "0", "0 means no limit. 30 or 60 save power on laptops.", null)
opt("win_max", "Start Maximized", "bool", "false", "A window as large as the desktop.", null)
opt("win_alpha", "Window Visibility", "slider", "1.0", "Below 1 the desktop shows through, where it can.", [0.2, 1])
opt("win_awake", "Keep the Screen On", "bool", "true", "No screen saver while the game runs.", null)
opt("win_min_width", "Smallest Width", "number", "0", "The window cannot get narrower. 0 is no limit.", null)
opt("win_min_height", "Smallest Height", "number", "0", "", null)
opt_page = "Graphics"
opt("graphics", "Graphics", "choice", "classic", "modern: bright light, reflections of what is in the picture, a real sky and finer surfaces. Needs a good graphics card. modern fast: the same with fewer steps. classic: as before.", ["classic", "modern", "modern fast"])
opt("render_scale", "Sharpness", "slider", "1.0", "0.5 calculates a quarter of the pixels: faster, but softer.", [0.2, 1])
opt("pixel_look", "Big Pixels", "bool", "false", "With a low Sharpness: square pixels like an old console instead of a soft picture.", null)
opt("lines_most", "Most Lines", "number", "0", "Screens with more lines of pixels than this get an enlarged picture with clear edges. 1200 makes a game on a very fine screen almost twice as fast, and on others nothing changes. 0 is off.", null)
opt("msaa", "Smooth Edges", "choice", "4", "Samples per pixel. 0 is fastest.", ["0", "2", "4", "8"])
opt("sun_shadows", "Shadows of the Sun", "bool", "true", "", null)
opt("lamp_shadows", "Shadows of Spot Lights", "bool", "true", "How many: Shadows and Shading.", null)
opt("shadow_size", "Shadow Detail", "choice", "2048", "Pixels of the shadow picture.", ["512", "1024", "2048", "4096"])
opt("shadow_reach", "Shadow Distance", "number", "34.0", "Metres around the camera with shadows of the sun. Less is sharper.", null)
opt("land_grass", "Grass", "bool", "true", "The grass and flowers of terrains. Off is faster.", null)
opt("land_grass_far", "Grass Distance", "slider", "55", "Metres. Grass further away is not drawn.", [10, 120])
opt("tree_far", "Simple Trees From", "number", "0", "Metres. Trees and other plants of terrains further away are flat pictures of themselves, that is very much faster in forests. 0 means only on terrains with more than 512 squares.", null)
opt("land_wind", "Wind in Plants", "slider", "1.0", "How strongly grass and trees of terrains move.", [0, 4])
opt("shadow_soft", "Shadow Softness", "slider", "1.0", "How blurred the edge of a shadow is.", [0, 4])
opt("max_lights", "Lights at Once", "slider", "8", "The nearest ones win.", [0, 32])
opt("view_far", "View Distance", "number", "0", "Metres. Further away nothing is drawn. 0 means everything up to 600. For large worlds it can be more than 600, the editor shows that when the project is opened again.", null)
opt("anisotropic", "Texture Sharpness", "choice", "8", "How clear pictures stay when seen from the side.", ["1", "2", "4", "8", "16"])
opt("smooth_pics", "Smooth Textures", "bool", "true", "Off: square pixels, for pixel art. Single textures can differ.", null)
opt("bloom_on", "Bloom", "bool", "true", "Bright things shine beyond their edge.", null)
opt("bloom_times", "Bloom Strength", "slider", "1.0", "Times what each scene says.", [0, 3])
opt("effects_on", "Screen Effects", "bool", "true", "What the component Screen Effects and scripts do to the picture.", null)
opt("dust_on", "Light in the Air", "bool", "true", "The visible beam of a torch.", null)
opt("bits_max", "Most Particles", "number", "900", "Sparks, smoke and rain at the same time.", null)
opt("decals_max", "Most Decals", "number", "200", "Bullet holes, stains and what scripts stamp. The oldest disappear first.", null)
opt("bits_size", "Size of Particles", "slider", "1.0", "", [0.1, 5])
opt("tiny_out", "Skip Tiny Things", "slider", "0.0", "Things smaller than so many thousandths of the picture are not drawn. Around 4 is hardly seen and much faster.", [0, 20])
opt("occlusion", "Skip Hidden Things", "bool", "false", "What is behind walls is not drawn. Good for buildings and corridors full of detail, of no use in an open field.", null)
opt("lod_auto", "Simpler From Afar", "number", "0", "Models with at least so many triangles are drawn coarser when they are small on the screen. 2000 is a good start, 0 is off. The component LOD Group does the same for one object.", null)
opt("depth_first", "Distance First", "bool", "false", "First finds out what is in front, then colors only that. Faster with heavy materials and much grass, slower with very many triangles. The picture stays the same. Modern does it always.", null)
opt("shadow_turns", "Far Shadows in Turn", "bool", "false", "With 2 or 3 Sun Cascades: only the nearest shadow picture is drawn every time, the others take turns. Hardly visible.", null)
opt("shadow_every", "Renew Shadows Every", "slider", "1", "Pictures. 2 or 3 save a lot, fast things then pull their shadow along.", [1, 6])
opt("eye_times", "Field of View", "slider", "1.0", "Times what each camera says.", [0.5, 1.8])
opt("bloom_from", "Bloom Begins At", "slider", "0.8", "How bright something has to be.", [0.1, 1])
opt("bloom_wide", "Bloom Width", "slider", "1.0", "", [0.2, 4])
opt("bloom_tint", "Bloom Color", "color", "1,1,1", "", null)
opt("game_wire", "Only Lines", "bool", "false", "The game shows the edges of the triangles.", null)
opt_page = "2D"
opt("pixels_2d", "Pixels per Metre", "number", "32", "How large a picture becomes when you put it into a scene as a sprite.", null)
opt("layers_2d", "Layers", "text", "Sky, Far, Near, Main, Front, Over", "Of sprites, the first one lies at the back. Main and Front should stay.", null)
opt("layers_by_height", "Sorted by Height", "text", "", "For games seen from above: in these layers the sprite further down covers the one further up. For example Main.", null)
opt_page = "Light and Sky"
opt("tone_curve", "Light to Picture", "choice", "film", "film has strong contrast, soft keeps bright parts gentle, plain changes nothing, natural lets strong light turn white instead of garish.", ["film", "soft", "plain", "natural"])
opt("exposure", "Exposure", "slider", "1.0", "How long the camera is open.", [0.1, 5])
opt("eyes_adapt", "Eyes Adapt", "slider", "0.4", "Dark places slowly become brighter and glaring ones darker, as for real eyes. 0 is off. Only with Graphics: modern.", [0, 1])
opt("eyes_dark", "Eyes Darken To", "slider", "0.75", "The darkest that Eyes Adapt makes the picture, times its usual brightness.", [0.1, 1])
opt("eyes_bright", "Eyes Brighten To", "slider", "1.25", "The brightest. Keep it low where the dark should stay dark.", [1, 8])
opt("sun_times", "Sun", "slider", "1.0", "Times what each scene says.", [0, 4])
opt("sun_color", "Color of the Sun", "color", "1,0.93,0.80", "", null)
opt("ambient_times", "Light From Everywhere", "slider", "1.0", "Times what each scene says.", [0, 4])
opt("lamp_times", "Lamps", "slider", "1.0", "Strength of every lamp.", [0, 4])
opt("lamp_reach", "Reach of Lamps", "slider", "1.0", "", [0.2, 3])
opt("shadow_dark", "Darkness of Shadows", "slider", "1.0", "", [0, 1])
opt("glow_times", "Glow", "slider", "1.0", "Times what each object says.", [0, 5])
opt("shine_times", "Shine", "slider", "1.0", "Highlights on smooth things.", [0, 4])
opt("mirror_times", "Reflections of the Sky", "slider", "1.0", "", [0, 4])
opt("cartoon", "Cartoon Light", "slider", "0", "Steps from dark to bright. 0 is normal light.", [0, 6])
opt("edge_light", "Light Around the Edge", "slider", "0.0", "Lifts things off the background.", [0, 3])
opt("edge_color", "Color of the Edge", "color", "0.6,0.8,1", "", null)
opt("beam_times", "Light in the Air", "slider", "1.0", "Strength of visible beams.", [0, 5])
opt("fog_times", "Fog", "slider", "1.0", "Times what each scene says.", [0, 5])
opt("fog_from", "Fog Begins After", "slider", "0.0", "Metres of clear air.", [0, 100])
opt("fog_most", "Fog Hides At Most", "slider", "1.0", "Below 1 even far things stay visible.", [0, 1])
opt("fog_ground", "Fog on the Ground", "slider", "0.0", "A layer that gets thinner upwards.", [0, 1])
opt("fog_height", "Height of That Layer", "slider", "1.5", "Metres.", [0.1, 20])
opt("fog_own", "Fog Has Its Own Color", "bool", "false", "Off: the colour of the sky.", null)
opt("fog_color", "Color of the Fog", "color", "0.7,0.75,0.8", "", null)
opt("sky_deep", "Darker at the Top", "slider", "1.0", "0 is one colour everywhere.", [0, 2])
opt("sun_size", "Size of the Sun", "slider", "1.0", "", [0, 12])
opt("sun_halo", "Glow Around the Sun", "slider", "1.0", "", [0, 6])
opt("stars", "Stars", "slider", "0.0", "", [0, 1])
opt("clouds", "Clouds", "slider", "0.0", "", [0, 1])
opt("cloud_size", "Size of the Clouds", "slider", "1.0", "", [0.2, 4])
opt("cloud_speed", "Speed of the Clouds", "slider", "1.0", "", [0, 10])
opt_page = "Volumetric Light"
opt("air_light", "Strength", "slider", "0.0", "Sun rays and beams of lamps can be seen in the air, and things cut dark stripes into them. 0 is off.", [0, 5])
opt("air_sun", "Sun Rays", "slider", "1.0", "", [0, 5])
opt("air_lamps", "Lamp Beams", "slider", "1.0", "Single lamps: component Light Settings.", [0, 5])
opt("air_color", "Color", "color", "1,1,1", "", null)
opt("air_forward", "Forward Glow", "slider", "0.5", "How much brighter the haze is when you look into the light. 0 looks the same from every side.", [0, 0.9])
opt("air_uneven", "Swirls", "slider", "0.0", "0 is even haze, 1 drifting smoke.", [0, 1])
opt("air_scale", "Swirl Size", "slider", "1.0", "", [0.2, 5])
opt("air_flow", "Swirl Speed", "slider", "1.0", "", [0, 5])
opt("air_height", "Haze Height", "slider", "0.0", "Metres. The haze gets thinner above that height. 0 is the same everywhere.", [0, 30])
opt("air_far", "Distance", "number", "40.0", "Metres. Less is finer.", null)
opt("air_steps", "Quality", "slider", "32", "Steps through the air per pixel. More is smoother and slower.", [8, 96])
opt_page = "Shadows and Shading"
opt("shading", "Shading", "choice", "classic", "real: highlights and metal as in nature. classic: as before.", ["classic", "real"])
opt("shadow_kind", "Shadow Type", "choice", "plain", "real: sharp where a thing touches the ground, softer further away.", ["plain", "smooth", "real"])
opt("sun_parts", "Sun Cascades", "choice", "1", "Shadow pictures of the sun. With 3, shadows are sharp near the camera and still reach far.", ["1", "2", "3"])
opt("lamp_pictures", "Lamp Maps", "choice", "1", "Shadow pictures of lamps. A spot light needs 1, a point light 6. The nearest lamps get them.", ["1", "4", "9", "16", "25", "36"])
opt("lamp_renew", "Map Refresh", "slider", "8", "So many shadow pictures of lamps are drawn again each time. Moving lamps always are.", [1, 36])
opt("ao_strong", "Dark Corners", "slider", "0.0", "Less light in corners and under things (ambient occlusion).", [0, 1])
opt("ao_reach", "Corner Reach", "slider", "0.6", "Metres.", [0.1, 3])
opt("ao_direct", "Direct Light", "slider", "0.0", "How much dark corners also darken the sun and lamps. 0 is only light from everywhere.", [0, 1])
opt_page = "Bounced Light"
opt("gi_mode", "Mode", "choice", "baked", "baked: worked out once in the Lighting panel, costs almost nothing. realtime: follows moving suns and doors, needs a good graphics card.", ["off", "baked", "realtime"])
opt("gi_strong", "Strength", "slider", "1.0", "", [0, 4])
opt("gi_bounces", "Bounces", "slider", "3", "How often light jumps from wall to wall while baking.", [1, 8])
opt("gi_distance", "Probe Gap", "number", "1.0", "Metres between two light probes. Smaller is finer and takes longer.", null)
opt("gi_most", "Most Probes", "number", "8000", "When a scene needs more, the gap grows by itself.", null)
opt("gi_detail", "Accuracy", "choice", "16", "Pixels each probe sees in every direction.", ["8", "16", "32"])
opt("bounce_glow", "Glow Strength", "slider", "1.0", "How strongly glowing objects light what is around them.", [0, 5])
opt("gi_guard", "Stop Leaks", "bool", "true", "Keeps light from shining through walls.", null)
opt("gi_speed", "Live Speed", "slider", "48", "Probes worked out again per picture.", [8, 400])
opt("mirror_detail", "Mirror Detail", "choice", "128", "Pixels per side of a Reflection Probe.", ["32", "64", "128", "256"])
opt_page = "Surfaces"
opt("snow", "Snow", "slider", "0.0", "Lies on everything that faces up.", [0, 1])
opt("wet", "Wet", "slider", "0.0", "Darker and shiny, as after rain.", [0, 1])
opt("moss", "Moss", "slider", "0.0", "Green patches grow over everything.", [0, 1])
opt("pattern_size", "Size of Patterns", "slider", "1.0", "Wood, stone, bricks and the other built-in materials.", [0.2, 5])
opt("pattern_strong", "Strength of Patterns", "slider", "1.0", "0 is plain paint.", [0, 1])
opt("one_color", "Clay Look", "slider", "0.0", "Everything loses its colour and shows only its shape.", [0, 1])
opt("water_speed", "Speed of Water", "slider", "1.0", "", [0, 5])
opt("water_waves", "Height of Waves", "slider", "1.0", "", [0, 4])
opt("water_clear", "Clearness of Water", "slider", "0.28", "", [0, 0.9])
opt("glass_clear", "Clearness of Glass", "slider", "0.8", "", [0, 1])
opt_page = "Colors"
opt("brightness", "Brightness", "slider", "1.0", "", [0.2, 2])
opt("contrast", "Contrast", "slider", "1.0", "", [0.2, 2])
opt("saturation", "Colorfulness", "slider", "1.0", "0 is black and white.", [0, 2])
opt("tint", "Tint", "color", "1,1,1", "Colours the whole picture.", null)
opt("corners", "Dark Corners", "slider", "0.0", "", [0, 1])
opt("grain", "Film Grain", "slider", "0.0", "", [0, 0.5])
opt("fringe", "Color Fringes", "slider", "0.0", "Red and blue edges, like a cheap lens.", [0, 1])
opt("picture_gamma", "Gamma", "slider", "1.0", "Above 1 lifts the dark parts and leaves white alone.", [0.4, 2.5])
opt("warmth", "Warmth", "slider", "0.0", "Below 0 is cold like the moon, above 0 warm like a fire.", [-1, 1])
opt("hue_turn", "Turn All Colors", "slider", "0.0", "Degrees around the colour wheel.", [-180, 180])
opt("vibrance", "Liven Up Pale Colors", "slider", "0.0", "Strong colours stay as they are.", [-1, 1])
opt("lift", "Lift the Shadows", "slider", "0.0", "Black becomes grey, like an old photo.", [0, 0.5])
opt("dark_tint", "Tint of Dark Parts", "color", "1,1,1", "", null)
opt("light_tint", "Tint of Bright Parts", "color", "1,1,1", "", null)
opt("sepia", "Sepia", "slider", "0.0", "Brown like a very old photo.", [0, 1])
opt("negative", "Negative", "bool", "false", "Bright becomes dark.", null)
opt("two_inks", "Two Inks", "slider", "0.0", "Prints the picture with only the two colours below.", [0, 1])
opt("ink_dark", "Dark Ink", "color", "0.06,0.16,0.10", "", null)
opt("ink_light", "Light Ink", "color", "0.72,0.86,0.42", "", null)
opt("color_steps", "Steps per Color", "slider", "0", "Few steps look like an old computer. 0 means all colours.", [0, 32])
opt("corner_color", "Color of the Corners", "color", "0,0,0", "For Dark Corners.", null)
opt("corner_size", "Size of the Corners", "slider", "1.0", "", [0.2, 2.5])
opt("grain_size", "Size of the Grain", "slider", "1.0", "Pixels.", [1, 8])
opt_page = "Filters"
opt("sharpen", "Sharpen", "slider", "0.0", "", [0, 2])
opt("soft_focus", "Blur", "slider", "0.0", "Pixels.", [0, 12])
opt("miniature", "Miniature", "slider", "0.0", "Only a strip is sharp: big things look like toys.", [0, 1])
opt("miniature_at", "Sharp Strip at", "slider", "0.45", "0 is the bottom of the picture, 1 the top.", [0, 1])
opt("speed_blur", "Speed Blur", "slider", "0.0", "Everything rushes past, the middle stays sharp.", [0, 1])
opt("mosaic", "Mosaic", "slider", "0", "Pixels per square. 0 is off.", [0, 48])
opt("drawn_lines", "Drawn Outlines", "slider", "0.0", "A pencil line around everything, like a comic.", [0, 1])
opt("line_ink", "Color of the Outlines", "color", "0.03,0.03,0.05", "", null)
opt("halftone", "Comic Dots", "slider", "0.0", "Shadows made of printed dots.", [0, 1])
opt("halftone_size", "Size of the Dots", "slider", "6.0", "Pixels.", [3, 24])
opt("dither", "Dither", "slider", "0.0", "A fine pattern between the steps. Good with few Steps per Color.", [0, 1])
opt("scanlines", "Scan Lines", "slider", "0.0", "The dark lines of an old television.", [0, 1])
opt("scan_count", "How Many Lines", "slider", "240", "", [60, 720])
opt("scan_roll", "Lines Roll", "bool", "false", "", null)
opt("tube_dots", "Dots of the Tube", "slider", "0.0", "Red, green and blue dots of an old screen.", [0, 1])
opt("tube_curve", "Curved Screen", "slider", "0.0", "", [0, 1])
opt("lens_bulge", "Fisheye", "slider", "0.0", "Below 0 pulls the middle in.", [-1, 1])
opt("underwater", "Underwater", "slider", "0.0", "The picture sways.", [0, 1])
opt("underwater_speed", "Speed of the Swaying", "slider", "1.0", "", [0, 4])
opt("interference", "Interference", "slider", "0.0", "The picture jumps and breaks.", [0, 1])
opt("film_flicker", "Film Flicker", "slider", "0.0", "", [0, 1])
opt("film_dirt", "Scratches and Dust", "slider", "0.0", "", [0, 1])
opt("night_vision", "Night Vision", "slider", "0.0", "Green and much brighter.", [0, 1])
opt("cinema_bars", "Cinema Bars", "slider", "0.0", "Black bars above and below. Part of the height.", [0, 0.4])
opt("mirror_x", "Mirror Left and Right", "bool", "false", "", null)
opt_page = "Physics"
opt("gravity_times", "Gravity", "slider", "1.0", "Times what each scene says.", [0, 3])
opt("physics_rate", "Steps per Second", "slider", "60", "More is steadier for fast and small things, and costs more.", [30, 240])
opt("physics_rounds", "Accuracy", "slider", "8", "Rounds per step. High stacks stand better with more.", [2, 30])
opt("sleep_on", "Let Still Bodies Sleep", "bool", "true", "What lies still costs nothing until it is touched.", null)
opt("sleep_after", "Sleep After", "number", "0.6", "Seconds without moving.", null)
opt("sleep_below", "Counts as Still Below", "number", "0.03", "Energy of a body. Larger falls asleep earlier.", null)
opt("grip_times", "Friction", "slider", "1.0", "Times what each collider says. 0 is ice.", [0, 3])
opt("bounce_times", "Bounciness", "slider", "1.0", "Times what each collider says.", [0, 2])
opt("top_speed", "Speed Limit", "number", "0", "Metres per second no body gets faster than. 0 means no limit.", null)
opt("top_spin", "Spin Limit", "slider", "30", "Turns no faster than this. 6 is about once per second.", [1, 60])
opt("air_drag", "Thick Air", "slider", "0.0", "Slows every body down. 3 feels like water.", [0, 10])
opt("wind_x", "Wind Sideways", "slider", "0.0", "Pushes every body, metres per second faster each second.", [-20, 20])
opt("wind_z", "Wind Forwards", "slider", "0.0", "", [-20, 20])
opt("blast_times", "Explosions", "slider", "1.0", "Times the usual strength.", [0, 5])
opt("kick_times", "Kicks and Hits", "slider", "1.0", "", [0, 5])
opt("pile_fast", "Save Time in Big Piles", "bool", "true", "Calculates large collapses less exactly.", null)
opt("body_far", "Bodies Rest Beyond", "number", "0", "Metres from the camera. Further away nothing falls or rolls: much faster in huge scenes. 0 is off.", null)
opt("bottom", "Bottom of the World", "number", "0", "Metres below zero. What falls deeper is removed, a Player starts the scene again. 0 is off.", null)
opt_page = "NavMesh"
opt("nav_radius", "Radius", "slider", "0.35", "Half as wide as those who walk. They keep this far away from walls.", [0.1, 3])
opt("nav_height", "Height", "slider", "1.8", "How tall they are. They do not walk where the ceiling is lower.", [0.3, 6])
opt("nav_step", "Highest Step", "slider", "0.4", "Metres they can climb without a ramp: stairs and curbs.", [0.05, 2])
opt("nav_slope", "Steepest Slope", "slider", "45", "Degrees.", [5, 75])
opt("nav_cell", "Detail", "slider", "0.25", "Metres per square. Smaller is more exact and takes longer to bake.", [0.1, 1])
opt("nav_box", "Only This Area", "text", "", "For large scenes: x and z of two corners, such as 10, -60, 70, 5. Empty: the whole scene.", null)
opt_page = "Sound"
opt("sound_play", "Sound", "bool", "true", "", null)
opt("volume_all", "Master Volume", "slider", "1.0", "", [0, 1])
opt("volume_sounds", "Sound Effects", "slider", "1.0", "", [0, 1])
opt("volume_music", "Music", "slider", "1.0", "Sounds that play everywhere in a loop, and files set to Music.", [0, 1])
opt("reach_times", "Hearing Distance", "slider", "1.0", "Times the reach of every sound with a place.", [0.2, 3])
opt("voices_max", "Sounds at Once", "slider", "28", "With a place in the world.", [4, 28])
opt("echo_on", "Echo", "bool", "true", "Rooms may echo.", null)
opt("echo_base", "Echo Everywhere", "slider", "0.0", "Strength in every scene, until a script changes it.", [0, 1])
opt("echo_secs", "Echo Length", "slider", "1.5", "Seconds.", [0.1, 8])
opt("quiet_away", "Silent in the Background", "bool", "false", "No sound while another window has the keyboard.", null)
opt("volume_places", "Sounds With a Place", "slider", "1.0", "Volume of everything that has a place in the world.", [0, 2])
opt("volume_beeps", "Built-in Sounds", "slider", "1.0", "coin, jump, shot and the others that need no file.", [0, 2])
opt("sound_pitch", "Pitch", "slider", "1.0", "Of every sound.", [0.3, 3])
opt("sound_vary", "Vary Every Sound", "slider", "0.0", "The same sound twice never sounds quite the same.", [0, 0.5])
opt("sound_slow", "Slow Motion Slows Sounds", "bool", "false", "", null)
opt("sound_near", "Full Loudness Within", "slider", "0.06", "Part of the reach.", [0.01, 0.8])
opt("sound_fall", "How Sounds Fade", "choice", "even", "even is silent at the end of the reach, natural never quite.", ["even", "natural"])
opt("sound_walls", "Walls Swallow Sound", "slider", "1.0", "0 lets everything through.", [0, 1.5])
opt("sound_ears", "Ears Are At", "choice", "camera", "", ["camera", "player"])
opt("sound_fade", "Sound Fades In", "slider", "0.0", "Seconds at the start of a scene.", [0, 10])
opt("echo_bright", "Brightness of the Echo", "slider", "0.89", "0 is dull like a cellar, 1 clear like a church.", [0, 1])
opt("m_mutes", "M Switches the Sound", "bool", "false", "", null)
opt_page = "Input"
opt("mouse_times", "Mouse Speed", "slider", "1.0", "For looking around.", [0.1, 4])
opt("mouse_flip", "Turn Up and Down Around", "bool", "false", "Pulling the mouse back looks up.", null)
opt("mouse_flip_x", "Turn Left and Right Around", "bool", "false", "", null)
opt("mouse_high", "Up and Down", "slider", "1.0", "Times the speed sideways.", [0.1, 3])
opt("mouse_soft", "Smooth Looking", "slider", "0.0", "Calmer, but a little late.", [0, 0.95])
opt("look_keys", "Look With the Arrow Keys", "slider", "0", "Speed. 0 is off.", [0, 1500])
opt("walk_keys", "Walking Keys", "choice", "wasd", "zqsd suits French keyboards, ijkl left hands.", ["wasd", "zqsd", "esdf", "ijkl"])
opt("arrows_walk", "Arrow Keys Walk Too", "bool", "false", "", null)
opt("run_stays", "Shift Switches Running", "bool", "false", "Press once instead of holding it.", null)
opt("duck_stays", "Ctrl Switches Ducking", "bool", "false", "", null)
opt("always_run", "Always Run", "bool", "false", "Shift then walks.", null)
opt("wheel_times", "Mouse Wheel", "slider", "1.0", "", [0.1, 5])
opt("wheel_flip", "Turn the Wheel Around", "bool", "false", "", null)
opt("actions", "Actions", "actions", "", "Names for keys. A script asks key(\"jump\") and you decide here which keys and gamepad buttons that are. Click one, then press the new one. Backspace removes it.", null)
opt_page = "Gamepad"
opt("pad_on", "Gamepads", "bool", "true", "Can be plugged in while the game runs.", null)
opt("pad_plays", "Buttons Act as Keys", "bool", "true", "A is Space and Enter, X is E, the left stick is WASD, RT the left mouse button. Off: only your own actions know the buttons.", null)
opt("pad_look", "Look Speed", "slider", "900", "Of the right stick.", [100, 3000])
opt("pad_flip", "Turn Up and Down Around on the Stick", "bool", "false", "", null)
opt("pad_dead", "Dead Zone", "slider", "0.18", "So much a stick may stand off its middle before it counts. More for worn sticks.", [0, 0.6])
opt("pad_rumble", "Rumble", "slider", "1.0", "Times what scripts ask for. 0 is off.", [0, 2])
opt_page = "Build"
opt("build_name", "Name", "text", "", "Of the file Build Game makes. Empty: the name of the project.", null)
opt("build_version", "Version", "text", "1.0", "Written into the README.", null)
opt("build_author", "Made By", "text", "", "Written into the README.", null)
opt("build_note", "Words in the README", "text", "", "How to play, for example.", null)
opt("build_zip", "Pack It", "bool", "false", "Build Game with Arc also makes one .tar.gz file, ready to send.", null)
opt_page = ""
opt_own = 0

# ---- the files they are kept in ----
fn load_settings(path, own) then
  for s in all_settings then
    if s.own == own then
      s.now = s.usual
    end
  end
  for l in split_string(read_text(path), "\n") then
    var at = find_in(l, "\t")
    if at > 0 then
      for s in all_settings then
        if s.own == own and s.key == cut(l, 0, at) then
          s.now = checked(s, cut(l, at + 1, len_of(l)))
        end
      end
    end
  end
end
# A file edited by hand must not break anything: what makes no sense becomes the usual value.
fn checked(s, value) then
  if s.kind == "bool" then
    if value != "true" and value != "false" then
      return s.usual
    end
  elif s.kind == "number" or s.kind == "slider" then
    if not is_number(value) or len_of(split_string(value, ".")) > 2 or value == "." then
      return s.usual
    end
    if s.kind == "slider" then
      if to_float(value) < s.options[0] then
        return num(s.options[0])
      elif to_float(value) > s.options[1] then
        return num(s.options[1])
      end
    end
  elif s.kind == "choice" then
    if not contains(s.options, value) then
      return s.usual
    end
  elif s.kind == "color" then
    var p = split_string(value, ",")
    if len_of(p) != 3 then
      return s.usual
    end
    for w in p then
      if not is_number(w) then
        return s.usual
      end
    end
  end
  return value
end
fn save_settings(path, own) then
  var out = ""
  for s in all_settings then
    if s.own == own and s.now != s.usual then
      out = out + s.key + "\t" + s.now + "\n"
    end
  end
  if out != read_text(path) then
    write_text(path, out)
  end
end

# ---- settings of single files: "sounds/ding.wav" -> [[name, value], ...] ----
var file_marks = []
fn load_file_marks() then
  file_marks = []
  for l in split_string(read_text(PROJECT + "/files.txt"), "\n") then
    var p = split_string(l, "\t")
    if len_of(p) == 3 then
      put_mark(p[0], p[1], p[2])
    end
  end
end
fn save_file_marks() then
  var out = ""
  for f in file_marks then
    for v in f[1] then
      out = out + f[0] + "\t" + v[0] + "\t" + v[1] + "\n"
    end
  end
  if out != read_text(PROJECT + "/files.txt") then
    write_text(PROJECT + "/files.txt", out)
  end
end
fn mark_of(file, name, usual) then
  for f in file_marks then
    if f[0] == file then
      for v in f[1] then
        if v[0] == name then
          return v[1]
        end
      end
    end
  end
  return usual
end
fn mark_number(file, name, usual) then
  var v = mark_of(file, name, "")
  if v == "" or not is_number(v) then
    return usual
  end
  return to_float(v)
end
fn put_mark(file, name, value) then
  for f in file_marks then
    if f[0] == file then
      for v in f[1] then
        if v[0] == name then
          v[1] = value
          return 0
        end
      end
      append_list(f[1], [name, value])
      return 0
    end
  end
  append_list(file_marks, [file, [[name, value]]])
end
fn drop_mark(file, name) then          # name "" drops everything about the file
  var left = []
  for f in file_marks then
    if f[0] == file then
      var keep = []
      for v in f[1] then
        if v[0] != name and name != "" then
          append_list(keep, v)
        end
      end
      f[1] = keep
    end
    if len_of(f[1]) > 0 then
      append_list(left, f)
    end
  end
  file_marks = left
end
# "/any/where/ding.wav" -> "sounds/ding.wav"
fn mark_name(path) then
  var name = last_name(path)          # the same settings in whatever folder the file lies
  if ends_with(name, ".wav") then
    return "sounds/" + name
  elif ends_with(name, ".mesh") or ends_with(name, ".obj") or ends_with(name, ".land") or ends_with(name, ".shape") or ends_with(name, ".tiles") then
    return "models/" + name
  end
  return "textures/" + name
end
