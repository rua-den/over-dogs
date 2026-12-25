# boxer · eight-direction Run source candidate

Fawn square muzzle, dark face, white collar/chest and pale toes, natural folded ears and strong shoulder.

Actual 48px review found grey ground residue glued under N feet at the default raw alpha cutoff, despite all unique technical frames. Inspected original at cutoffs 112/144/160/176; source-alpha.json freezes 176 on only the original N digest. Clean white paw/collar markings remain, fake grey ground is gone. N wrap fell to 6.5%; NE12→1 is still 54.3% and held for rhythm review.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 30.1% | 6.5% |
| ne | 54.3% | 54.3% |
| e | 41.8% | 39.8% |
| se | 44.9% | 35.1% |
| s | 36.7% | 12.9% |
| sw | 37.8% | 37.8% |
| w | 41.9% | 35.4% |
| nw | 44.4% | 33.1% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py boxer`, `sh verify-native.sh boxer`. E-only history, if present, is part of these 96, not an extra 12 positions.
