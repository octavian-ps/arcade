import "./hub.arc"
open_hub()
var idle = 0
while not quit then
  read_events()
  idle = (idle + 1) * (events == 0)
  hub_frame()
  show_frame()
  if leaving > 0 then
    if perf_counter() - leaving > 2 then
      quit = true
    end
  elif idle > 3 then
    call(sdl, "SDL_WaitEventTimeout", [I, P, I], [null, 250])
  end
end
call(libc, "unlink", [I, S], [getenv("HUB_FILE")])
call(sdl, "SDL_Quit", [V], [])
