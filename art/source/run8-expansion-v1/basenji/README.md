# basenji · eight-direction Run source candidate

Compact red and white body, upright pointed ears, forward wrinkles and tight white-tipped tail coil.

Native-size bare stills show the white chest, mask and tightly coiled tail opposite the rump. W12→1 jumps 68.6% (extended→collected), NW12→1 54.1%, and E11→12 61.6%. HOLD W/NW/E cadence for targeted follow-up; technical decode and source completeness do not override this.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 33.0% | 10.6% |
| ne | 51.9% | 26.8% |
| e | 61.6% | 26.6% |
| se | 55.3% | 28.5% |
| s | 36.7% | 22.1% |
| sw | 43.6% | 27.0% |
| w | 68.6% | 68.6% |
| nw | 54.1% | 54.1% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py basenji`, `sh verify-native.sh basenji`. E-only history, if present, is part of these 96, not an extra 12 positions.
