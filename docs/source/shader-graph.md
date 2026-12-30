Your own materials: water, lava, holograms, snow on every roof. You put blocks together and see the result at once.

find: shader graph material own look glow transparent water lava hologram dissolve toon brick rust wind waves fresnel noise voronoi

![The Shader panel with the material Lava](shader-graph.webp)

## In one minute

1. Press the **+** beside the tabs in the middle, open **Shader** and click a ready material, for example Lava. Give it a name.
2. Your project now has the file `Lava.mat`. Drag it from the Project panel onto an object in the Scene.
3. Change something in the panel. The ball at the top left shows it at once. Everything in the scene that wears the material follows as soon as you open the Scene again.

Ready ones: Brick, Dissolve, Force Field, Hologram, Lava, Leaves, Moving Picture, Plain, Rust, Snow on Top, Toon and Water. An object can also choose its material in the Inspector, at **Mesh Renderer**, **Material**.

## Blocks and lines

It works like [Visual Scripting](visual-scripting.html), but nothing happens one after the other. Values flow from left to right, into the blue block **Material**.

- Right-click the empty page, or press Space: a window with all blocks. Type what you need.
- Drag from a dot to another dot to connect them. Drag into the empty page, and the window shows what fits there.
- A field without a line has a value of its own. Click it to change it.
- Delete, Ctrl+C, Ctrl+V, Ctrl+D and Ctrl+Z work as everywhere. **Arrange** tidies up.

Green dots are numbers, yellow ones colours, purple ones three numbers together. You can mix them: a number in a colour is a grey, a colour in a number is its brightness.

## The block Material

| Input | What it does |
| Color, Roughness, Metal | the surface. Roughness 0 is a mirror, 1 is chalk |
| Glow, Glow Power | light of its own. Baked and realtime light carry it on to the walls |
| Bump, Bump Power | a number that says how high each spot is. No real corners, but it looks like it |
| Normal | for the block Normal Map |
| Opacity, Where Thin | **cut out** makes holes below 0.5, their shadow has them too. **see-through** makes it half clear, without a shadow |
| Move | shifts the corners of the mesh, in metres. The shadow moves along |
| Light | **not lit** shows the colour as it is, for signs, screens and cartoons |

**Move** can only shift corners that are there, and a cube has just eight. For waves use the shape **Fine Plane** from the menu GameObject.

## Properties

The blocks **Number Property**, **Color Property** and **Picture Property** have a name. They appear in the Inspector of every object with this material, and each object can have its own values. That costs almost nothing: there is still only one material.

A script changes them as well, even in every picture:

```hook
  var gone = 0.0

  fn update(self, me, dt) then
    self.gone = self.gone + dt * 0.5
    set_material(me, "amount", self.gone)     # the property "amount" of the material Dissolve
    if self.gone > 1 then
      remove(me)
    end
  end
```

A colour is a list, `set_material(me, "edge", [1, 0.4, 0])`. `material_value(me, "amount")` tells what it is now.

## Your first own one: snow that falls on everything

1. **New Material...**, name it `Frost`.
2. Add **Object Color**, **Faces a Direction** and **Mix**. Faces a Direction is 1 where the surface looks up.
3. Connect Object Color with A of Mix, write `1, 1, 1` into B, and connect Faces a Direction with Amount.
4. Connect Mix with **Color** of Material. Done.

For a rough edge add **Clouds** and **Multiply** in front of Amount.

## All blocks

| Group | Blocks |
| Values | Number Property, Color Property, Number, Color, X Y Z, Object Color, Random per Object |
| Place and View | World Position, Object Position, UV, Normal, Faces a Direction, View Direction, Rim, Distance to Camera, Object, Sunlight |
| Time | Time, Move the Pattern, Flicker, Waves, Wind |
| Pictures | Picture, Picture Property, Picture from All Sides, Normal Map |
| Patterns | Noise, Clouds, Cells, Checker, Stripes, Grid Lines, Dots, Bricks, Rings, Gradient |
| Change the Place | Tiling and Offset, Turn, Twirl, Bend, Large Pixels |
| Calculate | Add, Subtract, Multiply, Divide, Power, Smaller, Larger, Clamp, Mix, Soft Step, Hard Step, If Larger, Without Sign, Sine, After the Point, Round Down, Steps, Remap, One Minus, Split, Combine, Dot Product, Length, Length 1, Own Formula |
| Colors | Brightness and Contrast, Saturation, Turn the Hue |

Click a block to read what it does. **Place** says where a pattern lies: **object** moves along with the object, **world** runs on from one object to the next, **uv** is the place on the picture. **Own Formula** takes a line of GLSL, for those who know it.

## When something goes wrong

A mistake is written at the bottom of the panel in red. Click it to see the block. Until it is right, objects with this material look plain, and the game goes on.

## Speed

- A project without such materials runs exactly as before.
- A game prepares all its materials once when it starts. The first time this takes a second or two, afterwards the graphics card remembers them.
- Clouds with much detail and Cells cost the most. See-through materials cost more than solid ones.
- One material can use 4 different pictures, and one project 70 materials.
