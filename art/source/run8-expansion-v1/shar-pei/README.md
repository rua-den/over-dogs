# shar-pei · eight-direction Run source candidate

Compact fawn body, tiny folded ears, heavy wrinkled head, hippo-like muzzle and tightly curled high tail.

At 48px, face-forward S shows the short broad muzzle; N has the curled tail and neck folds, no fake ground after the digest-gated floor 210. N remains visibly lighter than its adjacent fawn angles in the original painting: color continuity HOLD for a future playable wardrobe. E5→6 is the largest side change (54.2%), E12→1 41.9%; no full gait acceptance.

[Actual-size 48px inspection board](review48.png), clockwise N, NE, E, SE, S, SW, W, NW. Original transparent ImageGen masters: initial E references the existing project roster style board; seven independent headings reference E, never a flipped export. [Exact prompts](prompts.json); [frame bounds, hashes, source dimensions, pivot, weights and strip hashes](manifest.json). This source is not an added playable dog.

**Technical source PASS:** 8 direction masters × 12 positions. 96 unique at both 128px and 48px; alpha-gutter/edge checks. [Native Godot 4.8](linux-native.log) imported strips and observed all 8 timed loops, all 96 positions decoded distinct; ground pivot [64,116], 376ms loop.

| Heading | Largest adjacent silhouette delta @48 | Wrap 12→1 |
|---|---:|---:|
| n | 20.1% | 12.6% |
| ne | 41.5% | 22.9% |
| e | 54.2% | 41.9% |
| se | 46.5% | 18.9% |
| s | 28.4% | 23.1% |
| sw | 37.0% | 28.2% |
| w | 48.2% | 27.5% |
| nw | 38.7% | 36.5% |

These are adjacent silhouette mask changes, not foot-plant or motion acceptance. Source only: independent native graphical gait approval, live-yard travel and equipped gear fit, phone/Windows, and commercial rights unverified. No legacy body, family lock, gameplay or public Site change. Rebuild from parent: `python pack.py shar-pei`, `sh verify-native.sh shar-pei`. E-only history, if present, is part of these 96, not an extra 12 positions.
