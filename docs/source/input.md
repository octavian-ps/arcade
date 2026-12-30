Keyboard, mouse and gamepad, and a menu in which the player chooses other keys.

## Gamepads

Plug one in, also while the game runs. All ready players work with it at once, because the buttons press the usual keys too:

| Gamepad | Counts as |
| left stick | W, A, S, D, but softly: half the way is half the speed |
| right stick | the mouse |
| A | Space and Enter |
| B, X, Y | Ctrl, E, F |
| LB, or a click on the left stick | Shift |
| RB | R |
| RT, LT | left and right mouse button |
| cross | arrow keys |
| Start, Back | P, Tab |

Speed of the right stick, dead zone and rumble are in Edit > Project Settings > **Gamepad**. There you can also switch off **Buttons Act as Keys**. In a game that runs in the editor, the gamepad works while the game has the keyboard.

## Actions

An action is a name for keys. Open Edit > Project Settings > **Input**, press **Add Action** and call it `jump`. Click its key, then press the new one: a key, a mouse button or a gamepad button. The **+** adds one more. Backspace removes one, Esc keeps it.

```hook
  fn update(self, me, dt) then
    if key_hit("jump") and me.on_ground then
      jump(me, 8)
    end
  end
```

All key commands know actions, and so do the key fields of components.

## Sticks

`axis` gives a number from -1 to 1. The keyboard works too: W is 1, S is -1.

```hook
  fn update(self, me, dt) then
    move(me, axis("move_x") * 4 * dt, 0, 0 - axis("move_y") * 4 * dt)
  end
```

| Command | What it tells |
| `axis("move_x")`, `axis("move_y")` | left stick or walking keys: right and forwards are 1 |
| `axis("look_x")`, `axis("look_y")` | right stick: right and up are 1 |
| `axis("left_trigger")`, `axis("right_trigger")` | 0 to 1 |
| `gamepad()` | is one connected? |
| `rumble(0.5, 0.2)` | shakes the gamepad: how strong, how many seconds |

Names of the buttons: `pad_a`, `pad_b`, `pad_x`, `pad_y`, `pad_lb`, `pad_rb`, `pad_lt`, `pad_rt`, `pad_l3`, `pad_r3`, `pad_up`, `pad_down`, `pad_left`, `pad_right`, `pad_start`, `pad_back`. The sticks count as buttons too: `stick_up`, `look_left` and so on.

## Let the player choose

Put the component **Key Menu** on any object. F1 opens it, or the signal `on`. It lists the usual keys and your actions. The player goes to a line, presses Enter and then the new key. It is kept for next time.

For a menu of your own:

| Command | What it does |
| `rebind("jump", "j")` | another key. A key replaces the key, a button replaces the button |
| `binding_of("jump")` | the words for it: `Space`, or `A` when the gamepad was used last |
| `forget_keys()` | back to the usual keys |

Texts can show the right key by themselves: `show("Press {jump}", 50, 80, 4)`.

## Good to know

- Several gamepads steer the same player.
- Mouse clicks in menus of the UI panel need the mouse. With a gamepad, use the cross or the stick and A.
