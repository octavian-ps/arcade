What a larger game needs besides pictures: saved games, lists of things, a bag, chests, shops and recipes. Everything here works without code. People, quests and fights are on the page [People, quests and fights](game-people.html).

## In one minute

1. Open the **Tables** panel with the **+** beside the tabs in the middle and click **Items**. The table comes with a few rows. Change them.
2. Give the player the component **Bag**, and any object the component **Chest**. Write `potion 2, sword 1 30%` into **Holds**.
3. Give an empty object the component **Game Pages**. Press Play, open the chest with E and the bag with I. F6 opens the saved games.

## Tables

A table is a small spreadsheet, a file that ends with `.table`. Every row has a name, and every column has a kind: words, a number, a picture, a prefab, a row of another table.

| Key | What it does |
| Arrow keys, Tab | go to another cell. With **Shift** several are chosen |
| typing, Enter | writes into the cell |
| Ctrl+C, Ctrl+V | copy and paste, also from and into another spreadsheet |
| Ctrl+D | doubles the row |
| Del | empties the cells |

Click the head of a column to change its name and kind. **Usual** is what a new row gets. A red mark shows what cannot be right, such as a word where a number should be.

The engine knows these tables by their names. A project only needs the ones it uses:

| Table | What it is for |
| items | everything one can carry |
| recipes | what can be made out of what |
| shops | what is sold where |
| drops | what enemies leave behind |
| quests, goals | what there is to do |
| effects | burning, slowed and the like |
| abilities | blows, shots and spells |
| words | texts in several languages |

Any other table is yours. The component **Table Values** puts a row into an object: a column with the name `health.points` changes the value Points of Health. So one prefab becomes many enemies.

```part
  fn start(self, me) then
    var price = table_value("items", "sword", "price")
    for name in table_where("items", "kind", "weapon") then
      print(name, table_or("items", name, "price", 0))
    end
  end
```

`table_value` gives null when there is no such row or column, `table_or` gives its last value then. Tables cannot be changed while the game runs. Use shared values for that.

## Items and the bag

Without the table items everything has the same rules: a name and a number. The table adds these columns:

| Column | What it does |
| title, about, picture | what the player sees |
| stack | so many lie on one place of the bag |
| weight, price | for the limits of the Bag and for shops |
| slot | makes it something to wear: `hand`, `head`, `feet`, or any place you like |
| gives | what it changes while it is worn: `armor +10, speed *1.2` |
| use | what happens when it is used: `heal 50, effect fast` |
| prefab | how it lies on the ground. Without one it is a small shining box |

One item of the kind `money` is what shops want. Without one it is `coin`.

- **Bag** on the player sets how many places there are and how heavy it may get, and what is in it at the beginning.
- **Item** lies in the scene and can be taken. When the bag is full, the rest stays there.
- **Chest** holds items. **Needs** asks for a key.
- **Shop** shows a row of the table shops. `iron 20` sells twenty pieces, `potion` never runs out.
- **Workbench** makes things from the table recipes.
- **Loot** drops something when its object dies: `coin 2-6, potion 1 20%`, or a row of the table drops.

## The ready pages

**Game Pages** gives keys to the pages and shows health, goals and marks at the edge of the screen. Take away what you do not need. Everything works with the mouse, with the keys and with a gamepad: drag things, double-click them, or press **X** to carry one and Enter to use it.

To change how a page looks, make a screen in the UI panel with the name `page-inventory` (or `page-shop`, `page-journal` and so on) and put the element **Game Page** into it. Its colors, border and size are yours, and you can put more around it. The ready screen **Title with Saves** is a start menu with Continue, New Game, Saved Games and Language.

## Saving the game

A saved game keeps the scene with every object where it is, the values of all components and scripts, what was removed and what was spawned, the bag, quests, shared values and the other scenes that were visited. It has a small picture, a time and a name.

- **Game Pages**: F5 saves at once, F9 loads the newest game, F6 opens the page with all of them.
- **Save Point** saves when the player touches it or presses a key there.
- **Autosave** saves every few minutes and when a scene begins, and keeps the last two.
- **Health** has **Load last save** for **At Zero**.

**Saved** on an object chooses. As soon as one object of the scene has it, only the chosen ones are saved, and all the others begin as in the scene file. **The whole scene** saves everything again. **Remember** keeps a scene as it was left when the player comes back. **Goes Along** takes the values of the player, such as health and level, into the next scene.

```part
  fn touch(self, me, other) then
    if other.name == "Player" then
      save_game("tower")
    end
  end
```

`load_game("tower")` brings it back, `load_last()` takes the newest one. Both tell with true or false whether there was one. `save_game_as("tower", "Before the dragon")` gives it a name. `is_saved` and `delete_save` do what they say. `new_game("main")` opens a scene and forgets the bag, quests, shared values and visited scenes, as the button **New Game** does.

Saving 1000 objects takes about 0.03 seconds, 5000 take 0.12.

A file is written beside the old one and only then takes its place, so a power cut costs nothing. The version before it is kept too: when a file is damaged, that one is loaded and the player reads a line about it.

### What a script has to know

- Values of the class are saved when they are numbers, words, true or false, objects or lists of these. A running sound or an object of your own class is not.
- After loading, `start` runs first and then the saved values come. Things that `start` spawns are replaced by the saved ones.
- Variables outside of the class are not saved. Use `share`.
- Tiles changed with `set_tile`, decals and the moment of a running animation are not saved.
