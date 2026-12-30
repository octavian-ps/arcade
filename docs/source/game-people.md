Conversations, quests, enemies that think, levels and spells, and texts in several languages. Items and saved games are on the page [Saves, items and tables](game-systems.html).

## Talking to somebody {#talk}

1. Select somebody in the Scene, then open the **Talk** panel with the **+** beside the tabs in the middle.
2. Press **New Talk...** and give it a name. It begins with three blocks.
3. Click the block **Says** and write the words on the left. Drag from the arrow of an answer to an empty place and choose what comes next.
4. Press **Put on Selection**. They get the component **Conversation**. Press Play, go there and press E.

| Block | What it does |
| Says | words with a name, a picture and a voice. Empty **Who** is the one the player talks to |
| Choices | up to four answers. **Only If** shows one only when something is true |
| If | goes one way or the other |
| One by Chance | another way each time |
| Quest, Effect, Send a Signal | what happens |

An arrow that leads nowhere ends the talk. `{coin}` in the words shows a value, `\n` begins a new line. A click or Space shows all letters at once, then goes on. The number keys choose an answer.

Questions in words, for **Only If**: `has coin 5`, `wears sword`, `level 3`, `done wolves`, `active wolves`, `new wolves`, `value brave 2`, `said miller`, `chance 30`. `not` in front turns one around, a comma asks for both.

## Quests

They are in the tables **quests** and **goals**. One row of goals is one step:

| Kind | What it counts |
| collect | items in the bag |
| defeat | objects with this name that died |
| talk | a conversation with somebody |
| reach | a **Quest Place** |
| signal | the command `quest_event("signal", "lamp", 1)`, or the effect `goal lamp` |

Goals with the same number under **stage** can be done in any order. Then the next stage begins. When the last goal is a talk, the quest is done at the end of that conversation. The block **If** with `ready` lets somebody say other words then. **after** names a quest that has to be done before, **next** one that begins at the end.

**Game Pages** shows the goals at the edge, marks on the screen for the objects under **where**, and the journal with J.

```part
  fn signal(self, me, name, value) then
    if name == "on" then
      start_quest("wolves")
    end
    if quest_state("wolves") == "done" then
      me.r = 0.2
    end
  end
```

## Stats, levels and effects {#stats}

**Stats** gives somebody a team, a level, strength, armor and resistances. 100 armor halves what hurts. **Growth** says what every level adds. Experience comes from **Gives** of the enemy, from quests and from `give_points`.

Effects over time are rows of the table effects: `burning`, `poisoned`, `slowed`, `stunned`, `fast`, `healing` and `shielded` are there without a table. **Abilities** gives somebody rows of the table abilities, with a pause after each: `near` hits what is in front, `shot` flies, `around` hits everybody near, `self` helps the one who uses it. Write keys for the player: `left mouse, q`.

```part
  fn touch(self, me, other) then
    hurt(other, 20, "fire", me)
    affect(other, "burning")
  end
```

`stat_of(me, "strength")` counts what is worn and all effects. Any name works, so `luck +5` on a ring can be asked with `stat_of(find("Player"), "luck")`.

## Enemies that think {#minds}

The component **Mind** turns any object into somebody who lives. It walks on the NavMesh, or straight ahead without one.

- It **sees** in a cone in front of it, not through walls, and **hears** `make_noise`.
- It goes after its foes, and **calls** friends of its team. When it loses somebody it remembers the last place and looks around there.
- It fights with its **Abilities**, or simply hits with **Damage**. **Warning** is the time to step aside.
- The column **move** of the table abilities is the movement of the model for this blow, and **warning** the seconds until it hits. So a slow, heavy blow and a quick one look different.
- **Flinches** plays the movement `hit` when it is hurt. **Falls For** of Health plays the movement `die` and lets it lie there for so many seconds, before it goes away.
- **Keeps Off** is for shooters, **Takes Cover** hides between two shots, **Flees Below** runs away.
- Nothing is a must: a villager with **Wander** and the team `neutral` just walks around.

Who fights whom is decided by the teams in **Stats**. Without a team the Player is in `players` and all others in `enemies`. `make_friends("Player", "wolves", true)` makes peace.

```part
  fn update(self, me, dt) then
    if mind_state(me) == "flee" then
      show("It runs!", 50, 20, 4)
    end
  end
```

The states are stand, patrol, wander, check, chase, fight, cover, flee, search and return. `mind_attack(who, foe)`, `mind_calm(who)` and `mind_go(who, x, y, z)` give orders. A model with movements named idle, walk, run and attack plays them by itself. An Animator gets the param `speed`. While somebody talks, an Animator with the param `talking` has a 1 there.

## Several languages {#languages}

Make the table **words**. The first column is the text as it stands in your game, every other column is a language. Texts of screens, talks, items, quests and `show` are looked up there. What is not in the table stays as it is.

`set_language("German")` changes it, and it stays the next time. A button can do it with **Next Language**. In a script, `tr("Play")` gives the translated words.

Letters with accents of western Europe work. Other alphabets are not in the font of the engine yet.
