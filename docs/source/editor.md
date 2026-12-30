A tour through the window: what each panel is for, how to move around in 3D, and the keyboard shortcuts.

![The editor with the Neon Arena template open](editor.webp)

## The panels

| Panel | What it is for |
| Hierarchy | All objects in the scene. Drag one onto another to make it a child: children move along with their parent. |
| Scene | The world you are building. Click objects to select them, drag the arrows to move them. |
| Game | The running game. It opens by itself when you press Play. |
| Visual | Scripts made of blocks. See [Visual Scripting](visual-scripting.html). |
| Script | The code editor for Arc. |
| Inspector | Everything about the selected object: place, look, and its components. Or the settings of a file you clicked in the Project panel. |
| Commands | A list of commands for scripts. A click puts one into your code. |
| Project | The files of your project, in folders you make yourself. See [Files and folders](#files-and-folders). |
| Console | Messages, warnings and errors. Click an error to go to its line. |
| Animation | Keys over time: moves, turns and changes objects. See [Animation](animation.html). |
| Animator | States and the ways between them: stand, walk, jump. |
| Add-ons | Install more components from GitHub. |
| Viewer | A model or texture alone, from all sides. Opens with a double-click on the file. |
| Settings | Everything that can be set, for the editor and for your game. See [Settings](settings.html). |

You can move every panel. Drag its tab onto another panel to put it there as a tab, or to an edge to split. Double-click a tab to make it fill the window, and again to go back. **Window** and **Reset Layout** brings the standard back.

Only the panels you always need are open at first. The **+** beside the tabs opens the others, such as Script, Particles, UI, Animation, Lighting, Navigation, Mixer, Shader and Profiler. Many open by themselves when you double-click a file. The cross on their tab closes them again.

## Move around in the scene

| Do this | To |
| Hold the right mouse button | look around, and fly with W A S D, Q and E |
| Hold the middle mouse button | slide sideways |
| Hold Alt and drag | circle around the selected object |
| Turn the mouse wheel | zoom |
| Press F | fly to the selected object |
| Press 1, 3 or 7 | look from the front, the side or above |
| Click the axes at the top right | look from the front, the side or above |

## Change objects

The four tools stand at the top left of the scene.

| Key | Tool |
| Q | Hand: slides the view |
| W | Move |
| E | Rotate |
| R | Scale |

Hold Ctrl while dragging to snap to steps. The number next to the magnet is the size of a step. **Global** and **Local** choose whether the arrows follow the world or the object. **End** drops the object onto the ground below it.

### Several at once

Hold Shift and click objects in the scene, or hold Ctrl and click them in the Hierarchy. Moving, duplicating, copying, deleting and dropping to the ground then work on all of them. The Inspector shows the one you clicked last.

**Ctrl+R** repeats an object in a row. `5 2 0 0` makes five more, each 2 metres further along x.

### Dark scenes

![Dead Circuit under the work light](work-light.webp)

**View** at the top right of the scene has a **Work Light**: it shows everything, whatever the real light is. It goes on by itself in dark scenes and never changes the game. **H** hides an object while you work, for example a ceiling. **Alt+H** shows everything again.

In the Inspector, drag a number sideways to change it, or click and type.

## Components

Press **Add Component** at the bottom of the Inspector. Type to search, or open a group. The text below the list says what the marked component does.

![The window with all components](adder.webp)

- The tick beside the name switches a component off without removing it.
- The three dots offer copy, paste, reset, move up and remove.
- Hold the mouse over the name of a value to read what it means.
- A long component shows its first values and those you changed. **more** below them shows all.

If a component needs others, they are added with it. The green lines in the scene show colliders. More about them in [Physics and colliders](physics.html).

## Prefabs

A prefab is an object kept as a file, with its children and components, so that you can use it many times.

- To make one, drag an object from the Hierarchy into the **Prefabs** folder of the Project panel.
- To use it, drag it from there into the scene.
- To change all copies, double-click the prefab in the Project panel. Or change one copy and press **Apply** in the Inspector. **Revert** goes back to the file.
- Scripts create them while the game runs: `spawn("Enemy", 0, 1, 5)`.

### Make a prefab

Three ways, all in the Project panel:

- Right-click a free spot or the folder Prefabs, choose **Prefab...** and a start: empty, a shape, a light, a model or what is selected. Give it a name.
- Drag an object from the Hierarchy into the panel.
- Select an object and press **Ctrl+Shift+P**.

A right click on a file offers what can be done with it: place it, open it, rename, duplicate, show it in your files, move it to the trash. A short right click in the Scene view does the same for objects.

### A prefab opened alone

![The prefab Guard, opened alone](prefab.webp)

A double-click opens the prefab without the rest of the scene. The blue bar says which one it is. Move, add and delete parts as usual, Ctrl+Z works too. **Scene** at the left of the bar goes back and keeps your changes, **Discard** goes back without them. Afterwards every copy has the new parts, in all scenes. What you had changed on a single copy stays the way it is there.

## Files and folders {#files-and-folders}

find: project panel file manager folder create move rename delete organize drag

![The Project panel with folders of a game](project.webp)

The Project panel is a file manager. **There are no folders you have to use.** Make your own with **New Folder**, name them as you like, and put anything anywhere: one folder per level, per enemy, or everything on one heap. The engine finds every file by its name.

| Do this | And this happens |
| New Folder | a new one inside the open folder |
| The plus | makes a visual script, prefab, scene, clip, effect, screen or Arc script in the open folder |
| Click a folder on the left | opens it. The small arrow unfolds those inside |
| Double-click a file | opens it in the right panel |
| Drag files onto a folder | moves them, on the left, on the right, or onto the path at the top |
| Ctrl and click | chooses several, to move or delete them together |
| Right-click | rename, duplicate, show in Files, move to the trash |
| The search field | finds files and folders in the whole project |
| Drop files from outside onto the window | puts them into the open folder |

- When you rename a prefab, sound, scene or other file, scenes and visual scripts that use it follow.
- Two files of the same kind may not have the same name, not even in different folders, because they are found by it.
- The scene `main` stays at the top. The game begins with it.
- Deleted things lie in the trash of your computer and can be brought back.

## Files in the Inspector

Click a file once in the Project panel, and the Inspector shows its settings. The file itself is never changed, they are kept in `files.txt` in the project. **Reset to the Usual Values** removes them.

![A sound in the Inspector](sound.webp)

| File | What can be set |
| Sound | Volume, pitch, a little change each time, how far it is heard, echo, cutting off the start and end, fading in and out. Belongs to the sounds or the music. |
| Texture | How many metres one picture covers, shine, metal, smooth or square pixels, mirrored. |
| Model | Size, rotation, color, emission and collider it arrives with. Bumps, roughness and metal of its surface. The speed of every movement. |
| Prefab | What is inside, and how many copies the scene has. |
| Script, Visual Script | What it does and which values it has. |
| Scene | Makes it the first scene of the finished game. |

Size, rotation, color and collider count for models you place from now on. **Use This on All Copies in the Scene** changes those that are already there, except for their colliders.

## The Viewer

![An alarm lamp in the Viewer](viewer.webp)

Double-click a model or texture to look at it alone. Drag to turn it, use the wheel to zoom, and the middle mouse button to slide. The right mouse button moves the light. The buttons at the top show the triangles, the floor and a person of 1.75 metres for comparison. Models that move have a bar at the bottom: choose a movement, stop it, and drag through it.

## Scenes

A scene is one level. **File** and **New Scene** makes another one. The game starts with `main`, or with the **First Scene** in the settings of the project. Scripts change it with `load_scene("level2")`.

## Your own models and sounds

Drop files onto the window: models, `.wav` sounds, and `.png` or `.webp` pictures. They appear in the Project panel. Drag a model into the scene to use it. A picture can be chosen as **Material** of any object.

Most kinds of models need Blender on your computer. See [Models from Blender](blender.html).

## If something goes wrong

When a script breaks, the Console tells what is wrong, why, and how to fix it, with all values of that moment. [Every message is explained here](errors.html).

Every 30 seconds, or as often as you set it, the editor keeps a copy of a scene with unsaved changes. After a crash, open the project and choose **File**, **Restore Autosave**.

## Give your game to others

**File** and **Build Game (.arc)**, or **Ctrl+B**, turns the whole project into one single file: the scenes, blocks, scripts, pictures and sounds, and the engine too. It lies in the folder `build` of your project. Nobody needs Arcade to play it, only Arc:

```sh
arc "My Game.arc"
```

The file works with the original Arc 0.7 by Void as well. The computer needs Linux with SDL2, OpenGL and OpenAL.

- The first start takes a moment longer, because the game unpacks its pictures and sounds. They go to `~/.local/share/arcade-games/`, and what the player saves lies there too. A newer version of your game finds the old saves.
- Give two different games different names, or they share their saves. The name is in the **Project Settings** on the page **Build**, with the version and your name.
- What is in the file can be read by everybody, also your scripts.

**Build Game with Arc** makes a folder instead that brings Arc along. It starts with `start.sh`, for players who do not have Arc.

## Keyboard shortcuts

All of them can be changed, and there are more: see the page **Shortcuts** in the settings.

| Keys | What happens |
| F5 or Ctrl+P | Play and stop |
| F6 | Pause |
| F7 | One picture further, while paused |
| Ctrl+K | Search commands, objects, components, scripts and settings |
| Ctrl+, | Settings |
| Ctrl+6 | Animation |
| Ctrl+S | Save |
| Ctrl+Z, Ctrl+Y | Undo, redo |
| Ctrl+C, Ctrl+V | Copy and paste the object |
| Ctrl+D | Duplicate the object |
| Ctrl+A | Select everything |
| Ctrl+R | Repeat in a row |
| H, Shift+H, Alt+H | Hide, show only this, show all |
| Delete | Delete the object |
| F2 | Rename |
| F | Fly to the object |
| G, N, X | Grid, snapping, axes of the world or the object |
| L, C | Work light, all colliders |
| End | Drop to the ground |
| F3 | In the game: speed and what costs time |
| Esc | Get the mouse back from the game |

## Play without the editor

```sh
./play.sh /home/me/Documents/Arcade/my-game
```

This starts only the game. F11 switches to the full screen, Esc ends it.
