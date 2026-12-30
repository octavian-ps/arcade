Short answers with code you can copy. Each piece goes into a script: click **Add Component**, then **New Script...**, and put the code between `class ...` and the last `end`. Every example on this page is run in the engine before the manual is published.

> `me` is the object the script sits on. `self` holds the values of the script. `dt` is the time since the last picture. Looking for something else? Press `/` and search the whole manual.

## Moving

### Walk with W A S D
find: move player movement control character input keyboard wasd
Forward is where the object looks. Walls with a collider stop it. Give the object a collider too.

```hook
  var speed = 5.0

  fn update(self, me, dt) then
    var forward = key("w") - key("s")
    var side = key("d") - key("a")
    walk(me, forward * self.speed * dt, side * self.speed * dt)
  end
```

### Walk with the arrow keys and turn
find: tank controls rotate left right keyboard steer
Left and right turn the object, up and down move it.

```hook
  fn update(self, me, dt) then
    me.ry = me.ry + (key("left") - key("right")) * 120 * dt
    walk(me, (key("up") - key("down")) * 5 * dt, 0)
  end
```

### Turn with the mouse
find: look around rotate mouse look camera aim
`look_x` is how far the mouse moved since the last picture. `grab_mouse` hides the pointer and keeps it inside the game.

```hook
  fn start(self, me) then
    grab_mouse(true)
  end

  fn update(self, me, dt) then
    me.ry = me.ry - look_x * 0.15
  end
```

### Run while a key is held
find: sprint fast shift speed boost
```hook
  fn update(self, me, dt) then
    var speed = 4
    if key("shift") then
      speed = 8
    end
    walk(me, key("w") * speed * dt, 0)
  end
```

### Jump
find: space leap hop
The object needs the component Physics Body and a collider. `on_ground` keeps it from jumping in the air.

```hook
  fn update(self, me, dt) then
    if key_hit("space") and me.on_ground then
      jump(me, 8)
    end
  end
```

### Jump twice
find: double jump air jump multi
Count the jumps, and begin again on the ground.

```hook
  var left = 2

  fn update(self, me, dt) then
    if me.on_ground then
      self.left = 2
    end
    if key_hit("space") and self.left > 0 then
      self.left = self.left - 1
      jump(me, 8)
    end
  end
```

### Dash
find: dodge roll quick burst evade cooldown
A short time with high speed, then a second of rest.

```hook
  var dash = 0.0
  var rest = 0.0

  fn update(self, me, dt) then
    self.dash = self.dash - dt
    self.rest = self.rest - dt
    if key_hit("shift") and self.rest <= 0 then
      self.dash = 0.15
      self.rest = 1.0
    end
    if self.dash > 0 then
      walk(me, 25 * dt, 0)
    end
  end
```

### Fly up and down
find: float hover ghost noclip
This is for objects without a Physics Body, or gravity pulls them down again.

```hook
  fn update(self, me, dt) then
    move(me, 0, (key("e") - key("q")) * 4 * dt, 0)
  end
```

### Go back and forth
find: patrol moving platform lift elevator sine wave bob
`sin` swings between -1 and 1. Remember the first place, and swing around it. The component Mover does this without a script.

```hook
  var home = 0.0

  fn start(self, me) then
    self.home = me.x
  end

  fn update(self, me, dt) then
    me.x = self.home + sin(game_time * 2) * 3
  end
```

### Turn round and round
find: spin rotate constantly rotation
```hook
  fn update(self, me, dt) then
    me.ry = me.ry + 90 * dt     # 90 degrees per second
  end
```

### Fly in a circle around a point
find: orbit planet satellite around
```hook
  fn update(self, me, dt) then
    me.x = cos(game_time) * 5
    me.z = sin(game_time) * 5
  end
```

### Glide softly to a place
find: tween lerp animate smooth ease move to position
`glide` changes one value: which, goal, seconds, how. The ways are `smooth line in out back bounce elastic`.

```hook
  fn start(self, me) then
    glide(me, "x", 4, 1.5, "smooth")
    glide(me, "y", 3, 1.5, "bounce")
  end
```

### Come back after falling off
find: respawn fall death void reset position restart below
Remember the start, and return to it when the object is far below.

```hook
  var home = [0, 0, 0]

  fn start(self, me) then
    self.home = [me.x, me.y, me.z]
  end

  fn update(self, me, dt) then
    if me.y < -10 then
      me.x = self.home[0]
      me.y = self.home[1]
      me.z = self.home[2]
      me.speed_y = 0
    end
  end
```

### Stay inside an area
find: limit bounds border clamp edge of the map
```hook
  fn update(self, me, dt) then
    me.x = clamp(me.x, -10, 10)
    me.z = clamp(me.z, -10, 10)
  end
```

## Camera

Put these scripts on the camera. `late` runs after everything has moved, so the picture does not shake.

### Follow the player from behind
find: third person camera follow behind chase
```hook
  fn late(self, me, dt) then
    var p = find("Player")
    if p != null then
      var a = p.ry * PI / 180
      me.x = p.x + sin(a) * 6
      me.y = p.y + 3
      me.z = p.z + cos(a) * 6
      me.ry = p.ry
      me.rx = -18
    end
  end
```

### See through the eyes of the player
find: first person fps camera head eyes
The camera sits in the head. Up and down stays in the camera, left and right turns the player.

```hook
  fn late(self, me, dt) then
    var p = find("Player")
    if p != null then
      p.ry = p.ry - look_x * 0.13
      me.rx = clamp(me.rx - look_y * 0.13, -85, 85)
      me.ry = p.ry
      me.x = p.x
      me.y = p.y + 0.6
      me.z = p.z
    end
  end
```

### Look from above
find: top down camera bird view strategy
```hook
  fn late(self, me, dt) then
    var p = find("Player")
    if p != null then
      me.x = p.x
      me.y = p.y + 12
      me.z = p.z
      me.rx = -90
    end
  end
```

### Shake the camera
find: screen shake impact hit feel earthquake
```hook
  fn touch(self, me, other) then
    shake = 0.5
  end
```

### Follow with a little delay
find: smooth camera lag damping lerp
Go a part of the way in every picture. A bigger number than 4 follows faster.

```hook
  fn late(self, me, dt) then
    var p = find("Player")
    if p != null then
      var part_way = clamp(4 * dt, 0, 1)
      me.x = me.x + (p.x - me.x) * part_way
      me.z = me.z + (p.z + 8 - me.z) * part_way
    end
  end
```

### Change to another camera
find: switch camera second view cutscene multiple cameras
`camera` is the one that makes the picture. Give it another camera object.

```hook
  fn update(self, me, dt) then
    if key_hit("c") then
      var other = find("Second Camera")
      if other != null then
        camera = other
      end
    end
  end
```

## Shooting and fighting

### Shoot something that flies
find: bullet projectile gun fire weapon mouse click
Make a prefab named `Bolt` with the component Projectile. It flies where it looks.

```hook
  fn update(self, me, dt) then
    if mouse_hit() then
      var b = spawn("Bolt", camera.x, camera.y, camera.z)
      b.ry = camera.ry
      b.rx = camera.rx
      sound("laser")
    end
  end
```

### Hit at once, like a rifle
find: raycast hitscan shoot ray aim damage gun
A ray from the camera finds what is in the middle of the picture. An `if` inside of an `if` is needed here: ask first whether there is a hit at all.

```hook
  fn update(self, me, dt) then
    if mouse_hit() then
      var hit = look_ray(camera, 80)
      sound("shot")
      if hit != null then
        burst(hit.x, hit.y, hit.z, 12, 4, 1, 0.8, 0.3)
        send(hit.thing, "hurt", 25)
      end
    end
  end
```

### Shoot again and again while the button is held
find: automatic machine gun fire rate cooldown delay between shots
```hook
  var wait = 0.0

  fn update(self, me, dt) then
    self.wait = self.wait - dt
    if button[1] and self.wait <= 0 then
      self.wait = 0.12
      sound("shot")
    end
  end
```

### Count bullets and reload
find: ammo magazine reload munition
```hook
  var bullets = 10
  var reload = 0.0

  fn update(self, me, dt) then
    if self.reload > 0 then
      self.reload = self.reload - dt
      if self.reload <= 0 then
        self.bullets = 10
      end
    elif key_hit("r") then
      self.reload = 1.5
    elif mouse_hit() and self.bullets > 0 then
      self.bullets = self.bullets - 1
      sound("shot")
    end
    show(to_string(self.bullets) + " / 10", 90, 92, 5)
  end
```

### Take health away from something
find: damage hurt hp life lives attack
The other object needs the component Health. It removes the object at zero, or does what you choose there.

```hook
  fn touch(self, me, other) then
    if other.name == "Player" then
      send(other, "hurt", 20)
    end
  end
```

### Have health in your own script
find: hp life lives die death own health
```hook
  var life = 100

  fn signal(self, me, name, value) then
    if name == "hurt" then
      self.life = self.life - value
      if self.life <= 0 then
        burst(me.x, me.y, me.z, 30, 6, 1, 0.3, 0.1)
        sound("boom")
        remove(me)
      end
    end
  end
```

### Make an explosion
find: bomb blast grenade boom
`explode` throws everything with a Physics Body away: how far it reaches, how strong.

```hook
  fn update(self, me, dt) then
    if key_hit("e") then
      explode(me.x, me.y, me.z, 6, 12)
      play_effect("explosion", me.x, me.y, me.z)
      sound("boom")
      shake = 0.6
    end
  end
```

### Push something away
find: knockback kick force impulse throw
From me to the other one, and a bit upwards. The other object needs a Physics Body.

```hook
  fn touch(self, me, other) then
    var far = distance(me, other)
    if far > 0 then
      shove(other, (other.x - me.x) / far * 8, 3, (other.z - me.z) / far * 8)
    end
  end
```

## Enemies

### Follow the player
find: chase enemy ai move towards zombie hunt
The component Hunter does the same without a script.

```hook
  fn update(self, me, dt) then
    var p = find("Player")
    if p != null then
      turn_to(me, p.x, p.z)
      if distance(me, p) > 1.5 then
        walk(me, 3 * dt, 0)
      end
    end
  end
```

### Notice the player only when it sees them
find: line of sight vision detect enemy eyes stealth
```hook
  fn update(self, me, dt) then
    var p = find("Player")
    if p != null then
      if distance(me, p) < 15 then
        if can_see(me, 0.5, p, 0.5) then
          turn_to(me, p.x, p.z)
          walk(me, 3 * dt, 0)
        end
      end
    end
  end
```

### Find the way around walls
find: pathfinding navmesh navigation maze path a star
The easy way without code: give the object a **NavMesh Agent**, see [Navigation](navigation.html). It also climbs stairs. In your own script, `find_path` gives the corners of the way as `[x, z]`. It is asked again every half second, not in every picture, because it takes time.

```hook
  var way = []
  var wait = 0.0

  fn update(self, me, dt) then
    var p = find("Player")
    if p != null then
      self.wait = self.wait - dt
      if self.wait <= 0 then
        self.wait = 0.5
        self.way = find_path(me.x, me.z, p.x, p.z)
      end
      if len_of(self.way) > 1 then
        turn_to(me, self.way[1][0], self.way[1][1])
        walk(me, 3 * dt, 0)
      end
    end
  end
```

### Walk from point to point
find: patrol waypoints guard route
```hook
  var points = [[0, 0], [6, 0], [6, 6], [0, 6]]
  var next = 0

  fn update(self, me, dt) then
    var goal = self.points[self.next]
    turn_to(me, goal[0], goal[1])
    walk(me, 2 * dt, 0)
    if abs(me.x - goal[0]) + abs(me.z - goal[1]) < 0.3 then
      self.next = self.next + 1
      if self.next == len_of(self.points) then
        self.next = 0
      end
    end
  end
```

### Bring a new enemy every few seconds
find: spawn spawner wave timer create repeatedly
Make a prefab named `Enemy` first. The component Spawner does this without a script.

```hook
  var wait = 0.0

  fn update(self, me, dt) then
    self.wait = self.wait - dt
    if self.wait <= 0 and len_of(find_all("Enemy")) < 10 then
      self.wait = 3.0
      spawn("Enemy", me.x + random(-5, 5), me.y, me.z + random(-5, 5))
    end
  end
```

### Waves that get bigger
find: rounds level survival enemies all dead next wave
```hook
  var wave = 0

  fn update(self, me, dt) then
    if len_of(find_all("Enemy")) == 0 then
      self.wave = self.wave + 1
      say("Wave " + to_string(self.wave), 2)
      for i in range(0, self.wave * 2) then
        spawn("Enemy", random(-10, 10), 1, random(-10, 10))
      end
    end
  end
```

## Collecting, score and time

### Collect a coin
find: pickup pick up item coins gold gem trigger score point
Switch on **Trigger** at the collider of the coin, so that one can walk through it.

```hook
  fn touch(self, me, other) then
    if other.name == "Player" then
      give("coin", 1)
      sound("coin")
      burst(me.x, me.y, me.z, 12, 3, 1, 0.8, 0.2)
      remove(me)
    end
  end
```

### Show the score
find: points counter text hud display number
Text and a number need `to_string` in between. Without it nothing appears.

```hook
  fn update(self, me, dt) then
    show_left("Coins: " + to_string(has("coin")), 3, 7, 5)
  end
```

### Keep the best score
find: highscore save record persistent
`load_number` gives the second value if nothing was saved yet.

```hook
  var score = 12

  fn update(self, me, dt) then
    var best = load_number("best", 0)
    if self.score > best then
      save_number("best", self.score)
    end
    show("Best: " + to_string(best), 50, 7, 5)
  end
```

### Count down the time
find: timer countdown clock seconds time limit game over
```hook
  var left = 60.0

  fn update(self, me, dt) then
    self.left = self.left - dt
    if self.left <= 0 then
      load_scene(scene_name)
    end
    show(to_string(to_int(self.left) + 1), 50, 8, 7)
  end
```

### Win when everything is collected
find: finish goal end level complete all coins
```hook
  var done = false

  fn update(self, me, dt) then
    if len_of(find_all("Coin")) == 0 and not self.done then
      self.done = true
      say("You did it!", 5)
      sound("win")
    end
  end
```

### Open a door with a key
find: locked unlock inventory key card lock
`can_use` is true when the player looks at the object from near by. `take` is false when there is no key.

```hook
  var open = false

  fn update(self, me, dt) then
    if can_use(me, 3) and not self.open then
      show("E  Open", 50, 60, 4)
      if key_hit("e") then
        if take("Key", 1) then
          self.open = true
          sound("door")
          glide(me, "y", me.y + 3, 1, "smooth")
        else
          say("I need a key.", 2)
        end
      end
    end
  end
```

## Objects

### Find another object
find: get object by name reference search gameobject
`find` gives `null` if there is no such object. Always ask before you use it.

```hook
  var door = null

  fn start(self, me) then
    self.door = find("Door")
    if self.door == null then
      print("There is no object named Door")
    end
  end
```

### Find the nearest object
find: closest enemy nearest distance target
```hook
  fn nearest(self, me, name) then
    var best = null
    for t in find_all(name) then
      if best == null then
        best = t
      elif distance(me, t) < distance(me, best) then
        best = t
      end
    end
    return best
  end

  fn update(self, me, dt) then
    var t = self.nearest(self, me, "Player")
    if t != null then
      turn_to(me, t.x, t.z)
    end
  end
```

### Create an object
find: spawn instantiate prefab new clone
First make a prefab: drag an object from the Hierarchy into the Project panel. `spawn` gives you the new object, so you can change it at once.

```hook
  fn update(self, me, dt) then
    if key_hit("b") then
      var t = spawn("Bolt", me.x, me.y + 2, me.z)
      t.r = random(0, 1)
      t.sy = 2
    end
  end
```

### Create many objects in a row
find: grid loop wall build stack level generator procedural
Without a prefab, copy an object that is there.

```hook
  fn start(self, me) then
    var brick = find("Player")
    for x in range(0, 4) then
      for y in range(0, 3) then
        var b = copy_of(brick, 10 + x * 1.1, 0.5 + y * 1.1, 5)
        b.name = "Brick"
      end
    end
  end
```

### Remove an object
find: destroy delete kill despawn
```hook
  fn update(self, me, dt) then
    if key_hit("x") then
      remove(me)
    end
  end
```

### Remove an object after some seconds
find: lifetime destroy delay temporary
```hook
  var left = 3.0

  fn update(self, me, dt) then
    self.left = self.left - dt
    if self.left <= 0 then
      remove(me)
    end
  end
```

### Hide an object, or switch it off
find: invisible visible disable enable active show
An invisible object still blocks the way. A switched off one is gone until it is switched on, with all its children and scripts.

```hook
  fn update(self, me, dt) then
    if key_hit("h") then
      me.visible = not me.visible
    end
    if key_hit("o") then
      var lamp = find("Lamp")
      if lamp != null then
        lamp.active = not lamp.active
      end
    end
  end
```

### Change the colour
find: color paint red tint material glow
```hook
  fn touch(self, me, other) then
    me.r = 1.0
    me.g = 0.2
    me.b = 0.2
    me.glow = 0.8
  end
```

### Flash when hit
find: blink white damage feedback flicker
```hook
  var flash = 0.0

  fn signal(self, me, name, value) then
    if name == "hurt" then
      self.flash = 1.0
    end
  end

  fn update(self, me, dt) then
    self.flash = towards(self.flash, 0, 4 * dt)
    me.glow = self.flash
  end
```

### Make it grow and shrink
find: scale pulse size bigger
```hook
  fn update(self, me, dt) then
    var s = 1 + sin(game_time * 4) * 0.1
    me.sx = s
    me.sy = s
    me.sz = s
  end
```

### Pick something up and carry it
find: grab hold drag carry throw hand
With E it is taken, and with E it is put down again. While carried it stays in front of the camera.

```hook
  var held = false

  fn update(self, me, dt) then
    if key_hit("e") then
      if self.held then
        self.held = false
      elif can_use(me, 3) then
        self.held = true
      end
    end
    if self.held then
      var d = ahead(camera)
      me.x = camera.x + d[0] * 2
      me.y = camera.y + d[1] * 2
      me.z = camera.z + d[2] * 2
      me.speed_x = 0
      me.speed_y = 0
      me.speed_z = 0
    end
  end
```

### Put it on the ground
find: floor snap terrain height place drop
A ray downwards finds the ground. `null` means that there is none below.

```hook
  fn start(self, me) then
    var hit = ray(me.x, me.y + 1, me.z, 0, -1, 0, 100, me)
    if hit != null then
      me.y = hit.y + me.sy / 2
    end
  end
```

### Click on an object
find: mouse select pick click touch 3d
The mouse must be free for this, so do not use `grab_mouse(true)`.

```hook
  fn update(self, me, dt) then
    if mouse_hit() then
      var hit = mouse_ray_hit(100)
      if hit != null then
        if same(hit.thing, me) then
          sound("click")
          me.glow = 1
        end
      end
    end
  end
```

## Scripts that work together

### Read and change a value of another component
find: getcomponent get component access variable other script
`part` takes the name of the file, without `.arc`. This works for your own scripts too: `part(other, "my_script").speed`.

```hook
  fn touch(self, me, other) then
    var life = part(other, "health")
    if life != null then
      life.points = clamp(life.points + 25, 0, 100)
    end
  end
```

### Send a message to another object
find: signal event call function trigger notify
Any name works. All scripts of the other object get it in `signal`.

```hook
  fn update(self, me, dt) then
    if key_hit("l") then
      send_to("Lamp", "toggle", 0)
    end
  end

  fn signal(self, me, name, value) then
    print(me.name, "heard", name, value)
  end
```

### Press a switch that opens a door
find: button lever interact use e key trigger
The door has the component Door. It understands `on`, `off` and `toggle`.

```hook
  fn update(self, me, dt) then
    if can_use(me, 2.5) then
      show("E  Press", 50, 60, 4)
      if key_hit("e") then
        send_to("Door", "toggle", 0)
        sound("click")
      end
    end
  end
```

### Do something when the player enters an area
find: trigger zone enter leave exit area
Use a box with **Trigger** switched on at its collider, and make it invisible.

```hook
  fn touch(self, me, other) then
    if other.name == "Player" then
      say("It is cold in here.", 3)
    end
  end

  fn leave(self, me, other) then
    if other.name == "Player" then
      say("Better.", 2)
    end
  end
```

### Make your own command
find: function method helper reuse parameters return
A function inside the class gets `self` first, also where you call it.

```hook
  fn double(self, number) then
    return number * 2
  end

  fn start(self, me) then
    print(self.double(self, 21))
  end
```

## Time

### Do something every second
find: interval repeat timer loop periodic every seconds
```hook
  var clock = 0.0

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.clock >= 1 then
      self.clock = self.clock - 1
      print("tick")
    end
  end
```

### Do something later
find: delay wait sleep coroutine after seconds invoke
A script must never wait, or the whole game stands still. `after` sends a signal later, also to itself.

```hook
  fn start(self, me) then
    after(1, me.name, "wake up", 0)
  end

  fn signal(self, me, name, value) then
    if name == "wake up" then
      print("Good morning")
    end
  end
```

### Do something only once
find: once first time flag single
```hook
  var done = false

  fn update(self, me, dt) then
    if game_time > 0.5 and not self.done then
      self.done = true
      print("only once")
    end
  end
```

### Slow motion
find: bullet time time scale speed up
```hook
  fn update(self, me, dt) then
    time_scale = 1.0
    if key("q") then
      time_scale = 0.3
    end
  end
```

### Pause the game
find: stop freeze menu resume escape
At 0 everything stands still, but `update` still runs, with `dt` 0. The component Pause Menu brings a whole menu.

```hook
  var paused = false

  fn update(self, me, dt) then
    if key_hit("p") then
      self.paused = not self.paused
      time_scale = 1.0 - self.paused
    end
    if self.paused then
      show("Paused", 50, 45, 10)
    end
  end
```

## On the screen

### Write text
find: label hud print screen words font message
Places are in percent: 50, 10 is the middle at the top. The last number is the size. Text stays for one picture, so write it in `update`.

```hook
  fn update(self, me, dt) then
    show_color(1, 0.8, 0.2)
    show("Find the exit", 50, 10, 5)
    show_color(1, 1, 1)
  end
```

### Draw a health bar
find: healthbar hp bar progress life bar hud
```hook
  fn update(self, me, dt) then
    var life = part(find("Player"), "health")
    if life != null then
      show_color(0.9, 0.2, 0.2)
      show_bar(3, 93, 24, 2, clamp(life.points / 100.0, 0, 1))
      show_color(1, 1, 1)
    end
  end
```

### Write a name above an object
find: nametag label floating text world to screen
`on_view` tells where a place in the world is on the screen.

```hook
  fn update(self, me, dt) then
    var p = on_view(me.x, me.y + me.sy, me.z)
    if p != null then
      show(me.name, p[0], p[1], 3)
    end
  end
```

### Show a crosshair
find: aim reticle dot middle center
```hook
  fn update(self, me, dt) then
    show("+", 50, 51, 4)
  end
```

### Open a menu and use its buttons
find: main menu button click ui screen start quit
Build the screen in the panel **UI**. A button is known by its name.

```hook
  fn update(self, me, dt) then
    if key_hit("m") then
      show_screen("menu")
    end
    if ui_pressed("Play") then
      hide_screen("menu")
    elif ui_pressed("Quit") then
      quit_game()
    end
  end
```

### Fade to black
find: transition screen dark blend
The colour, how much of it, and the seconds.

```hook
  fn start(self, me) then
    fade(0, 0, 0, 1, 1)
    after(1.5, me.name, "light", 0)
  end

  fn signal(self, me, name, value) then
    if name == "light" then
      fade(0, 0, 0, 0, 1)
    end
  end
```

## Sound

### Play a sound
find: audio effect sfx wav noise
Built in are coin, jump, hurt, shot, boom, click, win, lose, laser, power, step and door. Drop your own `.wav` files onto the window.

```hook
  fn touch(self, me, other) then
    sound("click")
  end
```

### Play a sound from a place
find: 3d spatial audio distance loud positional
Loudness from 0 to 1, and how many metres it reaches.

```hook
  fn touch(self, me, other) then
    sound_at("bark.wav", me.x, me.y, me.z, 1, 20)
  end
```

### Play music
find: background soundtrack loop song
The component Music plays a file again and again, without a script. From a script:

```hook
  fn start(self, me) then
    loop_sound("music.wav", 0.4)
  end
```

## The whole game

### Go to the next level
find: load scene change level switch map
```hook
  fn touch(self, me, other) then
    if other.name == "Player" then
      fade_to_scene("main", 1)
    end
  end
```

### Start the scene again
find: restart level game over retry reload reset
```hook
  fn update(self, me, dt) then
    if key_hit("r") then
      load_scene(scene_name)
    end
  end
```

### End the game
find: quit exit close leave
```hook
  fn update(self, me, dt) then
    if key_hit("esc") then
      quit_game()
    end
  end
```

### Save where the player is
find: save game load progress checkpoint position store
```hook
  fn start(self, me) then
    me.x = load_number("place x", me.x)
    me.z = load_number("place z", me.z)
  end

  fn update(self, me, dt) then
    if key_hit("f") then
      save_number("place x", me.x)
      save_number("place z", me.z)
      say("Saved", 1)
    end
  end
```

## Small things in Arc

### Random numbers
find: random dice chance luck probability integer
`random` gives a number with a comma. `to_int` cuts it off, so up to 7 makes a dice.

```hook
  fn start(self, me) then
    var dice = to_int(random(1, 7))
    print("You rolled", dice)
    if random(0, 100) < 20 then
      print("This happens in 20 of 100 games")
    end
  end
```

### Pick one of a list
find: random choice element array
```hook
  var words = ["Hello", "Hi", "Good evening"]

  fn start(self, me) then
    print(self.words[to_int(random(0, len_of(self.words)))])
  end
```

### Join text and numbers
find: string concat format convert number to text to_string
```hook
  fn start(self, me) then
    var coins = 5
    print("You have " + to_string(coins) + " coins")
    print("Speed: " + num(round_to(3.14159, 0.01)))
  end
```

### Remainder of a division
find: modulo percent sign mod even odd every second
Arc has no `%`. This gives the same.

```hook
  fn rest(self, a, b) then
    return a - to_int(a / b) * b
  end

  fn start(self, me) then
    print(self.rest(self, 17, 5))
  end
```

### Add to a list and take away from it
find: array push append remove length
```hook
  var names = []

  fn start(self, me) then
    append_list(self.names, "Kim")
    append_list(self.names, "Alex")
    self.names = without(self.names, "Kim")
    print(len_of(self.names), self.names[0])
  end
```

### Change between states
find: state machine idle walk attack mode enum
Keep the state in a word, and ask for it.

```hook
  var state = "wait"
  var clock = 0.0

  fn update(self, me, dt) then
    self.clock = self.clock + dt
    if self.state == "wait" and self.clock > 1 then
      self.state = "walk"
      self.clock = 0.0
    elif self.state == "walk" then
      walk(me, 2 * dt, 0)
      if self.clock > 2 then
        self.state = "wait"
        self.clock = 0.0
      end
    end
  end
```

### Find out what is going on
find: debug print log console inspect test
`print` writes to the Console. `show` puts it on the screen, which is better for values that change all the time. If a script breaks, see [When something goes wrong](errors.html).

```hook
  fn update(self, me, dt) then
    show_left("x " + num(round_to(me.x, 0.1)) + "  on ground " + to_string(me.on_ground), 2, 5, 3)
  end
```
