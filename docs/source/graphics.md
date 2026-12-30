Modern graphics: bright light stays bright, floors mirror the room, and the sky knows where the sun is.

## In one minute

1. Open **Project Settings** and the page **Graphics**.
2. Set **Graphics** to **modern**.
3. Look at the Scene. Nothing else has to be changed: finer shadows and light come along by themselves.

Projects made earlier stay on **classic** and look exactly as before. Setting it back to classic takes the finer light back too. What you changed yourself stays as you set it.

## The three steps

| Graphics | What you get |
| classic | the picture of older projects |
| modern fast | modern with fewer steps for reflections and clouds, and without the finest details. For weaker graphics cards |
| modern | everything on this page |

The row **Quality** above it chooses between the last two: Lowest and Low take modern fast, the others modern. It never leaves classic by itself.

A graphics card that cannot do it shows classic. The game says so in the Console.

## What is different

| Part | What modern does |
| Light | there is light brighter than white. Lamps and the sun shine softly over their edge, without a hard border |
| Eyes | the picture slowly gets used to dark and glaring places |
| Reflections | wet floors, metal and polished things mirror what is in the picture. What is not in the picture comes from [reflection probes](lighting.html) and the sky |
| Water and glass | show what lies behind them, bent. Deep water is darker |
| Sky | blue above, bright at the horizon, red when the sun is low. The fog takes on its color. Day Night works as before |
| Clouds | have a bright and a dark side |
| Surfaces | bricks and tiles have real depth, and things get finer from close by |
| Leaves | let the sun through |
| Edges | are smoothed once more at the end. Nothing smears when it moves |

## Skin, cloth and car paint

Choose them as **Look** of an object, like metal or wood. Skin lets a little light through, cloth is soft at its edge, car paint has a clear layer on top. They also exist in classic, but plainer.

## Depth for your own pictures

Click a picture in the Assets panel and set **Relief**: how many centimetres its bright parts stand out from its dark ones. 1 to 3 is good for walls and ground. This works for pictures that repeat on an object, not for those of a model.

## Set the mood

All of these are in the Project Settings.

| Setting | What it does |
| Eyes Adapt | how strongly the eyes get used to light. 0 switches it off |
| Eyes Darken To, Eyes Brighten To | the limits. Lower the second one if your dark rooms are too bright |
| Light to Picture | film has strong contrast, natural lets strong light turn white instead of garish |
| Bloom, Exposure | as in classic |

A game can let the player choose. Changing it takes a moment, so do it in a menu:

```part
  fn hit(self) then
    change_setting("graphics", "modern fast")
  end
```

## If it gets slow

1. Choose **modern fast**.
2. Set **Sharpness** to 0.8. The picture is calculated smaller.
3. Set **Smooth Edges** to 2. The edges are smoothed at the end anyway.
4. Fewer clouds, less water and less glass help too.

The [Profiler](profiler.html) shows what takes the time.

## Good to know

- Things outside the picture are missing in reflections. At the border they fade over to the probe or the sky.
- **Bloom Begins At** and **Bloom From** of a [volume](post-processing.html) do nothing in modern: bloom comes from how bright something is.
- Reflections and contact shadows use the picture before. In very fast turns they are one picture late.
