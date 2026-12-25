# pharaoh-hound · eight-direction Run source candidate

Lean russet, long straight muzzle, notably tall triangular ears and long tapering tail.

At actual 48px, russet and upright ears hold in all directions. W's original low-alpha cloud was kept in the master; its twelve complete body components are uncut in the delivered strip (source-cleanups.json). Rear N / front S clearly separate, but NW12→1 62.6% is a marked seam; W9→10 61.7% and SW12→1 52.6% require gait work. Not selected for live animation.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 41.9% | 9.5% |
| ne | 51.7% | 46.8% |
| e | 54.3% | 37.1% |
| se | 48.0% | 43.1% |
| s | 35.7% | 10.8% |
| sw | 54.5% | 52.6% |
| w | 61.7% | 37.2% |
| nw | 62.6% | 62.6% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py pharaoh-hound`, `sh verify-native.sh pharaoh-hound`. E-only history, if present, is part of these 96, not an extra 12 positions.
