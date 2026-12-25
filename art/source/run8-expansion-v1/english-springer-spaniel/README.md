# english-springer-spaniel · eight-direction Run source candidate

Chestnut-and-white field spaniel, moderate athletic frame, long soft ears and white feathered tail and feet.

The bright chest and near white foreleg separate forward diagonals from less face-visible rear diagonals at 48px. The paired S ears flank a white blaze; N shows back patches. Largest E change is F9→10 46.9%, W6→7 45.4%, and largest wrap 31.4%. Avoid certifying ground contact solely from those numbers.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 34.9% | 17.8% |
| ne | 31.9% | 18.3% |
| e | 45.9% | 31.4% |
| se | 42.1% | 15.3% |
| s | 25.9% | 9.1% |
| sw | 39.9% | 17.2% |
| w | 45.4% | 25.9% |
| nw | 36.3% | 21.1% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py english-springer-spaniel`, `sh verify-native.sh english-springer-spaniel`. E-only history, if present, is part of these 96, not an extra 12 positions.
