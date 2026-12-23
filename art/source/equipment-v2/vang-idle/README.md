# Vàng juvenile · equipment registered to real Idle poses

This package adds ten game-native transparent direction sheets, complementary to the six **static**, different 128 px profile paintings in the parent folder. The player draws the original unmodified Vàng puppy animation, then layers for just the items equipped on Vàng. No replacement breed and no filter applied to the puppy. All item/layer files and the reference dog SHA are listed in `prototypes/p0a5-04/art/gear-vang-idle-v1/manifest.json`.

**Geometry**: At 128 px native cell size, the 2 columns are the original two poses; rows down, left, right, up; origin top-left / feet pivot **(64,119)**. On near profiles, fabric and leather come from our earlier physical item and shop art. Front sole/toebox differs from rear heel counter, back-facing collar has no pendant, front-facing vest has a clasp and rear has a quilted panel; the pose-specific curled tail occludes the rear. Only 16–35 native pixels of the rear-facing collar are visible by design. Same PNGs, registration and true idle frame durations can be used in Godot with nearest filtering. `export.py` encodes per-paw/facing landmarks and layer order.

**Reproduce** from the repo root with Pillow, NumPy, SciPy, Python Playwright + Chrome:
```sh
PYTHONDONTWRITEBYTECODE=1 python art/source/equipment-v2/vang-idle/export.py
CHROME_BIN=/path/to/chrome python prototypes/p0a5-04/qa/worn-vang-idle.py /tmp/worn-vang-test
```
Open [the eight-frame Chromium contact](evidence/chromium-fitted-8.webp) and [exact pixel results](evidence/browser-checks.json). In the separate component harness, browser canvases for 10 individual items and a four-item outfit matched an independent browser compositor through all eight frames (88 exact comparisons; 93 checks in total). The real renderer also verified battle Vàng alias, bare unauthorized/foe identities, Run visibility and reduced-motion frame 0. These checks don't establish title→actual game wiring, physical phone play or Run equipment. Those need integrated scene-level proof.

**Runtime contract:** `idle.add(token, unit, live, wornIds)` and `idle.actor(host,id,identity,facing,wornIds)` take an optional array of real save-owned string item IDs. Resolve the correct campaign owner at the call site. Only painted equipment on `vang-battle`/its `vang` alias sets `data-equipped-items` and `data-equipped-frames` on visible Idle canvas. An unfitted actor, a foe, a bare puppy and a failed layer must not get substitute clothing. This version has **no directional equipment on Vàng Run or any other dog**. No new intervals or gameplay state.
