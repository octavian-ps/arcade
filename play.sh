#!/bin/sh
# Plays a project without the editor:  ./play.sh spark-hunt
. "$(dirname "$0")/.common.sh"
[ -e "$ENGINE_PROJECT/main.scene" ] || { echo "Project not found: $ENGINE_PROJECT"; exit 1; }
"$ENGINE_ROOT/arc/arc" -n "$ENGINE_ROOT/core/run_project.arc" && cd "$ENGINE_PROJECT" && exec "$ENGINE_ROOT/arc/arc" -n .run.arc
