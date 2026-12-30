Fourteen projects to start from. Each one is a copy: take it apart, nothing can break.

## Empty

A floor, a sun and a camera.

## Block Quest

![Block Quest](block-quest.webp)

A small adventure without a single line of code. A key would open the tower, the shop has one, and coins lie around the village. A giant waits at the top.

- **Keys:** WASD, mouse, Space to jump, left button to throw balls, E to talk, buy and open.
- **Look at:** `old_man` talks and knows how far you are. `boss` shows what blocks can do: a loop with Wait, chance, functions and a life bar. `quest` decides who has won. The folders are called Hero, Village, Tower and Rules, because that is how this game is sorted.
- **Try this:** open `shop` and make the key cheaper, or give the giant one more attack.

## Dead Circuit

![Dead Circuit](dead-circuit.webp)

First-person horror. Four floors down in a dead substation, five fuses bring the lift back. The Lineman hears you run. Light burns him, but the battery does not last. The Weeper stands crying in dark corners, and light wakes her: switch it off and get away.

- **Keys:** WASD, mouse, Shift to run, Ctrl to duck, F for the torch, E to take and use, P to pause.
- **Look at:** `lineman.arc` wanders, listens, hunts and flees. `weeper.arc` is shorter and a good place to start. `director.arc` is the story from the title to the end. The models are made in Blender. The Weeper borrows the figure of the Lineman. Put a `weeper.mesh` with the movements `stand`, `run` and `shriek` into `models`, and she gets her own.
- **Try this:** select Lineman and change his speeds in the Inspector, or press the light at the top of the scene to see the level without its darkness.

## Neon Arena

![Neon Arena](neon-arena.webp)

A first-person shooter. Survive waves of machines, choose an upgrade after each, and keep your combo alive.

- **Keys:** WASD, mouse, Space to jump, Shift to run, left button to shoot, 1 to 3 to choose.
- **Look at:** `waves.arc` sends the enemies. The enemies themselves are prefabs made only of components: Hunter, Health, Damage, Turret.
- **Try this:** open the prefab Runner and double its speed.

## Castle Crusher

![Castle Crusher](castle-crusher.webp)

Bring three castles down on the goblins inside. Every stone is a physics body.

- **Keys:** aim with the mouse, hold the left button to charge, B for a bomb, R to start again.
- **Look at:** `siege.arc` is the cannon and the rules, `goblin.arc` decides when a goblin gives up.
- **Try this:** duplicate `level2`, build your own castle, and enter its name as Next Level in the third scene.

## Drift Rush

![Drift Rush](drift-rush.webp)

Five laps against three rivals. Drifting fills the boost.

- **Keys:** W and S, A and D, Space to drift, Shift to boost, R to get back on the road.
- **Look at:** the object Track holds a row of points. The rivals follow them, and the race counts laps with them.
- **Try this:** change Top Speed of the rivals to make it harder.

## Spark Hunt

![Spark Hunt](spark-hunt.webp)

A small platformer. Its scripts are short and full of comments, so it is the best place to learn from.

## Physics Playground

![Physics Playground](playground.webp)

Ropes, magnets, water, a conveyor belt, a seesaw and more, all without a script. Walk up to a sign to read which component does the work.

## Motion Workshop

![Motion Workshop](motion-workshop.webp)

A robot in a hall full of moving things: sliding doors, a chest, a lift, a pendulum, a lamp and an opening film. Everything is [animated](animation.html) in Arcade, without a script.

- **Keys:** WASD, mouse, Shift to run, Space to jump, E to use, Enter to skip the film.
- **Look at:** select Player and open the panel Animator. Double-click a state to see its clip. The doors are one clip on the object Gate.
- **Try this:** open `robot_wave` and let the robot wave with both arms.

## Light Show

![A concert in the Light Show](light-show.webp)

Nine scenes, only to look at: a cathedral, a giant fan, a crystal cave, rooms of colour, a concert, a treasury, a street at night, a forest and a whole day in under a minute. The camera moves by itself.

- **Keys:** Space or click for the next scene, Backspace to go back, L switches the new light off and on, H hides the text.
- **Look at:** select Main Camera in any scene. The component Light Show holds the title, the way of the camera and the settings only this scene uses.
- **Try this:** open `concert` and give one of the beams another colour or pattern.

## Crystal Hills

![A camp fire in the hills](crystal-hills.webp)

A walk through hills with trees, rain and fireflies. Eight crystals are hidden there, and then a portal opens.

- **Keys:** WASD, mouse, Shift to run, Space to jump, I for the bag, Esc for the menu.
- **Look at:** select Terrain and paint on the hills. Open the screens `main_menu` and `hud` in the panel [UI](ui.html), and the effect `portal` in the panel [Particles](particles.html).
- **Try this:** press Ready Landscapes: Mountains, and play again.

## Light Studio

![Light Studio](light-studio.webp)

A hall with sun rays and a dark room with patterned spotlights, a shining panel and coloured walls. It shows what the panel [Lighting](lighting.html) can do.

- **Keys:** WASD, mouse, Shift to run.
- **Look at:** open Lighting with Ctrl+8 and switch between the moods. Select a spotlight and change its Pattern.
- **Try this:** paint a wall in another colour and press Bake Light.

## Moss Hollow

![Moss Hollow](moss-hollow.webp)

A complete 2D platformer in a misty wood: running and jumping, a dark cave where you learn to dash, a shaft to climb, water, floating logs and an old toad who guards the heart of the hollow. All about its parts is under [2D games](2d.html).

- **Keys:** A and D, Space to jump, Shift to dash, P for the menu. A gamepad works too.
- **Look at:** open `hollow` and press 2D. Select Ground to paint the level, Mood to make it brighter, and any Lantern to see its light. Open `pip` in the panel Sprites.
- **Try this:** give the 2D Platformer of the Player **Jumps** 2, or build a room of your own behind the toad.

## Lantern Vale

![Lantern Vale](lantern-vale.webp)

A small adventure at dusk, about ten minutes long, in which everything works together: a village at a lake, a wood, an old watch and an abbey. Four lanterns have to be lit, the smith needs help, a boy knows of a chest, and somebody tall has put out the First Flame.

- **Keys:** WASD, mouse, Shift to run, Space to jump, left button, right button and Q to fight, E to talk, light and open, I for the bag, J for the quests, Esc for the menu.
- **Look at:** select Player: Third Person turns **where it walks**, the Animator mixes standing, walking and running, and Movement Layers on Lio swing the sword while running. Open the talk `maren`, the tables `quests` and `abilities`, and the prefab `Wickling`. The settings of the light are in the panel [Lighting](lighting.html).
- **Try this:** give the ability `flare` more reach in the table, or write another answer for Tam.

All figures, houses, sounds and pictures are made by the scripts in `tools/lantern_vale`: `build.sh` makes them anew. Only the four portraits of the talks are photographs of the finished figures.
