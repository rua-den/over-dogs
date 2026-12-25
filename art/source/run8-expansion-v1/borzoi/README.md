# borzoi · eight-direction Run source candidate

Long narrow muzzle, arched lean back and feathered cream coat with russet saddle.

At 48px rear view shows saddle and culottes; S unmistakably shows the narrow face between the feathered ears. E and W are long spreading sighthound profiles. SE original cloudy outer alpha was removed only under the raw digest gate; complete limbs, tail fringe and ears kept; inspect original and final separately. Largest transitions are W6→7 and SW1→2 at 46.0%; all wraps at or below 31.8%.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 32.8% | 31.8% |
| ne | 36.2% | 30.4% |
| e | 39.3% | 29.0% |
| se | 35.9% | 12.9% |
| s | 30.8% | 18.9% |
| sw | 46.0% | 29.6% |
| w | 46.0% | 16.5% |
| nw | 40.9% | 13.7% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py borzoi`, `sh verify-native.sh borzoi`. E-only history, if present, is part of these 96, not an extra 12 positions.
