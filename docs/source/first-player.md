Here you build a player that walks, looks around, jumps and bumps into walls. You write every line yourself, without the ready-made player components.

## 1. Get ready {#ready}
find: install start download set up

You need Linux and [Arcade](https://github.com/octavian-ps/arcade). How to install it is written on that page.

1. Start Arcade, click **New Project** and choose the template **Empty**. You get a green ground and a camera.
2. In the menu bar at the top, open **GameObject** and click **Capsule**. That is your player.
3. In the **Inspector** on the right, change its name to `Player`.
4. Set its position to X `0`, Y `1`, Z `0`. A capsule is two metres high, so at 1 it stands on the ground.
5. Click **Add Component**, then **New Script...**, type `my_player` and press Enter. The Script panel opens.

> The file is called `my_player`, and the class inside is called `MyPlayer`. Keep both names, they belong together.

## 2. Walk {#walk}
find: wasd movement first script player code

Delete everything in the Script panel and put this in:

```script
class MyPlayer
  var speed = 5.0          # Metres per second. (0 to 20)

  fn update(self, me, dt) then
    var forward = key("w") - key("s")
    var side = key("d") - key("a")
    me.x = me.x + side * self.speed * dt
    me.z = me.z - forward * self.speed * dt
  end
end
```

Press **Ctrl+S** to save, then the **Play** button at the top. Walk with W, A, S and D. Press Play again to stop.

What the lines mean:

- `var speed = 5.0` is a value. It also appears in the Inspector, so you can change it without touching the code.
- `update` runs for every picture, about 60 times a second. `me` is the object the script sits on: your capsule.
- `key("w")` is 1 while the key is held, and 0 if not. So `key("w") - key("s")` is 1 for forward, -1 for back, and 0 for both or none.
- `dt` is the time since the last picture. A speed multiplied by `dt` is the same on slow and fast computers.
- X goes to the right, Y goes up, and forward is **minus** Z.

## 3. Look around {#look}
find: camera mouse third person turn

Now the mouse turns the player, and the camera follows behind. Replace the whole script:

```script
class MyPlayer
  var speed = 5.0          # Metres per second. (0 to 20)
  var mouse_speed = 0.15   # How fast the mouse turns you. (0 to 1)

  fn start(self, me) then
    grab_mouse(true)
  end

  fn update(self, me, dt) then
    # turn with the mouse
    me.ry = me.ry - look_x * self.mouse_speed

    # walk to where the player is looking
    var forward = key("w") - key("s")
    var side = key("d") - key("a")
    var a = me.ry * PI / 180
    me.x = me.x + (cos(a) * side - sin(a) * forward) * self.speed * dt
    me.z = me.z - (sin(a) * side + cos(a) * forward) * self.speed * dt
  end

  fn late(self, me, dt) then
    # the camera stays behind the player
    var a = me.ry * PI / 180
    camera.x = me.x + sin(a) * 6
    camera.y = me.y + 3
    camera.z = me.z + cos(a) * 6
    camera.rx = -18
    camera.ry = me.ry
  end
end
```

Save and play. Press **Esc** to get your mouse back.

What is new:

- `start` runs once at the beginning. `grab_mouse(true)` hides the pointer and keeps it in the game.
- `look_x` is how far the mouse moved. `me.ry` is the direction the player looks in, in degrees.
- `sin` and `cos` turn "forward" into the right mix of X and Z for that direction. They want radians, so the degrees are multiplied by `PI / 180`.
- `late` runs after `update`, when the player has already moved. That is the right moment for the camera.

## 4. Jump, fall and bump into walls {#jump}
find: gravity jump collision wall floor ray physics

Give yourself something to jump on: **GameObject**, **Cube**. Set its position to X `0`, Y `0.75`, Z `-6`, and its scale to X `3`, Y `1.5`, Z `1`.

Then replace the script one last time:

```script
class MyPlayer
  var speed = 5.0          # Metres per second. (0 to 20)
  var mouse_speed = 0.15   # How fast the mouse turns you. (0 to 1)
  var jump_power = 8.0     # How hard you jump. (0 to 20)
  var gravity = 20.0       # How hard the ground pulls. (0 to 50)
  var fall = 0.0           # Speed up (+) or down (-) right now.
  var on_floor = false
  var home = [0, 0, 0]

  fn start(self, me) then
    grab_mouse(true)
    self.home = [me.x, me.y, me.z]
  end

  # Is there something solid in the way?
  fn blocked(self, me, x, z) then
    var far = sqrt(x * x + z * z)
    if far == 0 then
      return false
    end
    var hit = ray(me.x, me.y - me.sy / 4, me.z, x / far, 0, z / far, far + 0.5, me)
    return hit != null
  end

  fn update(self, me, dt) then
    # turn with the mouse
    me.ry = me.ry - look_x * self.mouse_speed

    # walk to where the player is looking
    var forward = key("w") - key("s")
    var side = key("d") - key("a")
    var a = me.ry * PI / 180
    var x = (cos(a) * side - sin(a) * forward) * self.speed * dt
    var z = 0 - (sin(a) * side + cos(a) * forward) * self.speed * dt

    # each direction on its own, so that you slide along walls
    if not self.blocked(self, me, x, 0) then
      me.x = me.x + x
    end
    if not self.blocked(self, me, 0, z) then
      me.z = me.z + z
    end

    # jump, but only from the floor
    if key_hit("space") and self.on_floor then
      self.fall = self.jump_power
      sound("jump")
    end

    # fall
    self.fall = self.fall - self.gravity * dt
    me.y = me.y + self.fall * dt

    # land: look down from the middle of the player
    self.on_floor = false
    var half = me.sy / 2
    if self.fall <= 0 then
      var hit = ray(me.x, me.y, me.z, 0, -1, 0, half + 0.05, me)
      if hit != null then
        me.y = hit.y + half
        self.fall = 0
        self.on_floor = true
      end
    end

    # fell off the world? back to the start
    if me.y < -20 then
      me.x = self.home[0]
      me.y = self.home[1]
      me.z = self.home[2]
      self.fall = 0
    end
  end

  fn late(self, me, dt) then
    # the camera stays behind the player
    var a = me.ry * PI / 180
    camera.x = me.x + sin(a) * 6
    camera.y = me.y + 3
    camera.z = me.z + cos(a) * 6
    camera.rx = -18
    camera.ry = me.ry
  end
end
```

Save and play. Jump with **Space**, onto the cube and down again.

What is new:

- `fall` is the speed up or down. Gravity makes it a little smaller in every picture, so the player rises, slows down and falls.
- `ray` looks from a point in a direction and tells what it finds first. It gives `null` if there is nothing. One ray looks down for the floor, others look ahead for walls.
- The last value of `ray` is `me`: the ray must not find the player itself.
- `blocked` is a function of your own. You call it with `self.blocked(self, ...)`.

## 5. Make it yours {#yours}
find: change ideas next steps improve player

Stop the game, click the player, and try other numbers in the Inspector: **Jump Power** 14 feels like the moon, **Gravity** 50 like lead. Then try these:

**Run with Shift.** Put this below the line `var a = ...` in `update`, and write `fast` instead of `self.speed` in the two lines after it:

```part
var fast = self.speed
if key("shift") then
  fast = self.speed * 2
end
```

**Jump twice.** Add `var jumps = 0` at the top of the class, and replace the part that jumps:

```part
if self.on_floor then
  self.jumps = 2
end
if key_hit("space") and self.jumps > 0 then
  self.jumps = self.jumps - 1
  self.fall = self.jump_power
  sound("jump")
end
```

**See through its eyes.** In `late`, put the camera into the head, and hide the capsule with `me.visible = 0` in `start`:

```part
camera.x = me.x
camera.y = me.y + 0.7
camera.z = me.z
camera.rx = clamp(camera.rx - look_y * self.mouse_speed, -85, 85)
camera.ry = me.ry
```

## If it does not work {#help}
find: problem trouble broken not moving

- **Red line in the script:** read the Console at the bottom. It says what is wrong, why, and how to fix it. Most often an `end` or a `then` is missing.
- **Nothing moves:** click the player and look for **My Player** in the Inspector. If it is not there, use **Add Component** and choose it.
- **The player falls through the ground:** the ground needs a **Box Collider**. In the template Empty it has one.
- **The player sinks in or floats:** its position Y should be `1` at the start.
