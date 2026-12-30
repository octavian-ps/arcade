Enemies and helpers that find their way by themselves: around walls, up the stairs, over ramps and from floor to floor. The map they use is called a **NavMesh**. The panel **Navigation** makes it, behind the **+** beside the Inspector.

## In one minute

1. Choose **Window** and **Navigation**.
2. Press **Bake NavMesh**. Everything one can walk on turns blue. That usually takes less than a second.
3. Choose **GameObject** and **NavMesh Agent**. Its component has the field **Target**, which is `Player`.
4. Press Play. The agent follows the player wherever the NavMesh leads.

Without baking it works too: the game then makes the NavMesh at the start of the scene. In large scenes that takes a moment, so bake them.

## What counts as ground

The NavMesh is made from **colliders** that stand still. Doors, physics bodies and moving platforms are left out, so a closed door does not end the way.

| Setting | What it does |
| **Radius** | half as wide as those who walk. They keep this far from walls |
| **Height** | how tall they are. Where the ceiling is lower, they do not go |
| **Highest Step** | what they climb without a ramp: stairs and curbs |
| **Steepest Slope** | steeper ground is a wall |
| **Detail** | metres per square. Smaller finds narrow ways and takes longer |
| **Only This Area** | for large scenes: x and z of two corners, such as `10, -60, 70, 5`. Outside it nobody finds a way, and baking is quicker and finer |

When something has moved since, the panel says so. Bake again then.

## The components

| Component | What it does |
| **NavMesh Agent** | walks to its target. **Sees** makes it follow only what is near, **Wander** lets it walk around alone, **Tell** sends a signal when it has arrived |
| **NavMesh Obstacle** | blocks the way while it stands there, also when it is moved. For crates, cars and gates |
| **NavMesh Link** | a way that is no ground: a jump over a gap, a ladder, a drop from a roof. Agents hop from one end to the other |
| **NavMesh Area** | makes an object only a wall, or leaves it out. With **Cost** 5, agents rather walk five times as far around it: mud, water, fire |

The Stalker uses the NavMesh too, when the scene has a baked one. **Click To Move** finds its way around walls when the object also has a NavMesh Agent whose Target is empty.

## In a script

```hook
  fn start(self, me) then
    nav_go(me, 12, 0, -4)              # walks there, the object needs a NavMesh Agent
  end
  fn update(self, me, dt) then
    if nav_arrived(me) then
      nav_follow(me, find("Player"))   # and from then on it follows the player
    end
  end
```

`nav_stop(me)` lets it stand. `find_way(ax, ay, az, bx, by, bz)` gives the corners of a way as `[x, z, y]`, for your own movement. `nav_random(x, y, z, 15)` is a random place that can be reached from there, about that far away or farther. `nav_around(x, y, z, 15)` is one that is never farther away.

## When it does not walk

- **Nothing is blue.** The ground has no collider, or the ceiling is lower than **Height**.
- **The stairs are not blue.** The steps are higher than **Highest Step**, or narrower than the Detail.
- **It stops before a gap in the wall.** The gap is narrower than twice the **Radius**.
- **It walks through a crate.** Crates with a Physics Body are not part of the NavMesh. Give it a NavMesh Obstacle.
