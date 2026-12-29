# The Lighting panel: everything about light in one place, and the button that bakes it. The work is done in light.arc.
import "./states_panel.arc"

# Ready moods. Each sets the three pages below, and nothing else.
var LIGHT_PAGES = ["Volumetric Light", "Shadows and Shading", "Bounced Light"]
var REAL_LIGHT = [["shading", "real"], ["shadow_kind", "real"], ["sun_parts", "3"], ["lamp_pictures", "16"], ["ao_strong", "0.8"]]
var LIGHT_MOODS = [
  ["Classic", "Simple and fast", []],
  ["Realistic", "Soft, true shadows", REAL_LIGHT],
  ["Sun Rays", "Rays through windows", with_all(REAL_LIGHT, [["air_light", "0.25"], ["air_forward", "0.6"]])],
  ["Cinema Haze", "Beams in smoke", with_all(REAL_LIGHT, [["air_light", "0.35"], ["air_uneven", "0.7"], ["air_lamps", "4"], ["ao_strong", "1"]])],
  ["Ground Mist", "Fog on the ground", with_all(REAL_LIGHT, [["air_light", "1.5"], ["air_height", "0.8"], ["air_uneven", "0.9"], ["air_forward", "0.3"]])]
]
fn use_mood(name) then
  for s in all_settings then
    if contains(LIGHT_PAGES, s.page) and cut(s.key, 0, 3) != "gi_" and s.key != "mirror_detail" then
      s.now = s.usual
    end
  end
  for m in LIGHT_MOODS then
    if m[0] == name then
      for p in m[2] then
        setting_named(p[0]).now = p[1]
      end
    end
  end
  mark_dirty(2)
  apply_all()
  say("Light: " + name)
end

# Which objects never move: nothing on them belongs to these groups, and no script of the project.
fn never_moves(t) then
  for p in t.parts then
    if p.on then
      var e = entry_of(p.kind)
      if e == null then
        return false
      end
      if contains(["Physics", "Joints", "Movement", "Animation", "Player", "Enemies", "Scripts"], e.group) or contains(["collectible", "door", "projectile", "gun", "color_cycle", "pulse", "animation_player"], p.kind) then
        return false
      end
    end
  end
  return true
end
still_test = never_moves

var light_top = 0.0
var light_checked = 0.0          # when it was last compared with the scene
var light_old = false
var probes_shown = false
var probe_list = 0               # the command that draws the little balls
var probe_list_of = 0            # and the picture of the probes it was made for
fn lighting_panel(x, y, w, h) then
  if over(x, y, w, h) then
    light_top = light_top - wheel * 40
  end
  var inner = w - BAR_W
  window_clip(x, y, inner, h)
  ins_x = x
  ins_w = clamp(inner, 200, 700)
  ins_y = y - light_top
  bake_card()
  if card("Mood", "burst", null, null, "Sets the cards below at once.") then
    for m in LIGHT_MOODS then
      if ui_button(m[0], ins_x + 18, ins_y, 96, 20) then
        use_mood(m[0])
      end
      label(fit(m[1], ins_w - 140), ins_x + 124, ins_y + 14, C_DIM)
      ins_y = ins_y + 24
    end
    ins_y = ins_y + 4
  end
  for page in LIGHT_PAGES then
    if card(page, ["burst", "ball", "light"][index_in(LIGHT_PAGES, page)], null, null, "") then
      for s in all_settings then
        if s.page == page then
          if ins_y > y - 60 and ins_y < y + h then
            var room = ins_w
            ins_w = ins_w - 20                    # for the cross that takes a change back
            setting_row(s)
            ins_w = room
          else
            ins_y = ins_y + 23
          end
        end
      end
      ins_y = ins_y + 5
    end
  end
  if card("Sun and Sky", "globe", null, null, "The sun, the sky and the fog of this scene.") then
    if ui_button("Open in the Inspector", ins_x + 18, ins_y, 160, 20) then
      sel = 0
      also = []
      look_file = null
      show_tab("Inspector")
    end
    ins_y = ins_y + 26
  end
  window_unclip()
  var full = ins_y + light_top - y + 10
  light_top = clamp(light_top, 0, clamp(full - h, 0, 99999))
  light_top = scrollbar("lighting bar", x + inner, y, h, full, light_top)
end
fn bake_card() then
  if not card("Bake", "light", [["delete light", "Delete Baked Light"]], null, "Works out how light bounces from wall to wall, once and for all. The game then shows it for almost nothing.") then
    return 0
  end
  if gi_bake != null then
    var part = gi_bake.done / (gi_bake.all + 0.0)
    fill(C_LINE, ins_x + 18, ins_y, ins_w - 110, 20)
    fill(C_ACCENT, ins_x + 18, ins_y, floor((ins_w - 110) * part), 20)
    label("Bounce " + to_string(gi_bake.round + 1) + " of " + to_string(gi_bake.rounds) + ",  " + to_string(to_int(part * 100)) + " %", ins_x + 26, ins_y + 14, C_WHITE)
    if ui_button("Stop", ins_x + ins_w - 84, ins_y, 70, 20) then
      do_action("stop bake")
    end
    ins_y = ins_y + 28
    return 0
  end
  if ui_button("Bake Light", ins_x + 18, ins_y, 110, 24) then
    do_action("bake")
  end
  if gi != null then
    probes_shown = ui_check(probes_shown, ins_x + 142, ins_y + 4)
    label("Show Probes", ins_x + 164, ins_y + 16, C_TEXT)
  end
  ins_y = ins_y + 32
  var words = gi_note
  if GI_MODE == "realtime" then
    words = "Bounced Light is realtime: the game works it out while it runs, and baking is not needed."
  elif GI_MODE == "off" then
    words = "Bounced Light is off, so baked light is not shown. Switch it on below."
  elif gi == null and words == "" then
    words = "This scene has no baked light yet. Objects that stand still catch and pass on light. Moving ones receive it."
  elif gi != null then
    if perf_counter() - light_checked > 1.0 then
      light_checked = perf_counter()
      light_old = scene_key() != gi.key
    end
    if light_old then
      words = "The scene has changed since it was baked. Bake again."
    elif words == "" then
      words = to_string(gi.count[0] * gi.count[1] * gi.count[2]) + " light probes and " + to_string(len_of(gi.mirrors)) + " reflections are baked."
    end
  end
  ins_y = ins_y + 6 + paragraph(words, ins_x + 18, ins_y, ins_w - 34, C_DIM)
end
fn light_action(what) then
  if what == "bake" then
    if inside_prefab != "" then
      say("Go back to the scene first. Light is baked for whole scenes.")
    elif GI_MODE != "baked" then
      put_setting("gi_mode", "baked")
      apply_all()
      light_action("bake")
    else
      light_scene = scene_file
      if not start_bake() then
        complain(gi_note)
      end
      light_checked = 0.0
    end
  elif what == "stop bake" then
    stop_bake()
    load_light(scene_file)             # what was there before
    say("Stopped baking.")
  elif what == "delete light" then
    stop_bake()
    call(libc, "unlink", [I, S], [light_path(scene_file)])
    load_light(scene_file)
    say("Deleted the baked light of " + scene_file + ".")
  end
end
# Once per picture: bakes a little further while everything else stays usable.
fn bake_tick() then
  if gi_bake != null then
    lively = true
    bake_some(0.045)
    if gi_bake == null then
      say(gi_note)
    end
    unclip()
    begin_2d()
  end
end
# Little balls that show what every probe has caught, inside the 3D picture.
fn draw_probes() then
  if not probes_shown or gi == null or not gi_show then
    return 0
  end
  if gi.pics[0] != probe_list_of then
    if probe_list == 0 then
      probe_list = next_list
      next_list = next_list + 1
    end
    probe_list_of = gi.pics[0]
    var ball = mesh_for("ball")
    var size = clamp(gi.step[0], 0.3, 1.2) * 0.16
    gl_ii("glNewList", probe_list, 4864)
    c_run(color_f, SIG_FFF, [0.95, 0.95, 0.95])
    material(0, 0)
    for i in range(0, gi.count[0]) then
      for j in range(0, gi.count[1]) then
        for k in range(0, gi.count[2]) then
          push()
          translate(gi.from[0] + i * gi.step[0], gi.from[1] + j * gi.step[1], gi.from[2] + k * gi.step[2])
          scale(size, size, size)
          draw_list(ball)
          pop()
        end
      end
    end
    end_list()
  end
  set1(u_pics, 0)
  draw_list(probe_list)
end
