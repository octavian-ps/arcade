Menus, health bars, inventories and dialogs, put together with the mouse.

![The UI panel with a pause menu](ui.webp)

## In one minute

1. Press the **+** beside the tabs in the middle, open **UI** and click a ready screen: Main Menu, Pause Menu, Health and Score, Inventory, Dialog, Settings, Game Over or Title with Saves.
2. Give it a name. Click an element to change its words, colours and what it does.
3. Press **Put into Scene**. For a menu that opens later, take away **At Start** in the Inspector and choose a **Key**.

## Building a screen

- **Drag** something from **Add** onto the screen: Panel, Text, Button, Picture, Bar, Slider, Tick Box, Field or Slots.
- Drag it to move it, and drag its white squares to change the size. It snaps to the edges and middles of the others. **Ctrl** while dragging does not snap, **Shift** keeps the proportions.
- Arrow keys move it by one, with Shift by ten. Ctrl+C, Ctrl+V and Ctrl+D copy, Delete deletes.
- What lies in a **Panel** moves with it. Drag an element onto a panel in the list **Elements** to put it inside.
- Drag a picture from the Project panel onto the screen.

**Hangs On** is important: it is the corner or edge that the element keeps its distance to. A health bar hangs on the top left, a menu on the middle. Then it fits every window. Try other shapes with the menu **16:9**.

## Showing values

Write a name in curly brackets into the words, or choose it under **Shows Value** for a bar:

| Words | What appears |
| `{coin}` | how many of the item coin are in the bag |
| `{Player.health.points}` | a value of a component: object, component, value |
| `{setting.volume_all}` | a project setting. A slider with it changes the setting |
| `{time}` | the time in this scene. `{scene}` and `{fps}` work too |
| `{lives}` | what a script set with `ui_set("lives", 3)` |

**Only When** shows an element only while a value is not 0. With `!` in front it is the other way round.

## Buttons

**Does** says what a click does: open a scene, start again, quit, show or hide a screen, close, or send a signal to an object. For more, ask in a script:

```hook
  fn update(self, me, dt) then
    if key_hit("m") then
      show_screen("menu")
    end
    if ui_pressed("Play") then
      hide_screen("menu")
      ui_set("lives", 3)
    end
  end
```

Click an empty place in the UI panel to see the values of the whole screen. **Mouse Is Free** lets the mouse click, and **Game Rests** stops the game while it is open. Menus also work with the arrow keys and Enter.

## Inventory

**Slots** shows what is in the bag: everything from the component **Item** and from `give("key", 1)`. A picture in the project with the same name, such as `key.png`, becomes the picture of the item. The player can drag items to another place. A click sends the name of the item as the value of the signal. For stacks, equipment, chests and shops see [Saves, items and tables](game-systems.html).

## For scripts

| Command | What it does |
| `show_screen(name)`, `hide_screen(name)` | opens and closes a screen |
| `screen_open(name)` | is it open? |
| `ui_set(name, value)`, `ui_get(name)` | sets and reads a value |
| `ui_pressed(name)` | was the element with this name just clicked? |
