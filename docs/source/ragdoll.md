A figure that is hit goes limp and falls like a real body. You need one component for that.

## Try it

Choose **GameObject > Ragdoll Figure** and press Play. The figure made of simple shapes falls down. Click on it and look at its component **Ragdoll**.

## Your own figure

1. Give the figure the component **Ragdoll**, on the object that also has its Health and its collider.
2. Leave **When** at **it dies**. Now it falls as soon as its Health is at zero.
3. Press Play and shoot at it. It is thrown away from what hurt it.

It works with three kinds of figures:

- **One model of a person**, also an animated one. The engine cuts it into head, body, arms and legs by itself, in the pose it has at this moment. Skin and clothes stay as they are.
- **A figure made of several objects** under one parent. Every object is a piece. The biggest one is the body, and the others hang where they touch.
- **A single shape** like a capsule. It simply falls over.

## The values

| Value | What it does |
| When | it dies, on the signal `on`, at the start, or only from a script |
| Push | how fast it is thrown away from what hurt it |
| Get Up After | seconds until it stands up again. 0 is never |
| Vanish After | seconds until the body sinks into the ground. 0 lets it lie there |
| Weight | of the whole body |
| Stiff | how much the joints brake. 0 is a puppet, 15 a sack |
| Split | auto, or say it yourself: figure cuts one model, children uses the objects |
| Neck, Hips, Knees | where a model is cut, from 0 at the feet to 1 at the top. 0 finds the places |
| Rest Move | the movement in which the model stands with its arms down |

## See the pieces

Select the figure. Green shapes show the pieces of a model, yellow marks are the joints. If the arms belong to the body, the arms of the model touch it in this pose. Write another movement into **Rest Move**, one where the arms hang free. If the head is cut too low or too high, change **Neck**.

## Character Joint

The component **Character Joint** is the same joint for your own bodies: a lamp on a chain, a tail, a crane. It needs a Physics Body and a collider.

| Value | What it does |
| Other | the object it hangs on. Empty means its place in the world |
| Point | where the joint sits, measured in the size of the object. 0, 0.5, 0 is the middle of the top |
| Swing | how many degrees it bends to every side |
| Twist | how many degrees it turns around itself |
| Stiff | how much it brakes |

The yellow cone shows how far it can swing. Two bodies tied by this joint do not push each other.

## From a script

| Command | What it does |
| `ragdoll(me)` | goes limp, away from what hurt it last |
| `ragdoll_push(me, 0, 3, -8)` | the same with a push of your own: x, y, z in metres per second |
| `is_limp(me)` | does it lie there? |
| `stand_up(me)` | gets up again, where the body lies now |
| `leave_body(me)` | only a body falls down. The object itself stays, for example to start again elsewhere |

```
class PartKnockedOver
  fn touch(self, me, other) then
    if other.name == "Car" then
      ragdoll_push(me, other.speed_x, 4, other.speed_z)
      after(3, me.name, "off", 1)
    end
  end
end
```

The signal `off` makes it stand up.

## Good to know

- While it lies there the object itself rests: its scripts and its collider wait until it stands up.
- Twelve bodies can lie around at the same time. After that the oldest one vanishes. One that has come to rest costs almost nothing.
- The pieces of a model do not bend. They overlap a little at the joints, so there are no holes. Long hair or a cape belongs to one piece and stays stiff.
- The model has to be a `.mesh`, see [Blender models](blender.html), and stand upright. Animals and other shapes work as figures made of several objects.
