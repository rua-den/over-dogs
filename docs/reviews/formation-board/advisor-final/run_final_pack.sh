#!/bin/bash
set -euo pipefail
D=/tmp/od-formation-advisor-20261228
P="$(readlink -f "${1:?exact candidate pck}")"
BASE="$(readlink -f overdogs-p026-artifacts/candidate/index.pck)"
WORK="$PWD/od-advisor-p021/patch027-review"
FIX="$PWD/od-advisor-p021/c16-planning/fixtures"
OUT="$D/exact-final"
mkdir -p "$OUT"/{matrix,transactions,side-saves,xdg/cache,xdg/config,xdg/data}
python "$D/packcheck.py" "$BASE" "$P" > "$OUT/packcheck.json"
export GODOT_SILENCE_ROOT_WARNING=1 XDG_CACHE_HOME="$OUT/xdg/cache" XDG_CONFIG_HOME="$OUT/xdg/config" XDG_DATA_HOME="$OUT/xdg/data" OD_FORMATION_FIX="$FIX/0/save.json"
export OD_ADVISOR_ROWS="$OUT/old91.rows" OD_SIDE_OUT="$OUT/side.rows" OD_SIDE_SAVES="$OUT/side-saves" OD_SIDE_FIX="$FIX"
OD_FORMATION_DIR="$OUT/matrix" timeout 450s godot --headless --main-pack "$P" --script "$D/candidate_parity.gd" > "$OUT/matrix/run.log" 2>&1 & MATRIX=$!
OD_FORMATION_DIR="$OUT/transactions" timeout 180s godot --headless --main-pack "$P" --script "$D/transactions.gd" > "$OUT/transactions/run.log" 2>&1 & TRANSACTIONS=$!
timeout 240s godot --headless --main-pack "$P" --script "$WORK/old91.gd" > "$OUT/old91.log" 2>&1 & OLD=$!
timeout 240s godot --headless --main-pack "$P" --script "$WORK/side_parity.gd" > "$OUT/side.log" 2>&1 & SIDE=$!
wait "$TRANSACTIONS"
echo "Native exact package transactions complete"
wait "$OLD"
cmp "$WORK/baseline-live026/old91.rows" "$OUT/old91.rows"
echo "Campaign parity rows exact"
wait "$SIDE"
cmp "$WORK/baseline-live026/side.rows" "$OUT/side.rows"
for i in {0..2};do
 for f in "$WORK/baseline-live026/side-saves/$i/"*;do
  test ! -f "$f" || cmp "$f" "$OUT/side-saves/$i/$(basename "$f")"
 done
done
echo "Tower weekly simulation/save parity exact"
wait "$MATRIX"
cmp "$D/rows.json" "$OUT/matrix/rows.json"
echo "Actual 364 setup routes exact"
cat "$OUT"/packcheck.json
cat "$OUT"/{matrix/run.log,transactions/run.log,old91.log,side.log}
