Build whole games out of blocks, without writing code. This page explains everything, from the first block to a boss with a plan.

A **visual script** is a page of blocks connected by lines. It sits on an object like any other component, and it can do everything a script in Arc can do. It is also just as fast, because the engine turns it into Arc before the game starts.

There are three pages about it:

- This one explains how it works, in the order in which one needs it.
- [How do I ... with blocks?](visual-how-to.html) has finished solutions for more than fifty things. Every one can be copied into the engine.
- [All blocks](blocks.html) lists every single block with all its fields.

> Looking for something certain? Press `/` and type it, for example "double jump" or "wait". The search knows all three pages.

## Your first visual script

A ball that jumps when you press Space, and counts how often. It takes five minutes and shows nearly everything.

find: start begin tutorial learn first steps beginner

1. In the menu bar open **GameObject** and click **Sphere**. Drag it upwards a little with the green arrow.
2. In the Inspector press **Add Component**, type `physics body` and press Enter. Now it falls and lands.
3. Press **Add Component** again, choose **New Visual Script...** and call it `jumper`.

The **Visual** panel opens. Two blocks are there already: **When the Game Starts** and **Every Frame**. You need neither, so click them and press Delete.

4. Right-click into the empty page. A window with all blocks opens. Type `key pressed` and press Enter. The block **When a Key Is Pressed** arrives, and Space is chosen already.
5. Drag from the small arrow on its right side into the empty page and let go. The window opens again, and this time it knows what fits. Type `jump` and press Enter. Both blocks are connected.
6. Press **Play** at the top, then Space.

It jumps, also in the air. To allow it only on the ground, take **Jump From the Ground** instead of **Jump**. Now for the counting:

7. On the left, next to **Variables**, press **Add** and choose **Number**. Call it `jumps`.
8. Drag from the arrow **Jumped** into the empty page and type `change jumps`. Press Enter.
9. Right-click somewhere free, type `every frame`, and Enter. From its arrow, add **Show Words**. Click into its field **Words** and write `Jumps: {jumps}`.

This is the whole script:

```visual
var jumps = 0  number  How often it has jumped.
When a Key Is Pressed: space
  Jump From the Ground: me ; 8
    Jumped:
      Change Variable: jumps ; 1
      Play Sound: jump
Every Frame
  Show Words: Jumps: {jumps}
```

> **Every picture of blocks in this manual can be copied.** Press **Copy** at its corner, click into the page of the Visual panel, and press Ctrl+V. The blocks arrive connected, with their variables.

## How to read blocks in this manual

find: notation picture copy paste ctrl+v example

Blocks that stand below each other follow each other, as if a line went from one to the next. What stands further in, behind a word such as **Yes** or **Each**, hangs on that way out of the block above. A block inside a field is a value block whose dot is connected to that field. Fields that are not shown stay as they are when the block is new.

## The Visual panel

find: window editor canvas page toolbar buttons

![The Visual panel with a ready script](visual.webp)

It is next to the Scene. If you closed it, open **Window** and **Visual**. The field at the top left chooses the script. Everything is saved by itself.

| Part | What it is for |
| Add Block | Opens the window with all blocks. |
| Arrange | Puts all blocks in order: every event in its own row, everything after it to the right. |
| Show All | Zooms so that everything can be seen. |
| The three dots | Show the script as Arc code, make an Arc script of it, write your own blocks, new script, this manual. |
| Variables, on the left | What the script remembers. Drag one onto the page to use it. |
| Below the variables | The help for the block you clicked. If something is wrong with it, the reason stands there in red. |
| 1 problem, in red | Appears at the top when something cannot work. A click leads to the block. |

### With the mouse

| Do this | And this happens |
| Right-click the empty page | the window with all blocks |
| Drag from an arrow or a dot | a line. Let go on another block to connect, or on the empty page to choose a new block that fits |
| Click a field | type into it, or choose from a list |
| Drag a block by its title | moves it, with all others that are selected |
| Double-click **Use a Function** or one of your own blocks | shows where it is made |
| Shift and drag on the empty page | selects several |
| Shift and click a block | selects it too |
| Drag the empty page | moves the page. The middle or right mouse button does it from everywhere |
| Wheel | zoom |
| Right-click a block | duplicate, copy, remove its lines, delete |
| Right-click an arrow or a dot | remove this one line |

### With the keyboard

| Keys | What happens |
| Space or Tab | the window with all blocks |
| Delete | delete what is selected |
| Ctrl+C, Ctrl+X, Ctrl+V | copy, cut, paste. Also between scripts, projects, and from this manual |
| Ctrl+D | duplicate |
| Ctrl+A | select everything |
| Ctrl+Z, Ctrl+Y | undo, redo |
| F | zoom to what is selected |
| Tab, inside a field | the next field |
| Esc | select nothing, close the window |

### The window with all blocks

![Searching for a block](visual-search.webp)

Type what you want to do, in your own words. It looks through titles and help texts. The arrow keys choose, Enter takes it. Without a word it shows the groups. When it was opened by a line, the group **What Fits Here** has only blocks that can be connected.

### Drag things in from other panels

find: drop hierarchy project prefab sound object into blocks

Pull them onto the page and the right block appears, filled in. Pull them onto a field and the name is written there.

| From | You get |
| Hierarchy: an object | Find Object |
| Project: a prefab | Create From Prefab |
| Project: a sound | Play Sound |
| Project: a clip, an effect, a screen, a scene, a picture | the block that plays or shows it |
| Variables on the left | a small menu: Get, Set, Change or Flip |

## Events, arrows and dots

find: flow execution wire connect line port colour color

There are only three kinds of blocks:

- **Events** are red. Something happens: the game starts, a key is pressed, two things touch. An event is always the beginning.
- **Blocks that do something** have an arrow on the left and one or more on the right. White lines lead from arrow to arrow, and the blocks run in this order.
- **Blocks that give a value** have no arrow, only dots. A coloured line leads from a dot on the right to a field on the left. The value is worked out freshly each time it is needed.

A few rules that explain nearly everything:

- One arrow on the right leads to one block. For two things after each other, put them in a row, or use **One After the Other**.
- Many lines may lead into the same block. Then it is used from several places.
- One dot on the right may lead to as many fields as you like.
- Any number of events may be in one script, also several of the same kind. All of them run.
- A block that no event leads to never runs.

The colour of a dot tells what comes out of it:

| Kind | What it is | Fits into |
| Number | 3, or 2.5 | numbers, words |
| Yes or no | an answer | questions, numbers: yes is 1, no is 0 |
| Words | a text | words, and numbers if a number is written in it |
| List | many values | lists |
| Object | a thing in the scene | objects |
| Any | not known before | everything |

If something does not fit, the editor says so when you let go. A dot can go into every field, not only into empty ones: the line wins against what is written there.

## Variables

find: remember store value number bool text inspector public private hidden slider

A variable is a value with a name that the script remembers. Make one with **Add** on the left. Each has a name, a kind, what it is at the start, and a line that tells what it is for.

| Kind | At the start | For example |
| Number | `10` | points, seconds left |
| Slider | `3` | a speed. The range is written into the help: `How fast. (0 to 20)` |
| Yes or No | a tick | is the door open |
| Words | `Kim` | a name, or a state such as `sleep` |
| List | `1, 2, 3` or `"red", "blue"` | enemies, a code, sentences. Words in a list need quotes |
| Object | chosen from the scene | a door that a button opens |
| Prefab, Sound, Scene, Key | chosen from a list | what a cannon shoots |
| Color | `1, 0.5, 0` | red, green and blue, from 0 to 1 |
| X Y Z | `0, 1, 0` | a place or a direction |

**Every variable appears in the Inspector** of every object that has the script. So ten doors can use the same script, and each opens at its own speed. Write `(hidden)` into the help if a variable is only for the script itself.

There are four blocks for them, and usually you do not need the first one: the plain name in any field means the same.

```visual
var speed = 5  slider  How fast. (0 to 20)
var open = false  bool  Is it open?
When the Game Starts
  Set Variable: speed ; 8
  Change Variable: speed ; -2
  Flip Variable: open
  Write to the Console: <Get Variable: speed>
```

### Who knows a value

find: global shared between scripts save scenes scope

| What | Who knows it | How long |
| A variable | this script on this object. Two enemies have two | as long as the object exists |
| A shared value | all scripts in all scenes. **Get**, **Set** and **Change Shared Value** | until the game is closed |
| The bag | all scripts in all scenes. **Put Into the Bag**, **Take From the Bag** | until the game is closed |
| A saved value | everybody. **Save Number**, **Load Number**, **Save Words**, **Load Words** | for ever, also tomorrow |
| A value of a component | everybody, with the blocks of [components](#components) | as long as the object exists |

## Fields and formulas

find: calculate expression math plus times operator write in a field

Every field can hold more than a plain value. You rarely need the blocks for calculating, because **a formula can be written straight into the field**.

| You write | It means |
| `5` | the number 5 |
| `speed` | the variable speed |
| `speed * 2 + 1` | a formula. `+` `-` `*` `/`, and `^` for to the power of |
| `(a + b) / 2` | brackets first |
| `points > 10` | a question: `==` equal, `!=` different, `<` `<=` `>` `>=` |
| `open and points > 3` | both. Also `or`, and `not open` |
| `me.x`, `other.name` | a value of an object: see below |
| `random(1, 6)` | a command of the engine with its answer |
| `game_time`, `dt` | seconds since the start, seconds of this frame |

### Fields for words

find: text string braces curly brackets put value in text

Write the text as it is, without quotes. Curly brackets put in a value or a formula:

`Points {points} of {goal * 2}` becomes `Points 3 of 20`.

A `=` at the beginning turns the whole field into a formula: `= name + "!"`.

### Fields for objects

find: me other player object name self this

| You write | It means |
| `me` | the object the script sits on |
| `other` | the one it has just touched. Only after an event about touching |
| `camera` | the camera |
| `Player` | the first object with this name in the Hierarchy |
| `target` | a variable of the kind Object, if there is one with this name |

Values an object has: `x` `y` `z` where it is, `rx` `ry` `rz` how it is turned in degrees, `sx` `sy` `sz` its size, `r` `g` `b` its colour, `glow`, `visible`, `active`, `name`, `speed_x` `speed_y` `speed_z`, `on_ground`, `parent` and `kids`.

### Fields for anything

Some fields take every kind, for example **To** in **Set Variable**. A number is a number, the name of a variable is its value, and everything else is words. Put words that are also the name of a variable into quotes.

### Useful commands for formulas

find: function command distance find random clamp abs floor

| Command | What it gives |
| `distance(me, find("Player"))` | metres between two objects |
| `find("Door")` | the object with this name, or nothing |
| `find_all("Enemy")` | a list of all with this name |
| `len_of(list)` | how many entries, or how many letters |
| `random(1, 6)` | a number between the two |
| `clamp(x, 0, 10)` | x, but never outside of 0 to 10 |
| `abs(x)`, `floor(x)` | without its sign, rounded down |
| `key("w")` | is this key held |
| `shared("score", 0)` | a shared value |
| `has("Key")` | how many of it are in the bag |
| `part(me, "health").points` | a value of a component |

All commands of the [Scripting reference](scripting.html) work, and your own functions too: `twice(3) + 1`.

## Decide

find: if else condition choose switch compare branch

**If** asks a question and goes on at **Yes** or **No**. The way **After** comes in both cases, so you do not have to bring the two together again.

```visual
var points = 0  number
When a Key Is Pressed: e
  If: points >= 10 and distance(me, find("Player")) < 3
    Yes:
      Say: The door opens. ; 2
    No:
      Say: You need {10 - points} more. ; 2
  Play Sound: click
```

| Block | When it helps |
| **If** | yes or no |
| **Choose by Value** | one of several: a state, a number, a word |
| **Only Once** | the first time is different |
| **Take Turns** | on, off, on, off |
| **Not More Often Than** | a pause between two shots |
| **By Chance**, **A Random Way** | surprises |
| **When It Becomes True** | an event for a question: runs once when the answer turns to yes |

### States: sleep, hunt, flee

find: state machine enemy ai behaviour behavior

Anything that behaves in different ways gets a variable for its state. One place decides which state it is, another place does what belongs to it. That stays easy to read, even with ten states.

```visual
var state = sleep  words  What it is doing.
Every Few Seconds: 0.2
  Set Variable: state ; sleep
  If: <Can It See: me ; Player>
    Yes:
      Set Variable: state ; hunt
      If: part(me, "health").points < 30
        Yes:
          Set Variable: state ; flee
Every Frame
  Choose by Value: state ; sleep ; hunt ; flee
    A:
      Turn: me ; 20 * dt
    B:
      Find the Way to Object: me ; Player ; 3 ; 1.5
    C:
      Walk Towards Object: me ; Player ; -3 ; 0
```

For enemies with many states that also play movements there is the panel [Animator](animation.html).

## Repeat

find: loop for while each counter times

| Block | What it does |
| **Repeat** | so many times. **Number** tells which turn it is, from 1 |
| **Count From To** | counts, also in steps, also down |
| **For Each in a List** | goes through a list. **Entry** is what it is about |
| **While** | as long as the answer is yes |
| **Stop the Loop** | leaves it early and goes on at **Done** |

**Each** is what happens in every turn, **Done** what comes when it is over.

```visual
When the Game Starts
  Count From To: 1 ; 5
    Each:
      Create From Prefab: Enemy ; me.x + random(-5, 5) ; 1 ; me.z + random(-5, 5)
  For Each in a List: <Find All: Enemy>
    Each:
      Set Color: <.Entry> ; 1 ; 0 ; 0
```

Without a Wait, a loop does all its turns in the same moment. That is right for building twenty crates, but nobody sees a movement. With a **Wait** inside **Each**, every turn waits for the one before, and the rest of the game goes on:

```visual
When the Game Starts
  Count From To: 3 ; 1 ; -1
    Each:
      Say: <.Number> ; 1
      Wait: 1
  Say: Go! ; 1
```

A loop that never ends is fine as long as there is a Wait in it: **While** with `true` is a good heart for a boss or a lift.

## Time and waiting

find: wait delay coroutine later seconds thread parallel same time

**Wait** goes on after some seconds. Only this row of blocks waits. Everything else goes on: other events, other objects, and also the same event if it happens again meanwhile.

| Block | What it does |
| **Wait** | so many seconds |
| **Wait Until** | until the answer is yes |
| **Do It for a While** | runs **Every Frame** for some seconds, then **Done**. **Part** grows from 0 to 1 |
| **Glide** | moves one value softly to its goal, all by itself |
| **Every Few Seconds** | an event that comes again and again |
| **Signal Later** | sends a signal later, even when this object is gone by then |

```visual
When the Player Uses It: e ; 2.5 ; Press E
  Play Sound at Object: door ; me
  Glide: me ; y ; me.y + 3 ; 1 ; smooth
  Wait: 4
  Glide: me ; y ; me.y - 3 ; 1 ; smooth
```

**Glide does not wait.** The next block runs at once. That is why several glides can move x, y and z together. Put a Wait of the same length behind it if something should come afterwards.

### Things to know about waiting

- **Never put a Wait behind Every Frame.** Sixty new ones would start in every second. Use **Every Few Seconds**, or a loop with a Wait that begins at **When the Game Starts**.
- An event can run several times at once. If a door may not be used twice, ask a variable first: see [Only once at a time](visual-how-to.html#only-once-at-a-time).
- When an object is removed, everything that waits in it is gone.
- A **function with a Wait** inside does not hold up the one who uses it. The blocks after **Use a Function** run at once, while the function goes on by itself. If you have to wait for it, put a Wait of the same length behind it, or let the function set a variable at its end and use **Wait Until**.

## Your own blocks, made of blocks

find: function procedure reuse custom block inputs return give back

When you need the same row twice, make a **Function** of it. It is the event **Function** with a name and, if needed, inputs. Afterwards it is in the window with all blocks, in the group **This Script**.

```visual
Function: flash ; red, green, blue
  Set Color: me ; red ; green ; blue
  Wait: 0.2
  Set Color: me ; 1 ; 1 ; 1
When a Signal Arrives: hurt
  Use a Function: flash ; 1 ; 0 ; 0
When a Signal Arrives: heal
  Use a Function: flash ; 0 ; 1 ; 0
```

Inside, the inputs are known by their names, like variables. **Give Back** hands over a result. A function that gives something back can be used in every formula:

```visual
Function: price_of ; level
  If: level > 5
    Yes:
      Give Back: 100
  Give Back: level * 10
When a Key Is Pressed: b
  Say: That costs {price_of(3)} points. ; 2
```

A function may also use itself. If you need a function in several scripts, write it [in Arc](#own-blocks-in-arc), or put it into one script and let the others send a signal.

## Objects talk to each other

find: signal message event send receive communicate between objects trigger

A script knows only itself. To make something happen in another object, **send a signal**: a word, with a value if you like. Whoever has an event for this word reacts.

On the button:

```visual
When the Player Uses It: e ; 2.5 ; Press E
  Send a Signal by Name: Door ; on
```

On the door:

```visual
When a Signal Arrives: on
  Glide: me ; y ; me.y + 3 ; 1
```

The ready components speak the same language, so blocks and components mix as you like:

| Signal | Who understands it |
| `hurt`, `heal` with a number | Health |
| `on`, `off`, `toggle` | doors, lamps, movers, effects and most things one can switch |
| `noise` | arrives when somebody nearby makes a noise |

Health also sends signals to its own object, for example when no points are left. [All components](components.html) tells what each one sends and hears. The names `on`, `hurt` and so on are only words: make up as many of your own as you like. **When Any Signal Arrives** with **Write to the Console** shows what is going on.

## Use every component {#components}

find: component value get set health points speed inspector

Each value you see in the Inspector has two blocks of its own, one to read it and one to change it. Type the name of the component into the window with all blocks, for example `health`: there are **Health: Points** and **Set Health: Points**. This works for the values of your own scripts and visual scripts too, and for add-ons.

```visual
When Something Touches It
  If: <Has Component: other ; health>
    Yes:
      [to:health.points] other ; <[of:health.points] other>
      Hurt: other ; 25
```

**Get From Component** and **Set in Component** do the same with names you type. In a formula write `part(other, "health").points`.

## Lists

find: array many values collection inventory

A list keeps many values in one variable. **The first entry is number 1.**

```visual
var names =   list
When the Game Starts
  Add to List: names ; Ada
  Add to List: names ; Ben
  Add to List: names ; Cleo
  Say: {len_of(names)} players, the first is {entry_in(names, 1)} ; 3
  Wait: 3
  For Each in a List: <Shuffled List: names>
    Each:
      Say: <.Entry> ; 1
      Wait: 1
```

Lists can hold everything, also objects and other lists. **Add to List**, **Change Entry**, **Remove Entry** and **Empty a List** change the list itself. **Sorted List** and **Shuffled List** give you a new one and leave the old one as it is.

## Write your own blocks in Arc {#own-blocks-in-arc}

find: custom block own arc code extend special model library

If you need something very special, write that one thing in [Arc](arc-language.html) and use it as a block. In the Visual panel click the three dots and **Write Your Own Blocks in Arc...**. A file opens with two examples in it.

**Every function in an `.arc` file without a class is a block.** The comment above it becomes its help, the inputs become its fields.

```part
# How much is left of a price after a discount.
fn after_discount(price, percent) then
  return price * (100 - percent) / 100
end

# Throws an object into the air.
fn toss(object, power) then
  push(object, random(0 - 2, 2), power, random(0 - 2, 2))
end
```

- A function with `return` becomes a **value** with a dot, one without `return` a block with arrows.
- If it does something **and** gives something back, write `# @action` above it. `# @value` makes it a value in any case.
- An input called `me`, `other`, `object`, `thing`, `target`, `who`, `player` or `enemy` becomes a field for an object.
- The file can lie in any folder. Its name becomes the name of the group.
- The blocks also work in formulas: `after_discount(50, 20)`.
- Double-click such a block to jump to its code.

They can be used in every visual script of the project. To take them into other games, copy the file, or make an [add-on](add-ons.html).

For a few lines you do not need a file at all: the block **Arc Code** has room for five lines, and **Formula** for one.

```visual
var points = 3  number
When the Game Starts
  Arc Code: for i in range(0, 3) then ; points = points + i ; end
  Write to the Console: <Formula: points * 2 + 1>
```

## Ready visual scripts

find: example template finished sample

The page you see before a script is open has fourteen finished ones. A click puts a copy into your project. They are good to use, and even better to take apart. In the window with all blocks, the group **Ready Parts** puts them into the script you are working on.

| Name | What it does | What one can learn from it |
| Sliding Door | opens and closes with E, or with the signal `toggle` | Flip Variable, If, Glide |
| Collect Me | turns, and gives points when touched | shared values |
| Points on Screen | shows the points, remembers the best result | saving |
| Walking Player | walk, look and jump | keys and mouse |
| Chaser | hunts the player when it sees them, and goes home again | distance, seeing, finding a way |
| Moving Platform | there and back for ever | a loop with Wait, a function |
| Enemy Waves | more enemies each time | loops inside each other, Wait Until |
| Time Limit | counts down, then starts again | calculating with time |
| Shop | sells something for points | several questions, the bag |
| Talker | says one sentence after the other | lists |
| Locked Door | opens only with the key | Take From the Bag |
| Shooting Turret | aims and shoots | prefabs, a pause between shots |
| Code Lock | the right digits open a door | words, one function for many keys |
| Boss | hunts, charges, jumps, and gets wilder | everything together |

The template **Block Quest** in the Hub is a whole small game without a line of code: a hero, a village with somebody to talk to, coins, a locked tower and an enemy. See [Templates](templates.html).

## Large scripts stay readable

find: organize organise clean comment note tidy big project

- **One job, one script.** An object can have as many as you like. `walk`, `shoot` and `life` are easier than one page with everything.
- **Notes** are coloured fields with text. Put one behind a group of blocks. When you drag it, everything on it comes along.
- **Functions** give a row of blocks a name. A long event then reads like a sentence.
- **One After the Other** turns one long row into four short ones.
- **Arrange** cleans up.
- Put the scripts into [folders](editor.html#files-and-folders) as you like. The engine finds them by their name, wherever they are. Two files of the same kind may not have the same name.

## When something goes wrong

find: error bug problem red not working console debug

![An error in the game marks its block](visual-error.webp)

While you build, a wrong block gets a **red frame**, and the reason stands on the left when you click it. If something breaks while the game runs, the Console says what, and **Show Block** leads to the block. [Every message is explained here](errors.html).

If nothing breaks but it does not do what you want, let it talk: put **Write to the Console** in between, or show a value every frame with **Show Words**.

| What you see | What it usually is |
| Nothing happens at all | The script is not on an object. Look into the Inspector. |
| A block does nothing | No line leads to it from an event. |
| It happens only once | It hangs on **When the Game Starts**. Movement belongs to **Every Frame**. |
| It is far too fast | `* dt` is missing. `3 * dt` every frame are 3 metres in a second. |
| It happens sixty times | It hangs on **Every Frame** and should be at **When It Becomes True** or behind **Only Once**. |
| Words flicker or are gone at once | **Show Words** is needed every frame. For a line that stays use **Say**. |
| Touching does nothing | One of the two has no collider, or the name in the field is written differently. |
| It walks through walls | **Set Position** and **Glide** do that. **Move**, **Walk** and **Set Speed** stop at walls. |
| `Player` is not found | The object has another name in the Hierarchy. Capital letters count. |
| A name shows up instead of a value | In a field for words it needs brackets: `{points}`. |
| The value is always 0 | The variable belongs to another object. Use a shared value, or the block of the component. |

## From blocks to Arc

find: convert export code learn arc translate generated

**Show as Arc Code** in the menu with the three dots shows what your blocks mean. It is a good way to learn [Arc](arc-language.html): build something, and look how it is written. That file is made anew each time, so changes in it are lost.

**Make an Arc Script of It** makes a copy that is a script of its own. The blocks stay as they are. There is no way back from Arc to blocks.

The words are nearly the same:

| Blocks | Arc |
| When the Game Starts | `fn start(self, me)` |
| Every Frame | `fn update(self, me, dt)` |
| When Something Touches It | `fn touch(self, me, other)` |
| When a Signal Arrives | `fn signal(self, me, name, value)` |
| a variable `speed` | `self.speed` |
| Set Variable | `self.speed = 8` |
| If | `if ... then ... else ... end` |
| Repeat | `for i in range(0, 3) then ... end` |
| Send a Signal | `send(other, "hurt", 25)` |

### Coming from Unreal or Unity

find: blueprint bolt unreal unity godot scratch equivalent

| There | Here |
| Blueprint, Script Graph | visual script |
| Event Tick, On Update | Every Frame |
| Branch | If |
| Sequence | One After the Other |
| Do Once, Flip Flop, Gate | Only Once, Take Turns, a Yes or No variable with If |
| Switch, Select | Choose by Value, One or the Other |
| Delay, Coroutine | Wait |
| Timeline, Tween | Glide, Do It for a While, or a [clip](animation.html) |
| Custom Event | Function |
| Event Dispatcher, Unity Event | Send a Signal |
| Cast, GetComponent | the blocks of the component |
| Spawn Actor, Instantiate | Create From Prefab |
| Line Trace, Raycast | Look Ahead |
| Game Instance, PlayerPrefs | shared values, saved values |

## What to know about its limits

find: limit maximum speed performance slow file format

- **Choose by Value** has four ways. Put a second one behind **None of Them** for more.
- **Make a List** has four fields, **Arc Code** five lines. Use several, or a formula such as `[1, 2, 3, 4, 5, 6]`.
- A **While** without a Wait whose answer never turns to no stops the whole game. Press Stop in the editor.
- In a formula, both sides of `and` are always worked out. `enemy != null and enemy.x > 3` breaks when there is no enemy. Put a second **If** behind the way **Yes** instead.
- **Find All** looks through the whole scene. That is fast enough for every frame with some hundred objects. With thousands, look only a few times per second.
- A visual script is a file that ends with `.visual`. It is plain text, so it works well with Git.
