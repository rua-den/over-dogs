# Team formation: independent visual acceptance

**Scope.** This reviews the native **Battle team / Đội ra trận** screen, reached using the Yard's Team button. The canonical release baseline offered a checkmarked roster; moving dogs was possible only later in the battle setup. This change exposes the playable five-column, three-row allied half of the field while choosing the team. The original owner screenshot was not copied into this branch or CI.

| Build | Actual native review |
|---|---|
| Release baseline `e0672f51cce7d427f9084bdf901622d3bdf21eac` | [140 checks, 15 whole-screen PNGs](https://github.com/rua-den/over-dogs/actions/runs/52268384431) |
| First prototype `c6c9a136` | [550 checks, 15 PNGs](https://github.com/rua-den/over-dogs/actions/runs/52268818118); board correct, small dogs and hidden synergy at narrow widths. |
| Intermediate `52c967a4` | [Native full-screen pass](https://github.com/rua-den/over-dogs/actions/runs/52269558534) then [all-avatar inspection](https://github.com/rua-den/over-dogs/actions/runs/52270197068). Enlarging every drawing to the same size clipped the tops of **Tuyết, Milo, Đậu, Mây, Đốm** at 320; Milo's loan badge also shared one nontransparent screen pixel. This intermediate revision did **not** get the visual GO. |
| Corrected `86fb47a21ae67ddc8419bd21de39d2c918aec15d` · game tree `b278ec2eb9f2d06cda430abd9a04b72a1a73b01d` | [908/908 checks, 17 whole-screen PNGs, 32 actual occupied-cell PNGs](https://github.com/rua-den/over-dogs/actions/runs/52270530089). **Visual GO** |

## See it

- [Vietnamese: 320×568, previous screen → move Vàng to the left → actual saved cell in Battle](compare-vi320.jpg)
- [English: 412×915, same pointer sequence](compare-en412.jpg)
- [All 13 dogs: two real idle poses per owned dog and three borrowed dogs](fit-all13.jpg)
- [Five corrected silhouettes and borrowed Milo, before versus after](fit-correction.jpg)

The boards are genuine native Godot frames. Only the external contact-sheet headings, padding and image encoding are added; no dog, board, text, or game pose is reconstructed. The contact sheets are not substitutes for the lossless PNGs and per-frame checksums in the run artifacts.

## Checks and controls

- Unmodified game checkout, Godot `4.8.stable.official.6b1d9928d`, actual X11/GLES framebuffer, native button events. Tested VN 320×568 and EN 412×915 with five owned pups; VN 412×915 and EN 320×568 with two owned and the three actual loan pups; VN 1872×1079 as a wide control.
- The saved initial cells are `[22,16,18,25,29]`. Tap Vàng, then cell 20. Back cancels the draft; repeat and Save, and the actual campaign setup opens at `[20,16,18,25,29]`. Roster order and guest identity match. No difficulty, rewards, or combat changes are inferred from a placement review.
- All 15 allied cells and the Save action fit without obscuring each other at first paint. At 320×568 the smallest cell is **58.7×46.1 physical pixels**. Front faces the opponent; short hints and compact synergy retain the priorities in `prototypes/game-map/screens.js` C3 (board first, synergy and reserve nearby).
- Scrolling to Đốm in the existing earned M90 test save (11 dogs) keeps the field visible; a tap on the occupied cell replaces its pup. This is **not** the owner's save and the review does not claim a new 90-stage playthrough.
- Per-art fit: identical native game controls, authored sprite resource, pivot and filtering. For both idle phases compare nontransparent source bounds transformed by the actual DogView, then compare the real occupied native cell against the same native cell with only its dog hidden (independent changing-pixel witness). All 13 canonical identities are rendered in a disposable UI capacity fixture; three genuine borrowed dogs (Milo, Bắp, Lạp Xưởng) are checked with their rendered badges. Minimum measured visible-body margin over all 32 samples: **2.15 physical px**. Nontransparent badge/body overlap: **0 px**. No sprite files were modified by the harness.
- Independent scope limits: actual physical Android, hardware GPU latency and an unaided player usability study **NOT_RUN** on this lane. Subjective quality is not a retention or performance claim; Chromium touchscreen/cold-reload gates are separate from this native visual evidence.

The native runner reports unsupported V-Sync with software GLES; its shutdown reports two retained resources, as on baseline. No script error in the interaction or capture gates. No claim of deployment is made by this independent report.
