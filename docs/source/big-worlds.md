Tens of thousands of things, forests up to the horizon, and a world that loads around the player while the game runs.

## In one minute

1. Build every part of your world as a scene of its own: `village`, `forest`, `cave`. Put the middle of each at 0, 0, 0.
2. In the main scene, add an empty object where the village should lie, and give it the component **World Area**.
3. Choose the scene, and write how wide and deep it is. The Scene view shows its box.
4. Press Play and walk. The village comes when the player is near, and goes when they are far away. There is no loading screen.

The player, the camera, the sun and the menus belong into the main scene.

## World Area

find: streaming open world load unload level chunk seamless

| Value | What it does |
| Scene | its things come here |
| Width, Depth | how large the area is, in metres, with the object in the middle |
| Distance | it is loaded when the player is nearer to its edge than this. Give it 60 metres or more, for loading takes a few seconds |
| Remembers | what was moved, opened, switched or taken is still like that when the player comes back |

- The player is the object with the name **Player**. Without one, the camera counts.
- A player and cameras inside of an area scene are left out. So you can also play such a scene alone.
- The sky, the baked light and the NavMesh always come from the main scene.
- **Saved games** know what every area remembers, also the ones that are far away just then.

## Areas in scripts

```part
load_area("Cave")               # it comes and stays, however far away the player is
leave_area("Cave")              # it goes and does not come back by itself
auto_area("Cave")               # the distance decides again
if area_here("Cave") then       # is all of it there?
  print("Welcome")
end
other.stays = 1                 # this thing does not go when its area goes
```

The name is that of the object with the World Area. The same is there as blocks for Visual Scripting.

`find()` gives nothing while the area of a thing is away, so ask before you use it. `send_to()` always works: when nobody of that name is there, the signal waits until the area comes. The object with the World Area gets the signals `area here` and `area gone`.

What hangs on the player goes along with them. A thing that the player only pushes into another area goes back with its own area, unless you set `stays`.

## Many things

find: slow many objects instancing draw calls

You do not have to do anything. When a scene starts with 2000 things or more, all that have the same model and material are drawn together, also for shadows. Still things without components cost almost nothing while the game runs. Use the same few models again and again, and change their size, colour and direction.

These are drawn one by one, so use fewer of them: glass and water, animated figures, tilemaps, models with several materials, and things whose material got its own values from a script.

**Casts Shadow** in the Inspector switches off the shadow of one thing. That is good for small things like grass, coins and pebbles.

In a scene with more than 6000 things, the scripts of a thing that was just switched on start one picture later.

## Large terrains

A terrain can have up to 1024 squares on each side. Above 512, the ground further away is drawn with fewer triangles, without gaps.

- **Simple Trees From** in the Project Settings: plants further away than this are flat pictures of themselves. It is much faster in forests. 60 is a good value. Terrains with more than 512 squares do it by themselves.
- **View Distance** can be more than 600 metres. Give the world a little fog, so that its end is soft.

## Bullets, enemies and effects

`spawn("Bullet")` and `remove(me)` are fast, also a hundred at once. You need no pool of your own.

Prefabs that are named in a component are read when the scene starts. Does a script make the name itself? Then write `ready_prefab("Boss")` in its `start`, or the first boss makes the game stop for a moment.

## Good to know

- Pictures as `.webp` are read in small steps. A `.png` or a `.mesh` is read in one go, so a very large one can still be felt when its area comes. Use `.webp` for the pictures of areas, and terrains with 256 squares or less.
- Keep everything within 10 kilometres of the middle of the world. Further out, numbers are not fine enough: from 20 kilometres on surfaces begin to flicker, and at 50 kilometres one sees stripes.
- Look at the Profiler when something is slow. It shows how many things and triangles are drawn.
