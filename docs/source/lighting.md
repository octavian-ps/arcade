Light that you can see in the air, soft shadows, and light that bounces off the walls. All of it is in the panel **Lighting**, behind the **+** beside the Inspector.

![The Lighting panel beside a hall with sun rays](lighting.webp)

## In one minute

1. Choose **Window** and **Lighting**, or press Ctrl+8.
2. Press a **Mood**: Realistic, Sun Rays, Cinema Haze or Ground Mist. Classic brings the simple light back.
3. Press **Bake Light**. It takes a few seconds, and you can keep working.

The template [Light Studio](templates.html#light-studio) shows everything on this page. For the big show, start the [Light Show](templates.html#light-show).

## Volumetric light

![Spotlights with patterns in the haze](light-beams.webp)

Haze catches the light, so you see the rays of the sun and the beams of lamps. What stands in the way cuts them. **Strength** is how thick the haze is, 0 switches it off.

- Rays need something to cut them: a window, a gate, trees. On an open field you only get a bright mist, so use a small Strength there.
- **Forward Glow** makes rays brighter when you look towards the light.
- **Swirls** let the haze drift like smoke. **Haze Height** keeps it near the ground.
- **Quality** is how many steps each ray takes. Lower it if the game is slow.

## Baked light

![A white box between a red and a green wall](light-bounce.webp)

Real light bounces: a red wall makes the floor beside it reddish. This is too much work for every picture, so it is worked out once and saved. That is baking.

- Only objects that stand still catch and pass on light. Objects that move receive it. The component **Bake Options** decides it by hand.
- Glowing objects light the room too.
- Moved a wall or a lamp? The panel says that the light is out of date. Bake again.
- The result is in the folder `lighting` of your project and travels with the game.

**Show Probes** draws the points where light is measured. A smaller **Probe Gap** is finer. If walls thinner than the gap show dark or bright edges, make the walls thicker or the gap smaller.

**Mode: Realtime** works the light out again and again while the game runs, for a day that turns to night. It follows with a delay and costs the most.

## Lamps

Select a lamp and add **Light Settings**:

| Setting | What it does |
| Mode | Realtime costs time in every picture. Baked is free but never changes. Mixed is live and also bounces |
| Shadows | needs free **Lamp Maps** in the panel: a spot light takes 1, a point light 6 |
| Size | a larger lamp has softer shadows |
| Air | how strongly its beam shows in the haze |
| Temperature | warm or cold in Kelvin. 2700 is a light bulb, 6500 is daylight |
| Pattern | shines through blinds, a fan, water and more |
| Panel Width, Panel Height | turn the lamp into a shining area |

The **+** in the Hierarchy also has a finished **Area Light**.

## Mirrors and rooms

**Reflection Probe** takes a picture of a room for shiny things in it. Put it in the middle, give it the size of the room, and bake. **Light Volume** says which part of a scene is baked. Without one, everything is.

## If it gets slow

Lower these first: **Quality** of the volumetric light, **Lamp Maps**, then **Shadow Type** from Real to a simpler one. Switch lamps that never change to **Baked**.
