People, animals and machines from Blender keep their bones in Arcade. Movements change softly into each other, arms shoot while legs run, feet find the stairs, and a sword stays in the hand.

## Bring a figure in

Drop a `.glb`, `.gltf`, `.fbx` or `.blend` file with an armature onto the editor. After about two seconds the model is in the Project panel. Drag it into the scene. It gets an Animation Player and a slim collider by itself.

What is kept:

| In the file | In Arcade |
| Bones | up to 250 for one model, 4 for each corner |
| Actions | movements with the same name, of any length |
| Materials | as many as you like, each with its own pictures up to 4096 pixels |
| Holes in a picture, like hair and leaves | cut out, also in the shadow |
| Materials seen from both sides | seen from both sides |
| Materials made of calculating nodes | baked into a picture, only these |

The figure always looks forward in Arcade, no matter which way it looked in the file.

Models you brought in earlier stay as they are. Drop the file again to give them bones.

## Look at it

Click the model in the Project panel. The viewer plays its movements. The button with the joint shows the bones. Their names are in the list of **Attach to Bone**.

Every movement has two more rows in the Inspector:

| Row | What it does |
| Again | starts again when it is over. Otherwise it stays at its end |
| Signals | sends a signal at a moment: `step 0.25, step 0.75`. 0 is the beginning, 1 the end |

The signals arrive at all components of the figure, for example at an Audio Source or at your script.

## Components for bones

You find them under **Add Component > Animation**. Put them on the figure. With **Figure** you can also name another object that has the bones.

| Component | What it does |
| Attach to Bone | goes on the thing, not on the figure: a sword in a hand, a hat on a head. **Bone** shows a list |
| Look with Head | turns head and back to something |
| Feet on Ground | feet stand on stairs and slopes. The ground needs a collider |
| Reach | a hand goes to a place, like a door handle. Use it twice for both hands |
| Movement Layer | plays a movement from one bone on, over the rest |

All of them listen to the signals `on` and `off`.

The words `head`, `neck`, `spine`, `hips`, `hand.L`, `hand.R`, `foot.L` and `foot.R` work with most figures, also when the bones have other names in Blender. `L` is the left side of the figure.

## Walk, run and strafe in one state

1. Open the **Animator** panel and click a state.
2. Choose **Mix Several Movements**.
3. Choose under **Mixed by** which value decides. **Speed over Ground** is measured by itself.
4. Add the movements and say at which value each one shows alone: stand 0, walk 1.5, run 4.

In between they are mixed, and the steps stay together. For strafing choose a second value under **And by**: **Speed Ahead** and **Speed to the Right**.

## Movements that carry the figure

Some movements walk away from their place in Blender. Turn on **Carries** in the Animation Player or in the Animator, and the object goes along: exactly as far as the feet do. Off, the figure walks on the spot.

## From a script

| Command | What it does |
| `animate(me, "walk", 1)` | plays a movement and changes softly to it |
| `animate_soft(me, 0.4)` | how many seconds such a change takes from now on |
| `animate_mix(me, ["walk", 0.3, "run", 0.7], 1)` | several at once, with their shares |
| `animate_part(me, "aim", "spine", 1)` | a movement from one bone on, until it is stopped |
| `animate_part_once(me, "shoot", "spine", 1)` | the same, from its beginning to its end |
| `animate_part_stop(me, "spine")` | the part goes along with the rest again |
| `bone_place(me, "hand.R")` | where a bone is: x, y, z. `null` without such a bone |

```hook
  fn update(self, me, dt) then
    if key("w") then
      animate(me, "run", 1)
    else
      animate(me, "stand", 1)
    end
    if key_hit("f") then
      animate_part_once(me, "shoot", "spine", 1)
    end
  end
```

## With other parts of Arcade

- **Ragdoll** lets the bones fall and puts the figure back on its feet.
- **LOD Group** and **Simpler from Afar** work as with every model.
- **Shader Graph** materials cover the whole figure and replace its own materials.
- **Arms in the first person**: make the model a child of the camera.

## Good to know

- 30 different figures with 34000 triangles each cost about 2 milliseconds on the computer this was made on. Looking, feet and reaching cost more, about 0.15 milliseconds for each figure that does all three.
- Up to 512 figures can move at the same time.
- Old models without bones cannot use these components. They play their movements as before.
- `.fbx` files from Blender lose pictures for roughness and metal. `.glb` keeps them.
