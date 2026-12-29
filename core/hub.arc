# The Hub: choose a project, or make a new one from a template.
import "./ui.arc"
import "./prefs.arc"

var ROOT = getenv("ENGINE_ROOT")
var page = "Projects"
var projects = []               # [when, folder, name, picture, exists]
var templates = []              # [folder name, title, kind, description, picture, order]
var chosen = 0
var new_name = "My Game"
var new_place = ""
var note = ""
var note_bad = false
var browsing = false
var leaving = 0.0
var hub_find = ""
var list_top = 0.0
var C_ARC = shade("5FD0FF")
var f_big = null
var f_mid = null

fn set_env(name, value) then
  call(libc, "setenv", [I, S, S, I], [name, value, 1])
end
fn last_part(path) then
  var p = split_string(path, "/")
  return p[len_of(p) - 1]
end
fn tell(words, bad) then
  note = words
  note_bad = bad
end
fn read_hub() then
  for p in projects then
    if p[3] != 0 then
      put_int(size_buf, p[3])
      call(gl, "glDeleteTextures", [V, I, P], [1, size_buf])
    end
  end
  projects = []
  for p in read_projects() then
    append_list(projects, [p[0], p[1], last_part(p[1]), load_picture(p[1] + "/thumb.rgb"), exists(p[1] + "/main.scene")])
  end
end
fn read_templates() then
  for name in list_files(ROOT + "/templates", "") then
    var path = ROOT + "/templates/" + name
    var t = [name, name, "", "", load_picture(path + "/thumb.rgb"), 99]
    for l in split_string(read_text(path + "/template.txt"), "\n") then
      var at = find_in(l, "=")
      if at > 0 then
        var word = trim(cut(l, 0, at))
        var value = trim(cut(l, at + 1, len_of(l)))
        if word == "name" then
          t[1] = value
        elif word == "kind" then
          t[2] = value
        elif word == "description" then
          t[3] = value
        elif word == "order" then
          t[5] = to_int(value)
        end
      end
    end
    append_list(templates, t)
    var i = len_of(templates) - 1
    while i > 0 then
      if templates[i - 1][5] <= templates[i][5] then
        break
      end
      var swap = templates[i]
      templates[i] = templates[i - 1]
      templates[i - 1] = swap
      i = i - 1
    end
  end
end
fn usual_place() then
  for p in projects then
    if p[4] and find_in(p[1], ROOT + "/") < 0 then
      return cut(p[1], 0, len_of(p[1]) - len_of(p[2]) - 1)
    end
  end
  system("xdg-user-dir DOCUMENTS > \"$HUB_FILE\" 2> /dev/null")
  var docs = split_string(read_text(getenv("HUB_FILE")), "\n")[0]
  if docs == "" then
    docs = getenv("HOME")
  end
  return docs + "/Arcade"
end
# What is wrong with this name or place? "" = nothing
fn name_problem() then
  var name = trim(new_name)
  if name == "" then
    return "Give your project a name."
  end
  for c in name then
    var b = char_at(c, 0)
    if not ((b >= 97 and b <= 122) or (b >= 65 and b <= 90) or (b >= 48 and b <= 57) or c == " " or c == "-" or c == "_") then
      return "Use only letters, numbers, spaces, - and _ in the name."
    end
  end
  if cut(new_place, 0, 1) != "/" then
    return "Choose a folder for the project."
  end
  if exists(new_place + "/" + name) then
    return "There is already a folder with this name."
  end
  return ""
end
fn create_project() then
  var path = new_place + "/" + trim(new_name)
  set_env("HUB_FROM", ROOT + "/templates/" + templates[chosen][0])
  set_env("HUB_TO", path)
  system("mkdir -p \"$(dirname \"$HUB_TO\")\" && cp -r \"$HUB_FROM\" \"$HUB_TO\" && rm -f \"$HUB_TO/template.txt\" && find \"$HUB_TO\" -mindepth 1 -type d -empty -delete")
  if not exists(path + "/main.scene") then
    tell("Could not create the project there. Are you allowed to write to this folder?", true)
    return 0
  end
  remember_project(path)
  read_hub()
  open_project(path)
end
fn open_project(path) then
  if is_open(path) then
    tell(last_part(path) + " is already open in another window.", true)
    return 0
  end
  set_env("HUB_TO", path)
  if getenv("HUB_NO_OPEN") == "" then                 # the check does not want windows
    system("\"$ENGINE_ROOT/editor.sh\" \"$HUB_TO\" > \"$HUB_FILE\" 2>&1 &")
  end
  tell("Opening " + last_part(path) + "...", false)
  leaving = perf_counter()
end
# Asks the desktop for a folder. The answer arrives in a file, so the Hub keeps running.
fn browse(why) then
  if browsing then
    return 0
  end
  browsing = why
  set_env("HUB_START", new_place)
  write_text(getenv("HUB_FILE"), "")
  system("cd \"$(dirname \"$HUB_START\")\" 2> /dev/null || cd; { if command -v kdialog > /dev/null; then kdialog --title 'Choose a folder' --getexistingdirectory .; else zenity --file-selection --directory; fi; echo END; } > \"$HUB_FILE\" 2> /dev/null &")
end
fn watch_browse() then
  if browsing then
    var l = split_string(read_text(getenv("HUB_FILE")), "\n")
    if contains(l, "END") then
      var why = browsing
      browsing = false
      if cut(l[0], 0, 1) == "/" then
        if why == "place" then
          new_place = l[0]
        else
          if exists(l[0] + "/main.scene") then
            remember_project(l[0])
            read_hub()
            open_project(l[0])
          else
            tell("That folder is not an Arcade project, it has no main.scene.", true)
          end
        end
      end
    end
  end
end
fn ago(when) then
  var s = now_seconds() - when
  if when == 0 then
    return "Not opened yet"
  elif s < 3600 then
    return "Opened just now"
  elif s < 86400 then
    return "Opened today"
  elif s < 172800 then
    return "Opened yesterday"
  end
  return "Opened " + to_string(to_int(s / 86400)) + " days ago"
end
fn wide_button(words, x, y, w, h, strong) then
  var hot = over(x, y, w, h)
  var c = C_BUTTON
  if strong then
    c = shade("2F7FB5")
    if hot then
      c = shade("3B97D3")
    end
  elif hot then
    c = C_HOVER
  end
  plate(c, x, y, w, h)
  bold(words, x + (w - text_width(f_bold, words)) / 2, y + h / 2 + 5, C_WHITE)
  return hot and clicked[1]
end
fn heading(words, x, y) then
  ink(C_WHITE, 1)
  text(f_big, words, x, y)
end
# The sign: a spark jumping between two poles. It crackles while the mouse is on it.
fn logo(x, y, s) then
  var hot = in_box([x, y, s, s])
  var pts = [[0.12, 0.8], [0.2, 0.36], [0.34, 0.46], [0.42, 0.1], [0.56, 0.3], [0.7, 0.12], [0.76, 0.44], [0.88, 0.8]]
  for pass in [[7, 0.25], [2.2, 1.0]] then
    for i in range(0, 7) then
      var wob = [0, 0]
      ink(C_ARC, pass[1])
      if pass[0] < 3 then
        ink([0.92, 0.98, 1], 1)
      end
      line_2d(x + pts[i][0] * s, y + pts[i][1] * s, x + pts[i + 1][0] * s, y + pts[i + 1][1] * s, pass[0])
    end
  end
  icon("ball", x + 0.12 * s - 5, y + 0.8 * s - 5, 10, C_TEXT)
  icon("ball", x + 0.88 * s - 5, y + 0.8 * s - 5, 10, C_TEXT)
end
fn hub_frame() then
  tip = ""
  cursor = 0
  menu_input()
  shield = null
  if menu != null then
    shield = [menu[2], menu_top(), menu[4], menu_height()]
  end
  if picked != null then
    var w = split_string(picked[1], ":")
    picked = null
    hub_action(w[0], to_int(w[1]))
  end
  watch_browse()
  unclip()
  begin_2d()
  fill(C_PANEL, 0, 0, ui_w, ui_h)
  # the side
  fill(shade("262626"), 0, 0, 210, ui_h)
  logo(22, 18, 40)
  ink(C_WHITE, 1)
  text(f_mid, "Arcade", 74, 45)
  var y = 88
  for p in [["Projects", "folder"], ["New Project", "plus"], ["Learn", "book"]] then
    if page == p[0] then
      plate(C_SELECT, 10, y, 190, 34)
    elif over(10, y, 190, 34) then
      plate(C_ROW, 10, y, 190, 34)
    end
    icon(p[1], 24, y + 9, 16, C_TEXT)
    label(p[0], 52, y + 22, C_WHITE)
    if over(10, y, 190, 34) and clicked[1] then
      page = p[0]
      note = ""
      list_top = 0.0
      focus = ""
    end
    y = y + 38
  end
  if not exists(getenv("HOME") + "/.local/share/applications/arcade.desktop") then
    if ui_button("Add to App Menu", 24, ui_h - 48, 162, 24) then
      system("sh \"$ENGINE_ROOT/core/add_to_menu.sh\"")
      tell("Arcade is in your app menu now.", false)
    end
  end
  if page == "Projects" then
    projects_page(210, ui_w - 210)
  elif page == "New Project" then
    new_page(210, ui_w - 210)
  else
    learn_page(210, ui_w - 210)
  end
  if note != "" then
    var c = shade("2F5E45")
    if note_bad then
      c = shade("7A2F2A")
    end
    fill(c, 210, ui_h - 34, ui_w - 210, 34)
    label(note, 234, ui_h - 12, C_WHITE)
  end
  draw_menu()
  set_cursor_shape()
end
fn hub_action(what, i) then
  if what == "open" then
    open_project(projects[i][1])
  elif what == "files" then
    set_env("HUB_TO", projects[i][1])
    system("xdg-open \"$HUB_TO\" > /dev/null 2>&1 &")
  elif what == "forget" then
    forget_project(projects[i][1])
    tell("Removed " + projects[i][2] + " from the list. Its files are still there.", false)
    read_hub()
  end
end
fn projects_page(x, w) then
  heading("Projects", x + 28, 52)
  if wide_button("New Project", x + w - 148, 26, 120, 32, true) then
    page = "New Project"
  end
  if wide_button("Open Folder", x + w - 278, 26, 120, 32, false) then
    browse("open")
  end
  hub_find = ui_search("hub find", hub_find, x + 28, 78, w - 56, 26)
  var top = 118
  var h = ui_h - top - 34 * (note != "")
  var list = []
  for i in range(0, len_of(projects)) then
    if hub_find == "" or find_in(lower(projects[i][2]), lower(hub_find)) >= 0 then
      append_list(list, i)
    end
  end
  if len_of(list) == 0 then
    label("No projects here yet. Press New Project to start one from a template.", x + 28, top + 30, C_DIM)
    return 0
  end
  var full = len_of(list) * 84 + 12
  if over(x, top, w, h) then
    list_top = list_top - wheel * 84
  end
  list_top = clamp(list_top, 0, clamp(full - h, 0, 99999))
  list_top = scrollbar("projects bar", x + w - BAR_W, top, h, full, list_top)
  window_clip(x, top, w - BAR_W, h)
  var y = top - list_top
  for i in list then
    var p = projects[i]
    var hot = over(x + 20, y, w - 40, 78)
    if hot then
      plate(C_ROW, x + 20, y, w - 40, 78)
    end
    if p[3] != 0 then
      picture_2d(p[3], x + 28, y + 7, 114, 64)
    else
      fill(shade("2A2A2A"), x + 28, y + 7, 114, 64)
      icon("scene", x + 73, y + 27, 24, C_DIM)
    end
    var c = C_WHITE
    var state = ago(p[0])
    if not p[4] then
      c = C_DIM
      state = "The folder is gone"
    end
    ink(c, 1)
    text(f_mid, p[2], x + 160, y + 33)
    label(fit(p[1], w - 420), x + 160, y + 55, C_DIM)
    label(state, x + w - 66 - text_width(f_ui, state), y + 43, C_DIM)
    var items = [["open:" + to_string(i), "Open"], ["files:" + to_string(i), "Show in Files"], ["-", ""], ["forget:" + to_string(i), "Remove from List"]]
    if icon_button("dots", x + w - 54, y + 27, 24, 24, false, "") then
      open_menu("action", items, mouse_x - 130, y + 52, 150)
    elif hot and clicked[3] then
      open_menu("action", items, mouse_x, mouse_y, 150)
    elif hot and clicked[1] then
      if p[4] then
        open_project(p[1])
      else
        tell("The folder " + p[1] + " is gone. Remove it from the list, or put it back.", true)
      end
    end
    if hot then
      cursor = 11
    end
    y = y + 84
  end
  window_unclip()
end
fn new_page(x, w) then
  heading("New Project", x + 28, 52)
  # the choice on the left, the details on the right
  var side = clamp(w * 0.38, 330, 460)
  var gw = w - side - 28
  var across = clamp(to_int(gw / 230), 1, 4)
  var cw = floor((gw - 28 - 12 * (across - 1)) / across)
  var ph = floor(cw * 9 / 16)
  var ch = ph + 52
  var top = 80
  var h = ui_h - top - 34 * (note != "")
  var full = (to_int((len_of(templates) - 1) / across) + 1) * (ch + 12) + 16
  if over(x, top, gw, h) then
    list_top = list_top - wheel * 80
  end
  list_top = clamp(list_top, 0, clamp(full - h, 0, 99999))
  list_top = scrollbar("template bar", x + gw + 6, top, h, full, list_top)
  window_clip(x, top, gw + 4, h)
  for i in range(0, len_of(templates)) then
    var t = templates[i]
    var line = to_int(i / across)
    var cx = x + 28 + (i - line * across) * (cw + 12)
    var cy = top + 4 + line * (ch + 12) - list_top
    var c = shade("2E2E2E")
    if i == chosen then
      plate(C_ARC, cx - 2, cy - 2, cw + 4, ch + 4)
    elif over(cx, cy, cw, ch) then
      c = C_ROW
    end
    plate(c, cx, cy, cw, ch)
    if t[4] != 0 then
      picture_2d(t[4], cx, cy, cw, ph)
    else
      fill(shade("222222"), cx, cy, cw, ph)
    end
    bold(t[1], cx + 11, cy + ph + 21, C_WHITE)
    label(t[2], cx + 11, cy + ph + 40, C_DIM)
    if over(cx, cy, cw, ch) then
      cursor = 11
      if clicked[1] then
        chosen = i
      end
    end
  end
  window_unclip()
  var t = templates[chosen]
  var dx = x + w - side + 12
  var dw = side - 40
  fill(C_LINE, dx - 18, 0, 1, ui_h)
  var y = 28
  var dh = floor(dw * 9 / 16)
  if t[4] != 0 then
    picture_2d(t[4], dx, y, dw, dh)
  end
  y = y + dh + 30
  ink(C_WHITE, 1)
  text(f_mid, t[1], dx, y)
  y = y + 12
  y = y + paragraph(t[3], dx, y, dw, C_TEXT) + 22
  label("Project name", dx, y, C_DIM)
  new_name = ui_text("project name", new_name, dx, y + 8, dw, 28)
  y = y + 58
  label("Folder", dx, y, C_DIM)
  new_place = ui_text("project place", new_place, dx, y + 8, dw - 84, 28)
  if wide_button("Browse", dx + dw - 78, y + 8, 78, 28, false) then
    browse("place")
  end
  y = y + 52
  var problem = name_problem()
  if focus == "project name" or focus == "project place" then
    problem = ""
  end
  if problem != "" then
    paragraph(problem, dx, y, dw, C_RED)
  else
    paragraph(fit("Creates " + new_place + "/" + trim(new_name), dw * 1.1), dx, y, dw, C_DIM)
  end
  if wide_button("Create Project", dx, y + 34, dw, 38, problem == "") then
    problem = name_problem()
    if problem == "" then
      create_project()
    else
      tell(problem, true)
    end
  end
end
fn learn_page(x, w) then
  heading("Learn", x + 28, 52)
  var y = 84
  for l in [["Getting started", "Your first game in ten minutes.", "getting-started.html"], ["Visual Scripting", "Whole games made of blocks. Every block, every trick.", "visual-scripting.html"], ["Your first player in code", "Walk, look and jump, written by yourself.", "first-player.html"], ["How do I ...?", "Over 80 short answers with code to copy.", "how-to.html"], ["The Arc language", "Everything you need to write scripts, from zero.", "arc-language.html"], ["All components", "What each one does and what its values mean.", "components.html"], ["Scripting reference", "Every command a script can use.", "scripting.html"], ["When something goes wrong", "Every error, why it happens and how to fix it.", "errors.html"], ["Making add-ons", "Pack your components and share them on GitHub.", "add-ons.html"]] then
    if over(x + 20, y, w - 40, 58) then
      plate(C_ROW, x + 20, y, w - 40, 58)
      cursor = 11
      if clicked[1] then
        set_env("HUB_PAGE", l[2])
        system("xdg-open \"$ENGINE_ROOT/docs/$HUB_PAGE\" > /dev/null 2>&1 &")
        tell("Opening the manual in your web browser...", false)
      end
    end
    icon("book", x + 38, y + 17, 24, C_ARC)
    ink(C_WHITE, 1)
    text(f_mid, l[0], x + 84, y + 26)
    label(l[1], x + 84, y + 47, C_DIM)
    y = y + 64
  end
end
fn open_hub() then
  win_w = 1120
  win_h = 700
  var folder = getenv("XDG_RUNTIME_DIR")              # nobody else can write there
  if folder == "" then
    folder = "/tmp"
  end
  set_env("HUB_FILE", folder + "/arcade-hub-" + to_string(call(libc, "getuid", [I], [])) + "-" + to_string(call(libc, "getpid", [I], [])))
  load_prefs()
  THEME = setting("theme")
  ACCENT = setting("accent")
  mix_colors()
  UI_SCALE = setting("ui_scale")
  win_w = to_int(win_w * UI_SCALE)
  win_h = to_int(win_h * UI_SCALE)
  open_window("Arcade Hub", false)
  call(sdl, "SDL_SetWindowMinimumSize", [V, P, I, I], [window, 900, 600])
  var sans = font_path("Noto Sans")
  f_ui = make_font(sans, 13)
  f_small = make_font(sans, 12)
  f_bold = make_font(font_path("Noto Sans:bold"), 13)
  f_mid = make_font(font_path("Noto Sans:bold"), 17)
  f_big = make_font(font_path("Noto Sans:bold"), 26)
  f_code = f_ui
  make_icons()
  gl_i("glDisable", 2929)
  if not exists(CONFIG + "/projects.txt") then         # the first time: what lies in the folder projects
    var list = []
    for name in list_files(ROOT + "/projects", "") then
      if exists(ROOT + "/projects/" + name + "/main.scene") then
        append_list(list, [0, ROOT + "/projects/" + name])
      end
    end
    write_projects(list)
  end
  read_hub()
  read_templates()
  new_place = usual_place()
  if len_of(projects) == 0 then
    page = "New Project"
  end
end
