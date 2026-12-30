How fast Arcade is, how it was measured, and what to do when a game is slow.

## See it in your game

Press **F3** while the game runs. It shows the pictures per second, how much is drawn, and the components that take the most time. In the editor, **How Much Is Drawn** in the menu **View** at the top right of the scene does the same for the scene. The [Profiler](profiler.html) shows curves over time and finds the one picture that took too long.

## Measured

A picture may take 16.7 milliseconds for 60 pictures per second. Rules are everything except drawing: scripts, components and physics. Before is the version without the improvements in `CHANGES.md`.

| What | Before | Now |
| 1000 still objects, rules | 1.00 ms | 0.17 ms |
| 1000 still objects, picture | 3.73 ms | 1.61 ms |
| 3000 still objects, rules | 4.21 ms | 0.52 ms |
| 3000 still objects, picture | 10.62 ms | 3.32 ms |
| 500 objects with a script, rules | 0.68 ms | 0.12 ms |
| 30 hunting enemies, rules | 2.40 ms | 0.83 ms |
| One ray among 1000 colliders | 0.55 ms | 0.007 ms |
| Castle Crusher, picture | 1.30 ms | 0.70 ms |
| Drift Rush, picture | 3.00 ms | 0.94 ms |
| Dead Circuit, picture | - | 3.71 ms |
| 200 falling crates, rules | 33.2 ms | 10.9 ms |
| 100 falling crates, rules | 13.4 ms | 5.25 ms |
| 50 falling crates, rules | 3.6 ms | 1.90 ms |
| 900 particles, picture | 2.29 ms | 1.17 ms |
| Saving 1000 objects | 14.6 ms | 12.3 ms |

Now is one run of `bench.sh`. Much of it comes from Arc itself: the copy in the folder `arc` was changed for Arcade and runs loops and calls about 1.7 times as fast as the original. The computer: GeForce RTX 4070 Laptop, 28 cores, of which Arcade uses one.

Run it yourself. It takes about 15 seconds:

```sh
./bench.sh
```

## Limits

- **Falling crates.** Around 200 bodies touching each other at once is the most for 60 pictures per second. Bodies at rest cost almost nothing.
- **Lights.** The 8 nearest are drawn, up to 32 if you want. Lamps set to Baked cost nothing. See [Lighting](lighting.html).
- **Scripts.** Arc makes about 28 million function calls per second. That is plenty for hundreds of objects, but not for a loop over all objects in each of them.

## Make a game faster

- Use one large object in place of many small ones for floors and walls.
- Turn off **Shadow** on objects nobody sees the shadow of.
- Keep what you found: call `find("Player")` in `start`, not in every `update`.
- Ask less often. An enemy that looks for the player ten times per second plays like one that looks sixty times.

## Settings that make a slow game faster

On the page **Graphics** of the project settings, the strongest first:

- **Quality**: Lowest to Best with one choice.
- **Renew Shadows Every**: 2 or 3 pictures. Hardly visible, unless something races past.
- **Skip Tiny Things**: 4 leaves out what is only a few pixels large.
- **Skip Hidden Things** in buildings, and **Simpler From Afar** for heavy models. See [Draw less](lod.html).
- **View Distance**, **Lights at Once**, **Sharpness**.
- On the page **Physics**, **Bodies Rest Beyond**: what is far away from the camera stops being calculated.
