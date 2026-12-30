#!/bin/sh
# Tests everything without a window or sound, on throwaway copies.
cd "$(dirname "$0")" || exit 1
. ./.common.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export ENGINE_ROOT="$PWD" SDL_VIDEODRIVER=offscreen ALSOFT_DRIVERS=null
cp -r templates/spark-hunt "$tmp/a"; cp -r templates/spark-hunt "$tmp/b"; mkdir "$tmp/home"
export XDG_CONFIG_HOME="$tmp/cfg"      # never the settings of whoever runs this
# an add-on repository, as it would be on GitHub
cp -r addons/weather "$tmp/weather"
( cd "$tmp/weather" && git init -q && git add -A && git -c user.name=check -c user.email=check@example.com commit -qm check )
TEST_REPO="$tmp/weather" ENGINE_PROJECT="$tmp/a" timeout 100 arc/arc -n core/check.arc > "$tmp/1 engine" 2>&1 &
cp -r templates/spark-hunt "$tmp/s"
XDG_CONFIG_HOME="$tmp/cfg2" ENGINE_PROJECT="$tmp/s" timeout 60 arc/arc -n core/check_settings.arc > "$tmp/1 settings" 2>&1 &
cp -r templates/spark-hunt "$tmp/l"
XDG_CONFIG_HOME="$tmp/cfg3" ENGINE_PROJECT="$tmp/l" timeout 60 arc/arc -n core/check_looks.arc > "$tmp/1 looks" 2>&1 &
HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" HUB_NO_OPEN=1 timeout 60 arc/arc -n core/check_hub.arc > "$tmp/2 hub" 2>&1 &
( cp core/check_bot.arc "$tmp/b/scripts/checkbot.arc"
  printf 'thing\tBot\tcamera\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\tcheckbot\n' >> "$tmp/b/main.scene"
  TEST_FRAMES=99999 timeout 100 ./play.sh "$tmp/b" ) > "$tmp/3 game" 2>&1 &
# commands for scripts, tried out in a small level of their own
( cp -r templates/empty "$tmp/c"; mkdir -p "$tmp/c/scripts"; cp core/check_game.arc "$tmp/c/scripts/checkgame.arc"; cp core/check_game.scene "$tmp/c/main.scene"
  mkdir -p "$tmp/c/models" "$tmp/c/sounds"; cp templates/dead-circuit/models/lineman* "$tmp/c/models/"; cp templates/dead-circuit/sounds/ding.wav "$tmp/c/sounds/"
  printf 'game_speed\t1.0\nactions\tleap=space\nphysics_rate\t120\n' > "$tmp/c/project.txt"
  TEST_FRAMES=900 TEST_SHOT="$tmp/c.ppm" timeout 60 ./play.sh "$tmp/c" ) > "$tmp/3 commands" 2>&1 &
# scripts that are broken on purpose: does the explanation fit?
cp -r templates/empty "$tmp/e"
XDG_CONFIG_HOME="$tmp/cfg7" ENGINE_PROJECT="$tmp/e" timeout 90 arc/arc -n core/check_errors.arc > "$tmp/1 errors" 2>&1 &
cp -r templates/empty "$tmp/i"
XDG_CONFIG_HOME="$tmp/cfg5" ENGINE_PROJECT="$tmp/i" timeout 60 arc/arc -n core/check_light.arc > "$tmp/1 light" 2>&1 &
# the Animation and Animator panels, clips in a game, and a walk through the template Motion Workshop
cp -r templates/spark-hunt "$tmp/n"
XDG_CONFIG_HOME="$tmp/cfg4" ENGINE_PROJECT="$tmp/n" timeout 60 arc/arc -n core/check_timeline.arc > "$tmp/1 timeline" 2>&1 &
( cp -r core/check_motion "$tmp/m"
  TEST_FRAMES=460 TEST_SHOT="$tmp/m.ppm" timeout 60 ./play.sh "$tmp/m" ) > "$tmp/3 motion" 2>&1 &
( cp -r templates/motion-workshop "$tmp/w"; mkdir -p "$tmp/w/scripts"; cp core/check_workshop.arc "$tmp/w/scripts/checkworkshop.arc"
  printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckworkshop;1\n' >> "$tmp/w/main.scene"
  TEST_FRAMES=5000 timeout 100 ./play.sh "$tmp/w" ) > "$tmp/3 workshop" 2>&1 &
( cp -r templates/light-show "$tmp/h"; cp core/check_show.arc "$tmp/h/scripts/checkshow.arc"
  for f in "$tmp"/h/*.scene; do printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckshow;1\n' >> "$f"; done
  TEST_FRAMES=5000 timeout 100 ./play.sh "$tmp/h" ) > "$tmp/3 show" 2>&1 &
# the terrain tools, the Particles panel, the UI panel, what they make in a game, and the template Crystal Hills
cp -r templates/spark-hunt "$tmp/o"
XDG_CONFIG_HOME="$tmp/cfg6" ENGINE_PROJECT="$tmp/o" timeout 90 arc/arc -n core/check_worlds.arc > "$tmp/1 worlds" 2>&1 &
( cp -r core/check_play "$tmp/p"
  TEST_FRAMES=420 TEST_SHOT="$tmp/p.ppm" timeout 60 ./play.sh "$tmp/p" ) > "$tmp/3 play" 2>&1 &
( cp -r templates/crystal-hills "$tmp/k"; cp core/check_hills.arc "$tmp/k/scripts/checkhills.arc"
  for f in "$tmp"/k/*.scene; do printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckhills;1\n' >> "$f"; done
  TEST_FRAMES=5000 timeout 100 ./play.sh "$tmp/k" ) > "$tmp/3 hills" 2>&1 &
# Visual Scripting: the panel and the file manager, what blocks do in a game, and a robot that plays the template Block Quest
cp -r core/check_visual "$tmp/v"; mkdir "$tmp/bin" "$tmp/trash"
printf '#!/bin/sh\n# instead of the real trash\nmv -- "$3" "%s/trash/$$"\n' "$tmp" > "$tmp/bin/gio"; chmod +x "$tmp/bin/gio"
PATH="$tmp/bin:$PATH" XDG_CONFIG_HOME="$tmp/cfg8" ENGINE_PROJECT="$tmp/v" timeout 90 arc/arc -n core/check_blocks.arc > "$tmp/1 blocks" 2>&1 &
( cp -r core/check_visual "$tmp/u"
  TEST_FRAMES=300 TEST_SHOT="$tmp/u.ppm" timeout 60 ./play.sh "$tmp/u" ) > "$tmp/3 visual" 2>&1 &
( cp -r templates/block-quest "$tmp/q"; cp core/check_quest.arc "$tmp/q/checkquest.arc"
  printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckquest;1\n' >> "$tmp/q/main.scene"
  TEST_FRAMES=6000 timeout 100 ./play.sh "$tmp/q" ) > "$tmp/3 quest" 2>&1 &
# the same robot in a game built into one .arc file, started from another folder after the project is gone
( cp -r templates/block-quest "$tmp/z"; cp core/check_quest.arc "$tmp/z/checkquest.arc"; mkdir "$tmp/away"
  printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckquest;1\n' >> "$tmp/z/main.scene"
  BUILD_NAME="A Game" tools/export_game.sh "$tmp/z" "$tmp/away/A Game.arc"; rm -r "$tmp/z"; cd "$tmp/away"
  env -u ENGINE_ROOT -u ENGINE_PROJECT XDG_DATA_HOME="$tmp/data" TEST_FRAMES=6000 timeout 100 "$ENGINE_ROOT/arc/arc" -n "A Game.arc" ) > "$tmp/3 one file" 2>&1 &
# the NavMesh: baking it in the editor, and somebody who walks on it
cp -r core/check_nav "$tmp/nav1"; cp -r core/check_nav "$tmp/nav2"
XDG_CONFIG_HOME="$tmp/cfg9" ENGINE_PROJECT="$tmp/nav1" timeout 60 arc/arc -n core/check_nav.arc > "$tmp/1 nav" 2>&1 &
( TEST_FRAMES=2500 TEST_SHOT="$tmp/nav.ppm" timeout 60 ./play.sh "$tmp/nav2" ) > "$tmp/3 nav" 2>&1 &
# simpler models from afar, what is hidden behind walls, and the Profiler panel
cp -r templates/dead-circuit "$tmp/lod1"; cp -r core/check_lod "$tmp/lod2"; cp -r templates/castle-crusher "$tmp/prof"
XDG_CONFIG_HOME="$tmp/cfg-lod" ENGINE_PROJECT="$tmp/lod1" timeout 60 arc/arc -n core/check_lod.arc > "$tmp/1 lod" 2>&1 &
( TEST_FRAMES=300 TEST_SHOT="$tmp/lod.ppm" timeout 60 ./play.sh "$tmp/lod2" ) > "$tmp/3 lod" 2>&1 &
XDG_CONFIG_HOME="$tmp/cfg-prof" ENGINE_PROJECT="$tmp/prof" timeout 60 arc/arc -n core/check_profiler.arc > "$tmp/1 profiler" 2>&1 &
# Post Processing Volumes and Decals
cp -r templates/empty "$tmp/post1"; cp -r core/check_post "$tmp/post2"
XDG_CONFIG_HOME="$tmp/cfg10" ENGINE_PROJECT="$tmp/post1" timeout 60 arc/arc -n core/check_post.arc > "$tmp/1 post" 2>&1 &
( TEST_FRAMES=60 TEST_SHOT="$tmp/post.ppm" timeout 60 ./play.sh "$tmp/post2" ) > "$tmp/3 post" 2>&1 &
cp -r templates/empty "$tmp/ink"; mkdir -p "$tmp/ink/scripts"; printf 'class Ink\n  fn hit(self) then\n    stamp_decal("crack", 0, 0, 0, 0, 1, 0, 1, 0)\n  end\nend\n' > "$tmp/ink/scripts/ink.arc"
( TEST_FRAMES=10 TEST_SHOT="$tmp/ink.ppm" timeout 60 ./play.sh "$tmp/ink" ) > "$tmp/ink.txt" 2>&1 &
# Graphics: modern, in the editor and in a game
cp -r core/check_picture "$tmp/pic1"; cp -r core/check_picture "$tmp/pic2"
XDG_CONFIG_HOME="$tmp/cfg-pic" ENGINE_PROJECT="$tmp/pic1" timeout 60 arc/arc -n core/check_picture.arc > "$tmp/1 picture" 2>&1 &
( TEST_FRAMES=900 TEST_SHOT="$tmp/picture.ppm" timeout 60 ./play.sh "$tmp/pic2" ) > "$tmp/3 picture" 2>&1 &
# gamepads, own keys and smart cameras
cp -r core/check_input "$tmp/in1"; cp -r core/check_input "$tmp/in2"; cp -r core/check_cameras "$tmp/ca1"; cp -r core/check_cameras "$tmp/ca2"
XDG_CONFIG_HOME="$tmp/cfg_in" ENGINE_PROJECT="$tmp/in1" timeout 90 arc/arc -n core/check_input.arc > "$tmp/1 input" 2>&1 &
( TEST_FRAMES=9000 TEST_SHOT="$tmp/input.ppm" timeout 60 ./play.sh "$tmp/in2" ) > "$tmp/3 input" 2>&1 &
XDG_CONFIG_HOME="$tmp/cfg_ca" ENGINE_PROJECT="$tmp/ca1" timeout 60 arc/arc -n core/check_cameras.arc > "$tmp/1 cameras" 2>&1 &
( TEST_FRAMES=4000 TEST_SHOT="$tmp/cameras.ppm" timeout 60 ./play.sh "$tmp/ca2" ) > "$tmp/3 cameras" 2>&1 &
# building levels and tilemaps
cp -r templates/spark-hunt "$tmp/lv"; cp -r templates/spark-hunt "$tmp/ti"; cp -r core/check_tiles "$tmp/tg"
XDG_CONFIG_HOME="$tmp/cfglv" ENGINE_PROJECT="$tmp/lv" timeout 60 arc/arc -n core/check_level.arc > "$tmp/1 level" 2>&1 &
XDG_CONFIG_HOME="$tmp/cfgti" ENGINE_PROJECT="$tmp/ti" timeout 60 arc/arc -n core/check_tiles.arc > "$tmp/1 tiles" 2>&1 &
( TEST_FRAMES=2500 TEST_SHOT="$tmp/tg.ppm" timeout 60 ./play.sh "$tmp/tg" ) > "$tmp/3 tiles" 2>&1 &
# 2D: the flat view, the Sprites panel, and a robot that walks, jumps and falls
cp -r core/check_flat "$tmp/fl1"; cp -r core/check_flat "$tmp/fl2"
XDG_CONFIG_HOME="$tmp/cfg-fl" ENGINE_PROJECT="$tmp/fl1" timeout 60 arc/arc -n core/check_flat.arc > "$tmp/1 flat" 2>&1 &
( TEST_FRAMES=2500 TEST_SHOT="$tmp/fl.ppm" timeout 60 ./play.sh "$tmp/fl2" ) > "$tmp/3 flat" 2>&1 &
# how a fight looks: hits, falling down, blows with a warning of their own
( cp -r core/check_fights "$tmp/fights"; cp -r core/check_figures/models core/check_figures/files.txt "$tmp/fights"
  TEST_FRAMES=3000 TEST_SHOT="$tmp/fights.ppm" timeout 60 ./play.sh "$tmp/fights" ) > "$tmp/3 fights" 2>&1 &
# a robot plays Moss Hollow from the title to the end
( cp -r templates/moss-hollow "$tmp/moss"; cp core/check_moss.arc "$tmp/moss/checkmoss.arc"
  for f in main hollow; do printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckmoss;1\n' >> "$tmp/moss/$f.scene"; done
  TEST_FRAMES=13000 TEST_FAST=1 timeout 90 ./play.sh "$tmp/moss" ) > "$tmp/3 moss" 2>&1 &
# saved games, tables, items, talks, quests and minds: the panels, and a small game played on two evenings, also as one file
cp -r templates/empty "$tmp/sy1"; cp -r core/check_systems "$tmp/sy2"; cp -r core/check_systems "$tmp/sy3"; mkdir "$tmp/far"
PATH="$tmp/bin:$PATH" XDG_CONFIG_HOME="$tmp/cfg-sy" ENGINE_PROJECT="$tmp/sy1" timeout 100 arc/arc -n core/check_systems.arc > "$tmp/1 systems" 2>&1 &
( for part in 1 2 3; do BOT_PART=$part TEST_FAST=1 TEST_FRAMES=12000 TEST_SHOT="$tmp/sy.ppm" timeout 60 ./play.sh "$tmp/sy2"; done ) > "$tmp/3 systems" 2>&1 &
( BUILD_NAME="Systems" tools/export_game.sh "$tmp/sy3" "$tmp/far/Systems.arc"; rm -r "$tmp/sy3"; cd "$tmp/far"
  for part in 1 2 3; do env -u ENGINE_ROOT -u ENGINE_PROJECT XDG_DATA_HOME="$tmp/data-sy" BOT_PART=$part TEST_FAST=1 TEST_FRAMES=12000 TEST_SHOT="$tmp/sy4.ppm" timeout 60 "$ENGINE_ROOT/arc/arc" -n Systems.arc; done ) > "$tmp/3 systems file" 2>&1 &
# materials made of blocks
cp -r templates/empty "$tmp/sh1"; cp -r core/check_shader "$tmp/sh2"
PATH="$tmp/bin:$PATH" XDG_CONFIG_HOME="$tmp/cfg-sh" ENGINE_PROJECT="$tmp/sh1" timeout 100 arc/arc -n core/check_shader.arc > "$tmp/1 shader" 2>&1 &
( TEST_FRAMES=600 TEST_SHOT="$tmp/sh.ppm" timeout 60 ./play.sh "$tmp/sh2" ) > "$tmp/3 shader" 2>&1 &
# the mixer, and figures that go limp
for n in mixer ragdoll; do cp -r core/check_$n "$tmp/${n}1"; cp -r core/check_$n "$tmp/${n}2"; done
for n in 1 2; do mkdir -p "$tmp/ragdoll$n/models"; cp templates/dead-circuit/models/lineman* "$tmp/ragdoll$n/models/"; done
XDG_CONFIG_HOME="$tmp/cfg-mix" ENGINE_PROJECT="$tmp/mixer1" timeout 60 arc/arc -n core/check_mixer.arc > "$tmp/1 mixer" 2>&1 &
XDG_CONFIG_HOME="$tmp/cfg-rag" ENGINE_PROJECT="$tmp/ragdoll1" timeout 60 arc/arc -n core/check_ragdoll.arc > "$tmp/1 ragdoll" 2>&1 &
( TEST_FRAMES=1400 TEST_SHOT="$tmp/mixer.ppm" timeout 60 ./play.sh "$tmp/mixer2" ) > "$tmp/3 mixer" 2>&1 &
( TEST_FRAMES=1400 TEST_FAST=1 TEST_SHOT="$tmp/ragdoll.ppm" timeout 60 ./play.sh "$tmp/ragdoll2" ) > "$tmp/3 ragdoll" 2>&1 &
# big scenes and worlds of several scenes: in the editor, in a game, and in a game that may not look into the memory
cp -r templates/dead-circuit "$tmp/cr1"
XDG_CONFIG_HOME="$tmp/cfg-cr" ENGINE_PROJECT="$tmp/cr1" timeout 60 arc/arc -n core/check_crowd.arc > "$tmp/1 crowd" 2>&1 &
cp -r templates/dead-circuit "$tmp/cr2"; printf 'graphics\tmodern\n' >> "$tmp/cr2/project.txt"
XDG_CONFIG_HOME="$tmp/cfg-cr2" ENGINE_PROJECT="$tmp/cr2" timeout 60 arc/arc -n core/check_crowd.arc > "$tmp/1 crowd modern" 2>&1 &
for n in areas areas2; do cp -r core/check_areas "$tmp/$n"; done
( TEST_FRAMES=4000 TEST_SHOT="$tmp/ar.ppm" timeout 60 ./play.sh "$tmp/areas" ) > "$tmp/3 areas" 2>&1 &
( ARCADE_NO_PEEK=1 TEST_FRAMES=4000 TEST_SHOT="$tmp/ar2.ppm" timeout 60 ./play.sh "$tmp/areas2" ) > "$tmp/3 areas2" 2>&1 &
# models with bones and several materials
cp -r core/check_figures "$tmp/fig1"; cp -r core/check_figures "$tmp/fig2"
for n in 1 2; do cp templates/dead-circuit/models/lineman* "$tmp/fig$n/models/"; done
XDG_CONFIG_HOME="$tmp/cfg-fig" ENGINE_PROJECT="$tmp/fig1" timeout 60 arc/arc -n core/check_figures.arc > "$tmp/1 figures" 2>&1 &
( TEST_FRAMES=600 TEST_SHOT="$tmp/fig.ppm" timeout 60 ./play.sh "$tmp/fig2" ) > "$tmp/3 figures" 2>&1 &
# all of them in one scene
( cp -r core/check_together "$tmp/tog"; TEST_FRAMES=600 TEST_SHOT="$tmp/tog.ppm" timeout 60 ./play.sh "$tmp/tog" ) > "$tmp/3 together" 2>&1 &
# a robot plays the horror game to the end
( LIMIT=90 tools/dead_circuit/test.sh win "$tmp" ) > "$tmp/3 horror" 2>&1 &
( LIMIT=60 tools/dead_circuit/test.sh weep "$tmp" ) > "$tmp/3 weeper" 2>&1 &
wait
# a robot plays Lantern Vale from the title to the end, once from the folder and once as one file. After all the others:
# together they would need more memory than a graphics card of 8 GB has
for n in vale vale2; do
  cp -r templates/lantern-vale "$tmp/$n"; cp core/check_vale.arc "$tmp/$n/checkvale.arc"
  for f in main vale abbey; do printf 'thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tcheckvale;1\n' >> "$tmp/$n/$f.scene"; done
done
( TEST_FRAMES=26000 TEST_FAST=1 timeout 100 ./play.sh "$tmp/vale" ) > "$tmp/3 vale" 2>&1 &
( mkdir "$tmp/vales"; BUILD_NAME="Lantern Vale" tools/export_game.sh "$tmp/vale2" "$tmp/vales/Lantern Vale.arc"; rm -r "$tmp/vale2"; cd "$tmp/vales"
  env -u ENGINE_ROOT -u ENGINE_PROJECT XDG_DATA_HOME="$tmp/data-va" TEST_FRAMES=26000 TEST_FAST=1 timeout 100 "$ENGINE_ROOT/arc/arc" -n "Lantern Vale.arc" ) > "$tmp/3 vale file" 2>&1 &
wait
# every template runs for ten seconds without an error
for t in templates/*/; do
  n=$(basename "$t"); cp -r "$t" "$tmp/t-$n"
  TEST_FRAMES=600 TEST_SHOT="$tmp/$n.ppm" timeout 60 ./play.sh "$tmp/t-$n" > "$tmp/4 $n" 2>&1 &
done
wait
bad=0
grep -q "all checks passed" "$tmp/1 engine" || { bad=1; cat "$tmp/1 engine"; }
grep -q "all checks passed" "$tmp/1 settings" || { bad=1; cat "$tmp/1 settings"; }
grep -q "all checks passed" "$tmp/1 errors" || { bad=1; cat "$tmp/1 errors"; }
grep -q "all checks passed" "$tmp/1 looks" || { bad=1; cat "$tmp/1 looks"; }
grep -q "all checks passed" "$tmp/1 light" || { bad=1; cat "$tmp/1 light"; }
grep -q "all checks passed" "$tmp/1 timeline" || { bad=1; cat "$tmp/1 timeline"; }
grep -q "all checks passed" "$tmp/1 worlds" || { bad=1; cat "$tmp/1 worlds"; }
grep -q "all checks passed" "$tmp/1 blocks" || { bad=1; cat "$tmp/1 blocks"; }
grep -q "all checks passed" "$tmp/1 nav" || { bad=1; cat "$tmp/1 nav"; }
{ grep -q "^NAV done" "$tmp/3 nav" && ! grep -q "FAILED" "$tmp/3 nav"; } || { bad=1; cat "$tmp/3 nav"; }
for n in lod profiler post picture input cameras level tiles flat shader mixer ragdoll systems figures crowd "crowd modern"; do grep -q "all checks passed" "$tmp/1 $n" || { bad=1; cat "$tmp/1 $n"; }; done
[ "$(tail -c 900000 "$tmp/ink.ppm" | tr -d "\0" | wc -c)" -gt 400000 ] || { bad=1; echo "A game with stamp_decal in a script is black"; cat "$tmp/ink.txt"; }
for n in lod post picture input cameras tiles flat shader mixer ragdoll figures together fights; do { grep -qi "^$n done" "$tmp/3 $n" && ! grep -q "FAILED" "$tmp/3 $n"; } || { bad=1; cat "$tmp/3 $n"; }; done
for n in systems "systems file"; do { [ "$(grep -c "^SYSTEMS part . done, problems: 0" "$tmp/3 $n")" = 3 ] && ! grep -q "FAILED" "$tmp/3 $n"; } || { bad=1; cat "$tmp/3 $n"; }; done
for n in areas areas2; do { grep -q "^AREAS done" "$tmp/3 $n" && ! grep -q "FAILED\|Error" "$tmp/3 $n"; } || { bad=1; cat "$tmp/3 $n"; }; done
grep -q "all blocks work" "$tmp/3 visual" || { bad=1; cat "$tmp/3 visual"; }
{ grep -q "^QUEST done" "$tmp/3 quest" && ! grep -q "FAILED" "$tmp/3 quest"; } || { bad=1; cat "$tmp/3 quest"; }
{ grep -q "^QUEST done" "$tmp/3 one file" && ! grep -q "FAILED" "$tmp/3 one file"; } || { bad=1; cat "$tmp/3 one file"; }
for n in vale "vale file"; do { grep -q "^VALE done" "$tmp/3 $n" && ! grep -q "FAILED\|Error" "$tmp/3 $n"; } || { bad=1; cat "$tmp/3 $n"; }; done
grep -q "^MOSS done" "$tmp/3 moss" || { bad=1; cat "$tmp/3 moss"; }
grep -q "everything plays" "$tmp/3 play" || { bad=1; cat "$tmp/3 play"; }
{ grep -q "^HILLS done" "$tmp/3 hills" && ! grep -q "FAILED" "$tmp/3 hills"; } || { bad=1; cat "$tmp/3 hills"; }
grep -q "all animations work" "$tmp/3 motion" || { bad=1; cat "$tmp/3 motion"; }
{ grep -q "^WORKSHOP done" "$tmp/3 workshop" && ! grep -q "FAILED" "$tmp/3 workshop"; } || { bad=1; cat "$tmp/3 workshop"; }
{ grep -q "^SHOW done" "$tmp/3 show" && ! grep -q "FAILED" "$tmp/3 show"; } || { bad=1; cat "$tmp/3 show"; }
grep -q "all checks passed" "$tmp/2 hub" || { bad=1; cat "$tmp/2 hub"; }
grep -q "^WON" "$tmp/3 game" || { bad=1; cat "$tmp/3 game"; }
grep -q "all commands work" "$tmp/3 commands" || { bad=1; cat "$tmp/3 commands"; }
grep -q "^won after" "$tmp/3 horror" || { bad=1; cat "$tmp/3 horror"; }
grep -q "^dead after" "$tmp/3 weeper" || { bad=1; cat "$tmp/3 weeper"; }
for f in "$tmp"/4*; do
  n=${f##*/4 }
  if grep -q "Error" "$f" || [ ! -s "$tmp/$n.ppm" ]; then bad=1; echo "template $n:"; cat "$f"; else echo "template $n: runs"; fi
done
[ $bad = 0 ] && echo "ALL OK" || { echo "THERE ARE FAILURES"; exit 1; }
