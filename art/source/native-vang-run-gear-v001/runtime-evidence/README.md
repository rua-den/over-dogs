# Vàng legacy Run: native runtime check
Exact starting main `f8c674268b1cf28d9055e1f4bf352f49a47825c4` plus the previous byte-identical source asset import. The UI displays fitted Run art **only for** the ten older items on juvenile Vàng. Draw uses the same region, actual body clock, paint order and target for each loaded layer. Idle counts and item-specific lookup from UIUX unchanged. Manifest metadata and pinned body SHA guard exclude wrong atlases, pivots, timings, order and future 8-way/12-pose migration. Missing Run coats and Milo stay bare while running, then restore their existing Idle gear. No new animation, no runtime interpolation, no art changes. Battle gear handling unchanged.

## Native results
- Real bag button equips/removals and real Home/YardDog movement callbacks. Scope fixture has both dogs and a copy of every item in an isolated save. Test samples every authored body pose, four directions, clock boundaries and returns to Idle. Actual production `DogView._draw()` consumes the tested `_draw_plan()`; this is **headless draw-plan and resource evidence**, not a pixel screenshot, subjective device smoothness or physical-device playtest.
- `test_vang_yard_run_layers.gd`: **2037** checks, zero failures; tests incompatible manifest revisions and actual changed item layers, stale layer clearing during Run, four layer slots and all unsupported items. Full regression 30/30 test scripts, exit 0. Raw log: [full suite](full-suite.log). Native import still 695 checks.
- Windows preset `--export-pack` on Linux produced a PCK; existing all-resources export already includes imported PNGs and native JSON manifest, so **no preset filter change required**. Source-free load from the PCK verified correct red collar Run region, restored Idle and absence of fake rain coat art. [PCK check](packed-proof.log), [inventory](pack-inventory.log). This does not claim a Windows executable or device test.

## Reproduce on Linux
```bash
GODOT=godot bash game/tests/run_all.sh
godot --headless --path game --export-pack Windows /tmp/od-vang-run.pck
HERE="$(pwd)"
(cd /tmp && godot --headless --main-pack /tmp/od-vang-run.pck --script "$HERE/game/tests/tools/check_vang_packed_run.gd")
```
Use isolated XDG_DATA_HOME if sharing other test saves. No published build or public rights approval implied.
