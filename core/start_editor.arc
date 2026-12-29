import "./editor.arc"
import "./recent.arc"
if is_open(PROJECT) then
  print("This project is already open in another window.")
  call(libc, "exit", [V, I], [0])
end
open_editor()
write_text(PROJECT + "/.editor", to_string(call(libc, "getpid", [I], [])))
remember_project(PROJECT)
var last = perf_counter()
var idle = 0
while not quit then
  read_events()
  if events > 0 then
    idle = 0
  else
    idle = idle + 1
  end
  var now = perf_counter()
  var dt = clamp(now - last, 0.0005, 0.05)
  last = now
  try
    read_log()
    editor_frame(dt)
  catch problem then
    unclip()
    clip_box = null
    complain("Error in the editor: " + problem)
  end
  show_frame()
  # nothing happening: rest instead of redrawing the same picture
  if idle > 3 and not flying and not lively and not (running and is_shown("Game")) then
    wait_for_input(IDLE_WAIT)
  elif EDIT_FPS > 0 then
    var left = 1.0 / clamp(EDIT_FPS, 5, 1000) - (perf_counter() - now)
    if left > 0.001 then
      sleep(to_int(left * 1000))
    end
  end
end
back_to_scene()
save_all()
prefs_dirty = 7                  # whatever is still waiting to be written
button[1] = 0
keep_prefs()
stop_run()
call(libc, "unlink", [I, S], [PROJECT + "/.editor"])
call(sdl, "SDL_Quit", [V], [])
