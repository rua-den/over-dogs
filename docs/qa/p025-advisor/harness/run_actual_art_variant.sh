#!/usr/bin/env bash
set -euo pipefail
D="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$D/../.." && pwd)"
LABEL="${1:?label}"; P="${2:?pack}"
A="$D/$LABEL"; mkdir -p "$A/ui" "$A/rollback" "$A/xdg/"{cache,config,data}
BASE="$ROOT/od-dec28-publication/live024/index.pck"
OLDMAN="$ROOT/od-dev-p024/game/tools/web/lossless_cache_manifest.json"
NEWMAN="$D/source/game/tools/web/lossless_cache_manifest.json"
STOCK="$D/stock-new/.godot/imported/cua-dong_idle.png-76db017b62538ff3f5a82f9004d63a0f.ctex"
AD="$ROOT/od-advisor-p021"
export GODOT_SILENCE_ROOT_WARNING=1 XDG_CACHE_HOME="$A/xdg/cache" XDG_CONFIG_HOME="$A/xdg/config" XDG_DATA_HOME="$A/xdg/data" OD_ADVISOR_ROWS="$A/old90.rows" OD_EXPECT_CUA_ART=cua-dong OD_ART_PROBE_OUT="$A/preflight.json"
export C15_FRONTIERS="$AD/frontiers" C15_INTEGRATED_OUT="$A/ui" C15_ROLLBACK="$A/rollback"
python "$D/verify_pack.py" "$BASE" "$P" "$OLDMAN" "$NEWMAN" >"$A/pack-diff.json"
godot --headless --main-pack "$P" --script "$D/preflight.gd" >"$A/preflight.log" 2>&1
python "$D/compare_preflight.py" "$D/live024-art.json" "$A/preflight.json" >"$A/art-semantic-compare.json"
OD_ART_PROBE_OUT="$A/geometry.json" godot --headless --main-pack "$P" --script "$D/atlas_geometry.gd" >"$A/geometry.log" 2>&1
cmp "$D/dry-native/preflight.json" "$A/preflight.json"
cmp "$D/dry-native/geometry.json" "$A/geometry.json"
python "$D/extract_art_ctex.py" "$BASE" "$P" "$A/textures" "$STOCK" >"$A/texture-extract.json"
godot --headless --path "$D/decoder" --script "$D/decoder/decode.gd" -- "$A/textures" "$A/native-decode.jsonl" >"$A/native-decode.log" 2>&1
cmp "$D/dry-native/native-decode.jsonl" "$A/native-decode.jsonl"
godot --headless --main-pack "$P" --script "$AD/patch023-review/old90.gd" >"$A/old90.log" 2>&1
cmp "$AD/patch024-review/official-release/old90.rows" "$A/old90.rows"
godot --headless --main-pack "$P" --script "$AD/c15_integrated_advisor.gd" >"$A/ui.log" 2>&1
cmp "$AD/patch024-review/official-release/ui/report.json" "$A/ui/report.json"
godot --headless --main-pack "$P" --script "$AD/c15_integrated_rollback.gd" >"$A/rollback.log" 2>&1
cmp "$AD/patch024-review/official-release/rollback/report.json" "$A/rollback/report.json"
echo "PASS $LABEL exact candidate SHA $(sha256sum "$P" | cut -d' ' -f1)"
cat "$A/"*.log
