Finished solutions made of blocks. Press **Copy**, click into the page of the Visual panel, and press Ctrl+V.

Each solution is a visual script of its own unless something else is written there. It belongs on the object it is about. New to blocks? Begin with [Visual Scripting](visual-scripting.html). The same things in code are at [How do I ...?](how-to.html).

## Moving

### Walk with W A S D

find: move player keyboard control character

Put this on a capsule with a Physics Body.

```visual
var speed = 5  slider  Metres in a second. (1 to 20)
Every Frame
  Walk With Keys: me ; speed
```

### Walk with the arrow keys and turn

find: move steer tank rotate

```visual
Every Frame
  Turn: me ; (key("left") - key("right")) * 120 * dt
  Walk: me ; (key("up") - key("down")) * 5 * dt
```

### Look around with the mouse

find: camera first person turn view

The camera should be a child of the player, at the height of the eyes.

```visual
When the Game Starts
  Catch the Mouse: true
Every Frame
  Look With the Mouse: me ; 0.15
When a Key Is Pressed: esc
  Catch the Mouse: false
```

### Run while Shift is held

find: sprint fast speed stamina

```visual
var speed = 5  number
Every Frame
  Walk With Keys: me ; <One or the Other: key("shift") ; speed * 1.8 ; speed>
```

### Run until out of breath

find: stamina energy sprint bar endurance

```visual
var breath = 100  number  (hidden)
var tired = false  bool  (hidden)
Every Frame
  If: key("shift") and not tired
    Yes:
      Walk With Keys: me ; 9
      Change Variable: breath ; -30 * dt
    No:
      Walk With Keys: me ; 5
      Change Variable: breath ; 15 * dt
  Set Variable: breath ; clamp(breath, 0, 100)
  Show Bar: 3 ; 93 ; 24 ; 2 ; breath / 100
When It Becomes True: breath <= 0
  Set Variable: tired ; true
When It Becomes True: breath > 40
  Set Variable: tired ; false
```

### Jump

find: hop space ground

```visual
When a Key Is Pressed: space
  Jump From the Ground: me ; 8
    Jumped:
      Play Sound: jump
```

### Jump twice in the air

find: double jump triple

```visual
var left = 2  number  (hidden)
When a Key Is Pressed: space
  If: left > 0
    Yes:
      Change Variable: left ; -1
      Jump: me ; 8
      Play Sound: jump
When It Lands
  Set Variable: left ; 2
```

### Dash

find: sprint burst quick forward dodge roll

```visual
When a Key Is Pressed: shift
  Not More Often Than: 1.5
    Go:
      Push Forward: me ; 14
      Play Sound: shot
```

### Fly up and down like a lift

find: platform elevator back and forth moving

```visual
var height = 4  number  How far up.
var seconds = 3  number  For one way.
When the Game Starts
  While: true
    Each:
      Glide: me ; y ; me.y + height ; seconds
      Wait: seconds + 1
      Glide: me ; y ; me.y - height ; seconds
      Wait: seconds + 1
```

### Float up and down

find: hover bob wave swing sine

```visual
var home = 0  number  (hidden)
When the Game Starts
  Set Variable: home ; me.y
Every Frame
  Set Value of Object: me ; y ; <Wave: 0.5 ; home - 0.3 ; home + 0.3>
```

### Turn round and round

find: spin rotate coin fan

```visual
Every Frame
  Turn: me ; 90 * dt
```

### Fly in a circle

find: orbit around planet moon

```visual
var radius = 5  number
Every Frame
  Set Position: me ; sin(game_time) * radius ; 2 ; cos(game_time) * radius
```

### Come back after falling off

find: respawn fall void death checkpoint

```visual
var start_x = 0  number  (hidden)
var start_y = 0  number  (hidden)
var start_z = 0  number  (hidden)
When the Game Starts
  Set Variable: start_x ; me.x
  Set Variable: start_y ; me.y
  Set Variable: start_z ; me.z
When It Becomes True: me.y < -10
  Set Position: me ; start_x ; start_y ; start_z
  Set Speed: me ; 0 ; 0 ; 0
  Say: Ups! ; 1
```

For checkpoints, let the flag send a signal, and store the place of the player when it arrives:

```visual
var start_x = 0  number  (hidden)
var start_z = 0  number  (hidden)
When a Signal Arrives: checkpoint
  Set Variable: start_x ; me.x
  Set Variable: start_z ; me.z
  Say: Saved. ; 1
```

### Walk from point to point

find: patrol waypoints route path guard

Put empty objects called `Point` where it should go.

```visual
var points =   list  (hidden)
var goal = 1  number  (hidden)
When the Game Starts
  Set Variable: points ; <Find All: Point>
Every Frame
  Walk Towards Object: me ; <Entry of a List: points ; goal> ; 2 ; 0.3
  If: <.Arrived>
    Yes:
      Change Variable: goal ; 1
      If: goal > len_of(points)
        Yes:
          Set Variable: goal ; 1
```

## Camera

### Follow the player

find: third person behind camera follow

On the Main Camera. **After Everything Moved** makes sure that it never trembles.

```visual
After Everything Moved
  Set Position: me ; find("Player").x ; find("Player").y + 5 ; find("Player").z + 7
  Set Rotation: me ; -30 ; 0 ; 0
```

### Follow with a little delay

find: smooth camera lag soft

```visual
After Everything Moved
  Set Position: me ; <Mix Two Numbers: me.x ; find("Player").x ; 4 * dt> ; me.y ; <Mix Two Numbers: me.z ; find("Player").z + 7 ; 4 * dt>
```

### Shake the camera

find: hit impact earthquake

```visual
When a Signal Arrives: hurt
  Shake the Camera: 0.6
```

### Zoom with the wheel

find: scroll distance near far

```visual
Every Frame
  Change Value of Object: me ; z ; <Mouse Wheel>
  Set Value of Object: me ; z ; clamp(me.z, 3, 20)
```

## Shooting and fighting

### Shoot something that flies

find: bullet projectile gun fire weapon

Make a prefab with a Physics Body, for example a small ball, and choose it in the Inspector.

```visual
var bullet = Enemy  prefab  What flies.
When the Mouse Is Clicked: mouse1
  Shoot a Prefab: bullet ; camera ; 1 ; 25
  Play Sound: shot
```

On the bullet:

```visual
When Something Touches It
  Hurt: other ; 25
  Remove Object: me
When the Game Starts
  Wait: 4
  Remove Object: me
```

### Hit at once, like a rifle

find: raycast hitscan laser gun shoot

```visual
When the Mouse Is Clicked: mouse1
  Play Sound: shot
  Look Ahead: camera ; 60
    Something:
      Sparks: <.X> ; <.Y> ; <.Z> ; 12
      Hurt: <.Hit> ; 25
```

### Shoot again and again while the button is held

find: automatic machine gun fire rate cooldown

```visual
var bullet = Enemy  prefab  What flies.
Every Frame
  If: key("mouse1")
    Yes:
      Not More Often Than: 0.12
        Go:
          Shoot a Prefab: bullet ; camera ; 1 ; 30
```

### Count bullets and reload

find: ammo ammunition magazine reload

```visual
var bullets = 8  number  (hidden)
var loading = false  bool  (hidden)
When the Mouse Is Clicked: mouse1
  If: loading
    No:
      If: bullets > 0
        Yes:
          Change Variable: bullets ; -1
          Play Sound: shot
        No:
          Say: Press R to reload ; 1
When a Key Is Pressed: r
  If: loading
    No:
      Set Variable: loading ; true
      Beep: 300 ; 500 ; 0.2
      Wait: 1.2
      Set Variable: bullets ; 8
      Set Variable: loading ; false
Every Frame
  Show Words: {bullets} / 8 ; 92 ; 92 ; 5
```

### Hit with a sword

find: melee attack punch near enemies

Everything called `Enemy` within two metres is hit.

```visual
When the Mouse Is Clicked: mouse1
  Not More Often Than: 0.6
    Go:
      Play Sound: step
      For Each in a List: <Find All: Enemy>
        Each:
          If: <Compare: <Distance: me ; <.Entry>> ; < ; 2>
            Yes:
              Hurt: <.Entry> ; 40
              Push Away: <.Entry> ; me ; 7
```

### Have health in your own script

find: life hitpoints hp die damage

```visual
var life = 100  number  How much it can take.
When a Signal Arrives: hurt
  Change Variable: life ; 0 - value
  Set Color: me ; 1 ; 0.2 ; 0.2
  Wait: 0.15
  Set Color: me ; 1 ; 1 ; 1
When It Becomes True: life <= 0
  Play Effect: explosion ; me.x ; me.y ; me.z
  Remove Object: me
```

The component **Health** does this too, with many more settings.

### Heal slowly when nothing hits you

find: regenerate regeneration health over time

```visual
var last = 0  number  (hidden)
When a Signal Arrives: hurt
  Set Variable: last ; game_time
Every Few Seconds: 1
  If: game_time - last > 5
    Yes:
      Heal: me ; 5
```

### Make an explosion

find: bomb blast grenade boom

```visual
When the Game Starts
  Wait: 2
  Play Effect: explosion ; me.x ; me.y ; me.z
  Explode: me.x ; me.y ; me.z ; 5 ; 12
  Shake the Camera: 0.8
  Play Sound: boom
  For Each in a List: <Find All With: health>
    Each:
      If: <Compare: <Distance: me ; <.Entry>> ; < ; 5>
        Yes:
          Hurt: <.Entry> ; 50
  Remove Object: me
```

## Enemies

### Hunt the player around walls

find: chase follow ai pathfinding navmesh

```visual
Every Frame
  Find the Way to Object: me ; Player ; 3 ; 1.2
```

### Notice the player only when it sees them

find: line of sight vision detect stealth

```visual
var angry = false  bool  (hidden)
Every Few Seconds: 0.25
  Set Variable: angry ; <Both: <Can It See: me ; Player> ; <Compare: <Distance: me ; Player> ; < ; 15>>
Every Frame
  If: angry
    Yes:
      Find the Way to Object: me ; Player ; 3.5 ; 1.2
```

### Hurt the player by touching

find: contact damage enemy bite

```visual
When Something Comes Near: Player ; 1.5
  Near:
    Hurt: Player ; 20
    Push Away: Player ; me ; 8
    Shake the Camera: 0.4
```

### Hurt as long as the player stands there

find: lava poison fire zone damage over time

```visual
Every Few Seconds: 0.5
  If: distance(me, find("Player")) < 2
    Yes:
      Hurt: Player ; 5
```

### Bring a new enemy every few seconds

find: spawn spawner random place

```visual
var enemy = Enemy  prefab
var most = 6  number  Never more than this at once.
Every Few Seconds: 3
  If: len_of(find_all(enemy)) < most
    Yes:
      Create From Prefab: enemy ; me.x + random(-8, 8) ; me.y ; me.z + random(-8, 8)
```

### Waves that get bigger

find: wave spawner rounds level horde

```visual
var enemy = Enemy  prefab
var wave = 0  number  (hidden)
When the Game Starts
  While: wave < 10
    Each:
      Change Variable: wave ; 1
      Say: Wave {wave} ; 2
      Wait: 2
      Repeat: wave * 2
        Each:
          Create From Prefab: enemy ; me.x + random(-8, 8) ; me.y ; me.z + random(-8, 8)
          Wait: 0.4
      Wait Until: len_of(find_all(enemy)) == 0
  Say: You won! ; 5
```

### An enemy that sleeps, hunts and flees

find: state machine ai behaviour states

```visual
var state = sleep  words  (hidden)
var speed = 3  slider  (1 to 10)
When Something Comes Near: Player ; 8
  Near:
    If: state == "sleep"
      Yes:
        Set Variable: state ; hunt
        Play Sound at Object: power ; me
When a Signal Arrives: hurt
  If: part(me, "health").points < 40
    Yes:
      Set Variable: state ; flee
      Wait: 4
      Set Variable: state ; hunt
Every Frame
  Choose by Value: state ; hunt ; flee
    A:
      Find the Way to Object: me ; Player ; speed ; 1.2
    B:
      Look At Object: me ; Player
      Walk: me ; 0 - speed * dt ; 0
```

### A boss with three attacks

find: boss fight pattern phases attack

The heart is a loop that never ends. In each turn, chance chooses an attack, and a Wait gives the player time to breathe. The ready one called **Boss** goes further.

```visual
var life = 300  number
var full = 300  number  (hidden)
var bullet = Enemy  prefab  What it throws.
When the Game Starts
  Wait Until: distance(me, find("Player")) < 15
  Say: You should not have come. ; 2
  Wait: 2
  While: life > 0
    Each:
      A Random Way
        A:
          Do It for a While: 3
            Every Frame:
              Find the Way to Object: me ; Player ; 5 ; 1.5
        B:
          Use a Function: warn
          Wait: 0.6
          Look At Object: me ; Player
          Push Forward: me ; 16
        C:
          Repeat: 5
            Each:
              Look At Object: me ; Player
              Shoot a Prefab: bullet ; me ; 1.5 ; 14
              Wait: 0.25
      Wait: 0.5 + 1.5 * life / full
Function: warn
  Set Color: me ; 1 ; 0.1 ; 0.1
  Beep: 200 ; 500 ; 0.4
  Wait: 0.5
  Set Color: me ; 0.6 ; 0.6 ; 0.6
When a Signal Arrives: hurt
  Change Variable: life ; 0 - value
When It Becomes True: life <= 0
  Play Effect: explosion ; me.x ; me.y ; me.z
  Remove Object: me
```

## Collecting, score and time

### Collect a coin

find: pickup points item gem

The coin needs a collider with **Trigger**.

```visual
Every Frame
  Turn: me ; 120 * dt
When This Object Touches It: Player
  Change Shared Value: score ; 1
  Play Sound: coin
  Remove Object: me
```

### Show the score

find: points hud text display

```visual
Every Frame
  Show Words: Points {shared("score", 0)} ; 50 ; 8 ; 5
```

### Keep the best score

find: highscore save record

```visual
var best = 0  number  (hidden)
When the Game Starts
  Set Variable: best ; <Load Number: best ; 0>
Every Few Seconds: 1
  If: shared("score", 0) > best
    Yes:
      Set Variable: best ; shared("score", 0)
      Save Number: best ; best
Every Frame
  Show Words: Best {best} ; 85 ; 8 ; 4
```

### Count down the time

find: timer clock seconds limit

```visual
var left = 60  number  Seconds.
Every Frame
  Change Variable: left ; 0 - dt
  If: left < 10
    Yes:
      Color for Words: 1 ; 0.3 ; 0.2
  Show Words: <Seconds as Clock: larger(left, 0)> ; 50 ; 8 ; 6
When It Becomes True: left <= 0
  Say: The time is up. ; 2
  Wait: 2
  Start the Scene Again
```

### Win when everything is collected

find: win finish complete all coins goal

```visual
When It Becomes True: game_time > 1 and len_of(find_all("Coin")) == 0
  Say: You found them all! ; 3
  Play Sound: win
  Wait: 3
  Fade to Scene: main ; 1
```

### Open a door with a key

find: lock key inventory unlock

On the key:

```visual
When This Object Touches It: Player
  Put Into the Bag: Key
  Say: You found a key. ; 2
  Remove Object: me
```

On the door:

```visual
When the Player Uses It: e ; 2.5 ; Press E
  Take From the Bag: Key
    Taken:
      Glide: me ; y ; me.y + 3 ; 1
      Play Sound: door
    Not Enough:
      Say: Locked. ; 1
```

### An inventory with several things

find: bag backpack items list select slots

The bag remembers how many there are of each thing. The keys 1 to 3 use them.

```visual
var things = "Potion", "Bomb", "Key"  list
When the Game Starts
  Put Into the Bag: Potion ; 2
When a Key Is Pressed: 1
  Use a Function: use_thing ; 1
When a Key Is Pressed: 2
  Use a Function: use_thing ; 2
Function: use_thing ; number
  Take From the Bag: {entry_in(things, number)}
    Taken:
      Choose by Value: number ; 1 ; 2
        A:
          Heal: me ; 50
        B:
          Explode: me.x ; me.y ; me.z - 3 ; 5 ; 12
    Not Enough:
      Say: You have no {entry_in(things, number)}. ; 1
Every Frame
  Show Words From the Left: 1  Potion: {has("Potion")} ; 3 ; 80 ; 3
  Show Words From the Left: 2  Bomb: {has("Bomb")} ; 3 ; 84 ; 3
```

### A quest with several steps

find: mission task story progress objective

One shared number is the story: 0 not begun, 1 on the way, 2 done. Everybody can read it.

On the person who gives the quest:

```visual
When the Player Uses It: e ; 3 ; Press E to talk
  Look At Object: me ; Player
  Choose by Value: <Get Shared Value: quest ; 0> ; 0 ; 1 ; 2
    A:
      Say: Wolves stole my sheep. Please bring back three! ; 4
      Set Shared Value: quest ; 1
    B:
      If: has("Sheep") >= 3
        Yes:
          Take From the Bag: Sheep ; 3
            Taken:
              Say: All three! Take this sword. ; 4
              Put Into the Bag: Sword
              Set Shared Value: quest ; 2
        No:
          Say: Only {has("Sheep")} of 3 so far. ; 3
    C:
      Say: Thank you again! ; 2
```

On any object, to show what to do:

```visual
Every Frame
  If: shared("quest", 0) == 1
    Yes:
      Show Words From the Left: Find the sheep: {has("Sheep")} of 3 ; 3 ; 12 ; 4
```

### A shop

find: buy sell money price merchant

```visual
var price = 5  number
When the Player Uses It: e ; 2.5 ; Press E to buy
  If: shared("score", 0) >= price
    Yes:
      Change Shared Value: score ; 0 - price
      Put Into the Bag: Potion
      Play Sound: coin
    No:
      Say: You need {price} points. ; 2
```

## Objects

### Build a tower or a row

find: create many grid loop procedural generate

```visual
var row = 0  number  (hidden)
var column = 0  number  (hidden)
When the Game Starts
  Count From To: 0 ; 3
    Each:
      Set Variable: row ; <.Number>
      Count From To: 0 ; 3
        Each:
          Set Variable: column ; <.Number>
          Create From Prefab: Enemy ; me.x + row * 2 ; me.y ; me.z + column * 2
```

### Make it grow and shrink

find: scale pulse size heartbeat

```visual
Every Frame
  Set Size: me ; <Wave: 1 ; 0.8 ; 1.2> ; <Wave: 1 ; 0.8 ; 1.2> ; <Wave: 1 ; 0.8 ; 1.2>
```

### Change the colour softly

find: color fade tint blend

```visual
When a Signal Arrives: hurt
  Glide: me ; r ; 1 ; 0.5
  Glide: me ; g ; 0.1 ; 0.5
  Glide: me ; b ; 0.1 ; 0.5
```

### Pick something up and carry it

find: grab hold drag throw object

On the player's camera. The things to carry are called `Crate`.

```visual
var held = _  object  (hidden)
When a Key Is Pressed: e
  If: <Is There One: held>
    Yes:
      Set Speed: held ; 0 ; 1 ; 0
      Set Variable: held ; null
    No:
      Look Ahead: camera ; 3
        Something:
          If: <Compare: <Name of Object: <.Hit>> ; == ; Crate>
            Yes:
              Set Variable: held ; <.Hit>
Every Frame
  If: <Is There One: held>
    Yes:
      Set Position: held ; camera.x + ahead(camera)[0] * 2 ; camera.y + ahead(camera)[1] * 2 ; camera.z + ahead(camera)[2] * 2
```

### Click on an object

find: mouse select point pick strategy

```visual
When the Mouse Is Clicked: mouse1
  What the Mouse Points At: 100
    Something:
      Set Color: <.Hit> ; 1 ; 0.8 ; 0.1
      Say: <Name of Object: <.Hit>> ; 1
```

### Put it on the ground

find: terrain height drop floor

```visual
When the Game Starts
  Set Value of Object: me ; y ; ground_height(me.x, me.z) + 0.5
```

## Scripts that work together

### Press a switch that opens a door

find: button lever trigger signal toggle

```visual
When the Player Uses It: e ; 2 ; Press E
  Take Turns
    A:
      Send a Signal by Name: Door ; on
      Set Color: me ; 0.2 ; 1 ; 0.2
    B:
      Send a Signal by Name: Door ; off
      Set Color: me ; 1 ; 0.2 ; 0.2
```

### Open something only when several switches are on

find: puzzle all buttons multiple condition

Each switch sends `add` to the door when it is pressed. On the door:

```visual
var need = 3  number  So many switches.
var pressed = 0  number  (hidden)
When a Signal Arrives: add
  Change Variable: pressed ; 1
  Say: {pressed} of {need} ; 1
When It Becomes True: pressed >= need
  Glide: me ; y ; me.y + 3 ; 1
  Play Sound: door
```

### Do something when the player enters an area

find: trigger zone region enter leave

Give a cube a collider with **Trigger** and hide it.

```visual
When This Object Touches It: Player
  Say: The old mill ; 2
When It Stops Touching
  If: other.name == "Player"
    Yes:
      Say: You leave the mill. ; 2
```

### Read and change a value of a component

find: health points component get set

```visual
When a Key Is Pressed: h
  [to:health.points] Player ; 100
Every Frame
  Show Words: Health {part(find("Player"), "health").points} ; 12 ; 92 ; 4
```

## Time

### Only once at a time

find: busy lock double trigger while running

Something that waits could be started again before it is finished. A variable prevents it.

```visual
var busy = false  bool  (hidden)
When the Player Uses It: e ; 2.5 ; Press E
  If: busy
    No:
      Set Variable: busy ; true
      Glide: me ; y ; me.y + 3 ; 1
      Wait: 4
      Glide: me ; y ; me.y - 3 ; 1
      Wait: 1
      Set Variable: busy ; false
```

### Slow motion

find: bullet time speed matrix

```visual
When a Key Is Pressed: q
  Set Game Speed: 0.3
  Wait: 1
  Set Game Speed: 1
```

### Day and night

find: sun time of day cycle light

On an object with a light. It brightens and darkens within two minutes.

```visual
Every Frame
  Set Value of Object: me ; glow ; <Wave: 1 / 120 ; 0 ; 3>
```

### A little film at the beginning

find: cutscene intro story sequence

```visual
When the Game Starts
  Fade the Screen: 0 ; 0 ; 0 ; 1 ; 0
  Wait: 0.5
  Fade the Screen: 0 ; 0 ; 0 ; 0 ; 2
  Say: It was a cold night. ; 3
  Wait: 3
  Say: And somebody was at the door. ; 3
  Wait: 3
  Play Sound: door
  Send a Signal by Name: Door ; on
```

## On the screen

### Draw a health bar

find: hud life bar ui

```visual
Every Frame
  Color for Words: 0.9 ; 0.2 ; 0.2
  Show Bar: 3 ; 93 ; 24 ; 2 ; part(find("Player"), "health").points / 100
```

### Open a menu and use its buttons

find: pause menu ui screen button

Make a screen called `menu` in the UI panel, with a button called `Play`.

```visual
When a Key Is Pressed: p
  Open UI Screen: menu
  Set Game Speed: 0
  Catch the Mouse: false
When a UI Button Is Clicked: Play
  Close UI Screen: menu
  Set Game Speed: 1
  Catch the Mouse: true
```

### Let words appear letter by letter

find: typewriter text dialog dialogue

```visual
var words = Once upon a time there was a robot.  words
var shown = 0  number  (hidden)
When the Game Starts
  Repeat: len_of(words)
    Each:
      Change Variable: shown ; 1
      Beep: 500 ; 520 ; 0.03 ; 0.2
      Wait: 0.05
Every Frame
  Show Words: <Part of Words: {words} ; 1 ; shown> ; 50 ; 80 ; 4
```

### Talk, with sentences one after the other

find: dialog conversation npc talk speech

```visual
var lines = "Hello!", "Nice weather.", "Beware of the dark."  list
var number = 0  number  (hidden)
When the Player Uses It: e ; 3 ; Press E to talk
  If: number >= len_of(lines)
    Yes:
      Set Variable: number ; 0
  Change Variable: number ; 1
  Say: <Entry of a List: lines ; number> ; 3
```

## Sound

### Play music

find: background music loop song

Put a `.wav` file into the project. Usually the component **Music** is easier.

```visual
When the Game Starts
  While: true
    Each:
      Play Sound: music.wav
      Wait: 60
```

### Footsteps

find: step walk sound feet

```visual
Every Few Seconds: 0.4
  If: <Both: <Compare: <Get Speed: me> ; > ; 1> ; <Is on the Ground: me>>
    Yes:
      Play Sound: step
```

## The whole game

### Go to the next level

find: scene load change level door portal

```visual
When This Object Touches It: Player
  Fade to Scene: main ; 1
```

### Save where the player is

find: savegame load position continue

```visual
When a Key Is Pressed: f5
  Save Number: x ; me.x
  Save Number: y ; me.y
  Save Number: z ; me.z
  Say: Saved. ; 1
When a Key Is Pressed: f9
  Set Position: me ; <Load Number: x ; me.x> ; <Load Number: y ; me.y> ; <Load Number: z ; me.z>
```

### Pause the game

find: stop freeze resume

```visual
var paused = false  bool  (hidden)
When a Key Is Pressed: p
  Flip Variable: paused
  Set Game Speed: <One or the Other: paused ; 0 ; 1>
```

### A round based game

find: turn based strategy cards board dice

One script is the referee. It says whose turn it is, and waits until that one is finished.

```visual
var turn = 1  number  (hidden)
var finished = false  bool  (hidden)
var points = 0, 0  list  (hidden)
var dice = 0  number  (hidden)
When the Game Starts
  While: true
    Each:
      Say: Player {turn}, press Enter to roll ; 3
      Set Variable: finished ; false
      Wait Until: finished
      Wait: 1
      Set Variable: turn ; 3 - turn
When a Key Is Pressed: enter
  If: finished
    No:
      Use a Function: roll
Function: roll
  Set Variable: dice ; <Random Whole Number: 1 ; 6>
  Change Entry: points ; turn ; entry_in(points, turn) + dice
  Say: Player {turn} rolled {dice} ; 2
  Play Sound: click
  If: entry_in(points, turn) >= 20
    Yes:
      Say: Player {turn} wins! ; 5
      Wait: 5
      Start the Scene Again
  Set Variable: finished ; true
```

### Test something quickly

find: cheat debug console teleport

```visual
When a Key Is Pressed: f1
  Write to the Console: <Get Position: me>.X
  Heal: Player ; 1000
  Put Into the Bag: Key ; 5
```
