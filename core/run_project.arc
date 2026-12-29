# Prepares a project so it can be played without the editor.
import "./build.arc"
import "./settings.arc"
load_settings(getenv("ENGINE_PROJECT") + "/project.txt", 1)
var first = setting("start_scene")
if not exists(getenv("ENGINE_PROJECT") + "/" + first + ".scene") then
  first = "main"
end
var problem = build_project(getenv("ENGINE_ROOT"), getenv("ENGINE_PROJECT"), first)
for l in left_out then
  print(l)
end
if problem != "" then
  print(problem)
end
