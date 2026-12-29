Fire, rain, magic, explosions: many small pictures that fly, shine and fade.

![The Particles panel with the effect Magic](particles.webp)

## In one minute

1. Press the **+** beside the tabs in the middle, open **Particles** and click a ready effect: Fire, Smoke, Explosion, Magic, Rain, Snow, Sparks, Fountain, Fireflies, Leaves, Portal or Dust.
2. Change something. The first change makes your own copy in your project.
3. Press **Put into Scene**. Or drag the file from the Project panel into the Scene.

## Layers

An effect has one or more layers. Fire is made of flames, smoke, a glow and sparks. Click a layer to change it, switch it off with its box, or look at it alone with **Show only this one**. Right-click a layer to copy or delete it.

In the picture, drag to turn, and use the wheel to come closer. The ball and the box are there to try collisions.

## The values

| Part | What you find there |
| Birth | how many per second or at once, and how long they live |
| Place | where they are born: a point, ball, cone, box or ring |
| Motion | speed, gravity, wind, turbulence, circles, and a pull to the middle |
| Collision | what happens at walls and on the ground: nothing, bounce, stay or vanish |
| Look | the picture, size, stretch and spin |
| Color | colours and opacity from birth to the end |

**Over Life** is a curve. The left side is birth, the right side is the end. Drag the points. A click adds one, a right click removes it. The bar of colours works the same way.

For your own picture, choose the picture **Own** and a picture of your project. **Columns** and **Rows** cut a picture with many small ones into a film.

## In a game

The component **Particle Effect** plays an effect at an object. It listens to the signals `on`, `off`, `toggle` and `play`. For an effect that is needed only once, use a script:

```hook
  fn touch(self, me, other) then
    play_effect("explosion", me.x, me.y, me.z)
  end
```

`play_effect` gives something back that you can keep and end later with `stop_effect`.

## If it gets slow

One layer shows at most 4000 particles. Large, see-through ones that cover the whole screen cost the most, so make smoke with few large pictures and not with many.

The older component **Particles** is still there. It is simpler and has no panel.
