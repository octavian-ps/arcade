# The first thing a game does that was built into one .arc file: it unpacks its pictures, sounds and scenes.
# They hang at the end of the file as comments. Only core/pack.arc puts this file into a game.
var UNPACK = "me=$(tr '\\0' '\\n' < /proc/$PPID/cmdline | grep '[.]arc$' | tail -n 1)
home=${XDG_DATA_HOME:-$HOME/.local/share}/arcade-games/$GAME_NAME
[ \"$(cat \"$home/stamp\" 2>/dev/null)\" = \"$GAME_STAMP\" ] && exit 0
rm -rf \"$home/files\" \"$home/files.new\" \"$home/stamp\"
mkdir -p \"$home/files.new\" && sed -n 's/^#@//p' \"$me\" | base64 -d | tar -xzf - -C \"$home/files.new\" && mv \"$home/files.new\" \"$home/files\" && printf %s \"$GAME_STAMP\" > \"$home/stamp\""
fn boot_game(name, stamp) then
  var set = [["GAME_NAME", name], ["GAME_STAMP", stamp]]
  var home = getenv("XDG_DATA_HOME")
  if home == "" then
    home = getenv("HOME") + "/.local/share"
  end
  home = home + "/arcade-games/" + name
  append_list(set, ["ENGINE_ROOT", home + "/files/engine"])
  append_list(set, ["ENGINE_PROJECT", home + "/files/game/" + name])
  append_list(set, ["ENGINE_SAVES", home])
  var nvidia = "/usr/share/glvnd/egl_vendor.d/10_nvidia.json"      # the fast graphics chip, as in .common.sh
  if getenv("GPU") != "slow" and exists("/proc/driver/nvidia/version") and exists(nvidia) then
    append_list(set, ["__NV_PRIME_RENDER_OFFLOAD", "1"])
    append_list(set, ["__GLX_VENDOR_LIBRARY_NAME", "nvidia"])
    append_list(set, ["__EGL_VENDOR_LIBRARY_FILENAMES", nvidia])
  end
  for s in set then
    call(libc, "setenv", [I, S, S, I], [s[0], s[1], 1])
  end
  if system(UNPACK) != 0 then
    print("The game could not unpack its files into " + home + ". Is the disk full, or was the file not copied completely?")
    exit(1)
  end
end
