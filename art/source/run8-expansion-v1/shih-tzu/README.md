# shih-tzu · eight-direction Run source candidate

Low apricot and cream short muzzle, long moustache and ear fur, broad skirt, curled plume over the rump.

At 48px, the S muzzle and moustache face us while the heavy rump fringe and plume face away in N. The four intermediate diagonals show the correct nose side and front/rear aspect. W maximum is only 15.1%; the skirt obscures paw contact and may make W look like sliding, despite 12 unique poses. Needs in-motion review, not a foot-placement PASS.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 25.1% | 10.3% |
| ne | 32.9% | 11.2% |
| e | 27.8% | 14.2% |
| se | 32.6% | 13.4% |
| s | 26.0% | 26.0% |
| sw | 25.2% | 22.4% |
| w | 15.1% | 8.0% |
| nw | 26.0% | 11.7% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py shih-tzu`, `sh verify-native.sh shih-tzu`. E-only history, if present, is part of these 96, not an extra 12 positions.
