All settings of the editor and of your project: where they are, what they do, and how a game changes them itself.

![The settings of a project, page Graphics](settings.webp)

Press **Ctrl+,** or choose **Edit** and **Preferences**. **Edit** and **Project Settings** opens the same panel at the first page about your game. Type a word into the search field to look through all pages. Ctrl+K finds settings too.

- Hold the mouse over a name to read what it means.
- The cross behind a row brings the usual value back. **Reset Page** does it for the whole page.
- Everything is saved by itself.

The pages under **Editor** count for all projects and are kept in `~/.config/arcade/settings.txt`. The pages under **This project** are kept in `project.txt` in the project, so they travel along with the game. A running game takes them over at its next start.

## Finished looks

![The page Filters](filters.webp)

On the pages **Colors** and **Filters**, the row **Finished Look** changes the whole picture with one choice: Retro TV, Comic, Old Film, Night Vision, Miniature and more. The Scene view shows it at once. **None** takes everything back. Afterwards change single rows as you like.

The page **Light and Sky** has clouds, stars, cartoon light and fog on the ground, **Surfaces** has snow, moss and wetness, **Display** a crosshair, a clock and pictures per second. **Player** and **Difficulty** make every game easier or harder without a script.

## Shortcuts

Every shortcut can be changed. Click the keys on the page **Shortcuts**, then press the new ones. Backspace leaves a command without keys, Esc keeps the old ones. If two commands have the same keys, a red note says so.

## Names for keys

On the page **Input** you give keys a name, for example `jump` for `space`. Scripts then ask for the name:

```hook
fn update(self, me, dt) then
  if key_hit("jump") then
    me.speed_y = 7
  end
end
```

If you want another key later, you change it in one place. An action can have several keys, mouse buttons and gamepad buttons, see [Keys and gamepads](input.html).

## Change settings while the game runs

For a menu in your game. The names are in the tables below.

```hook
fn start(self, me) then
  change_setting("volume_music", 0.5)
  change_setting("sun_shadows", false)
  print(setting("volume_music"))
end
```

This counts until the game ends. Keep the value with `save_number` and set it again in `start`, if the player should find it next time.

{{tables}}
