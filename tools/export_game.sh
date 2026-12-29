#!/bin/sh
# Makes a game that runs without the editor.
#   export_game.sh project_folder [target.arc]             one file, for everybody who has Arc
#   BUILD_KIND=folder export_game.sh project_folder [target]   a folder that brings Arc along
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
project="$(cd "$1" && pwd)"
name="$(printf %s "${BUILD_NAME:-$(basename "$project")}" | tr '/' '-')"
case "$name" in ""|.|..) name=game ;; esac
if [ "$BUILD_KIND" != folder ]; then
  name="$(printf %s "$name" | tr -d '"\\\n')"; [ -n "$name" ] || name=game
  target="${2:-$project/build/$name.arc}"
  tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
  mkdir -p "$(dirname "$target")" "$tmp/engine/core" "$tmp/game/$name"
  cp -r "$root/shaders" "$tmp/engine/"
  cp -r "$root/core/components" "$root/core/effects" "$tmp/engine/core/"
  for f in "$project"/*; do
    case "$(basename "$f")" in build|pictures|thumb.rgb|template.txt) ;; *) cp -r "$f" "$tmp/game/$name/" ;; esac
  done
  tar -czf "$tmp/data" -C "$tmp" engine game
  words="$(ENGINE_ROOT="$root" ENGINE_PROJECT="$project" GAME_NAME="$name" GAME_STAMP="$(sha256sum "$tmp/data" | cut -c1-16)" \
    PACK_TO="$tmp/code" "$root/arc/arc" -n "$root/core/pack.arc" 2>&1)"
  [ -s "$tmp/code" ] || { echo "$words"; exit 1; }
  one() { printf %s "$1" | tr '\n' ' '; }      # words of the author stay on one line, inside the comment
  { echo '#!/usr/bin/env -S arc -n'
    echo "# $name $(one "$BUILD_VERSION")${BUILD_AUTHOR:+, made by $(one "$BUILD_AUTHOR")}"
    [ -z "$BUILD_NOTE" ] || echo "# $(one "$BUILD_NOTE")"
    echo "# Start it with:  arc \"$(basename "$target")\""
    echo "# It needs Linux with Arc, SDL2, OpenGL and OpenAL. Saved games are in ~/.local/share/arcade-games/$name"
    echo "# The engine inside is Arcade (GPL-3), https://github.com/octavian-ps/arcade"
    cat "$tmp/code"
    echo "# From here on: pictures, sounds and scenes, packed."
    base64 -w 1000 "$tmp/data" | sed 's/^/#@/'
  } > "$tmp/all"
  chmod +x "$tmp/all" && mv "$tmp/all" "$target"
  [ -z "$words" ] || echo "$words"
  echo "READY $target"
  exit 0
fi
target="${2:-$project/build/$name}"
case "$target" in */build/*) ;; *) [ ! -e "$target" ] || { echo "$target exists already."; exit 1; } ;; esac
rm -rf "$target.new" && mkdir -p "$target.new/engine/arc" "$target.new/engine/projects" "$target.new/game"
cp -r "$root/core" "$root/shaders" "$root/play.sh" "$root/.common.sh" "$root/LICENSE" "$target.new/engine/"
# Arc is free software (GPL): its source has to come along
cp -r "$root/arc/arc" "$root/arc/src" "$root/arc/include" "$root/arc/makefile" "$root/arc/LICENSE" "$target.new/engine/arc/"
for f in "$project"/*; do
  [ "$(basename "$f")" = build ] || cp -r "$f" "$target.new/game/"
done
cat > "$target.new/start.sh" <<'Y'
#!/bin/sh
here="$(cd "$(dirname "$0")" && pwd)"
exec "$here/engine/play.sh" "$here/game"
Y
chmod +x "$target.new/start.sh"
printf '%s %s\n%s\nStart it with start.sh. Needs Linux with SDL2, OpenGL and OpenAL.\nMade with Arcade and the language Arc (GPL-3, changed for Arcade, source in engine/arc).\n%s' "$name" "$BUILD_VERSION" "${BUILD_AUTHOR:+Made by $BUILD_AUTHOR
}" "${BUILD_NOTE:+$BUILD_NOTE
}" > "$target.new/README.txt"
rm -rf "$target" && mv "$target.new" "$target"
if [ "$BUILD_ZIP" = true ]; then
  tar -czf "$target.tar.gz" -C "$(dirname "$target")" "$(basename "$target")"
  echo "READY $target.tar.gz"
else
  echo "READY $target"
fi
