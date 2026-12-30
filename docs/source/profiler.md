The panel **Profiler** shows how long each picture of your game takes, and what the time goes to.

## In one minute

1. Choose **Window** and **Profiler**. It opens at the bottom.
2. Press **Play**. The curves begin to run.
3. Click on a high place. Recording stops, and on the right you see which components and objects took the most time.
4. Press the button at the top left to go on recording.

Move the mouse over the curves to read the numbers of that picture on the left. Turn the wheel over them to look further back.

## The time

A game with 60 pictures per second has 16.7 milliseconds for each. Two lines show the limits for 60 and for 30 pictures per second.

| Color | What it is |
| Scripts | Components and your own scripts. |
| Physics | Falling, pushing and touching. |
| Drawing | The scene, with the time the graphics card needs. |
| Interface | Texts, bars and menus. |
| Waiting | Nothing to do until the next picture is due. Much of it is good. |

A red mark shows a picture that took more than twice as long as usual. The player feels it as a short stop.

## The other curves

- **Memory**: what the game holds. If it grows all the time, something is made and never removed.
- **Drawn** and **Hidden**: objects in the picture, with their shadows, and those skipped behind walls. See [Draw less](lod.html).
- **Triangles** of the picture.
- **Physics Bodies** that are awake. Those at rest cost almost nothing.
- **Sounds** that play at the same time.

## An example

The game stops for a moment again and again. Click on a red mark. Under **Objects** stands `Director  Spawner  24 ms`: the object Director makes too many enemies at once. Let it make one per picture.

## Good to know

- Only a game that runs inside the editor is measured. In its own window press **F3** for a short list.
- The game measures only while the panel is open and recording. Then many small components cost a little more than usual.
- The last 1200 pictures or more are kept until the next **Play**.
