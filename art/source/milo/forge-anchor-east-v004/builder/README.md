# Milo · anchored East study assembly
Offline, source-only. This is not an image generator, a runtime integration, a new Milo animation, or art approval.

Requires Python 3.9+ and Pillow ≥9.1. Pass the **exact** 1024×1024 v002 Run sheet. Script checks original encoded SHA256 before loading and independent pixel fingerprints of its four East cells at y=512, with fixed 256² cell and pivot (128,238). No individual frame is scaled, centered, mirrored, translated or invented. Every authored source input must be recorded under the study directory.

Example config (fill in a real PNG hash and locate its original raw image/prompt):
```json
{"direction":"E","intervals":{"0":[
  {"file":"poses/early.png","authored_from":"raw sheet path and cell 1","file_sha256":"<64 hex>"},
  {"file":"poses/late.png","authored_from":"raw sheet path and cell 2","file_sha256":"<64 hex>"}
]}}
```
For a single midpoint at t=50ms in the first interval, use a one-element array in key `"0"` (the same provenance fields); output starts are [0,50,100,200,300] and durations [50,50,100,100,100]. This is compatible with two-thirds studies and can be combined independently across intervals.

A leaf slot holds zero, one at 50ms, or two supplied poses at 33/67ms. An omitted interval retains the original for its whole 100ms. For a genuine v002-only baseline use `{"direction":"E","intervals":{}}`. Anchor positions remain 0/100/200/300ms; interval 3 ends back at anchor 0 at 400ms.

```sh
# Run from the repository root (set TOOL to this script directory; STUDY to your config directory).
python "$TOOL/assemble.py" assets/milo/v002/run.png "$STUDY/study.json" "$STUDY/out-new"
MILO_V002_RUN="$PWD/assets/milo/v002/run.png" python -m unittest discover -s "$TOOL" -p test_assemble.py -v
```

Output: horizontal `atlas.png`, millisecond-accurate `manifest.json` listing all source/atlas rectangles, timings, pivot and per-cell hashes, plus two offline A/B GIFs. Left = current four-frame canon, right = supplied study; exact shared cycle length (400ms and 1600ms slow). GIF rounds absolute boundaries to centiseconds; rely on manifest, not GIF container, for 33ms timings. Uses nearest 128/32/48px viewports on the same fixed root. Unchanged intervals contain no synthetic in-betweens.

Guards include changed canon, missing data, clipped/blank artwork, and exact mirrored or translated copies after removing transparent padding. Duplicate detection does **not** detect approximate copies, dithering or anatomical errors. Source hash confirms the bytes supplied, not authenticity of the attribution. Independently inspect the raw art, contact/support, coat, proportions, head trajectory, direction, gear and feel at actual scale. Require native Godot and independent art checks before changing production. No HTML/browser/native screenshots are claimed here. Test-only rectangles in temporary directories demonstrate frame handling and are never exported as game art.
