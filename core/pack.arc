# Joins the engine and the scripts of a project into one file of code: every import is replaced by what it brings.
# tools/export_game.sh starts this and hangs the pictures, sounds and scenes behind it.
import "./run_project.arc"
var pack_done = []
var pack_out = []
fn pack_file(path) then
  if contains(pack_done, path) then
    return 0
  end
  append_list(pack_done, path)
  var parts = split_string(path, "/")
  var folder = cut(path, 0, len_of(path) - len_of(parts[len_of(parts) - 1]))
  for l in split_string(read_text(path), "\n") then
    if cut(l, 0, 10) == "import \"./" then
      pack_file(folder + split_string(cut(l, 10, len_of(l)), "\"")[0])
    elif cut(l, 0, 9) == "import \"/" then
      pack_file(split_string(l, "\"")[1])
    else
      append_list(pack_out, l)
    end
  end
  if path == getenv("ENGINE_ROOT") + "/core/clib.arc" then       # before anything asks where the files are
    pack_file(getenv("ENGINE_ROOT") + "/core/boot.arc")
    append_list(pack_out, "boot_game(\"" + getenv("GAME_NAME") + "\", \"" + getenv("GAME_STAMP") + "\")")
  end
end
if problem == "" then
  pack_file(getenv("ENGINE_PROJECT") + "/.run.arc")
  write_text(getenv("PACK_TO"), join(pack_out, "\n") + "\n")
end
