# chow-chow · eight-direction Run source candidate

Compact red-orange spitz with round lionlike mane, small upright ears and full curled tail.

S shows its small dark muzzle inside the round mane; N is dominated by curled tail and shoulders. The similar warm ruff and rounded body can disguise feet in a distant yard. All eight wraps are below 23%; E7→8 is the largest E change at 43.6%. Review movement against warm ground before fitting.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 18.8% | 11.8% |
| ne | 33.0% | 22.8% |
| e | 43.6% | 11.8% |
| se | 27.1% | 8.9% |
| s | 34.7% | 8.8% |
| sw | 31.7% | 18.5% |
| w | 35.4% | 18.8% |
| nw | 34.3% | 16.2% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py chow-chow`, `sh verify-native.sh chow-chow`. E-only history, if present, is part of these 96, not an extra 12 positions.
