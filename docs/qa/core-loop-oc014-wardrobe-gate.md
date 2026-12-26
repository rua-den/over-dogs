# Test-only wardrobe gate partition

Product candidate 26488189ce919de07fb7d03ec60f43e6815e9546. Original complete wardrobe fixture timed out at unchanged 120 seconds twice under cloud load, with actual save progression. No assertion failure observed before these timeouts. Preserve the failure evidence; do not count either attempt as a PASS.

The new three wrapper test files use one shared original real native `test_ui_wardrobe.gd` fixture, deterministically partition the 12 roster entries by index modulo 3, and use separate save paths. Shard 1 retains the original three viewport cases with all 9 assertions; every shard still runs equip/remove at 412×915 as before. Each selected dog iterates every authored item unchanged and performs all original 4 assertions. No runtime code, asset, runner timeout, reward, product or gameplay change in this test-only follow-up.

Native Godot 4.8 stable, actual exit0, unchanged per-script timeout120:
- Shard1: 99s, 4 dogs /48 pairs, 34 fitted, 202 checks.
- Shard2: 95s, 4 dogs /48 pairs, 30 fitted, 193 checks.
- Shard3: 96s, 4 dogs /48 pairs, 0 fitted, 193 checks.
- Combined: 12 disjoint authored dogs, 12 unique item IDs, every pair exactly once (144), 64 fitted/80 truthfully labeled missing. Original 585 checks +3 explicit shard completeness =588/588.

The remaining 108 original regression scripts have identical bytes, dependencies, runtime and actual passing results from the exact same product candidate. The initially loaded review_fixes fixture also hit its existing frame limit while concurrent tests ran; standalone unmodified recheck passed 146/146, exit0 under120. Native execution not physical mobile performance. New 111-script gate represents old 109 scripts with one expanded into 3 parts; no dropped coverage.
