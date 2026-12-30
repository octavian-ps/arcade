# Arcade

A free 3D and 2D game engine for Linux. The engine and its editor are written in the language [Arc](arc/docs/index.md), and your games are made of blocks or Arc scripts.

![The editor](docs/files/editor.webp)

> **Made with AI, and honest about it.** Arcade was built with Claude. The language Arc was not: that is the work of Void. [More about this](#who-made-what)

- **Hub** with fourteen templates: a 3D adventure with quests and a boss, a 2D platformer, a small adventure made of blocks, a horror game, a shooter, a racing game, a physics puzzle, a platformer, a physics playground, an animation workshop, a light studio, a light show, a walk through the hills, and an empty project
- **Visual Scripting**: 276 blocks for everything from a door to a boss, turned into Arc before the game starts, so they are as fast as code. Your own blocks can be written in Arc
- **Modern graphics**: high dynamic range, reflections, contact shadows, real materials and a sky with sunset and clouds
- **Figures with bones**: hands that hold things, feet that find the stairs, heads that look at you, and movements that mix
- **2D**: sprites, sheets, animation, light, water, a platformer and a top-down player, and a 2D view in the editor
- **Big worlds**: tens of thousands of objects, terrains with 100000 trees, and areas that load while you walk
- **Game systems**: saved games, items, shops, crafting, conversations, quests, levels, enemies that search and hide, and several languages
- **Editor** with movable panels, prefabs, undo, a code editor and a live game view
- **A file manager** with your own folders, nothing is prescribed
- **Terrain and nature**: brushes for hills, grass, trees and stones, and ready landscapes
- **Particle effects** with layers, curves, colours and collisions, and 12 ready ones from fire to snow
- **UI editor** for menus, health bars, inventories and dialogs, with 7 ready screens
- **Errors that explain themselves**: which value was wrong, where it came from, and how to fix it
- **Animation** with a timeline, recording, curves, signals and ready moves, an Animator with states and blending, and cutscenes
- **Lighting** with volumetric light, baked light that bounces, soft shadows, area lights and reflections
- **543 settings** for the editor and your game, 93 of them keyboard shortcuts, and 13 finished looks from Retro TV to Comic
- **160 components**: colliders of every shape, joints, water, cars, enemies, doors, weapons, cameras, particles
- **Physics** with stacking, ropes, hinges, springs, magnets and ragdolls
- **Building levels** in the editor: rooms, stairs and doors with the mouse, and tilemaps for 2D games
- **Shader Graph**: your own materials out of 70 blocks, with 12 ready ones such as water, lava and hologram
- **NavMesh**: enemies that find their way around walls, up stairs and over gaps
- **Smart cameras, gamepads and keys** that the player can change
- **Audio Mixer** with groups, snapshots and echo for every room
- **Post processing and decals**: focus, colours, cracks, stains and bullet holes
- **Profiler, simpler models from afar and culling** for large scenes
- **Blender**: drop `.blend`, `.glb` or `.fbx` files onto the editor, textures and movements included
- **One file**: Build Game turns a whole project into a single `.arc` file that runs without the engine
- **Add-ons** that install straight from GitHub

## Install

Fedora:

```sh
sudo dnf install SDL2 mesa-libGL freetype openal-soft git gcc make libffi-devel
```

Ubuntu or Debian:

```sh
sudo apt install libsdl2-2.0-0 libgl1 libfreetype6 libopenal1 git gcc make libffi-dev
```

Then start it. The first start builds Arc, which takes a few seconds.

```sh
./editor.sh
```

## Manual

Open `docs/index.html`, or press **Learn** in the Hub. Begin with *Getting started*. New to programming? *The Arc language* starts from zero. Press `/` on any page to search everything: over 80 how-tos with code, over 60 made of blocks, commands, components, settings and errors.

## Tests

```sh
./check.sh
python3 docs/source/build.py --check
```

The first tests the engine, the Hub and all templates without opening a window. The second runs every example in the manual.

What changed is listed in [CHANGES.md](CHANGES.md). `./bench.sh` measures the speed.

## Who made what

**Arc, the programming language, is by Void.** Void started it completely independently of this project, and AI played next to no part in it. The language, its compiler and its virtual machine are Void's work, and the credit for them belongs there.

**Arcade, the game engine, is made with AI.** I got a Claude subscription and wanted to do something nice with it for Void: a game engine and a few more things, built in Void's own language, to show what Arc can do. So the ideas, the wishes and the testing by hand are mine, and practically all of the code, the templates, the sounds, the models and the manual were made by Claude.

**The copy of Arc in the folder `arc` is not the original.** In December 2026, Claude changed it for Arcade: it runs loops and function calls faster, and a few bugs are fixed. If something is wrong in there, please do not blame Void.

Is a game engine written by AI the same as one that people put years into? No. But it is better than no engine for Arc at all, it runs, it is tested, and you may take it apart, improve it, or throw out whatever you do not like.

## Licence

GNU General Public License, version 3. See [LICENSE](LICENSE). The folder `arc` holds a changed copy of the Arc language 0.7.0 by Void, under the same licence. The manual uses the fonts Comfortaa and Cantarell (SIL Open Font License).
