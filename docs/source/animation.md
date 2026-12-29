Move, turn, grow, colour and switch anything over time. You record it by hand, or take one of the ready moves.

![The robot of Motion Workshop in the Animation panel](animation.webp)

## Your first animation

1. Select an object.
2. Press the **+** beside the tabs at the bottom, open **Animation** and choose **Create Clip**. Give it a name.
3. Press the red record button.
4. Click on 1 second in the ruler, then move or turn the object in the Scene. A key appears.
5. Press Space to watch it. Press the red button again when you are done.

The scene itself never changes: the clip only says how far the object is from where you built it. So the same clip works on every copy, wherever it stands. The button with the eye switches between the animation and the scene as it was built.

In a hurry? **Ready Moves** has a door, a jump, a shake, a swing, a heartbeat and more. They are ordinary keys, change them as you like.

## What can be animated

**Add Property** lists everything the selected object has: position, rotation, scale, colour, emission, whether it is there at all, and the values of its components. The strength of a lamp or the speed of a spinner is as easy as a position.

Children belong to the clip of their parent. Select the arm of a robot while its clip is open and record: the arm gets rows of its own. Limbs turn around their middle, so hang them on an empty object that sits in the shoulder, and turn that.

A clip finds children by their names. Rename one, and its rows are marked red.

## Keys

| Do this | What happens |
| Click a key | selects it. Its time and value are at the bottom |
| Drag it | moves it in time. With Ctrl in fine steps |
| Drag over several | selects them all |
| Shift+click | one more, or one less |
| Right click on a key | how it goes on to the next one: smooth, straight, jump, bounce, rubber band and more |
| Right click beside it | add keys, paste, show everything |
| The diamond beside a value | sets or removes a key at this moment |
| Wheel, Shift+wheel | zoom, move along |

These keys work while the panel is active:

| Key | What it does |
| Space | play and stop |
| R | record |
| K | set keys here |
| C | curves |
| F | show everything |
| , and . | the key before, the next key |
| Arrow left and right | a small step |
| Delete | delete the selected keys |
| Ctrl+C, Ctrl+V | copy and paste keys, also into another clip |

## Curves

![The same clip as curves](curves.webp)

The curve button shows how each value runs. Drag keys up and down, or hold Shift to keep their time. Give a key the way **Free Curve** and it gets handles. Hold Alt to bend only one side.

## Play a clip in the game

Creating a clip gives the object the component [Animation](components.html#animation). It plays at once. Switch **By Itself** off and it waits for the signal `on`, and `off` runs it backwards. That is all a sliding door needs: a Touch Signal that sends `on` when the player comes and `off` when the player leaves.

A clip plays **Once**, in a **Loop**, or **There and Back**.

The flag in the toolbar puts a signal into the clip: at that moment an object is told something. The chest in the template *Motion Workshop* tells its treasure to rise while the lid is still opening.

## The Animator

![The states of the robot](animator.webp)

An Animator switches between clips by itself. Each box is a state that plays one clip, each arrow is a way from one state to another, and the orange state is the first one.

1. Select the object and choose **Assets**, **Create Animator**.
2. Right-click the empty space for a new state, or drag a clip from the Project panel.
3. Right-click a state, choose **Make Transition**, and click the state it leads to.
4. Add a param on the left, then click the arrow and choose **Add Condition**.

| Param | What it is |
| Number | a script sets it |
| Switch | on or off. A signal with its name flips it |
| Signal | counts once: jump, wave, hurt |
| Speed over Ground | measured. More than 0.5 means walk |
| Speed Upwards | measured. Less than 0 means falling |
| On Ground | measured |

**Blend** is how long two clips melt into each other. **Wait until it has played** lets the first clip end. Arrows from **Any State** count everywhere.

States can also play the movements of a [Blender model](blender.html) that hangs on the object.

## A film in the game

The component [Cutscene](components.html#cutscene) shows the picture of another camera while a clip plays, with black bars. The player waits until it is over, or skips it with Enter. Hang the camera on the object with the Cutscene, and animate it in the clip.

## From a script

| Command | What it does |
| `play_clip(me, "open")` | plays a clip on this object |
| `play_back(me)` | runs the clip backwards from here |
| `stop_clip(me)` | stops where it is |
| `clip_done(me)` | true when a clip that plays once has ended |
| `set_anim(me, "jump", 1)` | sets a param of the Animator |
| `anim_state(me)` | the name of the state it is in |
| `glide(me, "y", 3, 0.5, "bounce")` | one value softly to a goal: which, where, seconds, how |

`glide` needs no clip. It knows `x y z rx ry rz sx sy sz r g b glow`, and the ways `smooth line in out back bounce elastic`.

```hook
  fn start(self, me) then
    glide(me, "sy", 1.5, 0.4, "elastic")
  end
```
