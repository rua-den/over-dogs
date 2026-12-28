#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/../.." && pwd)"
LABEL="${1:?label}"; P="${2:?pack}"
A="$D/$LABEL"; mkdir -p "$A/ui" "$A/rollback" "$A/xdg/"{cache,config,data}
BASE="$ROOT/od-dec28-publication/live023/index.pck"
ADVISOR="$ROOT/od-advisor-p021"
export GODOT_SILENCE_ROOT_WARNING=1 XDG_CACHE_HOME="$A/xdg/cache" XDG_CONFIG_HOME="$A/xdg/config" XDG_DATA_HOME="$A/xdg/data" OD_ADVISOR_ROWS="$A/old90.rows"
export C15_FRONTIERS="$ADVISOR/frontiers" C15_INTEGRATED_OUT="$A/ui" C15_ROLLBACK="$A/rollback"
python "$D/verify_official_pack.py" "$BASE" "$P" "$D/source/game/tools/web/lossless_cache_manifest.json" >"$A/pack-diff.json"
python "$D/extract_ctex.py" "$BASE" "$P" "$A/textures" > "$A/texture-diff.json"
godot --headless --path "$D/decoder" --script "$D/decoder/decode.gd" -- "$A/textures" "$A/native-decode.jsonl" >"$A/native-decode.log" 2>&1
godot --headless --main-pack "$P" --script "$ADVISOR/patch023-review/old90.gd" >"$A/old90.log" 2>&1
cmp "$ADVISOR/patch023-review/candidate.rows" "$A/old90.rows"
godot --headless --main-pack "$P" --script "$ADVISOR/c15_integrated_advisor.gd" >"$A/ui.log" 2>&1
cmp "$D/baseline-actual/ui/report.json" "$A/ui/report.json"
godot --headless --main-pack "$P" --script "$ADVISOR/c15_integrated_rollback.gd" >"$A/rollback.log" 2>&1
cmp "$D/baseline-actual/rollback/report.json" "$A/rollback/report.json"
echo "PASS $LABEL exact official SHA $(sha256sum "$P" | cut -d' ' -f1)"
cat "$A/"*.log
