Everything a script written in Arc can do in a game. If the language itself is new to you, begin with [The Arc language](arc-language.html). If you would rather not write code, see [Visual Scripting](visual-scripting.html): blocks can do the same.

## How a script is built

A script is a class in an `.arc` file, in any folder of your project. A file with functions and no class is something else: [your own blocks](visual-scripting.html#own-blocks-in-arc). The file name is the class name in small letters with `_`: the file `red_door.arc` holds `class RedDoor`.

```script
# Opens when the player comes close.
class RedDoor
  var reach = 3.0          # How near the player must be. (1 to 10)
  var open = false

  fn start(self, me) then
    print("The door is ready")
  end

  fn update(self, me, dt) then
    var player = find("Player")
    if player != null then
      if distance(me, player) < self.reach and not self.open then
        self.open = true
        sound("door")
      end
    end
    if self.open and me.y < 3 then
      me.y = me.y + 2 * dt
    end
  end
end
```

## The six functions the engine calls

You need only those you use.

| Function | When it runs |
| `fn start(self, me)` | once, when the object appears |
| `fn update(self, me, dt)` | for every picture |
| `fn late(self, me, dt)` | for every picture, after physics. Right for cameras |
| `fn touch(self, me, other)` | when something touches the object, or enters its trigger |
| `fn leave(self, me, other)` | when it stops touching |
| `fn signal(self, me, name, value)` | when somebody calls `send` |

`self` is the script with its values, `me` the object it sits on, `dt` the seconds since the last picture.

## Values in the Inspector

Each `var` at the top of the class appears in the Inspector. The comment behind it becomes the help text, and the note in brackets at its end chooses the field.

| You write | You get |
| `var speed = 3.0` | a number |
| `var speed = 3.0   # How fast. (0 to 10)` | a slider |
| `var open = false` | a tick box |
| `var words = "Hi"` | a text field |
| `var way = [0.0, 1.0, 0.0]` | three numbers: x, y, z |
| `var light_color = [1.0, 0.5, 0.0]` | a colour, if the name contains `color` |
| `var mode = "walk"   # (one of: walk, swim)` | a menu |
| `var target = "Player"   # (object)` | a menu with all objects |
| `var enemy = ""   # (prefab)` | a menu with prefabs. Also `(sound)`, `(scene)`, `(key)` |

A value without a comment works too. `var list = []` and `var x = null` stay hidden.

## The object

| Write | Meaning |
| `me.x`, `me.y`, `me.z` | place in metres. `y` is up |
| `me.rx`, `me.ry`, `me.rz` | rotation in degrees. `ry` turns it like a merry-go-round |
| `me.sx`, `me.sy`, `me.sz` | size |
| `me.r`, `me.g`, `me.b` | colour, from 0 to 1 |
| `me.glow` | how much it shines, from 0 to 1 |
| `me.visible = 0` | invisible, but still there |
| `me.active = 0` | switched off with all its children |
| `me.name` | the name from the Hierarchy |
| `me.kids` | a list of its children |
| `me.speed_x`, `me.speed_y`, `me.speed_z` | speed, if it has a Physics Body |
| `me.on_ground` | does it stand on something? |

An object looks along its blue arrow, turned around: forward is `-z`.

## Move

| Command | What it does |
| `move(me, x, y, z)` | moves by that much and stops at walls. For objects without a Physics Body |
| `walk(me, ahead, side)` | the same, in the direction it is facing |
| `turn_to(me, x, z)` | faces a point |
| `ahead(me)` | the direction it looks in, as a list `[x, y, z]` |

```hook
  fn update(self, me, dt) then
    walk(me, 3 * dt, 0)              # three metres per second
    me.ry = me.ry + 45 * dt          # in a circle
  end
```

## Physics

These need the component Physics Body.

| Command | What it does |
| `jump(me, 8)` | upwards. 8 is a good jump |
| `shove(me, x, y, z)` | a push. Heavy bodies move less |
| `spin(me, x, y, z)` | turns it, in degrees per second |
| `explode(x, y, z, 5, 12)` | throws everything within 5 metres away, with power 12 |
| `world.gravity` | gravity of the scene |
| `ragdoll(me)` | falls over like a real body, away from what hurt it. See [Ragdoll](ragdoll.html) |
| `ragdoll_push(me, 0, 3, -8)` | the same with a push of your own: x, y, z |
| `stand_up(me)` | gets up again. `is_limp(me)` tells if it lies there |
| `leave_body(me)` | a body falls down here, and the object itself stays as it is |

```hook
  fn update(self, me, dt) then
    if key_hit("space") and me.on_ground then
      jump(me, 8)
    end
  end
```

## Keys and mouse

| Command | What it tells |
| `key("w")` | is the key held? |
| `key_hit("space")` | was it pressed just now? |
| `mouse_hit()` | was the left button pressed just now? |
| `button[1]`, `button[2]`, `button[3]` | is the left, middle, right button held? |
| `look_x`, `look_y` | how far the mouse moved |
| `mouse_x`, `mouse_y` | where the mouse is, in pixels |
| `grab_mouse(true)` | hides the mouse and keeps it in the game |
| `axis("move_x")`, `axis("move_y")` | walking keys or left stick, -1 to 1. Also `look_x`, `look_y`, `left_trigger`, `right_trigger` |
| `gamepad()` | is a [gamepad](input.html) connected? |
| `rumble(0.5, 0.2)` | shakes the gamepad: how strong, seconds |
| `rebind("jump", "j")` | gives an action or key another key, kept for next time |
| `binding_of("jump")` | the words for its key, for example `Space` |
| `forget_keys()` | back to the usual keys |

Names of keys: letters and numbers, `space`, `enter`, `esc`, `tab`, `shift`, `ctrl`, `alt`, `left`, `right`, `up`, `down`, `mouse1`, `mouse2`, `mouse3`, and `pad_a` and so on for a [gamepad](input.html#sticks). You can also give keys names of your own, see [Settings](settings.html#names-for-keys).

## Find other objects

| Command | Result |
| `find("Door")` | the first object with this name, or `null` |
| `find_all("Enemy")` | a list of all of them |
| `find_with("health")` | all objects that have this component |
| `distance(me, other)` | metres between them |
| `same(a, b)` | is it the same object? Do not use `==` |

```hook
  fn touch(self, me, other) then
    if other.name == "Player" then
      print("Hello, player!")
    end
  end
```

## Create and remove

| Command | What it does |
| `spawn("Bolt", x, y, z)` | puts a prefab into the game and returns it |
| `copy_of(other, x, y, z)` | copies an object |
| `remove(me)` | removes it with its children |
| `add_component(me, "spinner")` | adds a component while the game runs |

```hook
  fn update(self, me, dt) then
    if mouse_hit() then
      var d = ahead(camera)
      var b = spawn("Bolt", camera.x, camera.y, camera.z)
      b.ry = camera.ry
    end
  end
```

## Talk to other components

`part` gives you the values of a component. Its name is the one in small letters on [the page with all components](components.html).

```hook
  fn touch(self, me, other) then
    var life = part(other, "health")
    if life != null then
      life.points = life.points + 10
    end
  end
```

A signal tells a component that something happened. Every component of the object gets it.

```hook
  fn touch(self, me, other) then
    send(other, "hurt", 25)          # to one object
    send_to("Door, Lamp", "on", 0)   # to objects by their names
  end

  fn signal(self, me, name, value) then
    if name == "hurt" then
      print("Ouch", value)
    end
  end
```

| Signal | Who understands it |
| `on`, `off`, `toggle` | everything that can run: Mover, Spinner, Door, Particles, Spawner and more |
| `hurt`, `heal` | Health. The value is the number of points |
| `add` | Score Board |
| `explode` | Explosive |

## Look ahead

A ray finds the first thing in a direction. It returns `null`, or an object with `thing`, `far`, the point `x`, `y`, `z`, and `nx`, `ny`, `nz`, the direction the surface faces.

```hook
  fn update(self, me, dt) then
    var hit = look_ray(me, 20)            # up to 20 metres in front of me
    if hit != null then
      print(hit.thing.name, hit.far)
      burst(hit.x, hit.y, hit.z, 3, 2, 1, 1, 0.5)
    end
  end
```

- `ray(x, y, z, dx, dy, dz, far, me)` starts anywhere. The last value is an object it should ignore, or `null`.
- `mouse_ray_hit(100)` finds what the mouse points at.

## Eyes, ears and ways

| Command | What it does |
| `can_see(me, 0.7, other, 0)` | is nothing solid between them? The numbers are metres above their middles |
| `looking_at(me, 3)` | does the player look at this from at most 3 metres? |
| `can_use(me, 2)` | the same, but only for one thing at a time: the one closest to the middle of the picture. For doors, letters and everything with a key to press. |
| `make_noise(x, y, z, 12)` | every script within 12 metres gets the signal `noise` with `[x, y, z]` |
| `find_path(ax, az, bx, bz)` | the way around walls as a list of `[x, z]`, empty if there is none |
| `nav_go(me, x, y, z)` | an object with a **NavMesh Agent** walks there by itself, over stairs and from floor to floor. `nav_follow(me, other)`, `nav_stop(me)` and `nav_arrived(me)` belong to it, see [Navigation](navigation.html). |
| `find_way(ax, ay, az, bx, by, bz)` | the way on the NavMesh as a list of `[x, z, y]` |
| `far_place(x, z, 15)` | a spot one can walk to, at least that far away |
| `tile_at("Tilemap", 3, 5)` | the name of the tile in column 3 and row 5, or `""`. See [Tilemaps](tilemaps.html) |
| `set_tile("Tilemap", 3, 5, "Crate")` | changes this tile. `""` takes it away |
| `tile_of_place("Tilemap", x, y, z)` | which tile is at this place: `[column, row]`, or `null` beside the map |

```hook
  var way = []
  var next = 0

  fn update(self, me, dt) then
    var p = find("Player")
    if can_see(me, 0.5, p, 0.5) then
      self.way = [[p.x, p.z]]
      self.next = 0
    elif self.next >= len_of(self.way) then
      self.way = find_path(me.x, me.z, p.x, p.z)
      self.next = 0
    end
    if self.next < len_of(self.way) then
      var goal = self.way[self.next]
      turn_to(me, goal[0], goal[1])
      walk(me, 3 * dt, 0)
      if abs(me.x - goal[0]) + abs(me.z - goal[1]) < 0.5 then
        self.next = self.next + 1
      end
    end
  end
```

The ways are made from colliders that do not move, up to 8 metres around the outermost walls. The component Stalker does all this without a script.

## Things to carry

| Command | What it does |
| `give("Key", 1)` | puts something into the bag |
| `has("Key")` | how many there are |
| `take("Key", 1)` | takes it out. False if there were not enough |

The bag is kept when the scene changes. `bag = []` empties it.

## Short ways {#short-ways}

find: helper utility nearest shuffle sort walk towards shared list first entry

Visual Scripting uses these commands, and they are just as handy in code. In them, the first entry of a list is number 1.

| Command | What it does |
| `share("score", 5)`, `shared("score", 0)` | a value that all scripts and scenes know. The second number is what it is before anyone set it |
| `nearest("Enemy", me)` | the closest object with this name, or `null` |
| `walk_towards(me, goal, 3, 1.5, dt)` | straight to an object: speed, and how near. True when it is there |
| `hunt_towards(me, goal, 3, 1.5, dt)` | the same, around walls |
| `face_object(me, goal, 180 * dt)` | turns towards an object, at most so many degrees |
| `angle_to(me, goal)` | the angle at which it would look there |
| `spawn_ahead("Ball", me, 1, 20)` | creates a prefab in front of an object and lets it fly |
| `push_away(other, me, 8)` | away from me, a little upwards |
| `sees(me, other)` | is no wall between them |
| `usable(me, 2.5)` | like `can_use`, also right for a camera behind the player |
| `random_whole(1, 6)` | like dice |
| `smaller(a, b)`, `larger(a, b)`, `remainder(7, 2)` | small calculations |
| `mixed(a, b, 0.5)`, `wave(1, 0, 3)` | between two numbers, swinging between two numbers |
| `rounded(1.5, "up")` | also `"down"` and `"nearest"` |
| `entry_in(list, 1)`, `put_entry(list, 1, x)`, `take_out(list, 1)` | read, change and remove an entry |
| `random_of(list)`, `shuffled(list)`, `sorted(list)`, `sum_of(list)`, `place_of(list, x)` | what one needs lists for |
| `words_of(x)`, `list_words(list, ", ")` | anything as a text |

## Later and slowly

| Command | What it does |
| `after(2, "Door", "on", 1)` | sends a signal in 2 seconds |
| `towards(now, goal, step)` | one step closer to a goal, never past it |
| `turn_towards(now, goal, step)` | the same for angles, the short way around |

## Words on the screen

Places are in percent of the window: 0 is left or top, 100 is right or bottom. Call these in every picture, in `update`.

| Command | What it does |
| `show("Hello", 50, 10, 5)` | text, centred at x and y. The last number is its height |
| `show_left("Lives 3", 3, 8, 5)` | the same, but x is where the text begins |
| `show_bar(3, 93, 24, 2, 0.5)` | a bar: x, y, width, height, and how full from 0 to 1 |
| `show_color(1, 0.5, 0)` | colour of what follows |
| `say("Who is there?", 3)` | a line at the bottom for 3 seconds. Call it once |
| `show_picture("map.png", 50, 50, 40, 30)` | a picture of the project: middle x and y, width and height |
| `show_sprite("hearts.frames", "full", 5, 6, 7)` | a part of a cut picture, see [2D games](2d.html): x, y and height |
| `show_shade(0, 0, 0, 0.5)` | darkens everything behind what is shown after it |
| `on_view(x, y, z)` | where a point of the world is on the screen, or `null` |

```hook
  fn update(self, me, dt) then
    show("Time " + num(round_to(game_time, 0.1)), 50, 8, 5)
  end
```

## Effects

| Command | What it does |
| `burst(x, y, z, 20, 5, 1, 0.6, 0.2)` | sparks: how many, how fast, and their colour |
| `stamp_decal("bullet", x, y, z, nx, ny, nz, 0.2, 30)` | a mark on a surface: [pattern or picture](post-processing.html#decals), place, direction it faces, metres, seconds (0 stays) |
| `show_line(x0, y0, z0, x1, y1, z1, r, g, b)` | a line for this picture |
| `shake = 0.5` | shakes the camera |
| `camera_shake(x, y, z, 1, 0.5)` | the same from a place, weaker from far away: how strong, seconds |
| `use_camera("Name")` | shows a [virtual camera](cameras.html). `""` goes back to the priorities |
| `live_camera()` | the name of the virtual camera that is seen |
| `time_scale = 0.3` | slow motion. 1 is normal |
| `set_material(me, "speed", 2)` | changes a property of a material from the [Shader Graph](shader-graph.html), only for this object. A colour is `[1, 0.5, 0]`, a picture `"wall.png"` |
| `material_value(me, "speed")` | what that property is now, or `null` when the material has none with this name |
| `camera` | the camera is an object like any other |
| `animate(me, "walk", 1)` | plays a movement of a [Blender model](blender.html) |
| `animate_part(me, "aim", "spine", 1)` | plays it only from one bone on. See [Figures with bones](figures.html) |
| `bone_place(me, "hand.R")` | where a bone is: x, y, z |
| `play_clip(me, "open")` | plays a clip from the [Animation](animation.html#from-a-script) panel |
| `glide(me, "y", 3, 0.5, "bounce")` | one value softly to a goal |
| `fade(0, 0, 0, 1, 2)` | covers the screen: colour, how much, seconds |
| `fade_to_scene("level2", 1)` | dark, then the next scene |
| `screen_effects().grain = 0.1` | also `corners`, `fringe`, `tear`, `contrast`, `colour` |

## Sound

| Command | What it does |
| `sound("coin")` | a built-in sound: coin, jump, hurt, shot, boom, click, win, lose, laser, power, step, door |
| `sound("bark.wav")` | a sound of the project |
| `sound_at("bark.wav", x, y, z, 1, 20)` | from a place in the world: loudness, and how far it reaches |
| `loop_at("hum.wav", x, y, z, 1, 12)` | the same, again and again. Gives back a voice |
| `voice_volume(v, 0.5)` | changes a voice while it plays. Also `voice_pitch`, `voice_place`, `voice_stop` |
| `echo(0.5, 2)` | echo of the room: how strong, how many seconds |
| `sound_in("Voices", "hello.wav")` | plays it in a group of the [Mixer](audio-mixer.html). `voice_group(v, "Voices")` moves a voice there |
| `mixer_volume("Music", 0.5, 2)` | a group of the Mixer: how loud, within how many seconds. `mixer_mute("Music", 1)` silences it |
| `mixer_snapshot("Underwater", 1)` | blends to a snapshot of the Mixer, `"Normal"` goes back |
| `tone(400, 800, 0.2, 0.5)` | a beep: from and to which pitch, how long, how loud |

## The game itself

| Command | What it does |
| `load_scene("level2")` | changes the scene. Load the same one to start again |
| `scene_name` | the scene that is running |
| `game_time` | seconds since the scene began |
| `save_number("best", 12)` | keeps a number after the game is closed |
| `load_number("best", 0)` | reads it again, or 0 if there is none |
| `save_text("name", "Kim")` | the same for words, with `load_text` |
| `setting("volume_music")` | reads a [setting](settings.html) of the project |
| `change_setting("volume_music", 0.5)` | changes it until the game ends |
| `quit_game()` | ends the game |
