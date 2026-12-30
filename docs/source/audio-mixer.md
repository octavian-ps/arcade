Every sound belongs to a group. In the Mixer you make a whole group louder, quieter, muffled or full of echo.

## The panel

Open **Mixer** at the bottom, or with the menu **Window**. Every group is one strip:

- The **fader** sets the volume in decibels. 0 changes nothing, -6 is about half, all the way down is silent.
- The **bar** next to it shows how loud the group is right now, while the game runs.
- **M** is mute. **S** is solo: you hear only this group. Solo is only for listening and is not saved.

There are five groups at the beginning: Music, Effects, Voices and Ambience, and Master, which holds all of them. **New Group** makes your own. Click on a strip and its values appear on the side:

| Value | What it does |
| Name | what components and scripts call it. The five from the beginning keep theirs |
| Belongs To | the group above it. What you do to that one also counts for this one |
| Pitch | 0.5 is deep and slow, 2 high and fast |
| Muffled | takes the high tones away, like a sound behind a wall |
| Echo | how much of the echo of the room these sounds get |
| Quieter While | ducking: the group makes way while the chosen group is heard. By how much and how fast stands below it |

The changes are saved at once in the file `mixer.txt` of your project. You can also try them while the game runs. Undo does not know them.

## Which group a sound belongs to

Sound Source, Play Sound, Music, Footsteps and other components with a sound have the value **Group**. Every sound file has one too: click on it in the Project panel. **auto** puts music into Music and everything else into Effects.

The volumes of music and sounds in the [Project Settings](settings.html) keep working. They count on top.

## Example: quiet music while somebody speaks

1. Put the sound of the voice into the group Voices.
2. Click on **Music** in the Mixer.
3. Choose **Voices** at Quieter While.

The music goes down by itself when the voice begins, and comes back after it.

## Snapshots

A snapshot remembers other values for the groups, for example for a pause or for diving. **Paused** and **Underwater** are already there. Choose one at the top of the panel and move the faders: what you change now belongs only to this snapshot. Choose **Normal** to get back.

There are three ways to switch in the game:

- The component **Mixer Switch** blends to a snapshot when it is touched or gets the signal `on`.
- A **Reverb Zone** and the **Pause Menu** have the value **Snapshot**.
- A script calls `mixer_snapshot("Underwater", 1)`.

## Reverb zones

Put the component **Reverb Zone** on an empty object and set its size to the size of the room. Choose the room: Bathroom, Living Room, Corridor, Hall, Church, Cave, Tunnel, Forest, Street, Underwater, or Own with your own values. **Edge** is how many metres it takes to fade away outside of it.

What counts is where the ears are, so where the camera or the listener is. Between two zones the echo blends. Without a zone everything stays as it is: the component Room Echo, **Echo Everywhere** in the Project Settings, and `echo()`.

## From a script

| Command | What it does |
| `mixer_volume("Music", 0.5, 2)` | half as loud as in the Mixer, within 2 seconds |
| `mixer_mute("Effects", 1)` | silent, and 0 brings it back |
| `mixer_snapshot("Underwater", 1)` | blends within 1 second. `"Normal"` goes back |
| `sound_in("Voices", "hello.wav")` | plays a sound in this group |
| `voice_group(v, "Ambience")` | moves a voice of `loop_at` or `sound_at` to a group |

```
class PartDive
  fn update(self, me, dt) then
    if me.y < 0 then
      mixer_snapshot("Underwater", 0.5)
    else
      mixer_snapshot("Normal", 0.5)
    end
  end
end
```

## Good to know

- There can be up to 30 groups.
- `sound("bark.wav")` uses one player for every file. When it starts again in another group, the first one moves along. Sounds in a place have their own.
