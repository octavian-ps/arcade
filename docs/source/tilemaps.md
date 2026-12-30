Levels painted from small square pictures: standing for 2D games, or lying as a floor.

## In one minute

1. Choose **GameObject > Build a Level... > Tilemap, Standing (2D)**.
2. Choose **Grass** in the Inspector and paint in the Scene. The edges choose themselves.
3. Put a player with the component **Side Scroller** in front of it and press Play. Solid tiles carry it.

The first map puts the picture `ready_tiles` into your project. It has ground, walls, water, coins and floors, and you may paint over it.

## The brushes

| Key | Brush |
| B | Paint |
| D | Erase. **Shift** does the same with every brush |
| U | Area: a rectangle |
| G | Fill: everything of one kind that hangs together |
| I | Pick: takes the tile under the mouse |
| Esc | puts the brush away |

Shift and a click choose several tiles in the palette. They are mixed by chance, which is good for flowers in a meadow.

## More tiles

- Under **More Tiles**, click a place of the picture. It becomes a new tile.
- **Add a Plain Color** needs no picture. Good for a first try.
- **Add a Prefab** puts an object on the tile instead, like an enemy or a tree. It becomes a child of the map.
- For your own picture, choose it under **Map** and set **Tile Pixels**. **Gap** is the space between the tiles.

Under **Chosen Tile** you give it a name and say if it is **Solid**. **Pictures** makes it move: 4 shows this tile and the 3 to the right of it, one after the other.

## Edges that choose themselves

**Auto Edges** needs 4 x 4 tiles in the picture. Every place stands for the neighbours that are the same tile. Count 1 for above, 2 for right, 4 for below and 8 for left. The sum is the place, from 0 in the upper left corner to 15 in the lower right one:

| 1st column | 2nd column | 3rd column | 4th column |
| 0: alone | 1: above | 2: right | 3: above, right |
| 4: below | 5: above, below | 6: right, below | 7: all but left |
| 8: left | 9: above, left | 10: left, right | 11: all but below |
| 12: below, left | 13: all but right | 14: all but above | 15: all around |

## Solid tiles

The component **Tile Collider** makes solid tiles hard. Neighbours become one large box, so nothing gets stuck between them.

- On a standing map, **Deep** says how thick the tiles are. The player must be inside that.
- On a lying map, **High** says how high the walls are. With **Ground**, every painted tile carries what stands on it.

The NavMesh knows all of this. Bake it again when you have changed the map.

## Several layers

Use one map per layer. Put the background a little behind, like Z = -2, and take its Tile Collider away.

## For scripts

Columns count from the left, rows from below. Both begin with 0.

```part
  fn update(self, me, dt) then
    var place = tile_of_place("Tilemap", me.x, me.y, me.z)
    if place != null then
      if tile_at("Tilemap", place[0], place[1]) == "Coin" then
        set_tile("Tilemap", place[0], place[1], "")
        sound("coin")
      end
    end
  end
```

`set_tile` changes the picture and the collider. The file stays as it is: the next time the scene opens, the map is whole again.

## Good to know

A map is a file that ends with `.tiles`, with up to 512 x 512 tiles. Two objects with the same file show the same map.
