# australian-cattle-dog · eight-direction Run source candidate

Compact blue-speckled grey cattle dog, upright ears, tan legs and asymmetric dark facial mask.

At 48px the mottled grey back vs the cream-and-tan front is clearer than ear shape alone. All corners retain nose side and distinct heel facing; E9→10 50.1% and SE6→7 51.8% are marked local changes despite smooth SE wrap (8.7%). Verify contrast on noisy yard textures.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 23.0% | 15.6% |
| ne | 34.4% | 24.7% |
| e | 50.1% | 29.7% |
| se | 51.8% | 8.7% |
| s | 32.0% | 18.5% |
| sw | 37.7% | 11.9% |
| w | 47.6% | 30.0% |
| nw | 39.4% | 18.3% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py australian-cattle-dog`, `sh verify-native.sh australian-cattle-dog`. E-only history, if present, is part of these 96, not an extra 12 positions.
