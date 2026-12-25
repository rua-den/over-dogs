# bull-terrier · eight-direction Run source candidate

White barrel chest, distinctive convex egg-shaped muzzle, upright pointed ears, and a dark ear patch.

At 48px the two frontal ears and downfaced muzzle distinguish S from rear N. Side directions retain a compact torso and strong shoulder, and the rear diagonals show the near rump. NW12→1 is a notable 49.4% change and NE5→6 51.7%; keep these rhythm transitions in review despite correct direction and decode.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 27.1% | 10.7% |
| ne | 51.7% | 15.8% |
| e | 33.6% | 13.8% |
| se | 41.6% | 9.6% |
| s | 33.4% | 10.2% |
| sw | 39.6% | 29.3% |
| w | 47.2% | 24.4% |
| nw | 51.2% | 49.4% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py bull-terrier`, `sh verify-native.sh bull-terrier`. E-only history, if present, is part of these 96, not an extra 12 positions.
