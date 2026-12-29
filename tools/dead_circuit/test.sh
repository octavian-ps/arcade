#!/bin/sh
# Lets a robot play Dead Circuit without a window.  ./test.sh win|die|weep|hide folder_for_the_copy
here="$(cd "$(dirname "$0")" && pwd)"
rm -rf "$2/dead_$1" && cp -r "$here/../../templates/dead-circuit" "$2/dead_$1" && cp "$here/bot.arc" "$2/dead_$1/scripts/" || exit 1
sed -i '2s/^/thing\tBot\tempty\t0\t0\t0\t0\t0\t0\t1\t1\t1\t1\t1\t1\tplain\t0\tnone\t-\t0\t-\t1\t-\tbot;1\n/' "$2/dead_$1/main.scene"
# one more thing in front: every parent is one further down
awk -F'\t' -v OFS='\t' '$1=="thing" && $20>0 {$20=$20+1} {print}' "$2/dead_$1/main.scene" > "$2/dead_$1/m" && mv "$2/dead_$1/m" "$2/dead_$1/main.scene"
BOT=${1%_*} TEST_FAST=1 TEST_FRAMES=${3:-30000} TEST_SHOT="$2/dead_$1.ppm" SDL_VIDEODRIVER=offscreen ALSOFT_DRIVERS=null timeout ${LIMIT:-100} "$here/../../play.sh" "$2/dead_$1"
