Cameras that follow, glide, look around corners and fly softly from one view to the next.

A scene has one real camera. A **virtual camera** only describes a view: where to stand, what to look at. The real camera flies to the one with the highest priority. So you can put many of them into a level, and the game always shows the best one.

## In one minute

1. In the menu GameObject choose **Virtual Camera**. When there is a Player, it follows the Player.
2. Click it. The small picture at the bottom right shows what it will see, the yellow lines show where it will stand.
3. Change **Offset** and press Play.

The other camera components, such as First Person or Follow Camera, work as before. While a virtual camera is seen, it decides. When all are off, the real camera flies back to its own view.

## Where it stands

| Body | What it does | Good for |
| Stay | does not move. Give it something to **Look At** | rooms, corridors |
| Behind | turns with the object it follows | cars, running |
| Orbit | the mouse or the right stick turns it | third person games |
| Rail | slides along points, always next to the object | long halls, races |
| Frame | keeps its direction | games from the side or from above |

**Offset** is the place seen from the object: right, up, back. For a rail, make an empty object with some children: the children are the points. The menu entry **Rail Camera** does this for you.

## How soft

- **Damping** is how many seconds it needs to catch up. 0 is stiff.
- **Dead Zone** is how much of the picture the object may move in before the camera does. It never leaves the picture.
- **Avoid Walls** brings Behind and Orbit closer when a wall is in between.
- **Hand Noise** moves the view a little, as if somebody held the camera.
- **View** is the angle in degrees. A small one is like a telescope.

## Which one is seen

The one with the highest **Priority** that is on. There are three ways to change it:

- The signals `on`, `off` and `toggle` switch a virtual camera, for example from a Pressure Plate.
- A **Camera Zone** shows a camera as long as the player is inside its box.
- A script says it:

```hook
  fn touch(self, me, other) then
    use_camera("Boss Camera")
  end
```

`use_camera("")` goes back to the priorities. `live_camera()` tells the name of the one that is seen.

The component **Camera Brain** on the real camera sets how long the flight takes and how it feels. **Blend Time** on a virtual camera counts for the flight to this one. 0 cuts.

## Shaking

`camera_shake(me.x, me.y, me.z, 1, 0.5)` shakes the view: a place, how strong, how many seconds. Far away it is weaker: half as strong after 10 metres. A gamepad rumbles with it. The component **Camera Impulse** does the same when it gets a signal.

## Good to know

- Orbit turns only the camera. For a player that turns with the mouse as well, give both the same Mouse Speed. For a figure that runs towards the camera as well, set **Turns** of its Third Person to "where it walks": the keys then go by the view.
- Rails are straight between two points. Use more points for a bend.
- Only things without a Physics Body count as walls.
