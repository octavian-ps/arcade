Install the engine, start from a template, and make your first small game out of blocks. It takes about ten minutes, and you do not have to write code.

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

## Make your first visual script

Components cover a lot. For your own ideas there are **visual scripts**: blocks connected by lines.

1. Click one of the spheres, press **Add Component**, choose **New Visual Script...** and call it `wobble`.
2. The **Visual** panel opens with two blocks. On the left, press **Add** next to Variables, choose **Slider**, call it `speed` and write `2` below it.
3. Drag from the arrow of **Every Frame** into the empty page and let go. A window opens and shows what fits. Type `change value` and press Enter: **Change Value of Object** arrives, connected already.
4. Click its field **What** and choose `y`. Click **By** and write `sin(game_time * 3) * speed * dt`.
5. Press **Play**. The sphere bobs up and down.

This is the script. Instead of building it, you can also press **Copy** here, click into the Visual panel and press Ctrl+V:

```visual
var speed = 2  slider  How fast it bobs. (0 to 10)
Every Frame
  Change Value of Object: me ; y ; sin(game_time * 3) * speed * dt
```

Look at the Inspector: **Speed** is there now, with a slider. Every object with this script can have its own value.

**Every Frame** runs about 60 times a second. `dt` is the time since the last picture: multiply speeds by it, and the game runs equally fast on every computer.

> The template **Block Quest** in the Hub is a whole small game made only of blocks. Open its scripts and look how they work.

## Where to go next

- Learn everything about blocks in [Visual Scripting](visual-scripting.html). It is the main way to make games here.
- Looking for a certain thing? See [How do I ... with blocks?](visual-how-to.html), or press `/` to search the whole manual.
- Rather write code? Go on with [Your first player in code](first-player.html) and [How do I ... in code?](how-to.html).
- Never programmed before? Read [The Arc language](arc-language.html).
- Want to know what the buttons do? Read [The editor](editor.html).
- Looking for a certain component? There is [a page with all of them](components.html).
