# Vàng · fitted juvenile Run

The ten item atlases are true transparent equipment, registered to the unchanged 128 px juvenile Vàng art, four authored poses per heading. These are not the adult Vietnamese dog, Na, mirrored Vàng, or a replacement outfit baked into her body. Poses use the original asset's four timings (90, 95, 80, 95 ms), feet pivot (64,119), current direction, and actual articulated toe boxes. Cuffs, collar, scarves and vest follow their own fitted silhouettes; on rear frames the curled tail hides much of the back of the collar and bandana. The side frames preserve the original puppy pose and frame timing.

- `landmarks.json`: observed shoulder, waist, head, tail and paw contacts for each individual pose. Directions are down, left, right, up; empty lattice remains alpha. Distant feet paint first; where an actual paw is partly occluded, the remaining boot is occluded too.
- `export.py`: re-export from committed art with Pillow, NumPy and SciPy. `verify.py /path/to/review` verifies 160 attached individual layers plus frame identity, body clearance, invariants and timed visual workprints. The exact source/timing and each texture hash are in the runtime manifest.
- `evidence/run-cycle.webp` and the four comparison strips show the original puppy and two fitted four-slot outfits.
- Godot can reuse the ten 512×512 PNGs and the manifest's frame rectangles, durations and feet pivot (nearest filter). Apply equipment using the same cell as the matching juvenile source and immediately after drawing the base, in order vest, paws, band, collar. This update does not create a playable Godot port or add gear to other dogs.

The web integration uses the currently selected campaign gear already passed into `yard-roam.js`. It keeps the single existing animation frame scheduler and does not change save format, motion, timing or dog selection. A missing gear texture neither halts the Run nor clears the rest of the outfit. Reduced motion shows fitted Idle, not Run. The packager admits only this juvenile atlas's ten installed textures and its manifest, not editable assets.

## Playtest verification

```sh
python tools/package-xom-nho.py /tmp/overdogs-public-runtime
CHROME_BIN=/path/to/chrome python prototypes/p0a5-04/qa/worn-vang-live-run.py /tmp/overdogs-public-runtime /tmp/proof390 390
node --test prototypes/p0a5-04/tests/*.test.cjs
```

The browser proof uses a supported ten-dog game scenario, UI-purchased and UI-equipped clothing, real pointer/touch ball throws, and passive canvas sampling. It verifies exact compositing in all sixteen run cells; save reload, removal, true unclothed fallback, reduced motion, one missing texture and identity isolation; 320×568, 390×844 and 1280×800 Chromium on Linux. None of those tests claims a physical-device performance result. Render notes and captures are in `evidence/browser`.
