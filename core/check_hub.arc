# Tests the Hub without a window: HOME and XDG_CONFIG_HOME must point to an empty folder.
import "./hub.arc"
var shots = getenv("SHOTS")
fn expect(ok, what) then
  if not ok then
    print("FAILED:", what)
    call(libc, "_exit", [V, I], [1])
  end
end
fn hub_step(x, y, press) then
  events = 1
  clicked = [0, 0, 0, 0, 0, 0]
  mouse_x = x
  mouse_y = y
  if press then
    clicked[1] = 1
    clicks = 1
  end
  hub_frame()
end
fn hub_picture(name) then
  if shots != "" then
    screenshot(shots + "/" + name + ".ppm")
  end
end
open_hub()
expect(len_of(templates) == 14, "fourteen templates")
for t in templates then
  expect(t[4] != 0 and t[3] != "", "picture and description of " + t[0])
end
var y = 0
for y in [100, 140, 180] then
  hub_step(60, y, true)
  hub_step(500, 200, false)
  hub_picture("hub_" + page)
end
# names
page = "New Project"
for t in [["", false], ["My Game", true], ["../x", false], ["a\"b", false], ["$(x)", false]] then
  new_name = t[0]
  expect((name_problem() == "") == t[1], "name check " + t[0])
end
new_place = "relative"
new_name = "ok"
expect(name_problem() != "", "relative folder")
# every template becomes a project
new_place = getenv("HOME") + "/My Games"
for i in range(0, len_of(templates)) then
  chosen = i
  new_name = "Try " + to_string(i)
  leaving = 0.0
  create_project()
  expect(exists(new_place + "/" + new_name + "/main.scene") and leaving > 0, "create " + templates[i][1])
  expect(not exists(new_place + "/" + new_name + "/template.txt"), "no template.txt in the project")
  expect(name_problem() != "", "no second folder of the same name")
end
expect(len_of(projects) >= 6, "projects are listed")
page = "Projects"
hub_step(500, 300, false)
hub_step(500, 300, false)
hub_picture("hub_list")
hub_action("forget", 0)
expect(len_of(read_projects()) >= 5, "forget")
expect(exists(new_place + "/Try 5/main.scene"), "forgetting keeps the files")
print("Hub: all checks passed")
