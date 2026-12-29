# The measurements. bench.sh puts this behind the generated file of a project, so all components are there.
var rows = []
var quick = getenv("BENCH_ONLY")
fn finish() then
  call(gl, "glFinish", [V], [])
end
fn note(name, value, unit) then
  print("BENCH\t" + name + "\t" + to_string(round_to(value, 0.001)) + "\t" + unit)
end
fn empty_scene() then
  for t in things then
    unbake(t)
  end
  things = []
  clear_physics()
  bits = []
  world = World()
  camera = new_thing("Camera", "camera")
  camera.y = 9.0
  camera.z = 26.0
  camera.rx = -18.0
end
fn add(shape, x, y, z, parts) then
  var t = new_thing("Thing", shape)
  t.x = x + 0.0
  t.y = y + 0.0
  t.z = z + 0.0
  for p in parts then
    add_part(t, p)
  end
  return t
end
fn floor_plate() then
  var f = add("box", 0, -0.5, 0, ["box_collider"])
  f.sx = 120.0
  f.sz = 120.0
end
# Runs frames and gives the mean time of the rules and of the picture, and the slowest frame, in ms
fn frames(name, n, warm) then
  link_things()
  wake_things(things)
  for i in range(0, warm) then
    step_game(1 / 60.0)
    draw_game()
    call(sdl, "SDL_GL_SwapWindow", [V, P], [window])
  end
  finish()
  var a = 0.0
  var b = 0.0
  var worst = 0.0
  for i in range(0, n) then
    var t0 = perf_counter()
    step_game(1 / 60.0)
    var t1 = perf_counter()
    draw_game()
    finish()
    var t2 = perf_counter()
    a = a + t1 - t0
    b = b + t2 - t1
    if t2 - t0 > worst then
      worst = t2 - t0
    end
    call(sdl, "SDL_GL_SwapWindow", [V, P], [window])
  end
  note(name + ", rules", a * 1000 / n, "ms")
  note(name + ", picture", b * 1000 / n, "ms")
  note(name + ", slowest frame", worst * 1000, "ms")
end
fn grid_of(n, shape, parts) then
  var side = to_int(n ^ 0.5) + 1
  for i in range(0, n) then
    var row = to_int(i / side)
    add(shape, ((i - row * side) - side / 2.0) * 1.6, 0.5, (row - side / 2.0) * 1.6, parts)
  end
end
fn bench() then
  remote = false
  win_w = 1280
  win_h = 720
  open_window("Benchmark", false)
  setup_scene_drawing()
  note_font = make_font(font_path("sans-serif:bold"), 48)
  open_sound()
  print("CARD\t" + string_at(call(libc, "strdup", [P, P], [call(gl, "glGetString", [P, I], [7937])])))
  # the language itself
  var t0 = perf_counter()
  var sum = 0
  var i = 0
  while i < 2000000 then
    sum = sum + i
    i = i + 1
  end
  note("Arc: loop steps", 2.0 / (perf_counter() - t0), "million per second")
  t0 = perf_counter()
  for k in range(0, 300000) then
    clamp(k, 0, 5)
  end
  note("Arc: function calls", 0.3 / (perf_counter() - t0), "million per second")

  for n in [250, 1000, 3000] then
    empty_scene()
    floor_plate()
    grid_of(n, "box", ["box_collider"])
    frames(to_string(n) + " still objects", 40, 10)
  end
  for n in [25, 50, 100, 200] then
    empty_scene()
    floor_plate()
    for k in range(0, n) then
      var layer = to_int(k / 16)
      var row = to_int((k - layer * 16) / 4)
      add("box", (k - layer * 16 - row * 4) * 1.4 - 2, 1 + layer * 1.3, row * 1.4 - 2, ["box_collider", "physics_body"])
    end
    frames(to_string(n) + " falling crates", 60, 30)
  end
  empty_scene()
  floor_plate()
  grid_of(200, "box", ["box_collider", "physics_body"])
  frames("200 sleeping crates", 40, 150)
  empty_scene()
  floor_plate()
  grid_of(500, "box", ["spinner"])
  frames("500 objects with a script", 40, 10)
  empty_scene()
  floor_plate()
  var p = add("capsule", 0, 1, 20, ["capsule_collider", "physics_body", "health"])
  p.name = "Player"
  grid_of(30, "capsule", ["capsule_collider", "physics_body", "hunter"])
  frames("30 hunting enemies", 40, 30)
  empty_scene()
  floor_plate()
  for k in range(0, 890) then
    bit(random(-9, 9), random(0, 8), random(-9, 9), 0, 0, 0, 30, 0.2, 1, 0.6, 0.2, 0, 1)
  end
  frames("900 particles", 40, 5)
  empty_scene()
  floor_plate()
  grid_of(1000, "box", ["box_collider"])
  link_things()
  wake_things(things)
  t0 = perf_counter()
  for k in range(0, 100) then
    ray(random(-20, 20), 0.5, random(-20, 20), random(-1, 1), 0, random(-1, 1), 30, null)
  end
  note("One ray among 1000 colliders", (perf_counter() - t0) * 10, "ms")
  t0 = perf_counter()
  for k in range(0, 200) then
    find("Nobody")
  end
  note("find() among 1000 objects", (perf_counter() - t0) * 5, "ms")
  var saved = scene_text()
  t0 = perf_counter()
  scene_from(saved, null)
  link_things()
  note("Loading a scene with 1000 objects", (perf_counter() - t0) * 1000, "ms")
  t0 = perf_counter()
  scene_text()
  note("Saving a scene with 1000 objects", (perf_counter() - t0) * 1000, "ms")
  # a model with 5000 triangles
  var obj = ""
  for a in range(0, 51) then
    for b in range(0, 51) then
      obj = obj + "v " + to_string(a / 10.0) + " " + to_string(sin(a / 5.0) * cos(b / 5.0)) + " " + to_string(b / 10.0) + "\n"
    end
  end
  for a in range(0, 50) then
    for b in range(0, 50) then
      var q = a * 51 + b + 1
      obj = obj + "f " + to_string(q) + " " + to_string(q + 1) + " " + to_string(q + 52) + " " + to_string(q + 51) + "\n"
    end
  end
  write_text(PROJECT + "/models/bench.obj", obj)
  t0 = perf_counter()
  mesh_for("bench.obj")
  note("Loading a model with 5000 triangles", (perf_counter() - t0) * 1000, "ms")
  empty_scene()
  floor_plate()
  grid_of(100, "bench.obj", [])
  frames("100 models, 500000 triangles", 30, 5)
end
fn bench_project() then
  remote = false
  win_w = 1280
  win_h = 720
  open_window("Benchmark", false)
  setup_scene_drawing()
  note_font = make_font(font_path("sans-serif:bold"), 48)
  open_sound()
  open_scene("main")
  frames(getenv("BENCH_NAME"), 300, 60)
end
if getenv("BENCH_NAME") != "" then
  bench_project()
else
  bench()
end
