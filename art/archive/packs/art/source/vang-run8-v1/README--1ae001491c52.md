# Vàng • 8-way Run visual trial (private, not gameplay)

Open [the review board](review.html) directly from a full clone. Use the scrubber to compare the source poses at game size and the nearest shipped cardinal. A diagonal must **not** be accepted just because the Vàng palette and loop look good.

| Candidate | Import | Art decision | Reason |
| --- | --- | --- | --- |
| SE-01 | Godot 4.8 Linux, 12/12 regions decode to distinct poses | **HOLD: do not use as SE** | Cream muzzle and tail, gold coat, red collar, ear tips and breathing silhouette are visible at 48 px. The head however reads near-right-profile; second eye and front of chest do not sell the front-right angle. At 48px the front legs also overlap in the middle poses. No approved diagonal or live cutover. |

Provenance: original transparent PNG, exact image prompt, approved project atlas path and hashes under `masters/`; no synthetic substitutions or mirrored directions. PNG metadata and checksums are in `manifest.json`; each heading has a 1536×128 RGBA strip of twelve 128px cells. Cell pivot is [64,119], sampled with nearest, 360 ms per loop. Per-heading constant size and unaltered aspect ratio; no in-game displacement simulated, foot sliding not certified. PNG source and sprite exports are internal review; this commit does not clear distribution rights, replace runtime art, demonstrate 8 finished directions, or pass Gate A.

Reproduce from the repo root: `cd art/source/vang-run8-v1`, `python3 pack.py se` (Pillow, NumPy and SciPy); `godot --headless --path . --editor --import`, then `godot --headless --path . --script verify.gd`. Review [raw Godot log](proof/linux-test.log), [48px pose grid](proof/se-actual48.png), [unprocessed drawing and prompt](masters/se.provenance.json). Runtime remains the 4-way Vàng on the unchanged game branch. No Windows/phone test or acceptance by Huy is implied.
