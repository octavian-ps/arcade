#!/bin/bash
# Makes everything of Lantern Vale anew: models, sounds, level. About five minutes. build.sh [folder for the models that are kept]
# Needs blender, numpy, ImageMagick. Nothing opens a window.
here=$(cd "$(dirname "$0")" && pwd); out="$here/../../templates/lantern-vale"; m=${1:-$(mktemp -d)}
bl() { blender -b --factory-startup -P "$here/$1" -- "${@:2}" | grep -E "^ARCADE|Error"; }
mkdir -p "$m" "$out"/{models,sounds,textures}
if [ ! -e "$m/hero.mesh" ]; then
  for n in hero elder smith fisher; do bl people.py "$m" $n; done
  for n in wickling moth snuffer; do bl creatures.py "$m" $n; done
  bl village.py "$m"; bl stones.py "$m"
fi
[ -e "$out/textures/coin.webp" ] && [ -e "$m/loot_amber.mesh" ] || bl icons.py "$m" "$out/textures"
cp "$m"/*.mesh "$m"/*.webp "$out/models/"
# the finest pictures are larger than anybody can see
for f in "$out"/models/*_k.webp; do magick "$f" -resize '1024x1024>' -quality 80 "$f"; done
for f in "$out"/models/{gate,bay,slabs,broken,altar}_n.webp "$out"/models/*_cloth_n.webp; do magick "$f" -quality 78 "$f"; done
for f in "$out"/models/{gate,bay,broken,column,stump,slabs,altar,rock1,rock2,rock3}.webp "$out"/models/{column,stump,rock1,rock2,rock3}_n.webp; do magick "$f" -quality 80 "$f"; done
python3 "$here/sounds.py" "$out/sounds"
python3 "$here/level.py" "$out"
