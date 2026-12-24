# bergamasco · eight-direction Run source candidate

Large grey-brown sheepdog with flat, layered matted flocks rather than the pale Komondor cords; dark muzzle and pale toes.

In actual 48px sources the long irregular flocks and lower head separate the breed from cream Komondor. Original S contained a partially transparent checkerboard: cutoff comparisons at 176,192,210,224 selected only this incoming digest at 224; no visible checker remains on feet/fur. E reads a little darker, toes are partly occluded; validate contrast before deployment. Largest E change 40.6%, largest wrap SW 28.4%.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 22.2% | 15.7% |
| ne | 25.2% | 24.3% |
| e | 40.6% | 14.0% |
| se | 27.9% | 10.9% |
| s | 20.6% | 18.1% |
| sw | 28.4% | 28.4% |
| w | 35.0% | 16.1% |
| nw | 39.0% | 16.2% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py bergamasco`, `sh verify-native.sh bergamasco`. E-only history, if present, is part of these 96, not an extra 12 positions.
