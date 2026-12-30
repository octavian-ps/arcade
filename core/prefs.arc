# What the editor itself can be told, for all projects. The Hub uses the part about the looks.
import "./ui.arc"

opt_page = "General"
opt("autosave_on", "Autosave", "bool", "true", "Keeps a copy of unsaved work beside the project.", null)
opt("autosave_every", "Autosave Every", "slider", "30", "Seconds.", [5, 600])
opt("undo_steps", "Undo Steps", "number", "200", "How many changes can be taken back.", null)
opt("ask_trash", "Ask Before the Trash", "bool", "true", "One more click before a file moves to the trash.", null)
opt("reopen_scene", "Open the Last Scene", "bool", "true", "Off: always starts with main.", null)
opt("start_large", "Start With a Large Window", "bool", "true", "", null)
opt("play_shows", "Show the Game on Play", "bool", "true", "Brings the Game tab to the front.", null)
opt("play_large", "Game Fills the Window on Play", "bool", "false", "", null)
opt("end_shows", "Back to the Scene After Playing", "bool", "true", "", null)
opt("error_shows", "Jump to Errors", "bool", "true", "Opens the script and line that broke.", null)
opt("toasts_on", "Messages in the Picture", "bool", "true", "What happened appears at the bottom for a moment.", null)
opt("toast_secs", "Messages Stay", "slider", "3.5", "Seconds. Errors stay twice as long.", [1, 15])
opt("prefab_opens", "Open New Prefabs", "bool", "true", "A new prefab is shown alone right away.", null)
opt("script_attach", "New Scripts Go Onto the Selection", "bool", "true", "", null)
opt("console_max", "Lines in the Console", "number", "500", "Older ones are left out.", null)
opt("preview_loud", "Listening Volume", "slider", "0.8", "For sounds played in the editor.", [0, 1])
opt("error_beep", "Beep on Errors", "bool", "false", "Heard even when the Console is hidden.", null)
opt("idle_wait", "Rest While Nothing Happens", "slider", "250", "Milliseconds between two pictures. Larger saves power.", [20, 1000])
opt("edit_fps", "Most Pictures per Second", "number", "0", "Of the editor. 0 means as many as the screen shows.", null)
opt("test_mute", "Silent While Testing", "bool", "false", "Games started in the editor make no sound.", null)
opt("test_speed", "Speed While Testing", "slider", "1.0", "Only in the editor, the finished game is not changed.", [0.1, 4])
opt("test_sharp", "Sharpness While Testing", "slider", "1.0", "Below 1 the Game tab is softer and faster.", [0.25, 1])
opt("test_fps", "Show Pictures per Second", "bool", "false", "In the corner of the Game tab.", null)
opt_page = "New Objects"
opt("new_color", "Color", "color", "0.8,0.8,0.8", "", null)
opt("new_look", "Material", "choice", "plain", "", ["plain", "metal", "wood", "stone", "grass", "checks", "brick", "concrete", "rust", "tiles", "water", "marble", "glass"])
opt("new_size", "Size", "number", "1.0", "Metres.", null)
opt("new_far", "Distance From the View", "slider", "8.0", "Metres in front of the Scene view.", [2, 60])
opt("new_collider", "With a Collider", "bool", "true", "So players do not walk through it.", null)
opt("new_body", "Falls at Once", "bool", "false", "Gets a Physics Body.", null)
opt("new_light", "Color of Lights", "color", "1,0.8,0.5", "", null)
opt("new_light_power", "Strength of Lights", "slider", "1.0", "", [0.1, 8])
opt("new_light_reach", "Reach of Lights", "slider", "1.0", "", [0.1, 10])
opt("new_sky", "Sky of New Scenes", "choice", "Usual", "", ["Usual", "Day", "Sunset", "Overcast", "Night", "Thick Fog", "Horror", "Space"])
opt("new_script", "New Arc Scripts Contain", "choice", "example", "", ["example", "only the functions", "nothing"])
opt("place_turn", "Turn Placed Prefabs", "slider", "0", "By chance, up to so many degrees. Makes forests look natural.", [0, 360])
opt("place_vary", "Vary Their Size", "slider", "0.0", "By chance, up to this part.", [0, 0.8])
opt_page = "Appearance"
opt("theme", "Theme", "choice", "dark", "", ["dark", "black", "soft", "light"])
opt("accent", "Accent Color", "color", "0.227,0.475,0.733", "Selected rows, active tabs and switched-on tools.", null)
opt("ui_scale", "Size of Everything", "slider", "1.0", "Larger text and buttons.", [0.75, 2])
opt("ui_font", "Font", "text", "Noto Sans", "Any font of this computer.", null)
opt("tips_on", "Tips Under the Mouse", "bool", "true", "", null)
opt("tip_wait", "Tips After", "slider", "0.55", "Seconds.", [0, 3])
opt("status_on", "Status Line", "bool", "true", "The row at the bottom.", null)
opt("toast_top", "Messages at the Top", "bool", "false", "Otherwise at the bottom.", null)
opt("panel_tint", "Tint of the Panels", "color", "0.2,0.4,1", "", null)
opt("panel_tinted", "Strength of That Tint", "slider", "0.0", "", [0, 1])
opt("panel_light", "Brightness of the Panels", "slider", "1.0", "", [0.4, 1.6])
opt("text_light", "Brightness of the Text", "slider", "1.0", "", [0.6, 1.3])
opt("round_corners", "Round Corners", "slider", "3.0", "Buttons and fields. 0 is square.", [0, 9])
opt("bar_width", "Width of Scroll Bars", "slider", "9", "", [4, 20])
opt("tab_high", "Height of the Tabs", "slider", "25", "", [22, 40])
opt("tab_icons", "Pictures on the Tabs", "bool", "true", "", null)
opt("menu_shade", "Shadow Under Menus", "slider", "0.35", "", [0, 1])
opt("prefab_ink", "Color of Prefabs", "color", "0.482,0.682,0.98", "In the Hierarchy.", null)
opt("error_ink", "Color of Errors", "color", "1,0.431,0.376", "", null)
opt("axis_x", "Color of X", "color", "0.859,0.243,0.114", "", null)
opt("axis_y", "Color of Y", "color", "0.604,0.953,0.282", "", null)
opt("axis_z", "Color of Z", "color", "0.227,0.478,0.973", "", null)
opt("thumb_size", "Pictures in the Project Panel", "slider", "72", "", [48, 112])
opt("thumb_turn", "Turn Those Pictures", "slider", "32", "Degrees.", [-180, 180])
opt("thumb_back", "Behind Those Pictures", "color", "0.176,0.176,0.176", "", null)
opt("addon_files", "Files of Add-ons", "bool", "true", "The Project panel shows what add-ons bring along.", null)
opt("edit_msaa", "Smooth Edges", "choice", "4", "Counts after the next start.", ["0", "2", "4", "8"])
opt("edit_vsync", "Wait for the Screen", "bool", "true", "Counts after the next start.", null)
opt_page = "Scene View"
opt("grid_on", "Grid", "bool", "true", "", null)
opt("grid_step", "Grid Size", "number", "1.0", "Metres between two lines.", null)
opt("grid_strong", "Grid Strength", "slider", "1.0", "", [0.1, 3])
opt("grid_color", "Grid Color", "color", "0.8,0.82,0.85", "", null)
opt("grid_count", "Grid Squares", "slider", "50", "To each side.", [10, 150])
opt("grid_bold", "Bold Line Every", "slider", "10", "", [2, 20])
opt("grid_high", "Grid Height", "number", "0.0", "Metres. For building on another floor.", null)
opt("gizmos_on", "Gizmos and Icons", "bool", "true", "", null)
opt("all_colliders", "Show All Colliders", "bool", "false", "", null)
opt("view_stats", "Show How Much Is Drawn", "bool", "false", "", null)
opt("lod_view", "Simpler From Afar", "bool", "true", "The Scene view uses the coarser models of LOD Groups and of the project setting too.", null)
opt("handle_size", "Size of the Handles", "slider", "1.0", "Arrows, rings and squares.", [0.5, 2.5])
opt("icon_size", "Size of the Icons", "slider", "26", "Lamps, cameras and sounds in the scene.", [10, 60])
opt("line_width", "Outline Width", "slider", "2.0", "Around what is selected.", [0.5, 6])
opt("names_on", "Names Over Objects", "bool", "false", "", null)
opt("reach_on", "Show What Components Reach", "bool", "true", "Zones, ways and light cones of the selected object.", null)
opt("icon_far", "Icons Disappear After", "number", "0", "Metres. 0 is never.", null)
opt("compass_on", "Compass", "bool", "true", "The three axes in the corner.", null)
opt("compass_size", "Size of the Compass", "slider", "30", "", [18, 44])
opt("strip_on", "Tools at the Left Edge", "bool", "true", "Their keys work without it too.", null)
opt("hull_ink", "Color of Colliders", "color", "0.55,0.95,0.5", "", null)
opt("zone_ink", "Color of Triggers", "color", "0.98,0.8,0.25", "", null)
opt("view_filters", "Show the Filters of the Game", "bool", "false", "What the pages Colors and Filters do to the picture.", null)
opt("live_effects", "Effects Move", "bool", "true", "Particle effects of the selected object play in the Scene view.", null)
opt("view_fog", "Fog", "bool", "true", "The game keeps its fog.", null)
opt("pick_color", "Outline Color", "color", "1,0.541,0.122", "", null)
opt("whole_prefab", "First Click Takes the Whole Prefab", "bool", "true", "Off: at once the part under the mouse.", null)
opt("cam_preview", "Camera Preview", "bool", "true", "A small picture of what the selected camera sees.", null)
opt("preview_size", "Preview Size", "slider", "0.28", "Part of the width.", [0.12, 0.6])
opt("view_shadows", "Shadows", "bool", "true", "Off: faster in huge scenes. The game keeps its shadows.", null)
opt("view_bloom", "Bloom", "bool", "true", "The game keeps its bloom.", null)
opt("work_auto", "Work Light in Dark Scenes", "bool", "true", "Switches itself on when a dark scene is opened.", null)
opt("work_strong", "Work Light Strength", "slider", "1.0", "", [0.3, 2.5])
opt("viewer_spin", "Viewer Turns by Itself", "slider", "30", "Degrees per second, when switched on there.", [5, 180])
opt("viewer_color", "Background of the Viewer", "color", "0.3,0.33,0.37", "", null)
opt("viewer_light", "Light in the Viewer", "slider", "1.0", "", [0.2, 3])
opt_page = "Navigation"
opt("view_angle", "Field of View", "slider", "62", "Degrees, only for the Scene view.", [20, 110])
opt("scene_menu", "Menu on a Right Click", "bool", "true", "A short right click in the Scene view opens a menu. Held down, it flies.", null)
opt("fly_speed", "Fly Speed", "slider", "7.0", "Metres per second with the right mouse button and WASD.", [0.5, 60])
opt("fly_fast", "Faster With Shift", "slider", "3.0", "Times.", [1.5, 12])
opt("fly_turn", "Mouse Speed", "slider", "0.2", "Degrees per point while flying.", [0.02, 1])
opt("fly_flip", "Turn Up and Down Around", "bool", "false", "", null)
opt("orbit_turn", "Orbit Speed", "slider", "0.35", "Alt and left mouse button.", [0.05, 1.5])
opt("orbit_flip", "Turn Orbiting Around", "bool", "false", "", null)
opt("pan_flip", "Turn Panning Around", "bool", "false", "", null)
opt("pan_speed", "Pan Speed", "slider", "1.0", "Middle mouse button.", [0.2, 4])
opt("zoom_speed", "Zoom Speed", "slider", "1.0", "Mouse wheel.", [0.1, 5])
opt("zoom_flip", "Turn the Wheel Around", "bool", "false", "", null)
opt("zoom_mouse", "Zoom Towards the Mouse", "bool", "false", "Otherwise towards the middle.", null)
opt("wheel_flies", "Wheel Changes the Fly Speed", "bool", "true", "While the right mouse button is held.", null)
opt("fly_soft", "Smooth Flying", "slider", "0.0", "Speeds up and slows down gently.", [0, 0.97])
opt("frame_times", "Distance of Frame Selected", "slider", "1.0", "", [0.4, 4])
opt("nudge", "Step of the Nudge Keys", "number", "0.1", "Metres. The keys are on the page Shortcuts.", null)
opt_page = "Snapping"
opt("snap_on", "Always Snap", "bool", "false", "Otherwise only while Ctrl is held.", null)
opt("snap_size", "Move", "number", "0.5", "Metres.", null)
opt("snap_turn", "Rotate", "number", "15", "Degrees.", null)
opt("snap_scale", "Scale", "number", "0.25", "", null)
opt("snap_fine", "Smallest Step Without Snapping", "slider", "0.05", "", [0.001, 0.25])
opt("snap_place", "Snap What Is Dropped", "bool", "false", "Things dragged into the scene land on whole steps.", null)
opt("local_axes", "Handles Follow the Object", "bool", "false", "Off: they follow the world.", null)
opt("place_collider", "Collider for Placed Models", "choice", "exact", "What a model gets when it is dragged into the scene. A model can have its own rule.", ["exact", "box", "none"])
opt_page = "Script Editor"
opt("code_size", "Text Size", "slider", "14", "", [9, 32])
opt("code_font", "Font", "text", "monospace", "One whose letters are all equally wide.", null)
opt("code_tab", "Indent By", "choice", "2", "Spaces for Tab and for new blocks.", ["2", "3", "4", "8"])
opt("code_numbers", "Line Numbers", "bool", "true", "", null)
opt("code_line", "Mark the Current Line", "bool", "true", "", null)
opt("code_indent", "Indent New Lines", "bool", "true", "", null)
opt("code_dots", "Show Spaces", "bool", "false", "A dot for every space at the start of a line.", null)
opt("code_high", "Line Height", "slider", "1.43", "Times the text size.", [1.1, 2.4])
opt("code_pairs", "Close Brackets and Quotes", "bool", "false", "", null)
opt("code_guides", "Lines for Blocks", "bool", "false", "Thin lines that show what belongs together.", null)
opt("code_rule", "Line at Column", "number", "0", "0 is none. 80 or 100 help to keep lines short.", null)
opt("code_same", "Mark the Same Word", "bool", "true", "Everywhere the word under the cursor stands.", null)
opt("code_cursor", "Cursor Width", "slider", "2", "", [1, 8])
opt("code_wheel", "Lines per Wheel Step", "slider", "3", "", [1, 15])
opt("code_trim", "Remove Spaces at Line Ends", "bool", "false", "When a script is saved.", null)
opt("explain_errors", "Explain Errors", "bool", "true", "When a script breaks, the Console shows why, and all values of that moment. Off runs scripts a little faster.", null)
opt("code_check", "Check on Saving", "bool", "true", "Marks the line with a mistake at once.", null)
opt("code_back", "Background", "color", "0.122,0.122,0.122", "", null)
opt("code_app", "Other Program", "text", "", "Opens scripts with this command instead, for example code or kate.", null)
opt("ink_word", "Color of Words", "color", "0.42,0.63,0.93", "fn, if, then, end...", null)
opt("ink_api", "Color of Commands", "color", "0.40,0.80,0.72", "", null)
opt("ink_text", "Color of Text", "color", "0.84,0.62,0.50", "", null)
opt("ink_number", "Color of Numbers", "color", "0.71,0.82,0.66", "", null)
opt("ink_note", "Color of Comments", "color", "0.45,0.60,0.40", "", null)
opt_page = "Blender"
opt("blender_path", "Program", "text", "", "Where Blender is. Empty: found by itself.", null)
opt("blender_picture", "Size of Baked Pictures", "choice", "1024", "Pixels, for models that need their colours baked.", ["256", "512", "1024", "2048", "4096"])
opt_page = "Shortcuts"
fn key_opt(action, title, usual, anywhere, repeats) then
  opt("key " + action, title, "keys", usual, "", [action, anywhere, repeats])
end
key_opt("play", "Play / Stop", "f5 ctrl+p", 1, 0)
key_opt("pause", "Pause", "f6", 1, 0)
key_opt("step", "Step", "f7", 1, 1)
key_opt("save", "Save", "ctrl+s", 1, 0)
key_opt("find", "Search Everything", "ctrl+k", 1, 0)
key_opt("settings", "Settings", "ctrl+,", 1, 0)
key_opt("undo", "Undo", "ctrl+z", 0, 1)
key_opt("redo", "Redo", "ctrl+y ctrl+shift+z", 0, 1)
key_opt("copy", "Copy", "ctrl+c", 0, 0)
key_opt("paste", "Paste", "ctrl+v", 0, 0)
key_opt("double", "Duplicate", "ctrl+d", 0, 0)
key_opt("repeat", "Repeat in a Row", "ctrl+r", 0, 0)
key_opt("delete", "Delete", "delete", 0, 0)
key_opt("rename", "Rename", "f2", 0, 0)
key_opt("select all", "Select All", "ctrl+a", 0, 0)
key_opt("tool hand", "View Tool", "q", 0, 0)
key_opt("tool move", "Move Tool", "w", 0, 0)
key_opt("tool rotate", "Rotate Tool", "e", 0, 0)
key_opt("tool scale", "Scale Tool", "r", 0, 0)
key_opt("frame", "Frame Selected", "f", 0, 0)
key_opt("to ground", "Drop to Ground", "end", 0, 1)
key_opt("align", "Align With View", "ctrl+shift+f", 0, 0)
key_opt("hide", "Hide in Editor", "h", 0, 0)
key_opt("isolate", "Show Only This", "shift+h", 0, 0)
key_opt("show all", "Show All", "alt+h", 0, 0)
key_opt("from front", "View From Front", "1", 0, 0)
key_opt("from side", "View From Side", "3", 0, 0)
key_opt("from top", "View From Top", "7", 0, 0)
key_opt("flip grid_on", "Grid", "g", 0, 0)
key_opt("flip snap_on", "Snapping", "n", 0, 0)
key_opt("flip local_axes", "World or Object Axes", "x", 0, 0)
key_opt("work light", "Work Light", "l", 0, 0)
key_opt("flip all_colliders", "Colliders", "c", 0, 0)
key_opt("flip view_stats", "Statistics", "", 0, 0)
key_opt("add empty", "Create Empty", "ctrl+shift+n", 0, 0)
key_opt("add child", "Create Empty Child", "alt+shift+n", 0, 0)
key_opt("component ", "Add Component", "ctrl+shift+a", 0, 0)
key_opt("new script", "New Arc Script", "", 0, 0)
key_opt("export", "Build Game", "ctrl+b", 0, 0)
key_opt("refresh", "Refresh Files", "", 0, 0)
key_opt("new prefab", "New Prefab", "ctrl+shift+p", 0, 0)
key_opt("make prefab", "Prefab From Selection", "", 0, 0)
key_opt("new scene", "New Scene", "", 0, 0)
key_opt("import", "Import Files", "ctrl+i", 0, 0)
key_opt("back", "Back From a Prefab", "", 0, 0)
key_opt("project settings", "Project Settings", "", 1, 0)
key_opt("add box", "Create Cube", "", 0, 0)
key_opt("add ball", "Create Sphere", "", 0, 0)
key_opt("add capsule", "Create Capsule", "", 0, 0)
key_opt("add cylinder", "Create Cylinder", "", 0, 0)
key_opt("add light", "Create Point Light", "", 0, 0)
key_opt("add spot", "Create Spot Light", "", 0, 0)
key_opt("add camera", "Create Camera", "", 0, 0)
key_opt("unparent", "Clear Parent", "", 0, 0)
key_opt("pick parent", "Select the Parent", "shift+up", 0, 0)
key_opt("pick kids", "Select the Children", "shift+down", 0, 0)
key_opt("pick others", "Invert the Selection", "ctrl+shift+i", 0, 0)
key_opt("pick alike", "Select All With This Name", "ctrl+shift+l", 0, 0)
key_opt("nudge left", "Nudge Left", "left", 0, 1)
key_opt("nudge right", "Nudge Right", "right", 0, 1)
key_opt("nudge ahead", "Nudge Away", "up", 0, 1)
key_opt("nudge near", "Nudge Closer", "down", 0, 1)
key_opt("nudge up", "Nudge Up", "pageup", 0, 1)
key_opt("nudge down", "Nudge Down", "pagedown", 0, 1)
key_opt("turn left", "Turn 90 Degrees Left", "", 0, 0)
key_opt("turn right", "Turn 90 Degrees Right", "", 0, 0)
key_opt("no turn", "Stand Straight", "", 0, 0)
key_opt("usual size", "Size Back to 1", "", 0, 0)
key_opt("from back", "View From Back", "ctrl+1", 0, 0)
key_opt("from left", "View From Left", "ctrl+3", 0, 0)
key_opt("from below", "View From Below", "ctrl+7", 0, 0)
key_opt("wire", "Wireframe", "z", 0, 0)
key_opt("flip gizmos_on", "Gizmos and Icons", "", 0, 0)
key_opt("flip names_on", "Names Over Objects", "", 0, 0)
key_opt("flip view_filters", "Filters in the Scene View", "", 0, 0)
key_opt("window Scene", "Show Scene", "", 1, 0)
key_opt("window Game", "Show Game", "", 1, 0)
key_opt("window Script", "Show Script", "", 1, 0)
key_opt("window Project", "Show Project", "", 1, 0)
key_opt("window Console", "Show Console", "", 1, 0)
key_opt("window Animation", "Show Animation", "ctrl+6", 1, 0)
key_opt("window Animator", "Show Animator", "", 1, 0)
key_opt("window Lighting", "Show Lighting", "ctrl+8", 1, 0)
key_opt("window Particles", "Show Particles", "", 1, 0)
key_opt("window UI", "Show UI", "", 1, 0)
key_opt("window Navigation", "Show Navigation", "", 1, 0)
key_opt("window Mixer", "Show Mixer", "", 1, 0)
key_opt("window Shader", "Show Shader", "", 1, 0)
key_opt("window Profiler", "Show Profiler", "", 1, 0)
key_opt("bake", "Bake Light", "", 0, 0)
key_opt("new clip", "New Animation Clip", "", 0, 0)
key_opt("large", "Panel Fills the Window", "shift+space", 0, 0)
key_opt("hub", "Open the Hub", "", 1, 0)
opt_page = ""

var PREFS_FILE = CONFIG + "/settings.txt"
var prefs_dirty = 0              # 1 = the editor's settings changed, 2 = the project's, 4 = those of a file
fn load_prefs() then
  load_settings(PREFS_FILE, 0)
end
# Writes what changed, once the hand is off the mouse.
fn keep_prefs() then
  if prefs_dirty == 0 or button[1] then
    return 0
  end
  if prefs_dirty - to_int(prefs_dirty / 2) * 2 == 1 then
    call(libc, "mkdir", [I, S, I], [cut(CONFIG, 0, len_of(CONFIG) - 7), 493])
    call(libc, "mkdir", [I, S, I], [CONFIG, 493])
    save_settings(PREFS_FILE, 0)
  end
  if to_int(prefs_dirty / 2) - to_int(prefs_dirty / 4) * 2 == 1 then
    save_settings(PROJECT + "/project.txt", 1)
  end
  if prefs_dirty >= 4 then
    save_file_marks()
  end
  prefs_dirty = 0
  apply_all()                      # sizes wait until the slider is let go
end
fn mark_dirty(what) then
  if to_int(prefs_dirty / what) - to_int(prefs_dirty / (what * 2)) * 2 == 0 then
    prefs_dirty = prefs_dirty + what
  end
end

# ---- the looks: fonts, sizes and colours ----
var font_state = ""
fn apply_look() then
  UI_SCALE = setting("ui_scale")
  read_window_size()
  var state = join([num(UI_SCALE), setting("ui_font"), setting("code_font"), num(setting("code_size")), num(win_w / (ui_w + 0.0))], "|")
  if state != font_state then
    font_state = state
    var name = setting("ui_font")
    f_ui = make_font(font_path(name), 13)
    f_small = make_font(font_path(name), 11)
    f_bold = make_font(font_path(name + ":bold"), 13)
    f_code = make_font(font_path(setting("code_font")), setting("code_size"))
  end
  THEME = setting("theme")
  ACCENT = setting("accent")
  TINT = [setting("panel_tint"), setting("panel_tinted"), setting("panel_light"), setting("text_light")]
  mix_colors()
  C_BLUE = own_ink("prefab_ink")
  C_RED = own_ink("error_ink")
  AXIS_INK = [own_ink("axis_x"), own_ink("axis_y"), own_ink("axis_z")]
  TIP_WAIT = setting("tip_wait")
  if not setting("tips_on") then
    TIP_WAIT = 1000000
  end
end

fn own_ink(key) then
  if THEME == "light" then
    return themed(setting(key))
  end
  return setting(key)
end
# ---- shortcuts: "ctrl+shift+s", several separated by a space ----
fn combo_hit(combo, list) then
  if combo == "" then
    return 0
  end
  for one in split_string(combo, " ") then
    var p = split_string(one, "+")
    var name = p[len_of(p) - 1]
    if held[352] == contains(p, "ctrl") and held[353] == contains(p, "shift") and held[354] == contains(p, "alt") and is_key(name) then
      if was_hit(list, name) then
        return 1
      end
    end
  end
  return 0
end
fn combo_words(combo) then       # the first one, the way menus show it
  var out = []
  for w in split_string(split_string(combo, " ")[0], "+") then
    if w != "" then
      append_list(out, upper_first(w))
    end
  end
  return join(out, "+")
end
fn upper_first(w) then
  var b = char_at(w, 0)
  if b >= 97 and b <= 122 then
    return char_to_string(b - 32) + cut(w, 1, len_of(w))
  end
  return w
end
fn key_for(action) then
  for s in all_settings then
    if s.kind == "keys" then
      if s.options[0] == action then
        return combo_words(s.now)
      end
    end
  end
  return ""
end
# What was pressed now, as text, or "".
fn pressed_combo() then
  for k in fresh then
    if k < 350 or k > 360 then
      var name = key_word(k)
      if name != "" and name != "esc" and name != "backspace" and cut(name, 0, 5) != "mouse" then
        return ["", "ctrl+"][held[352]] + ["", "alt+"][held[354]] + ["", "shift+"][held[353]] + name
      end
    end
  end
  return ""
end
