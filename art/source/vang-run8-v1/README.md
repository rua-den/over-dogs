# Vàng • eight-direction Run (internal art candidate, not live gameplay)

**Current result:** 8 independently painted directions, 12 authored poses per direction, **96 decoded frames**. [HTML review](review.html) (also via file://), [all 96 at actual 48px game review size](proof/all-headings-actual48.png), [SE01 → SE02 comparison](proof/se-before-after.png). No change to the game's four-direction atlas, equipment, combat or save. The runtime and all new-breed work remain separate.

**Godot:** Open this folder's own `project.godot` with Godot 4.8 and press **F5**. It shows the eight animated sprites at 48px plus a steerable proof sprite. Arrows move with a fixed preview speed (not the yard's speed); Space pauses, period advances exactly one pose. For web review open `review.html` in a full clone; it also shows the existing v1 reference, unaltered masters, CSV-like per-frame metrics in the JSON, and the correct link to provenance. Browser screenshots [390px](proof/review-390.png) • [1280px](proof/review-1280.png) are from the actual **private review HTML**, not native Godot or gameplay screenshots.

| Feature | Actual evidence | Scope / remaining |
|---|---|---|
| Authored art | Original independent ImageGen boards in `masters/`, source filenames, exact prompts and SHA-256s | All 8 directions, no duplicate/reversed/mirrored art, no interpolation. One rejected first SE attempt is also retained. This does not establish distribution rights. |
| Build | [Manifest](manifest.json), [atlas checksums](proof/rebuild-before.txt), [rebuild output](proof/rebuild.log) | Eight RGBA strips, 1536×128 each, one 128×128 cell per pose. Rebuild reproduced all eight bytes exactly. |
| Pixel-space | [All 8x12 at 48px](proof/all-headings-actual48.png) | All 96 unique at 128px and 48px; no source-cell boundary crossings. Nearest; common ground pivot [64,119], fixed scale per heading, 30ms×12 = 360ms loop. |
| Native technical test | [Linux Godot 4.8 import](proof/linux-import-all.log), [playback](proof/linux-test-all.log), [F5 startup smoke](proof/linux-f5.log) | Imported each source atlas as texture, decoded 12 unique frames, observed all 12 frame indices and loop wrap per direction, instanced the actual F5 scene (8 mappings, 9 sprites). Headless engine, not native graphical FPS evidence. |
| Private HTML | [Chrome Linux local gallery](proof/linux-gallery-all.log) | Width 390/1280; all eight headings; single-step through each pose and wrap; pause/play; no horizontal overflow. No physical phone/Windows performance test. |
| In-game/equipment QA and art approval | **NOT RUN** | Recheck wrist/neck/boot anchors under all gear; world-space paw planting, gait cadence, real runtime input/scene transitions and independent visual approval before replacing v1. Do not infer Gate A or public release. |

## Visual audit by the artist (not independent acceptance)
- **SE-01: HOLD.** Warm palette, curled tail and neckline recognizable; art read almost right-profile at 48px. **SE-02** corrects camera yaw: two visible eyes, chest approaching, nose off center right. Compare the unprocessed sources (`masters/se.png`, `masters/se02.png`); SE-02 is the active candidate.
- **S, N:** strict front and back, symmetric head/ears, N has no muzzle or eyes. S paw travel is modest at 48px; don't claim final gait or clean gear fit.
- **NE, NW, SW:** independent original sheets. NE/NW read away with rump in front of the head, SW shows both eyes approaching left. Compare lower leg overlap in the close-contact poses.
- **E, W:** true profiles, extension/catch/gather phases. Timing needs checking at the real yard's travel speed before asserting zero sliding.
- Scope is one juvenile dog. No preview of another breed is substituted; no public website updated.

## Reproduce (from this directory)
```sh
python3 pack.py s sw w nw n ne e se
sha256sum -c proof/rebuild-before.txt
godot --headless --path . --editor --import
godot --headless --max-fps 120 --path . --script verify.gd
godot --headless --path . --quit-after 15
# For environments without /usr/bin/chromium, point CHROMIUM_BIN at Chrome for Testing:
CHROMIUM_BIN=/path/to/chrome-headless-shell python3 verify_gallery.py
```
Pillow, NumPy, SciPy for packing; Playwright and Chrome for the optional HTML smoke. Source PNGs preexist; re-export only crops actual source poses, thresholds alpha, removes isolated spill, samples with nearest neighbour and registers the cells. The tests do not draw images to make a passing sequence. No audio or third-party downloads. No native display was available for a rendered Godot screenshot.

## Follow-up evidence (does not replace the eight-heading freeze)
- [Independent QC: direction PASS, gait HOLD](proof/qc-d9507b5.md). The [SE03 drawn trial comparison](proof/qc-se03-compare.json) and [before/after](proof/se03-before-after-48.png) are still separate from the packed candidate.
- [Native yard travel and front/back contact detail](proof/yard-stride.md): 8 actual shipped YardDog travel traces at 34 px/s in 100px slots. Production integration, rendered native yard stride and full gear fit remain unapproved.
