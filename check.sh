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
# a robot plays the horror game to the end
( LIMIT=90 tools/dead_circuit/test.sh win "$tmp" ) > "$tmp/3 horror" 2>&1 &
( LIMIT=60 tools/dead_circuit/test.sh weep "$tmp" ) > "$tmp/3 weeper" 2>&1 &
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
grep -q "all blocks work" "$tmp/3 visual" || { bad=1; cat "$tmp/3 visual"; }
{ grep -q "^QUEST done" "$tmp/3 quest" && ! grep -q "FAILED" "$tmp/3 quest"; } || { bad=1; cat "$tmp/3 quest"; }
{ grep -q "^QUEST done" "$tmp/3 one file" && ! grep -q "FAILED" "$tmp/3 one file"; } || { bad=1; cat "$tmp/3 one file"; }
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
