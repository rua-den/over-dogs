# Chapter 12 – Không gian sâu ground
Status: PIXEL_QA_GO · First actual native ImageGen call succeeded after reset at 13:38 ICT. Raw archived, real board+corrected map preview independently accepted; final native gate pending. Original quota failure below retained as history. Owner asked genuine ImageGen; do not substitute another provider. 
## Why
Main 0bc30ca723c50f9ea79d2858c3aaa7d80c8e86db has authored stages 76 Vườn bào tử, 77 Cổng bụi sao, 78 Tổ mẹ. All use the rural kiln background, unrelated to the actual chapter theme. Chapter12 art_temporary=true and map_art=res://assets/bg/san-lo-gom.webp. Board.CHAPTER_BACKGROUND[12]="san-lo-gom". Reuse of stages/game balance unchanged; no new chapter/content gate or mechanics.
## References pinned to main
All originals below are verified exact matching git blobs between current main 0bc30ca and checked-out c755ac9. The reference input PNGs are exact RGB decoding of each 640² WebP, with no painting/edit.
| Ordered input name (PNG created from game/assets/bg/<name>.webp) | Source blob | PNG SHA256 |
|---|---|---|
| san-lo-gom | aa4856a33df757168c9a6c2957f5382f924d5c39 | f5bce3ca768e46c087f00d094c7467e56b00bce91675bdd4bd568ecfcc43b49e |
| ground-ben-nuoc | faf81d144d55fdaf779ae92b22ce10f8ba170c81 | 08eba72ad51dcc3f67ef2cb2044b62488229d35d97d101af31d0295e6a10b02d |
| ground-ngo-tre | a77524f18b9efd3e69a44ff2aa0d6b7b719ac5d5 | 400cc3826b19152f3acab83e88d761e0d0c562e8c345e0cd25ef8dacd2680495 |

src runtime board.gd blob d4c3bf6eef2f7e1a663d9976ac7d894edfe7502b and campaign.json cf60b781cbb3541187f391ea88ea1e511c65616d. Board draw chooses max(width/texwidth,height/texheight); horizontal centered crop, **vertical top aligned** y=0; uses linear+mipmaps. 5×6 grid is drawn at runtime (square cells, stage-specific terrain indicators). Map loads chapter map_art and applies chapter TINT. Native map uses same reference background. Preserve existing semantics; future art-only review then OC can update board and map paths together and remove temporary flag only after actual acceptance.
## Art and validation gates for resume
One native ImageGen request with prompt.txt, refs in order above, transparent_background=false. Keep exact raw and source and hashes; crop/scale uniformly to the existing 640×640 WebP texture (quality85–95 or lossless, only after visual check). No resizing per crop, no geometry or passability baked into picture; the actual Board already draws grid and hazards. Static matte low-contrast dusty violet slate ground, sparse biome-specific outer perimeter. Judge same-style pixel density, calm readability at typical mobile board sizes 320×568 / 360×640 / 412×915 and actual playable board dimensions, not the entire window. Compare before/after on exact stage 76–78 with unchanged team, foe roster, map nodes and overlays, both deployment and battle/hold. Ensure existing cyan/gold/red signals, 5×6 grid and white text readable, no confusion with fake obstacles; real Godot renders needed. Verify exact original engine source unchanged except approved background paths and temporary flag after gate. Android physical test and framebuffer NOT_RUN in this failed attempt.
## Actual failed run
```
HTTP 429 Too Many Requests
{"error":{"type":"usage_limit_reached","message":"The usage limit has been reached","plan_type":"team","resets_at":1798267014,"eligible_promo":null,"limit_window_minutes":300,"resets_in_seconds":15082}}
```
Reset reported 2026-12-26 06:36:54 UTC (13:36:54 ICT). No repeat generation, no produced visual. Keep prompt/brief as source only, do not mark as art done.

## Successful native request after reset
One call only. Exact prompt: [imagegen-call-prompt.txt](imagegen-call-prompt.txt) (original prompt + one appended crop refinement). Ordered RGB refs: san-lo-gom.png, ground-ben-nuoc.png, ground-ngo-tre.png (hashes above), transparent_background=false. Result native PNG data URI, no output_hint. [Raw master](imagegen-master.png) 1254×1254, 1,610,862 bytes, raw SHA-256 `0e15649165dd9e1d42801f4e06bc4a89296f353e1f9a7d47b485cf359eae1a88`, Git blob `b826a8a325805fda17ef458fe893c731a6d35a9d`; archived at `8112f3ac3d2a7dfc1a844bd16c5971f32011a752`. No claim of native frame approval until actual map/board preview accepted.

## Actual map crop correction and approval
Original native preview 85dac43, [28 actual images](https://github.com/rua-den/over-dogs/actions/runs/51910842467): Board GO, Map HOLD because original top 15% skyline entirely cropped by actual parallax/tint. A separate map-only crop was made from the same raw master (994,0,1254,260); no additional generation and no code/layout/tint change. [Corrected native preview](https://github.com/rua-den/over-dogs/actions/runs/51911461373) ff62d602: actual 28 images, 767/767 assertions, Design and independent QA visual GO both board + map, all 22 Board captures decoded pixel-identical to first preview, all six actual maps readable and distinctive at 320 VI and 412 EN. Independent broad 1,405 checks, 8 C12 map records and 6 M76–78 boards only texture path changed; no geometry, scroll, CTA or actor changes. Final test/branch qualification to follow. This is playtest art evidence, not commercial/physical device approval.
