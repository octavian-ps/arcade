#!/bin/sh
# Measures how fast the engine is on this computer:  ./bench.sh   (about 20 seconds, no window)
cd "$(dirname "$0")" || exit 1
. ./.common.sh
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
export SDL_VIDEODRIVER=offscreen ALSOFT_DRIVERS=null
run() {
  ENGINE_PROJECT=$1 "$ENGINE_ROOT/arc/arc" -n core/run_project.arc
  sed -i '$d' "$1/.run.arc"; echo "import \"$ENGINE_ROOT/core/bench_run.arc\"" >> "$1/.run.arc"
  (cd "$1" && ENGINE_PROJECT=$1 "$ENGINE_ROOT/arc/arc" -n .run.arc) 2>&1
}
cp -r templates/empty "$tmp/p"; mkdir -p "$tmp/p/models"
# one after the other on purpose: side by side they would slow each other down
run "$tmp/p" > "$tmp/out"
for t in templates/*/; do
  n=$(basename "$t"); cp -r "$t" "$tmp/$n"
  BENCH_NAME="Template $n" run "$tmp/$n" >> "$tmp/out"
done
sed -n 's/^CARD\t/Graphics: /p' "$tmp/out"
awk -F'\t' '/^BENCH/ { printf "%-48s %10.3f %s\n", $2, $3, $4 }' "$tmp/out"
grep -v "^BENCH\|^CARD" "$tmp/out" | head -20
