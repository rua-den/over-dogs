# Milo R2 run · visual trial, not the shipping yard sprite

**Keep the shipped Milo for now.** This trial keeps the canine actor's identity and tests 6 genuinely drawn poses per facing instead of 4, fixed 400ms total. Both profile directions have a measurably smaller silhouette jump at wrap vs actual home. Front and back do not improve on this metric, so replacing all four shipping rows is not recommended.

## What was authored

- Four independent reference-guided ImageGen source sheets from the actual available project portrait and v002 artwork, one sheet per facing. No private photos, synthetic in-betweens, copied or horizontally mirrored poses. Milo is the brindle Cardigan with the thin white blaze, low long body, white bib/socks/white tail-tip, **not** the roster's blue merle Cardigan.
- `frame-row-{0,1,2,3}.png` are four compact, transparent, normalized source strips (six cells each, editable in a raster editor). `authorship.json` contains prompts, source references, exact normalization bounds and pose origin. Original service response is not required to re-export from these sources.
- Godot-ready nominated export: `prototypes/p0a5-04/art/run-v2/milo.png` and `milo.json`. 768×512, six 128px columns, four rows in down/left/right/up order, constant base pivot 64/119. Use nearest texture filtering and no mipmaps; set node offset to preserve the pivot. Timing 60/70/65/60/75/70ms; 400ms nominal at 1×. No app runtime wired to this path; exclude this review pack from public web builds.
- `milo.json` marks observed fore/hind foot contacts only where visually confirmed. Adjacent visible contact samples in the front stay within ~0.17px at 48px scale; lateral forepaws move backwards in sprite space across support as expected. Absolute world foot sliding depends on the eventual movement speed and was **not** checked. Rear and some obscured contacts are not claimed.

## Compare

Silhouette change = symmetric difference / union for alpha masks, at 48px board cell size. Includes wrap (last→first). Lower can suggest a smoother boundary, but cannot prove gait feel or a shipping art verdict. No human/device playtest.

| Facing | Actual home max / wrap | Trial max / wrap |
|---|---:|---:|
| Down | 0.150 / 0.150 | 0.220 / 0.158 |
| Left | 0.289 / 0.289 | 0.231 / 0.164 |
| Right | 0.296 / 0.291 | 0.249 / 0.173 |
| Up | 0.108 / 0.091 | 0.263 / 0.154 |

Home = `prototypes/p0a5-03/milo256.png` used by the Supper home yard in the exact source commit `96e602712fa921050628a1995422856ca11f1c15`. v002 = `prototypes/p0a5-04/art/roster-v003/atlas/milo/run.png` included separately in the portfolio comparison; the compact preview WebP is **not** treated as home.

- `comparison.png`: every pose at 48px.
- `comparison.gif`: exact loop timings, unchanged current home and optional trial shown side-by-side at 64px. No interpolation.
- `compare.json`: adjacent metrics, bounds and SHA hashes.

Reproduce (Python 3 + Pillow/NumPy), from repo root:

    python tools/milo-run-r2/build.py
    python tools/milo-run-r2/candidate_manifest.py
    python tools/milo-run-r2/compare.py

This changes no progression data, no yard roster/approved portrait, no site deploy, and no previously approved art hashes.
