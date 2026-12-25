# afghan-hound · eight-direction Run source candidate

Long pale golden silky curtain coat, dark narrow muzzle, low hanging ears and fine tail with ring tip.

At 48px the face-on row shows dark muzzle and the rear row the closed curtain over the back. The slim limbs are partly hidden by flowing coat, particularly front and rear; no foot-contact approval from this still. All four diagonal nose sides / body aspects agree. NW F5→6 changes 49.8%, E F8→9 48.7%; NW wrap is 32%.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 34.0% | 20.1% |
| ne | 30.3% | 15.7% |
| e | 48.7% | 20.7% |
| se | 30.3% | 17.4% |
| s | 30.0% | 13.5% |
| sw | 46.1% | 15.9% |
| w | 35.5% | 16.3% |
| nw | 49.8% | 32.0% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py afghan-hound`, `sh verify-native.sh afghan-hound`. E-only history, if present, is part of these 96, not an extra 12 positions.
