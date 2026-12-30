Rooms, walls with doors, stairs and arches, built in the Scene with the mouse. No Blender needed.

## In one minute

1. Choose **GameObject > Build a Level...** and then **Room** under **Draw with the Mouse**.
2. Drag a rectangle on the floor, let go, move the mouse up and click. The numbers show the size in metres.
3. In the Inspector press **Cut a Door**, point at a wall and click.
4. Add a **First Person Player** and press Play. The walls are solid, and the door is open.

Everything keeps to the snapping size at the top of the Scene. **Esc** stops drawing.

## Start shapes

Box, Room, Room without Roof, Wall, Wall with Door, Wall with Window, Arch, Stairs, Prism, Cylinder, Pipe and Plane. You can draw them all. A single click on the floor makes one in its usual size.

## Points, edges and faces

Choose the object and then what the mouse takes. **Shift** adds to the choice. The usual arrows move what you chose.

| Key | What it does |
| 4, 5, 6 | points, edges, faces. **Esc** goes back to the whole object |
| Ctrl+A | chooses all |
| U | Extrude: pulls the face out and builds walls around it. Shift and an arrow do the same with the mouse |
| I | Inset: a smaller face inside the face |
| T | Subdivide: makes four faces out of one |
| Y | Flip: the face looks to the other side |
| Delete | takes faces away |
| B | Bevel: cuts the edge off |
| K | Cut Around: a new line of edges around the whole shape |
| J | Fill Opening: closes a hole |
| M | Merge Points: makes one point out of several |

**Distance** in the Inspector says how far Extrude, Inset and Bevel go.

## Doors, windows and other holes

**Cut a Door** and **Cut a Window** cut through the wall under the mouse. Set the size first. Shift cuts several.

For any other hole, put a box into the wall, choose the wall, then the box with Shift, and press **Cut Out the Second Object**.

## Materials

With nothing chosen, the material counts for the whole object. Choose faces first, and only these get the material, colour or picture. Pictures keep their size in metres, however long the wall is: **Picture Size** changes it.

## Good to know

- A shape is a file that ends with `.shape`. Two objects with the same file have the same shape. **Make an Own Copy** separates them.
- The **Mesh Collider** follows the shape exactly. Baked light and the NavMesh know it too.
- **Mirror** turns the shape around. With **Keep Both** the mirrored half grows beside the old one.
- A single face cannot be glass. Make the pane an object of its own.
