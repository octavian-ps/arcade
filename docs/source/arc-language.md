Arc is a small, friendly programming language. This page teaches it from zero, and at the end lists the traps you should know about.

Every example here can be run. Save it as `hello.arc` and start it from the engine folder:

```sh
arc/arc hello.arc
```

The grey box below an example shows what it prints. In the editor, `print` writes to the **Console**.

## The first line

```arc
print("Hello, Arc!")
```
```out
Hello, Arc!
```

`print` writes something down. The text stands between double quotes. Everything after a `#` is a comment: a note for people that Arc skips.

```arc
# This line does nothing.
print("One", "two", 3)      # several things, separated by commas
```
```out
One two 3
```

## Variables

A variable is a name for a value. Create it with `var`, change it without.

```arc
var lives = 3
var name = "Spark"
lives = lives - 1
print(name, "has", lives, "lives")
```
```out
Spark has 2 lives
```

Names may contain letters, numbers and `_`. Upper and lower case matter: `Speed` and `speed` are two different variables.

## Kinds of values

| Kind | Looks like | Good for |
| Whole number | `3`, `-12` | counting |
| Number with a point | `2.5`, `0.0` | positions, speeds, time |
| Text | `"Hello"` | names, words on the screen |
| True or false | `true`, `false` | switches. They are the numbers 1 and 0 |
| List | `[1, 2, 3]` | many things in a row |
| Nothing | `null` | "there is none" |

```arc
print(typeof(3), typeof(2.5), typeof("Hello"), typeof([1, 2]))
print(true, false)
```
```out
int float string list
1 0
```

## Arithmetic

```arc
print(2 + 3 * 4)
print((2 + 3) * 4)
print(7 / 2)
print(2 ^ 3)
print(to_int(7 / 2))
```
```out
14
20
3.500000
8.000000
3
```

Dividing always gives a number with a point. `to_int` cuts off what is behind it. `^` means "to the power of".

There is no sign for the remainder of a division, but you can work it out:

```arc
var seconds = 135
var minutes = to_int(seconds / 60)
var rest = seconds - minutes * 60
print(minutes, "minutes and", rest, "seconds")
```
```out
2 minutes and 15 seconds
```

## Text

Join texts with `+`. A number has to become text first, with `to_string`.

```arc
var score = 40
var line = "Score: " + to_string(score)
print(line)
print(len_of(line))
print(line[0])
```
```out
Score: 40
9
S
```

`len_of` counts the letters. `line[0]` is the first letter, because counting starts at 0.

Special signs begin with a backslash: `\n` starts a new line, `\"` is a quote inside a text.

## Decisions

```arc
var health = 30
if health <= 0 then
  print("Game over")
elif health < 50 then
  print("Careful!")
else
  print("All fine")
end
```
```out
Careful!
```

Every `if` ends with `end`. `elif` and `else` are optional. The lines in between are moved to the right so people can read them, Arc itself does not care.

| Sign | Means |
| `==` | is equal |
| `!=` | is not equal |
| `<` `>` | smaller, greater |
| `<=` `>=` | smaller or equal, greater or equal |
| `and` | both are true |
| `or` | at least one is true |
| `not` | turns it around |

One `=` gives a variable a value. Two `==` ask a question. Mixing them up is the most common mistake of all.

## Loops

`while` repeats as long as something is true:

```arc
var n = 3
while n > 0 then
  print(n)
  n = n - 1
end
print("Go!")
```
```out
3
2
1
Go!
```

`for` goes through a list, one after the other. `range(0, 3)` makes the numbers 0, 1 and 2:

```arc
for fruit in ["apple", "plum"] then
  print(fruit)
end
for i in range(0, 3) then
  print("round", i)
end
```
```out
apple
plum
round 0
round 1
round 2
```

`break` leaves a loop early, `continue` jumps to the next round.

```arc
for i in range(0, 100) then
  if i == 1 then
    continue
  end
  if i == 4 then
    break
  end
  print(i)
end
```
```out
0
2
3
```

## Lists

```arc
var bag = ["key", "map"]
append_list(bag, "torch")
print(bag, len_of(bag))
print(bag[0], bag[2])
bag[1] = "compass"
print(bag)
pop_list(bag)
print(bag)
```
```out
[key, map, torch] 3
key torch
[key, compass, torch]
[key, compass]
```

`append_list` puts something at the end, `pop_list` takes the last one away. Reading a place that does not exist is an error, so check `len_of` first.

Two variables can hold the same list. A change through one is seen through the other:

```arc
var a = [1, 2]
var b = a
append_list(b, 3)
print(a)
```
```out
[1, 2, 3]
```

## Functions

A function is a piece of program with a name. It may take values and give one back with `return`.

```arc
fn double(x) then
  return x * 2
end

fn greet(who) then
  print("Hello, " + who + "!")
end

greet("Mia")
print(double(21))
```
```out
Hello, Mia!
42
```

A `var` inside a function belongs only to that function. Always write `var` for new names there: without it, Arc creates a variable for the whole program.

## Classes

A class is a building plan for things that have values and can do something. Every component in the engine is a class.

```arc
class Robot
  var name = "unknown"
  var energy = 10

  fn walk(self, steps) then
    self.energy = self.energy - steps
    print(self.name, "walks. Energy:", self.energy)
  end
end

var r = Robot()
r.name = "Tik"
r.walk(r, 3)

var other = Robot()
print(other.name, other.energy)
```
```out
Tik walks. Energy: 7
unknown 10
```

- `Robot()` builds a new robot. Each has its own values.
- Inside the class, `self` is the robot itself: `self.energy`.
- When you call a function of a class, you hand over the robot again as the first value: `r.walk(r, 3)`.
- Inside the class it looks like this: `self.walk(self, 3)`.

## When something goes wrong

An error stops the program and shows the line:

```arc
var list = [1, 2]
try
  print(list[5])
catch problem then
  print("Caught:", problem)
end
print("Still running")
```
```out
Caught: Index out of range.
Still running
```

With `try` and `catch` the program goes on. In the editor you rarely need it: when a script breaks, the game stops, the Console shows the error, and a click on it opens the right line.

## Useful functions

| Function | Result |
| `len_of(x)` | how many entries or letters |
| `to_string(x)`, `to_int(x)`, `to_float(x)` | turns a value into another kind |
| `typeof(x)` | the kind of a value, as text |
| `append_list(list, x)`, `pop_list(list)` | add at the end, remove from the end |
| `split_string("a,b", ",")` | the list `[a, b]` |
| `print(a, b, c)` | writes to the Console |

These come from the engine, so use them in your scripts:

| Function | Result |
| `range(0, 10)` | the numbers 0 to 9 |
| `random(1, 6)` | a random number with a point. For a whole one: `to_int(random(1, 7))` |
| `clamp(x, 0, 100)` | x, but never below 0 or above 100 |
| `abs(x)`, `sqrt(x)`, `sin(x)`, `cos(x)`, `atan2(y, x)` | mathematics. Angles in radians |
| `round_to(3.14159, 0.01)` | 3.14 |
| `num(x)` | a number as short text, without `.000000` |
| `contains(list, x)` | is x in the list? |

## Traps

Arc is young: this manual describes version 0.7. These things surprise people who know other languages.

### `and` and `or` always look at both sides

In many languages, the right side is skipped when the left side already decides. Not in Arc. So this breaks when `t` is `null`:

```part
if t != null and t.name == "Door" then      # error: null has no name
```

Write two questions, one inside the other:

```hook
  fn update(self, me, dt) then
    var t = find("Door")
    if t != null then
      if t.name == "Door" then
        t.ry = t.ry + 1
      end
    end
  end
```

`and` and `or` also have the same rank and are read from left to right. Use brackets when you mix them.

### `not` grabs only the next word

```arc
print(not 1 == 2)
print(not (1 == 2))
```
```out
0
1
```

The first line asks "is (not 1) equal to 2?". Put the whole question in brackets.

### Text plus number gives nothing, silently

`"Score: " + 5` does not give an error, the result is just missing. Use `to_string`, or `num` in the engine.

### A line must not begin with a minus or a bracket

Arc then thinks it belongs to the line before. Put the whole calculation on one line, or give the part a name first.

### `break` and `continue` do not work inside `try`

Remember the wish in a variable, and leave the loop after the `end` of the `try`.

### Do not shorten a list while you walk through it

Collect what should stay in a new list, then replace the old one:

```arc
var numbers = [5, 0, 8, 0]
var keep = []
for n in numbers then
  if n != 0 then
    append_list(keep, n)
  end
end
numbers = keep
print(numbers)
```
```out
[5, 8]
```

### Things from a class cannot be compared with `==`

Comparing two objects of the game with `==` is always false. Use `same(a, b)`. Asking `t == null` works.

## Where to go next

Read the [Scripting reference](scripting.html) for everything a script can do inside a game. Its authors describe the language in more depth in the folder `arc/docs` of the engine.
