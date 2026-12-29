# Presses the keys of the template Light Show: once around all scenes, one back, and the light off and on. Used by check.sh.
var SHOW_KEY = alloc(64)
var show_seen = []
var show_back = false
fn press(code) then              # a real key event, so that every component sees it in the next picture
  for up in [0, 1] then
    call(libc, "memset", [P, P, I, I], [SHOW_KEY, 0, 64])
    call(libc, "memset", [P, P, I, I], [SHOW_KEY, up, 1])
    call(libc, "memset", [P, P, I, I], [offset(SHOW_KEY, 1), 3, 1])
    call(libc, "memset", [P, P, I, I], [offset(SHOW_KEY, 20), code, 1])
    call(sdl, "SDL_PushEvent", [I, P], [SHOW_KEY])
  end
end
class CheckShow
  var step = 0

  fn update(self, me, dt) then
    if self.step == 0 then
      if gi == null then
        print("FAILED: no baked light in", scene_name)
      end
      if show_back then
        if scene_name != "day" then
          print("FAILED: Backspace went to", scene_name)
        end
        var e = call(gl, "glGetError", [I], [])
        if e != 0 then
          print("FAILED: graphics error", e)
        end
        print("SHOW done")
        quit_game()
        return 0
      end
    end
    self.step = self.step + 1
    if self.step == 20 or self.step == 30 then
      press(108)
    elif self.step == 25 and AIR_LIGHT > 0 then
      print("FAILED: L does not switch the light off in", scene_name)
    elif self.step == 35 and not AIR_LIGHT > 0 then
      print("FAILED: L does not switch the light on in", scene_name)
    elif self.step == 40 then
      if contains(show_seen, scene_name) then
        if len_of(show_seen) != 9 or scene_name != "main" then
          print("FAILED: Space did not go around once:", show_seen, scene_name)
        end
        show_back = true
        press(8)
      else
        append_list(show_seen, scene_name)
        press(32)
      end
    elif self.step == 300 then
      print("FAILED: stuck in", scene_name)
      quit_game()
    end
  end
end
