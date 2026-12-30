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

## Animation

109. A panel Animation with a timeline: record in the scene, move keys, copy, paste, undo
110. Clips move, turn, scale, colour and switch objects and their children, and change the values of components
111. Nine ways from key to key, and free curves with handles
112. A clip only says how far something is from where it was built, so it fits every copy and never changes the scene
113. Signals inside a clip
114. 16 ready moves, from a door to a heartbeat
115. A panel Animator: states, arrows, conditions and blending. It measures speed and ground by itself
116. States can play the movements of Blender models too
117. The way of an animated object is drawn in the scene
118. Three components: Animation, Animator and Cutscene
119. Scripts: `play_clip`, `play_back`, `stop_clip`, `clip_done`, `set_anim`, `anim_state` and `glide`
120. A template, Motion Workshop

## Lighting

121. Volumetric light: rays of the sun and beams of lamps in the haze, with swirls, height and colour
122. Baked light that bounces and takes on the colour of walls, saved with the project. Realtime as a choice
123. Shadows for many lamps at once, soft with distance, and up to 4 cascades for the sun
124. Up to 32 lamps at once instead of 8
125. Area lights, patterns such as blinds and water, and warm or cold light in Kelvin
126. Reflection probes, dark corners and true highlights
127. A panel Lighting with five moods, baking with progress, and a view of the probes
128. Four components: Light Settings, Reflection Probe, Light Volume and Bake Options
129. A template, Light Studio
130. Games look the same as before until you switch the new light on
131. A template, Light Show: nine scenes to look at, Space goes on to the next

## Terrain, particles and UI

132. Terrains: raise, lower, smooth and flatten hills with a brush, and paint four kinds of ground
133. Grass, flowers, trees, bushes and stones to paint on, moving in the wind. Trunks and stones are solid
134. Ready landscapes: Hills, Mountains, Island, Dunes and Flat
135. A panel Particles: layers, curves, a bar of colours, and a picture that plays while you change it
136. 12 ready effects: fire, smoke, explosion, magic, rain, snow, sparks, fountain, fireflies, leaves, portal and dust
137. Particles bounce off objects and terrains, stay there or vanish, and fade softly where they touch something
138. A panel UI: menus, health bars and inventories with the mouse, snapping, and other window shapes
139. 7 ready screens: main menu, pause, health and score, inventory, dialog, settings and game over
140. Screens show values of components, items and settings, and sliders change them
141. Three components: Terrain Collider, Particle Effect and UI Screen
142. Scripts: `ground_height`, `play_effect`, `stop_effect`, `show_screen`, `hide_screen`, `screen_open`, `ui_set`, `ui_get` and `ui_pressed`
143. A template, Crystal Hills

## Errors and the manual

144. When a script breaks, the Console says why: which value was wrong, which line set it, how to fix it, on which object, and all values of that moment
145. It suggests names that are nearly the same, for objects, values, commands, scenes and prefabs, and knows what other engines call them
146. Mistakes in writing are explained while saving: a missing `end` with the block that is still open, a missing `then`, brackets, quotes, `+=` and `%`
147. A warning for `if x = 5`, and for words + a number
148. The message stands behind the red line in the script, and **More Help** opens the right place in the manual
149. The manual has a search over everything, with the code in the results: press `/`
150. Dark mode for the manual
151. 83 how-tos with code to copy, each one run in the engine by a test
152. New pages: How do I ...?, Your first player in code, and When something goes wrong
153. Fixed: copying an object in `start` could stop the game when the object had not started yet

## Visual Scripting and files

154. Visual Scripting: scripts made of 213 blocks and lines, in a panel of their own. The files end with `.visual`
155. The engine turns blocks into Arc before the game starts, so they are as fast as code
156. Loops, functions with inputs, lists, signals, and Wait inside of loops without stopping the game
157. A search for blocks in your own words, which knows what fits to the line you are drawing
158. Every value of every component has a block to read it and one to change it
159. Your own blocks, written in Arc: every function in a file is one
160. Formulas in every field, and `{points}` in every text
161. 14 ready visual scripts, from a sliding door to a boss
162. Errors lead to the block that caused them, while building and while playing
163. Show as Arc Code, and Make an Arc Script of It
164. Blocks can be copied between scripts and projects, and from the manual
165. The Project panel is a file manager: your own folders inside each other, moving with the mouse, several files at once, search, trash
166. No more prescribed folders. Files are found by their names, wherever they are. Old projects work as before
167. Files that others use can be renamed: scenes and visual scripts follow
168. A template, Block Quest: a small adventure without a line of code
169. The manual has a chapter Visual Scripting, 68 solutions made of blocks to copy, and a list of all blocks. Each one is run by a test
170. New commands for scripts, such as `shared`, `nearest`, `walk_towards`, `spawn_ahead`, `shuffled` and `sorted`
171. Fixed: the explanation of an error could itself break at an empty list
172. Fixed: Change Shared Value stopped a game that was played inside the editor

## One file and a tidy window

173. Build Game makes one `.arc` file out of a whole project: scripts, blocks, scenes, pictures, sounds and the engine. It needs only Arc, also the original one, and starts in a third of a second
174. Such a game keeps what the player saves in a folder of its own, also when a newer version is played
175. Build Game with Arc makes the folder from before, for players without Arc
176. The editor begins with seven panels instead of thirteen. The others are behind a + beside the tabs, and have a cross to close them. An old layout is tidied once, its sizes stay
177. One row at the top instead of two
178. The switches above the scene are in one menu, View
179. Long components show their first values and the changed ones, the rest is behind "more"
180. The dark theme has clear steps instead of one grey: lists lie low, cards and buttons stand out
181. Lights, cameras, physics, scripts and sounds have a colour of their own, the same one everywhere
182. Large groups in the Hierarchy begin closed, and open when something in them is chosen
183. Block Quest is sorted into groups

## Damaged files and wrong values stop nothing

184. A scene or prefab with a broken line loads without it and says so
185. A thing that is its own parent or grandparent no longer freezes the game: the link is cut with a note
186. Scene files with line ends from Windows load
187. Broken numbers in a scene (nan, inf, far too large) count as 0
188. A component value that is no number counts as 0 instead of ending the game
189. A damaged or cut off `.mesh` file shows as nothing with a note. Before, it could close the editor without a word
190. A damaged `.land` file shows as a flat terrain
191. A `.wav` file that cannot be played stays silent with one note
192. Music and Sound Source without their file say so once and the game goes on
193. Car, Space Ship and the four joints without a Physics Body say so and stand still
194. A huge object with a Physics Body, such as a Ground Collider on a body, no longer freezes the game
195. 0 seconds or 0 speed in Door, Mover, Color Cycle, Day Night, Health and Wanderer no longer divide by zero
196. Breakable takes any number of pieces, also 2.5
197. An empty key field means "no key"
198. After `load_scene` the scripts of the old scene no longer run one more time
199. The models and pictures of a scene are read when it loads, so the game does not stand still when something first comes into view
200. Applying a prefab forgets selected copies that were built again
201. `check.sh` tries damaged scenes and models

## Twelve systems

202. NavMesh: the Navigation panel bakes the ground one can walk on, also stairs, ramps and upper floors. NavMesh Agent, Obstacle, Link and Area; Stalker and Click To Move use it too
203. Post Processing Volume: focus, motion blur, bloom, vignette, grain and colours, everywhere or only in one place, with 8 ready looks
204. Shader Graph: your own materials out of 70 blocks with a live picture, and 12 ready ones such as Water, Lava and Hologram. Every object can have its own values, `set_material` changes them
205. Gamepads work in every ready player. An action can have several keys and buttons, set by pressing them. Key Menu lets the player choose other keys
206. Virtual cameras that follow, orbit, ride on rails and fly softly into each other, camera zones and shaking from a place
207. Audio Mixer: groups with fader, pitch, mute, solo, muffled, echo and ducking, snapshots, and Reverb Zones for rooms
208. Building levels: draw rooms, walls, stairs and arches in the Scene, change points, edges and faces, cut doors and windows, give every face its own material
209. Tilemaps, standing for 2D games or lying as floors, with brushes, automatic edges, moving tiles, a ready palette and the Tile Collider
210. Ragdoll for models, for figures made of objects and for single shapes, and Character Joint with limits for swing and twist
211. LOD Group and the setting Simpler From Afar draw far models with fewer triangles, which Arcade makes itself. Skip Hidden Things leaves out what is behind walls
212. Decals: cracks, stains, signs or your own pictures on any solid surface, `stamp_decal` for scripts, and bullet holes for the Gun
213. Profiler: curves of time, memory, objects and sounds, and which components cost the most

## Fixed on the way

214. Rope Joints hold again. The wrecking balls of the Playground hang on their ropes
215. Renaming a picture in the Project panel no longer closes the editor
216. With Wait for the Screen off, the game no longer runs far ahead of the graphics card. Without a screen, that made the NVIDIA driver crash
217. `bench.sh` works again
218. `check.sh` tests all of this, alone and together in one scene

## Fixed in 1.7.1

219. A game whose own script uses `stamp_decal` is no longer completely black. `check.sh` watches it now
220. The Profiler test in `check.sh` no longer fails on a busy computer

## For big games: figures and pictures

221. Models have real bones. A movement stores bones instead of whole figures, so files are far smaller, and importing a detailed figure takes 2 seconds instead of 16
222. A model keeps its own texture layout and may have several materials, with pictures up to 4096, holes for hair and leaves, and two-sided cloth
223. Components for figures: Attach to Bone, Look with Head, Feet on Ground, Reach and Movement Layer. The Animator mixes walking, running and strafing, movements can send signals and carry the figure along
224. The setting Graphics: Modern, for new projects. Light is no longer cut off at white, water and wet floors reflect what is around them, soft bloom, eyes that adapt, contact shadows, depth in bricks, skin, cloth and car paint, and a sky with sunset and clouds. Old projects stay as they were until you switch
225. A template, Lantern Vale: a small 3D adventure with a village at dusk, own figures, talks, quests, a shop, fights and a boss

## For big games: worlds

226. Things that look alike are drawn together: 20000 still objects take 6 ms instead of 28, 5000 moving ones 4 instead of 10
227. Terrains up to 1024 squares, with less detail far away, and trees by the hundred thousand
228. World Area: parts of a world that load and unload while one walks, and remember what was changed
229. Making and removing hundreds of objects no longer stops the game for a moment
230. Every object has the switch Casts Shadow
231. New terrains are drawn at their true height. Older ones were drawn a little too low and stay that way until you press Draw at True Height

## For big games: 2D

232. A flat camera, a 2D button in the Scene view, sprites with layers, and a picture dropped into the scene becomes one
233. A panel Sprites cuts sheets and makes movements out of them
234. 2D Platformer with jumps in the air and off walls, dash and moving platforms, a top-down player, a 2D Camera, one-way platforms and the outline of a picture as a collider
235. 2D light with soft shadows, dark areas, water, trails and backgrounds with depth
236. A template, Moss Hollow: a complete 2D game with a boss

## For big games: systems

237. Saved games with name, time and picture, Save Points, autosave and a ready page to choose one. A damaged file never costs the one before
238. A panel Tables, a small spreadsheet for items, weapons, enemies and everything else
239. Bag with stacks, weight and equipment, chests, shops, crafting and loot, with mouse and keys
240. A panel Talk for conversations with choices, conditions, pictures and voices
241. Quests with stages, rewards, a journal and marks on the screen
242. Mind: enemies and people that see, hear, remember, search, take cover, flee and call their friends. Levels, armor, burning and freezing, and abilities with a waiting time
243. A game in several languages, changed while playing

## Speed on fine screens

244. Three settings for heavy scenes on screens with many pixels: Most Lines draws the scene coarser and enlarges it while words stay sharp, Distance First draws nothing twice that is hidden, and Far Shadows in Turn renews distant shadows less often
245. A NavMesh can be limited to one area of a large scene
