Draw less and lose nothing: simpler models for what is far away, and nothing at all for what is behind a wall.

## Simpler from afar

A barrel with 3000 triangles is a waste when it is ten pixels high. The component **LOD Group** draws an object in up to three simpler steps while it gets smaller on the screen. LOD means level of detail.

1. Select an object with a model.
2. Press **Add Component** and choose **LOD Group**.
3. Move away from it in the Scene view. The row **Now** in the Inspector shows the step, and **Triangles** what each step takes.

Arcade makes the simpler models by itself. They keep their pictures and their movements.

| Field | What it does |
| Step 1, Step 2, Step 3 | The height on the screen, in percent, below which the step begins. 0 leaves it out. |
| Gone | Below this height the object is not drawn, and has no shadow. 0 means never. |
| Children | The children change together with the object. |
| Model 1, Model 2, Model 3 | A model of your own for a step. Give it the same outer size as the first one. |

A lamp post beside a long road, for example: Step 1 at 30, Step 2 at 12, Step 3 at 4, Gone at 1.

A script can change the fields:

```part
part(me, "lod_group").gone = 2.0
```

### For the whole project

**Simpler From Afar** on the page **Graphics** of the project settings does it for every model with at least so many triangles. 2000 is a good start. Objects with an LOD Group keep their own values.

To see the whole models in the Scene view, switch off **Simpler From Afar** in its menu **View**.

## Skip what is hidden

**Skip Hidden Things** on the page **Graphics** leaves out what is behind walls. Nothing has to be baked, and doors may open at any time: the graphics card checks it anew in every picture, so nothing appears too late. Lights and shadows stay as they are.

**How Much Is Drawn** in the menu **View** of the scene, F3 in the game and the [Profiler](profiler.html) show how many objects are hidden.

| Place | Off | On |
| Dead Circuit, along a corridor | 7.1 ms | 3.6 ms |
| Dead Circuit, towards a wall | 2.6 ms | 2.3 ms |
| Castle Crusher, an open field | 0.55 ms | 0.60 ms |
| 1500 loose boxes and balls | 1.66 ms | 1.74 ms |

Time for one picture on a GeForce RTX 4070 Laptop, 1280 x 720. Use it for buildings and corridors full of detail, and leave it off for open fields.

## Limits

- Ball, cylinder, cone and capsule have no simpler steps, they are small already. Terrains have their own.
- The simpler models are made when a scene loads, about 0.05 seconds for a model with 5000 triangles and half a second for a moving figure.
- Very thin parts, like the posts of a shelf, can disappear in Step 3. Use a smaller value, or a model of your own.
- Glass and water are never skipped, and hide nothing.
