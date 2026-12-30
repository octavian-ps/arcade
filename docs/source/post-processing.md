Give the picture a mood, let only one thing be sharp, and put cracks, stains and signs on your walls and floors.

## In one minute

1. Choose **GameObject** and **Post Processing Volume**.
2. Pick a **Ready Look** in the Inspector: Cinema, Horror, Dream, Old Film, Noir, Warm Evening, Cold Night or Neon.
3. Open the **Game** tab beside the Scene. It shows the look right away, without playing.

The Scene view stays plain so that you can work. Switch on **View** and its filters to see the look there too.

## Single effects

Switch on what you need below the look. It goes over the look. What is off stays as the [project settings](settings.html) say.

| Effect | What it does |
| Use Bloom | bright things shine over their edge. **Bloom From** says how bright they have to be |
| Use Vignette | dark corners |
| Use Grain | the noise of old film |
| Use Fringe | red and blue edges, like a cheap lens |
| Use Focus | only one distance is sharp. **Focus On** keeps an object sharp, whatever its distance |
| Use Motion Blur | the picture smears when the camera turns fast |
| Use Color | everything below it: exposure, contrast, saturation, temperature, a tint for shadows and one for bright parts |

**Focus Range** is how many metres are sharp all together. **Lift**, **Gamma** and **Gain** change how bright the dark, middle and bright parts are.

## Only in one place

Switch **Everywhere** off. Now the volume only counts for a camera inside its box. A purple outline shows the box while the object is selected. The thinner outline shows where it begins to fade in: that is the **Blend Distance**.

- Several volumes mix. Where they overlap, the highest **Priority** has the last word.
- The box turns with its object, but Scale does not change it. Use Width, Height and Depth.

A script can change every value. This volume gets stronger when the player is hurt:

```part
  fn signal(self, me, name, value) then
    if name == "hurt" then
      part(find("Pain"), "post_volume").strength = 1.0
    end
  end
  fn update(self, me, dt) then
    var v = part(find("Pain"), "post_volume")
    v.strength = towards(v.strength, 0, dt)
  end
```

## Decals

A decal lies on whatever is inside its box: a crack in a wall, a stain on stairs, an arrow on the floor.

1. Choose **GameObject** and **Decal**.
2. Move it onto a surface. The orange outline is its box, the arrow shows where it points.
3. Choose a **Pattern**, or drag a **Picture** of your project into it. See-through parts of a .png or .webp stay free.

| Setting | What it does |
| Points | Down for a floor, Forward for a wall. Turn the object for everything else |
| Width, Height, Depth | the box in metres. A small Depth keeps the decal off things behind the surface |
| Paint Color | times the color of the pattern. Blood in any other color than white is paint |
| Shine | wet or polished |
| Steepest | sides of things that turn away by more degrees stay free |
| Variant | another number is another crack or stain |
| On Moving | also on figures and other things that move. Usually they stay clean |

Decals are lit like the surface below them, with shadows.

## Decals from a script

`stamp_decal` leaves a mark while the game runs. It needs the pattern or picture, the place, the direction the surface faces, the size in metres and the seconds until it disappears. 0 seconds means it stays.

```hook
  fn update(self, me, dt) then
    var hit = look_ray(camera, 30)
    if mouse_hit() and hit != null then
      var d = stamp_decal("blood", hit.x, hit.y, hit.z, hit.nx, hit.ny, hit.nz, 1.2, 20)
      d.color = [0.2, 0.6, 1.0]
    end
  end
```

You can change `color`, `strength`, `glow`, `shine` and `variant` right after stamping.

The component **Gun** does this by itself: switch on **Bullet Holes**.

At most 200 stamps stay, the oldest disappear first. **Most Decals** in the project settings, page Graphics, changes that.

## Good to know

- Decals lie on solid things, not on glass and water.
- Baked light and mirrors do not know decals.
- Focus and motion blur cost the most. Decals cost by how much of the picture they cover.
- A scene without volumes and decals pays nothing for them.
