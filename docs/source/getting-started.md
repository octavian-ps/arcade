Install the engine, start from a template, and make your first small game. It takes about ten minutes.

## What you need

- A computer with **Linux** and a graphics chip that can do OpenGL 3.
- These packages. Most desktops already have the first three.

On Fedora:

```sh
sudo dnf install SDL2 mesa-libGL freetype openal-soft git gcc make libffi-devel
```

On Ubuntu or Debian:

```sh
sudo apt install libsdl2-2.0-0 libgl1 libfreetype6 libopenal1 git gcc make libffi-dev
```

Arcade is tested on Fedora. Windows and macOS are not supported.

## Start it

Open a terminal in the engine folder and type:

```sh
./editor.sh
```

The first start builds the Arc language, which takes a few seconds. Then the **Hub** opens. Press **Add to App Menu** at the bottom left, and from now on you find Arcade next to your other programs.

![The Hub with templates to choose from](hub.webp)

## Create a project

1. Click **New Project**.
2. Choose a template. **Empty** is right for this page, the [other ones](templates.html) are finished games you can take apart.
3. Give it a name and a folder, and press **Create Project**.

The editor opens. Your project is a normal folder: copy it to make a backup.

## Build a player

1. In the menu bar, open **GameObject** and click **Capsule**. It appears in the scene and in the Hierarchy.
2. In the **Inspector** on the right, change its name to `Player`.
3. Press **Add Component**, type `third` and press Enter. **Third Person** arrives, and brings a Physics Body and a collider along.
4. Click **Main Camera** in the Hierarchy. Add the component **Follow Camera**.
5. Press the **Play** button at the top. Walk with WASD, look around with the mouse, jump with Space.

Press Esc to get your mouse back, and Play again to stop.

> Changes you make while the game runs are gone when it stops. Stop first, then build.

## Add something to collect

1. Add a **Sphere**, and drag it with the arrows to where the player can reach it. Give it a colour, and pull **Emission** up so it glows.
2. Add the components **Collectible** and **Spinner**.
3. In its Ball Collider, tick **Trigger**: now one can walk into it instead of bumping against it.
4. Press Ctrl+D a few times and move the copies around.
5. Create an empty object, call it `Score`, and add **Score Board**. Set **Goal** to the number of spheres.

Play again. The board counts what you pick up.

## Write your first script

Components cover a lot. For your own ideas there are scripts.

1. Click one of the spheres, press **Add Component**, choose **New Script...** and call it `wobble`.
2. The Script tab opens. Replace what is there with this:

```script
class Wobble
  var height = 0.5       # How far it moves. (0 to 2)
  var speed = 3.0        # How fast.
  var home = 0.0

  fn start(self, me) then
    self.home = me.y
  end

  fn update(self, me, dt) then
    me.y = self.home + sin(game_time * self.speed) * self.height
  end
end
```

3. Press Ctrl+S, then Play. The sphere bobs up and down.
4. Look at the Inspector: **Height** and **Speed** are there now, with a slider for the height. Every object with this script can have its own values.

`start` runs once, `update` runs for every picture, about 60 times a second. `me` is the object the script sits on. `dt` is the time since the last picture: multiply speeds by it, and the game runs equally fast on every computer.

## Where to go next

- Want to write a player yourself? Go on with [Your first player in code](first-player.html).
- Looking for the code for something? See [How do I ...?](how-to.html), or press `/` to search the whole manual.
- Never programmed before? Read [The Arc language](arc-language.html).
- Want to know what the buttons do? Read [The editor](editor.html).
- Looking for a certain component? There is [a page with all of them](components.html).
