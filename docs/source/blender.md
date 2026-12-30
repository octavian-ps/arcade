Use your own 3D models, with textures and movements. Arcade reads them through [Blender](https://www.blender.org), which is free.

## Drop a file onto the window

Drop a `.blend`, `.glb`, `.gltf`, `.fbx`, `.stl` or `.ply` file onto the editor. Blender opens in the background, works for a few seconds, and the model appears under **Models** in the Project panel. Drag it from there into the scene. It arrives in its real size.

Blender must be installed for this. `.obj` and `.mesh` files work without it.

## Export from Blender

1. In Arcade, choose **Assets** and **Blender Add-on**. A folder opens.
2. In Blender, choose **Edit**, **Preferences**, **Add-ons**, **Install from Disk**, and pick `arcade_export.py` from that folder.
3. Select your objects, then choose **File**, **Export**, **Arcade Model**. Save into the folder of your project.

The selected objects become one model. A second export over the same file replaces it.

## What is kept

| In Blender | In Arcade |
| Materials with pictures | kept, each with its own pictures up to 4096 pixels |
| Bumps from a normal map | a picture that ends with `_n.webp` |
| Roughness, metal, glow | a picture that ends with `_k.webp`, or plain numbers |
| Procedural materials | baked into a picture, together with their dark corners |
| Holes in a picture | cut out, for hair and leaves |
| Bones | kept, see [Figures with bones](figures.html) |
| Modifiers | applied |
| Actions of an armature | movements with the same name |

Glass and see-through materials are not kept. Use the material **Glass** in Arcade for that.

## Movements

Give an armature one action for each movement, for example `stand`, `walk` and `run`. In Arcade the model gets the component Animation Player. Scripts change the movement:

```hook
  fn update(self, me, dt) then
    if key("w") then
      animate(me, "walk", 1)
    else
      animate(me, "stand", 1)
    end
  end
```

The change from one to the next is blended. A figure with feet walks forward in Arcade, whichever way it looks in Blender. Movements can be long: only the bones are stored.

## Without a window

```sh
blender -b chair.blend -P tools/arcade_export.py -- models
blender -b -P tools/arcade_export.py -- chair.glb models 1024
```

The number at the end is the size of baked pictures. 39 models of Dead Circuit are made this way, by the Python files in `tools/dead_circuit`.
