# Changes

## Speed

1. Objects outside the picture are not drawn
2. Objects outside the reach of the sun's shadow are skipped there
3. Meshes and materials are looked up once, not in every picture
4. Still objects are kept on the graphics card
5. Only components that need it run in every frame
6. Only things with parents and wheels are followed
7. Colliders of still objects are worked out once
8. Bodies find their neighbours by sorting, not by trying every pair
9. Rays use a grid: about 40 times faster among 1000 colliders
10. `find` remembers names
11. Slow computers skip physics steps rather than freezing
12. The editor writes the scene as text only where it changed
13. `bench.sh` measures 40 things in about 15 seconds

## Picture

14. Models with textures: `.mesh`
15. Textures from `.webp` and `.png`
16. A picture file as the material of any object
17. Normal maps
18. Maps for roughness, metal and glow
19. Animated models with blended movements
20. Spot lights cast shadows
21. Dust in the beam of a spot light
22. Spot lights with a soft edge and a bright middle
23. Seven materials: brick, concrete, rust, tiles, marble, water, glass
24. See-through glass and water
25. Effects: dark corners, grain, colour fringe, tearing, contrast, colour, tint
26. Fades, also from scene to scene

## Sound

27. Sounds with a place in the world
28. Loops, pitch and volume while playing
29. Walls make sounds duller
30. Echo of rooms

## Scripts

31. `find_path`: the way around walls
32. `far_place`: a free spot that can be reached
33. `can_see`
34. `looking_at`
35. `make_noise`: others hear it
36. `animate`
37. A bag: `give`, `take`, `has`
38. `after`: a signal later
39. `towards` and `turn_towards`
40. `say`: words at the bottom
41. `show_picture` and `show_shade`
42. `save_text` and `load_text`

## Components

43. Flashlight
44. Sound Source
45. Camera Effects
46. Animation Player
47. Stalker
48. Item
49. Lock
50. Note
51. Pause Menu
52. Music
53. Room Echo
54. Message Zone
55. Timer
56. Random Place
57. Counter
58. Light Switch
59. First Person: duck, stamina and loud steps

## Editor

60. Select several objects, and move, copy or delete them together
61. Select everything
62. Repeat an object in a row
63. Search everything with Ctrl+K
64. Autosave every 30 seconds, and Restore Autosave
65. Seven ready skies
66. Work light for dark scenes
67. Hide objects, or show only the selected ones
68. Views from the front, the side and above with one key
69. How much is drawn, in the scene
70. F3 in the game: what takes how much time
71. Build Game: a folder that runs without the editor
72. A Textures folder with previews
73. 20 more entries in Commands

## Blender

74. Import `.blend`, `.glb`, `.gltf`, `.fbx`, `.stl` and `.ply` by dropping them
75. An add-on for Blender that exports to Arcade
76. The same from the command line

## Templates and tests

77. Dead Circuit, a horror game with 40 models and two monsters
78. A robot plays Dead Circuit to the end in every test
79. All new commands are tried in a level of their own

## Settings and files

80. Settings: 176 of them, for the editor and for each project, with search
81. Themes, accent color, larger letters and buttons
82. Every shortcut can be changed
83. Names for keys, so that scripts ask for "jump"
84. Scripts read and change settings, for a menu in the game
85. Quality from Lowest to Best with one choice
86. Double-click a prefab to open it alone, and all copies follow
87. Viewer for models, movements and textures
88. Click a sound, texture, model, prefab, script or scene for its settings in the Inspector
89. Sounds can be cut, faded, tuned and varied without changing the file

## Right clicks, speed and 471 settings

90. Right-click in the Project panel: create prefabs, scripts and scenes, import, rename, duplicate, show in files
91. New prefabs from nothing, a shape, a light, a model or the selection
92. A short right click in the Scene view opens a menu
93. Messages in the picture say what happened
94. Arc itself runs loops and calls about 1.7 times as fast. The copy in `arc` is changed for this, under the same license, GPL-3
95. Falling crates and scenes with many objects take about half as long
96. Settings: 471 instead of 176
97. 41 new filters and color settings, and 13 finished looks
98. Clouds, stars, snow, moss, wetness, fog on the ground and cartoon light
99. Pages for the player, the difficulty and what the screen shows
100. 40 more commands that can get a shortcut
101. A test turns every setting that can be seen and compares the pictures
102. A half finished script is left out and named, instead of stopping the whole game

## Found by random clicks and strict checks

103. Deleting the top object of a prefab could crash the editor
104. The tests run in a fresh copy from GitHub, also in a folder with spaces in its name
105. Arc reads numbers at odd addresses correctly on every processor
106. The Weeper has a figure that may be passed on freely
107. One press uses only the thing you look at. Pulling the lever in Dead Circuit opened a letter as well
108. Arc: lists and blocks with exactly 64 entries lost their first one
