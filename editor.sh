#!/bin/sh
# Opens the engine.  ./editor.sh             the Hub, to choose or create a project
#                    ./editor.sh spark-hunt  straight into a project in the folder projects
#                    ./editor.sh /home/me/my-game  or anywhere else, created if it is new
if [ $# = 0 ]; then
  . "$(dirname "$0")/.common.sh"
  exec "$ENGINE_ROOT/arc/arc" -n "$ENGINE_ROOT/core/start_hub.arc"
fi
. "$(dirname "$0")/.common.sh"
if [ ! -e "$ENGINE_PROJECT/main.scene" ]; then
  mkdir -p "$ENGINE_PROJECT/scripts" "$ENGINE_PROJECT/models" "$ENGINE_PROJECT/sounds" "$ENGINE_PROJECT/prefabs" || exit 1
  cp "$ENGINE_ROOT/core/new.scene" "$ENGINE_PROJECT/main.scene" || exit 1
fi
exec "$ENGINE_ROOT/arc/arc" -n "$ENGINE_ROOT/core/start_editor.arc"
