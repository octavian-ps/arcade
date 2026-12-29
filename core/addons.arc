# The Add-ons panel: packages of components, prefabs, models and sounds, straight from GitHub.
import "./panels.arc"

var addon_list = []             # [folder, name, version, author, description, on, from git]
var bundled = []                # the same for those that come with the engine
var addon_field = ""
var addon_top = 0.0
var addon_busy = ""             # what is running right now, in words
var addon_ask = null            # [web address, name] waiting for a yes
fn read_addon(path, name) then
  var a = [name, nice_name(name), "", "", "", not exists(path + "/.off"), exists(path + "/.git")]
  for l in split_string(read_text(path + "/addon.txt"), "\n") then
    var at = find_in(l, "=")
    if at > 0 then
      var value = trim(cut(l, at + 1, len_of(l)))
      var i = index_in(["name", "version", "author", "description"], trim(cut(l, 0, at)))
      if i >= 0 and value != "" then
        a[i + 1] = value
      end
    end
  end
  return a
end
fn read_addons() then
  addon_list = []
  for name in list_files(PROJECT + "/addons", "") then
    if exists(PROJECT + "/addons/" + name + "/addon.txt") then
      append_list(addon_list, read_addon(PROJECT + "/addons/" + name, name))
    end
  end
  bundled = []
  for name in list_files(ROOT + "/addons", "") then
    if not exists(PROJECT + "/addons/" + name) then
      append_list(bundled, read_addon(ROOT + "/addons/" + name, name))
    end
  end
end
fn only_letters(s, more) then
  for c in s then
    if not is_letter(c) and find_in(more, c) < 0 then
      return 0
    end
  end
  return s != ""
end
# "owner/repo", a github.com address or a folder on this computer -> [address, name] or null
fn addon_source(words) then
  words = trim(words)
  if cut(words, 0, 1) == "/" then
    var parts = split_string(words, "/")
    var name = parts[len_of(parts) - 1]
    if exists(words + "/.git") and only_letters(name, "-.") then
      return ["file://" + words, name]
    end
    return null
  end
  for start in ["https://", "http://", "www.", "github.com/"] then
    if cut(words, 0, len_of(start)) == start then
      words = cut(words, len_of(start), len_of(words))
    end
  end
  if ends_with(words, "/") then
    words = cut(words, 0, len_of(words) - 1)
  end
  if ends_with(words, ".git") then
    words = cut(words, 0, len_of(words) - 4)
  end
  var p = split_string(words, "/")
  if len_of(p) != 2 then
    return null
  end
  if not only_letters(p[0], "-") or not only_letters(p[1], "-.") or p[0][0] == "-" or p[1][0] == "." or p[1][0] == "-" then
    return null
  end
  var name = p[1]
  if cut(name, 0, 7) == "arcade-" and len_of(name) > 7 then
    name = cut(name, 7, len_of(name))
  end
  return ["https://github.com/" + p[0] + "/" + p[1] + ".git", name]
end
fn set_env(name, value) then
  call(libc, "setenv", [I, S, S, I], [name, value, 1])
end
fn addon_run(what, name, words) then
  if addon_busy != "" then
    say("Please wait: " + addon_busy)
    return 0
  end
  set_env("ADDON_NAME", name)
  write_text(PROJECT + "/.addon", "")
  system("sh \"$ENGINE_ROOT/core/addon.sh\" " + what + " > \"$ENGINE_PROJECT/.addon\" 2>&1 &")
  addon_busy = words
end
# Looks whether the program in the background is finished.
fn watch_addon() then
  if addon_busy == "" then
    return 0
  end
  for l in split_string(read_text(PROJECT + "/.addon"), "\n") then
    if cut(l, 0, 5) == "DONE " then
      addon_busy = ""
      say(cut(l, 5, len_of(l)))
    elif cut(l, 0, 7) == "FAILED " then
      addon_busy = ""
      complain(cut(l, 7, len_of(l)))
    end
  end
  if addon_busy == "" then
    refresh_files()
  end
end
fn addons_panel(x, y, w, h) then
  # what to install
  addon_field = ui_text("addon field", addon_field, x + 8, y + 6, w - 320, 21)
  if addon_field == "" and focus != "addon field" then
    label(fit("GitHub address or owner/repository", w - 340), x + 14, y + 21, C_DIM)
  end
  var bx = x + w - 306
  if ui_button("Install", bx, y + 6, 70, 21) then
    var from = addon_source(addon_field)
    if from == null then
      complain("Write owner/repository, for example arcade/weather, or paste the address of the GitHub page.")
    else
      addon_ask = from
    end
  end
  if ui_button("Find on GitHub", bx + 76, y + 6, 108, 21) then
    system("xdg-open \"https://github.com/topics/arcade-engine-addon\" > /dev/null 2>&1 &")
  end
  if ui_button("Create Add-on...", bx + 190, y + 6, 108, 21) then
    do_action("new addon")
  end
  fill(C_LINE, x, y + 33, w, 1)
  y = y + 34
  h = h - 34
  if addon_busy != "" then
    fill(C_ON, x, y, w, 22)
    label(addon_busy, x + 14, y + 16, C_WHITE)
    y = y + 22
    h = h - 22
  end
  var full = (len_of(addon_list) + len_of(bundled)) * 52 + 60
  if over(x, y, w, h) then
    addon_top = addon_top - wheel * 52
  end
  addon_top = clamp(addon_top, 0, clamp(full - h, 0, 99999))
  addon_top = scrollbar("addon bar", x + w - BAR_W, y, h, full, addon_top)
  w = w - BAR_W
  window_clip(x, y, w, h)
  var ry = y + 6 - addon_top
  if len_of(addon_list) == 0 then
    label("No add-ons in this project yet.", x + 14, ry + 16, C_DIM)
    ry = ry + 26
  end
  for a in copy_list(addon_list) then
    addon_row(a, x, ry, w)
    if ui_check(a[5], x + 14, ry + 14) != a[5] then
      do_action("addon switch " + a[0])
    end
    if ui_button("Remove", x + w - 80, ry + 13, 68, 21) then
      addon_run("remove", a[0], "Removing " + a[1] + "...")
    end
    if a[6] then
      if ui_button("Update", x + w - 154, ry + 13, 68, 21) then
        addon_run("update", a[0], "Updating " + a[1] + "...")
      end
    end
    ry = ry + 52
  end
  if len_of(bundled) > 0 then
    bold("Comes with Arcade", x + 14, ry + 18, C_TEXT)
    ry = ry + 28
    for a in bundled then
      addon_row(a, x, ry, w)
      if ui_button("Add to Project", x + w - 116, ry + 13, 104, 21) then
        set_env("ADDON_FROM", ROOT + "/addons/" + a[0])
        addon_run("copy", a[0], "Adding " + a[1] + "...")
      end
      ry = ry + 52
    end
  end
  window_unclip()
end
fn addon_row(a, x, y, w) then
  if over(x, y, w, 50) then
    fill(C_ROW, x, y, w, 50)
  end
  fill(C_LINE, x, y + 50, w, 1)
  icon("puzzle", x + 40, y + 13, 22, C_TEXT)
  bold(a[1], x + 74, y + 20, C_WHITE)
  var more = a[2]
  if a[3] != "" then
    more = trim(more + "  by " + a[3])
  end
  label(more, x + 86 + text_width(f_bold, a[1]), y + 20, C_DIM)
  label(fit(a[4], w - 250), x + 74, y + 39, C_TEXT)
end
# Add-ons are programs, so the first contact needs a clear yes.
fn addon_window() then
  if addon_ask == null then
    return 0
  end
  shield = null
  var x = floor(ui_w / 2) - 210
  var y = floor(ui_h / 2) - 90
  ink([0, 0, 0], 0.4)
  rect(0, 0, ui_w, ui_h)
  plate(shade("111111"), x - 1, y - 1, 422, 172)
  plate(shade("3C3C3C"), x, y, 420, 170)
  bold("Install " + addon_ask[1] + "?", x + 18, y + 28, C_WHITE)
  label(fit(addon_ask[0], 384), x + 18, y + 52, C_BLUE)
  paragraph("An add-on is a program. It can do everything you can do on this computer. Only install it if you trust the person who made it.", x + 18, y + 66, 384, C_TEXT)
  if ui_button("Cancel", x + 212, y + 130, 92, 24) or was_hit(hits, "esc") then
    addon_ask = null
  elif ui_button("Install", x + 312, y + 130, 92, 24) then
    set_env("ADDON_URL", addon_ask[0])
    addon_run("install", addon_ask[1], "Downloading " + addon_ask[1] + "...")
    addon_ask = null
    addon_field = ""
  end
end
fn create_addon(name) then
  name = lower(name)
  var path = PROJECT + "/addons/" + name
  if exists(path) then
    complain("There is already an add-on called " + name + ".")
    return 0
  end
  set_env("ADDON_PATH", path)
  system("mkdir -p \"$ADDON_PATH/components\" \"$ADDON_PATH/prefabs\" \"$ADDON_PATH/models\" \"$ADDON_PATH/sounds\"")
  write_text(path + "/addon.txt", "name = " + nice_name(name) + "\nversion = 1.0\nauthor = \ndescription = Say in one sentence what it does.\n")
  write_text(path + "/README.md", "# " + nice_name(name) + "\n\nAn add-on for the Arcade engine.\n\nInstall it in the editor: open **Add-ons**, write `your-name/arcade-" + name + "` and press **Install**.\n")
  write_text(path + "/components/" + name + "_spin.arc", "# " + nice_name(name) + " Spin\n# @group " + nice_name(name) + "\n# @icon rotate\n# Turns the object. Replace this with your own idea.\nclass " + class_word(name) + "Spin\n  var speed = 90.0                  # Degrees per second.\n\n  fn update(self, me, dt) then\n    me.ry = me.ry + self.speed * dt\n  end\nend\n")
  refresh_files()
  show_tab("Add-ons")
  say("Created the add-on in addons/" + name + ". The manual says how to put it on GitHub.")
end
fn class_word(name) then
  var out = ""
  for w in split_string(name, "_") then
    out = out + capital(w)
  end
  return out
end
