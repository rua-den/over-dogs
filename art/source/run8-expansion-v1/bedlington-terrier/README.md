# bedlington-terrier · eight-direction Run source candidate

Silver-grey narrow terrier with a lamb-like forehead/topknot, slim waist, curling fleece, narrow muzzle and low tasselled ears. This adult breed was not a family-locked or playable dog.

Artist’s 48px sheet inspection: the back views hide the muzzle and show the rump/tail; the approaching diagonals show face/forefeet. The cream topknot reads near both ears; the true side profile keeps the arched waist. SE7→8 has the strongest extension and merits moving-yard review; E/W front/rear feet can overlap at 48px. No automatic visual-gait claim.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 37.7% | 8.3% |
| ne | 43.3% | 26.5% |
| e | 44.1% | 25.6% |
| se | 56.2% | 22.4% |
| s | 33.1% | 12.8% |
| sw | 36.9% | 36.9% |
| w | 48.6% | 31.0% |
| nw | 40.7% | 22.3% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py bedlington-terrier`, `sh verify-native.sh bedlington-terrier`. E-only history, if present, is part of these 96, not an extra 12 positions.
