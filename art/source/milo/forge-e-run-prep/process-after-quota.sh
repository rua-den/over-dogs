#!/usr/bin/env bash
# Processing only. No image generation. Run only when real requested ImageGen raw exists.
set -euo pipefail
cd "$(dirname "$0")"
UPSTREAM="${FORGE_SHEETS_DIR:?Set FORGE_SHEETS_DIR to checkout of official pinned Sprite Forge revision}"
test "$(git -C "$UPSTREAM" rev-parse HEAD)" = 64fd0b57d3f2ae117ef0a95e4c2decc25b4c9dd2
test -s raw-sheet.png || { echo 'HOLD: No real ImageGen image available.'; exit 2; }
# Shared fit: raw envelope padding is bigger than game-cell padding. .86 => max≈220px,
# output contact y=239 vs existing 238. Reject if meaningful limbs are omitted by crop.
python3 "$UPSTREAM"/skills/generate2dsprite/scripts/generate2dsprite.py process \
  --input raw-sheet.png --target asset --mode run --rows 3 --cols 4 --cell-size 256 \
  --output-dir processed --label-prefix milo-e --prompt-file prompt.txt \
  --scale-strategy fit --align feet --shared-scale --fit-scale .86 --component-mode largest \
  --component-padding 0 --trim-border 0 --edge-clean-depth 0 --edge-touch-margin 2 \
  --strict-qc --reject-edge-touch --duration 50
python3 qa.py
