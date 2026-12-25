# airedale-terrier · eight-direction Run source candidate

Wiry black saddle with tan rectangular bearded muzzle, high carried tail and folded ears.

At 48px the dark saddle forms a rear stripe under the ear pair on N; the front S has a tan bearded muzzle. Side legs and high tail read separately. NW12→1 is the largest local NW change (48.3%) and warrants rhythm review. Keep actual moving/gear acceptance separate.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 45.9% | 9.5% |
| ne | 47.4% | 27.2% |
| e | 46.6% | 29.5% |
| se | 41.7% | 37.7% |
| s | 34.1% | 17.4% |
| sw | 45.6% | 20.8% |
| w | 44.8% | 21.6% |
| nw | 48.3% | 48.3% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py airedale-terrier`, `sh verify-native.sh airedale-terrier`. E-only history, if present, is part of these 96, not an extra 12 positions.
