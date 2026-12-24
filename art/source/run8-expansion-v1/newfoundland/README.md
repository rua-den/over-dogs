# newfoundland · eight-direction Run source candidate

Massive chocolate brown water dog with broad head, hanging ears and heavily feathered sturdy legs.

The broad, dark face in S and rounded tail in rear N separate the square frontal views. Coat hides some toes and dark red-brown mane has low contrast; test yard and gear. Original S was fully intact: cut at true measured 52px row gap rather than the arbitrary mathematical line. The strongest seam is NE12→1 31.6%.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 21.9% | 5.7% |
| ne | 31.6% | 31.6% |
| e | 26.4% | 20.9% |
| se | 34.0% | 13.6% |
| s | 24.3% | 18.8% |
| sw | 27.2% | 11.6% |
| w | 33.1% | 16.9% |
| nw | 26.0% | 19.9% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py newfoundland`, `sh verify-native.sh newfoundland`. E-only history, if present, is part of these 96, not an extra 12 positions.
