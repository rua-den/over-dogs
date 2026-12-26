# Candidate implementation evidence

Source checkpoint: 2acca6950b304a50364da60dc312badfa1d3976f. The three compatible original banks are copied byte-for-byte to `game/assets/gear/{border-collie,dachshund,pug}/run`; each native registration manifest records the original bank path and SHA256, original item hashes and the exact shipped Run body digest. Original image cells: 4 directions × 4 frames × 30 items = 480. The historical review metadata's null pivot and preview timing are not runtime facts.

Godot 4.8 Linux headless import and focused tests, reported from the exact candidate source:
- `test_recovered_run_wardrobe.gd`: PASS 6249 checks, 480 imported nonempty registered cells, 2376 body-clock samples (including bare Run), 0 failures. Actual Bag equip/unequip, all directions, native 380-ms wrap, shared draw anchor/cell, normal stand, four-slot ordering on actual cold save reload, unsupported/foreign-slot rejection.
- `test_golden_legacy_run_assets.gd`: PASS 590
- `test_golden_yard_run_layers.gd`: PASS 1582
- `test_vang_legacy_run_assets.gd`: PASS 695
- `test_vang_yard_run_layers.gd`: PASS 2037

Run from repository root with `godot --headless --path game --import`, then `godot --headless --path game --script res://tests/test_recovered_run_wardrobe.gd`. All checks exit 0; 11153 focused checks in five scripts. Script uses a separate synthetic test save, not the owner's profile. The independent full suite, exact native framebuffer appearance and publication remain pending at this checkpoint. Windows and gamepad NOT_RUN. No generated art or body/clock/equipment mechanics changes. No claim of full sprites for all directions, all gear or every roster dog.
