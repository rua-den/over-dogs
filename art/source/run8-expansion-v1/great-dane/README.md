# great-dane · eight-direction Run source candidate

Tall lightly built slate-grey dog, large square muzzle and natural drop ears, deep chest and long legs with pale feet.

Dane's drop ears and broad square front differ from the grey Whippet. N/S are narrow and darker, while S still shows a pale chest/feet; low contrast must be tested on busy ground. NE9→10 62.5% and W7→8 62.4% are marked transition holds. Native decode is not ground or gear clearance.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 40.3% | 29.1% |
| ne | 62.5% | 48.7% |
| e | 50.8% | 44.9% |
| se | 52.3% | 16.8% |
| s | 46.3% | 19.2% |
| sw | 57.1% | 39.6% |
| w | 62.4% | 36.2% |
| nw | 50.4% | 37.1% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py great-dane`, `sh verify-native.sh great-dane`. E-only history, if present, is part of these 96, not an extra 12 positions.
