# Patch028 • ordinary Cua San Hô native visual receipt

**KEEP / scoped visual GO** for the ordinary reef crab's dedicated 4-direction, 2-pose idle atlas. This decision does not cover release, Web, a physical phone, player acceptance, or other species' placeholder art.

| | Before | Candidate |
|---|---|---|
| Product | `9a173848545675b8cdd06aaf6a1ebdaf4ed58f08` | `7c3ae9e639c33e5650ef89a0ace4b1233af18fb9` |
| Game tree | `b278ec2eb9f2d06cda430abd9a04b72a1a73b01d` | `cd0d94b89fbc50e6f4d1229d4e33073d1a1da91b` |
| QA ref | `63aa333e3354eb98dda282dc87eb06fa26f53cc1` | `019a93393f2872e6b57848e5746bb16e05d08765` |
| Native PNGs | [18046452561](https://github.com/rua-den/over-dogs/actions/runs/52288164977/artifacts/18046452561) | [18054372320](https://github.com/rua-den/over-dogs/actions/runs/52306676197/artifacts/18054372320) |
| Native assertions | 1,363 passed | 1,411 passed |

Same capture script SHA-256 `cda2d67455b56e1a6dd10821454ab4f5e2a12936ca8caf99f493134ad3979498`, official Godot 4.8.stable.official.6b1d9928d, native X11/GLES via Xvfb. Each archive's 96 PNGs were independently rehashed against review.json. Candidate packed PNG `12f819084808e3645bb7ee755a9979d1ef7682f72d5abdeb9f53467329809dd1` from archived source `ebf6a80f166e9f9cab749d05142ac5633bb92f9a`. No regeneration or new locomotion/attack artwork.

- **Actual game scenes (90 frames per build):** VI 320×568 and EN 412×915. M67–75 have 16 ordinary crab placements per pass (2/2/2/1/2/2/1/2/2). Compared matched action screenshots across all nine stages, plus M69 map/formation/fight/hazard. The low, russet, speckled shell and front claws replace the ceramic pot. Its footprint, ground marker and bars remain readable beside bosses, hold posts and hazard fields. At M69 tick 12 both ordinary crabs in cells 11,13 show the existing slam using idle poses 1,0; this is **not** authored Bite or Run. Down/left/right appeared naturally in the recorded campaign sample; up did not.
- **Directed native production components (6 separately labeled frames per build, not gameplay):** compared both 34 and 48 physical px on coastal, ice and orbital ground. The rear reads by the uninterrupted back of the shell without front claws; side-facing claws point outward on the appropriate side. The two idle poses keep ground contact and pivot, without a noticeable vertical hop. The brown field-crab / coral-crab color difference is subtler at 34px than at 48px. No rework required for the scoped silhouette gate. These are window dimensions and measurements in a desktop renderer, not phone hardware tests.
- **Controls:** all 12 M30/M55 scene PNGs were byte-identical across commits. Sibling species rows in all six component pairs were pixel-identical. Route metadata matched, and paired frame metadata matched after excluding expected crab atlas/crop/idle-frame changes and image hashes/color counts.
- **Exact witnesses:** VI M69 map `2412930a87deb6dfb4a778ac73b87fb6405d8841c1ff6588a7879041f00d132f`; VI M69 natural action `564a244d8787862091f3581add81d1897c5b8d4fcedbeafb0ed1b8df03caa9c9`; EN M69 hazard `d923b7a0af2c5ad13e0f6305c72244535a00941e939011db2121ea35eb7b2dbb`; orbital 48px component `00f7602c9516715b32a2ccacbf4f8dbfe59728e6b9422dde5911020ff4e526cb`.
