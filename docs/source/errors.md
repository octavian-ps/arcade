When a script breaks, the game stops, the Script panel shows the line, and the Console tells you why. This page explains every message in more words.

## How to read the Console {#console}
find: console debug error message red why fix values

![The Console explains an error: the value that was null, the line it came from and how to fix it](console.webp)

Click a message to see its details below the list:

| Part | What it tells |
| Why | where the wrong value came from, with the line that set it |
| How to fix it | what to change, often with the finished code |
| Where | which object, and which function of the script |
| Values | everything the script knew when it stopped |
| What Arc said | the original message of the language |

**Open Line** jumps to the place in the script. **More Help** opens the right part of this page.

The game keeps track of the lines for this, which costs very little. You can switch it off with **Explain Errors** in the [settings](settings.html).

## Something is null {#null}
find: Only instances have properties null none nil undefined reference nullpointer missing object

`null` means nothing. Nothing has no `.x`, so a point behind it breaks the script. Mostly `find` did not find the object, or a value never got anything.

Wrong:

```part
fn update(self, me, dt) then
  var door = find("Dor")        # there is no object named Dor
  door.y = 3                    # so this breaks
end
```

Right: check the name, and ask before you use it.

```hook
  fn update(self, me, dt) then
    var door = find("Door")
    if door != null then
      door.y = 3
    end
  end
```

What can give `null`:

| Command | When |
| `find("Door")` | no object has this name, or it is switched off. Big and small letters count |
| `part(other, "health")` | the object does not have this component |
| `ray(...)`, `look_ray(...)`, `mouse_ray_hit(...)` | nothing was hit |
| `on_view(x, y, z)` | the place is behind the camera |
| `"Score: " + 5` | words + a number. Write `"Score: " + to_string(5)` |
| a function of your own | it has no `return` |
| `var target = null` | nobody has given it a value yet |

> `and` always looks at both sides. `if door != null and door.y > 1 then` still breaks. Use an `if` inside of an `if`, as above.

## There is no such property {#no-property}
find: Instance has no property attribute field member

The name behind the point is wrong. Objects have `x y z`, `rx ry rz`, `sx sy sz`, `r g b`, `glow`, `name`, `visible` and [some more](scripting.html#the-object). Your own values belong to `self`, not to `me`, and need a line with `var` at the top of the class.

```hook
  var speed = 3.0

  fn update(self, me, dt) then
    me.x = me.x + self.speed * dt      # not me.speed, and not me.position
  end
```

| In other engines | Here |
| `position` | `me.x`, `me.y`, `me.z` |
| `rotation` | `me.rx`, `me.ry`, `me.rz` in degrees |
| `scale` | `me.sx`, `me.sy`, `me.sz` |
| `velocity` | `me.speed_x`, `me.speed_y`, `me.speed_z` |
| `color` | `me.r`, `me.g`, `me.b` from 0 to 1 |
| `getComponent(Health).hp` | `part(me, "health").points` |

## Nothing has this name {#unknown-name}
find: Undefined variable name error not defined unknown

Arc does not know the word. The usual reasons:

- It is written differently. `Speed` and `speed` are two names.
- It is a value of the class and needs `self.` in front.
- It was made with `var` inside an `if` or a loop, and is used outside of it.
- It should be words, but the quotes are missing: `find(Door)` instead of `find("Door")`.
- `me` or `dt` is used in a function of your own that does not take it in.

```hook
  var speed = 2.0

  fn update(self, me, dt) then
    var step = 0                       # made outside, so it lives until end
    if key("w") then
      step = self.speed * dt           # self in front
    end
    me.x = me.x + step
  end
```

## Too many or too few values {#wrong-count}
find: Function expects arguments got parameters call

A command needs an exact number of values in its brackets. There are no optional ones. The Console shows how the command is written.

A function in your own class needs `self` twice: once in front, and once as the first value.

```hook
  fn greet(self, name) then
    print("Hello " + name)
  end

  fn start(self, me) then
    self.greet(self, "Kim")            # not self.greet("Kim")
  end
```

## The list is too short {#index}
find: Index out of range array bounds integer list entry

Counting begins at 0. A list with three entries has `[0]`, `[1]` and `[2]`. Only whole numbers are allowed, and in Arc `4 / 2` is `2.0`, so use `to_int`.

```hook
  var list = ["a", "b", "c"]
  var at = 0

  fn update(self, me, dt) then
    if self.at < len_of(self.list) then
      print(self.list[self.at])
      self.at = self.at + 1
    end
  end
```

## Calculating with something that is no number {#types}
find: Incompatible types for operation Operand must be a number Variable used before assignment

Only numbers can be added, compared and multiplied. The Console names the value that is something else. Often it is `null`, see [above](#null).

| Wrong | Right |
| `"Score: " + 5` | `"Score: " + to_string(5)` |
| `me + 1` | `me.x + 1` |
| `list + 4` | `append_list(list, 4)` |
| `me.x = null` | `me.x = 0` |
| `other == me` | `same(other, me)` |

## Dividing by zero {#zero}
find: Division by zero

It happens most often with a distance of 0, when two objects are at the same place. Ask first:

```hook
  fn touch(self, me, other) then
    var far = distance(me, other)
    if far > 0 then
      shove(other, (other.x - me.x) / far, 0, (other.z - me.z) / far)
    end
  end
```

## This is not a function {#not-callable}
find: Object is not callable function brackets

There are brackets behind something that is a plain value. Often a variable has the same name as a command: after `var sound = 3`, the command `sound("coin")` is hidden. Give the variable another name.

## This is not a list {#not-a-list}
find: Object is not iterable Target is not indexable Object has no length for loop number

`for` and `[0]` need a list. To count, make one with `range`. The last number is left out.

```hook
  fn start(self, me) then
    for i in range(0, 5) then
      print(i)                         # 0 1 2 3 4
    end
  end
```

## A function that never ends {#endless}
find: Call stack overflow recursion infinite

A function calls itself, or two call each other, again and again. Give it an `if` with a `return`. The same happens when `signal` sends the signal it is just answering.

## The wrong kind of value {#wrong-kind}
find: Expected argument to be object of type received Invalid numeric value string int

A command got a number where it needs words, or the other way round. `to_string(5)` makes words, `to_int("5")` and `to_float("5.5")` make numbers. Before you turn words into a number, ask with `is_number(words)`.

## A file is not there {#not-found}
find: Scene not found Prefab not found Sound not found missing file

The name of a scene, prefab, screen or sound is written differently from its file. The Console suggests the most similar name. Scenes and prefabs are written without an ending, `load_scene("level2")`, sounds of your own with it, `sound("bark.wav")`.

## Written wrong {#written-wrong}
find: Syntax Error Expression expected Expected THEN END Unexpected EOF Unterminated string Illegal Character

Arc could not read the script at all, so the game does not begin. The mistake is often one line above the marked one.

| Message | What to do |
| The word `then` is missing | `if`, `elif`, `while`, `for`, `fn` and `catch` end with `then` |
| An `end` is missing | every `if`, `while`, `for`, `fn`, `class` and `try` needs its own `end`. The Console tells which block is still open |
| There is one `end` too many | take it away |
| A quote is never closed | words begin and end with `"` |
| Arc does not know `%` | [write the remainder yourself](how-to.html#remainder-of-a-division) |
| Arc does not know `+=` | `x = x + 1` |
| Arc has no curly brackets | blocks begin with `then` and stop with `end` |
| Words need double quotes | `"a"` and not `'a'` |

If you come from another language:

| There | In Arc |
| `if (x == 1) { ... }` | `if x == 1 then ... end` |
| `else if` | `elif` |
| `x && y`, `x \|\| y`, `!x` | `x and y`, `x or y`, `not x` |
| `function f(a) { }` or `def f(a):` | `fn f(a) then ... end` |
| `let x = 1` | `var x = 1` |
| `for (i = 0; i < 5; i++)` | `for i in range(0, 5) then ... end` |
| `// comment` | `# comment` |
| `this` | `self` |

## Things Arc says nothing about {#traps}
find: careful warning nothing happens wrong result silent assignment comparison

Some mistakes are allowed in Arc, but nobody means them. The Console warns of the first two with the word **Careful** when you save.

| Written | What happens | What you mean |
| `if x = 5 then` | puts 5 into `x` | `if x == 5 then` |
| `"Coins: " + to_int(5)` | gives `null` | `"Coins: " + to_string(5)` |
| `not x == 1` | asks `(not x) == 1` | `not (x == 1)` |
| `a or b and c` | goes from left to right | `a or (b and c)` |

More of them are in [The Arc language](arc-language.html#traps).

## The engine stopped {#engine}
find: component stopped engine crash not my script

The mistake did not happen in one of your scripts, but in a component or in the engine. Look at the values of the component in the Inspector: it may name an object that does not exist. If no value is wrong, it is a mistake in the engine. Please [report it](https://github.com/octavian-ps/arcade/issues) with the text from the Console.

## Nothing is wrong, but nothing happens {#nothing-happens}
find: script does not run not working no effect help

- Is the script on an object? It must be in the Inspector of that object.
- Is the object switched on, and all its parents?
- Is the function written exactly `update`, `touch` or `signal`, with all its values in brackets?
- `touch` needs a collider on both objects, and at least one of them must move.
- `jump` and `shove` need a Physics Body.
- Text from `show` only stays for one picture. Call it in `update`, not in `start`.
- Put a `print("here")` into the function. If it does not appear in the Console, the function is never called.
