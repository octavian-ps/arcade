How to make things fall, bounce, swing and collide.

## Two parts: collider and body

- A **collider** is the shape that others bump into. Walls and floors need only this.
- A **Physics Body** makes the object fall, roll and get pushed. It needs a collider too.

Things without a collider are only decoration: one walks right through them.

## The colliders

| Collider | Right for |
| Box Collider | walls, floors, crates |
| Ball Collider | balls. It rolls properly |
| Capsule Collider | characters. It glides over small edges |
| Drum Collider | barrels, coins, wheels |
| Cone Collider | cones and tree tops |
| Ramp Collider | slopes. Fits the Ramp shape |
| Mesh Collider | your own models. Slower, so use it for things that do not move |
| Ground Collider | an endless floor |

An object can have several colliders, each with its own centre. That is how you build a table out of five boxes.

## See and change them

The collider of the selected object appears as green lines. A trigger is drawn in another colour. **All Colliders** in the menu **View** at the top right of the scene shows the colliders of all objects at once.

Press **Edit Shape** in the collider and pull the small squares in the scene. Only the side you pull moves.

![A collider being edited with its handles](collider.webp)

## Triggers

With **Trigger** ticked, things pass through, but scripts notice it: `touch` runs when something enters, `leave` when it goes out. Coins, goals and danger zones work like this.

## Grip and bounce

**Grip** is friction. 0 is ice, 1 is rubber. **Bounce** 0 lands dead, 0.8 jumps like a ball. When two things meet, both count.

## The body

| Value | What it does |
| Mass | heavy things push light ones. Weight does not change how fast something falls |
| Gravity | 1 is normal, 0 floats, 0.2 is a balloon |
| Drag, Spin Drag | slow it down like air or water |
| Stay Upright | never tips over. Right for characters |
| Hold X, Y, Z | does not move in this direction |
| Start Asleep | stays still until something touches it. Use it for towers of crates |

## Joints

Joints tie bodies together. **Other** is the name of the object to hold on to. Leave it empty to fix the body to its place in the world.

| Joint | Behaves like |
| Rope Joint | a rope: never longer than its length |
| Spring Joint | a rubber band |
| Pin Joint | a hook: swings in every direction |
| Hinge Joint | a door or a wheel: turns around one axis |
| Weld Joint | glue |

## Forces without scripts

Magnet, Wind Zone, Water, Gravity Zone, Conveyor Belt, Jump Pad, Constant Force and Explosive are ready components. The template **Physics Playground** has one of each to try.

## If something behaves strangely

- **It falls through the floor.** The floor needs a collider.
- **It jumps away at the start.** Two colliders overlap. Move them apart.
- **A thin wall lets fast things pass.** Make the wall thicker.
- **The game becomes slow.** Tick Start Asleep, use simple colliders, and remove what fell out of the world with Remove After or Fall Limit. Up to about fifty bodies that move at the same time work well.
