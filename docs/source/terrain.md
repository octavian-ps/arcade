Hills, grass, trees and stones, painted with the mouse.

![A terrain with trees, and its tools in the Inspector](terrain.webp)

## In one minute

1. Press the **+** in the Hierarchy and choose **Terrain**.
2. In the Inspector, press **Hills** under Ready Landscapes. Press again for another one.
3. Add a **First Person Player** and press Play. The ground is solid, and so are the trunks and stones.

The template [Crystal Hills](templates.html#crystal-hills) is made this way.

## The brushes

Choose a brush and draw in the Scene with the left mouse button. **Shift** does the opposite. **Ctrl** and the mouse wheel change the size. Press the brush again to put it away, then the mouse selects objects as usual.

| Brush | What it does |
| Raise, Lower | pulls the ground up or presses it down |
| Smooth | takes the edges off |
| Flatten | makes everything as high as the place where you began. Good for houses and roads |
| Paint | four colours of ground, and you can change every colour |
| Grass | grass and flowers, as thick as you like |
| Plants | trees, bushes and stones. Choose several to mix them |
| Erase | takes plants and grass away |

## Size and detail

- **Scale** of the object is the size in metres. Y is the largest height difference.
- **Squares** says how fine the ground is. 256 x 256 shows small paths, but costs more.
- **Rock on Slopes** shows rock by itself where it is steep.
- **Leaves** tints everything that grows. Orange makes autumn.
- **Add Water** puts a lake a little below the flat ground.

## For scripts

`ground_height(x, z)` gives the height of the ground at a place:

```hook
  fn start(self, me) then
    me.y = ground_height(me.x, me.z) + 1.0
  end
```

The component **Terrain Collider** makes the ground solid. `ray` and `find_path` know the hills and trees too.

## If it gets slow

Lower **Grass Distance** in Project Settings, page Graphics, or switch **Grass** off there. Then use fewer Squares.

A terrain is a file in the folder `models` that ends with `.land`. Two objects with the same file are the same landscape, so duplicate the file if you want to change only one.
