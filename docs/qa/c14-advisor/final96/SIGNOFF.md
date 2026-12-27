# C14 independent Advisor — exact RC signoff (GO for gameplay, economy, native design & save)

Reviewed at 27 December 2026, Vietnam local time. Model lane: Astra 6.2 Ultra (Advisor). **Frozen product commit `96e42376b2962c72dc02e5a67c32337710fd8787`, tree `e13c38baccbd9874339d31a3dd1dc66e1dd45aeb`**, branch integration/c14-vuon-den. Baseline patch019 `5e94bcd4be024b4fcdc3182ed3b4c6aac54f2041`; pilot `27ba0a523cce3fb541cb2ca040c54be29970bc89`.

This is evidence only, not a product change or merge grant. No owner save used; generated progression fixtures, legitimately spent/earned receipts and actual battle simulations. Native engine Godot 4.8.stable.official.6b1d9928d. **NOT_RUN here:** actual final Web consumer route, native-device Android, Windows/controller, public host transfer, performance on user hardware, human retention. Those require separate QA/publisher or real-device evidence; my GO is not a substitute.

## Frozen source and repeated tests

Pilot→final changes additional terrain artwork, paired-lamp UI and validations, package compression effort, map/result localization treatment, qualification and regression harness. No authored encounter changes, combat timing or roster/gear costs after pilot. The only late_terrain difference adds a string-type schema guard before checking paired goal. Design's native 94e6→frozen delta only changes `campaign.json` C14 art_temporary to false, docs and test_ui_roster fixture; not renderer or input. No M1–82 progression/roster/reward tuning.

I checked out the exact hash/tree and imported the game, then independently reran prior scripts, without changing game code. `actual-native.log` is actual output.
- 522 assertions, 255 existing M78–82 cases (240 native encounter runs plus 15 real first-clear/repeat receipt checks, with additional recorded/unrecorded checks). Old battle+save trace signature `9837ce2a7319f600ba3ef7262cc1e2c63a2f939b3a53ca3978cf2bf2b9653620` exact across old patch019, pilot and RC. Full serialized output SHA256 `0ff4e49acde5d96ee1d14b471ebb674dd6b06232e41cbffe502a29d2bd952175`.
- Independent rule oracle repeated: 12,742 checks across 964 authored M83–86 layouts, includes 140 recorder-off A/B; zero violations. Each of three organically approximated reference parties built from earlier roster (level 26–27, no new spending in these stages) can conclude M86 with distinct lawful holders and support/repositioning. M85 used 189 true gust-affected holder ticks across cases. One trace holds 9/20, resets at tick104, wins at130 after three actual displacement events. M84 uses the cumulative hold logic; its nine legitimate 90s deadlines are not paired-repair timeouts.
- Broader 7,367 real paired encounters across 5 rosters including optional Đốm; 3,489 wins and 3,878 legitimate KO outcomes; zero unintended timeouts. 1,256 enemy wipes; no observed post-wipe stranding. Smaller parties face appreciably more pressure. Balance observations are simulated formations, not a population/human win rate. No roster gate or economy penalty needed.
- Independent synthetic boundaries repeated, 22/22: exact matching cells, cardinal adjacency, continuous reset, guest/unassigned exclusions, 20th-tick vs KO/timeout, wrong/diagonal neighbors, no wipe shortcut.
- Actual final eight-save roundtrip plus six injected interruption points: 262/262, no duplicate reward. First four interruptions restore M85 then permit actual new canonical M86 receipt; final two already M86. Old patch019 opens later progress as read-only newer, returns ERR_UNAVAILABLE on write, preserves main/backup/tmp bytes; exact RC reopens and restores M83/M86, ownership, team and gear. This is not a claim that old code plays new saves.

The exact pilot case and mass JSON outputs match byte-for-byte:
```
c5ad7cbd638ad799994bc085a91dbeed8eed949325d3f07c1952e62b5256f2af
435fc084bc008d345ddf78f86d32447a62ef21748c24b472664e5f196abe269b
```
Script/source and raw per-case data: [pilot gameplay evidence](https://github.com/rua-den/over-dogs/tree/3fb4d5c61f89b2a295004d7d848d43aae506a7bd/docs/qa/c14-advisor/pilot27); [rollback scripts and report](https://github.com/rua-den/over-dogs/blob/17b2a52bbcc4d14bc1fae3ff083929b5b983ac6e/docs/qa/c14-advisor/pilot27/ROLLBACK.md). Final rerun of the recovery harness only changed its external temporary directory constant (fresh independent saves).

## Independent reading of actual native visual evidence

[Actual Godot X11 captures, run 52122083328, 94e6ccd4](https://github.com/rua-den/over-dogs/actions/runs/52122083328). 108 originals and 2,465 checks, four measured reset transitions. Verified capture SHA manifest 5029a1823eec8144b7399ddb3832195defd700abcbb32b1ee8ce656d04217969 and source identity. I viewed representative 320 VI/EN and 412 VI/EN originals, not mockups:

| Native frame | Reading |
|---|---|
| vi-320-M83-map, unassigned | Orchard courtyard, upper-right roof landmark, visible route and selected chapter. Both start marks distinct (gold round, cool diamond); no start without correct assignments. |
| vi-320-M85-ready | Actual gust arrow pattern legible against quiet terrain, selected pups carry matching small badges without replacing their identity; 6-second meter and all controls fit. |
| en-320-M86-interruption | Reset reads 0/6; observed foe approach shown as short corrective instruction, marks stay visible. |
| vi-320-M86-lost-result | Defeat explicitly names diamond keeper and suggests cover, retry/yard/stats buttons fit. |
| en-412-M84-won-result | Different 20-second cumulative stakes objective and bilingual result preserved; not presented as two-lamp goal. |
| vi-412-M86-epilogue | Closure is short, fits; resources and existing team shown, no additional dog or new payment prompt. |

Prior capture says temporary background while candidate final explicitly removes that flag after accepting original art. Do not mislabel the 94e6 capture as exact final framebuffer; no renderer change after it. No visual blocker in reviewed native evidence; map's upper-left/scroll portions and real touch path also QA lanes. The base map still uses some existing foe stand-in art. Art scope does not silently upgrade them.

## Verdict

GO in Advisor scope, no major/blocker. Keep one integration owner. Require actual exact final native + actual WebGL evidence and size/pixel verification from their dedicated lanes before merge/publication. Do not infer this from my simulator tests. Optional next-minor backlog: the final receipt's generic “Đi tiếp” leads to completed map M86; consider a more specific “Về sân”/“Xem bản đồ” for future closure polish, not a softlock or extra payment. No user device claim.
