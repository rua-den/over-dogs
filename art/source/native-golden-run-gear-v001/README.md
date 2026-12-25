# Native Bắp / Golden Run gear v001 (private playtest)

**Asset reuse PASS at source intake; subsequent [native Yard Run runtime evidence](runtime-evidence/README.md) PASS for Bắp only.** Baseline `f097f26f77650cf5997679e91dc18b87fa04978f`. Ten already authored transparent PNGs, 4 directions × 4 frames, copied byte-for-byte. The original art source and legacy archive stay intact. No generation, redraw, mirror, body changes, gameplay timing changes, or public export.

## Registration proof

- [Original fit manifest](../../../prototypes/p0a5-04/art/gear-golden-run-v1/manifest.json), [canonical body clip](../../../prototypes/p0a5-04/art/roster-v003/canonical-manifest.json), [original landmarks and QA](../equipment-v2/golden-run/README.md).
- Golden source WebP and native `game/assets/sprites/golden-retriever_run.webp` are byte-identical SHA-256 `817b32fae2bf30ff210c697fc8a6bb49f73cc0727b9cf89aa21b6f3fb259c3d2`. Native `bap` uses this art. Row order down/left/right/up; 4 columns; 128px cell and 512×512 atlas. All 16 canonical source rectangles match. Transparent source layer origin is [0,0].
- The old fit catalogue **has no authoritative ground pivot**; the standalone preview [64,119] and [84,77,84,77] ms cannot be applied to the native scene. Original browser layers sample the very same body row/column without separate timing. The actual shipped SpriteDb uses pivot **[64,114]**, **95 × 4 ms** (380 ms cycle), scale 1.0. DogView derives both region and target from the body clip. The new [native manifest](../../../game/assets/gear/golden-retriever/run/manifest.json) records these verified native values and all original source hashes. Both layer and body must use the same target, e.g. (0, 6.9375) with 100px side, never a separate old pivot or timer. Gạo/other reused Golden sprites must only show their actual owner inventory, never inherit Bắp's gear. Ownership and missing-asset fallback are later runtime-QA requirements.

## Measured evidence

- [160 individual pixel checks](pixel-checks.json): every original layer/pose visible (minimum 8 changed pixels in native-geometry 44px crop), zero paint outside 1.5px tolerance, zero protected face/tail changes. Bytes compared against original manifest. [All 10 items at 44px](44px-all-items.png) and [bare/full kit at native 100px yard slot](native-slot-review.png) visually inspected; these are static source composites at the native target, **not game screenshots**. Original flowing tail and face remain clear, boots aligned to visible paw shapes across all four headings; minor legacy visual limitations retained.
- [Actual Linux Godot 4.8 import](import-linux.log) and [runtime resource/clock test](godot-linux.log) PASS **590 checks, 160 synchronized body/layer pose pairs, 64 real DogView body-clock samples, 0 failures**. Tests call the shipped `DogView._clip()` and `_frame_at()` at frame onset, end, wrap and offset; verify actual `Texture2D` resources and identical body/layer regions and derived draw rectangles. Initial test authoring compared JSON float arrays against integer arrays and reported 18 failed metadata comparisons; [retained raw attempt](test-authoring-float-comparison.log). Corrected numerical coercion only, all second-run checks pass. No changes to production code or art to obtain the result.
- No native graphical device, performance, Yard equip flow or wardrobe claim. No Run layers for rain coat or leather vest are fabricated. No change to Bao or any other breed. Private playtest rights/human gate unchanged.

## Reproduce

On the pinned runtime and art inputs:
```sh
python3 -B art/source/native-golden-run-gear-v001/install.py
godot --headless --path game --editor --import
godot --headless --path game --script res://tests/test_golden_legacy_run_assets.gd
```

The Python installer verifies exact upstream byte identities and conservatively refuses a changed native renderer requiring re-review. On later runtime integrations, rerun the Godot proof against that exact candidate and preserve the original asset provenance. Missing source is a hold, not permission to generate substitutes.
