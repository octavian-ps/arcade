#!/bin/sh
# Puts a project and the engine into one folder that starts without the editor.  export_game.sh project_folder [target]
set -e
root="$(cd "$(dirname "$0")/.." && pwd)"
project="$(cd "$1" && pwd)"
name="$(printf %s "${BUILD_NAME:-$(basename "$project")}" | tr '/' '-')"
case "$name" in ""|.|..) name=game ;; esac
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
