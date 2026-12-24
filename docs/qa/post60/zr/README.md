# Z-R native sample: ferry, floating fields, afterstorm canal

Base is the exact tree of main `b3e01b764ba19fdb5cb840a740517c30decc73a7` (tree `5ba15f22d7affe3144b0a8c0670b7a7c8b306e3a`); tests run using official Linux Godot 4.8, not a human test, tested phone FPS or rights clearance.

- 61 (Bến phà): arrow marks water pushing a living actor one square up at turn end, if empty. It never chains, shoves through another piece or drifts after the decisive hit. Bọ bèo on a stake resists the flow. Cò Sương pecks the furthest dog in range. Compare native wet/dry runs with the same squad.
- 62 (Ruộng nổi): hold two stakes, with early drift interacting with the paths. 63 (Kênh sau bão): spread across columns. The eel shows its V fin and locks the most occupied column (proximity/left tie break). On its *next own turn*, the wake hits current occupants only, then dives into a free slot. Moving away results in a genuine miss, not aim following the chosen dog. No stage64, no alien/space encounter.
- Only existing temporary water/beetle/bird/toad art. No new final monster artwork, music, equipment or dog. Rewards follow the native first-clear formula (1320/1340/1360 rice; ten stones); no gear, fabricated fourth tier, bonus dog or shards in this sample. No modification to the original economy/drops.

## Reproduction

Set a fresh writable XDG_DATA_HOME, XDG_CONFIG_HOME and XDG_CACHE_HOME. `godot --headless --path game --import`, then run `godot --headless --path game --script res://tests/test_floodplain_current.gd` and likewise `test_floodplain_route.gd` and `test_floodplain_rules.gd`. Raw [current](native-current.log), [native UI](native-route.log), [isolated geometry](native-rules.log).

| Godot BattleScreen (same formation/build per stage) | ×1 / ×2 / ×4 | Current displacements | V signs / actual charges |
|---|---:|---:|---:|
| 61 | Won / won / won; 80 ticks | 8 | N/A |
| 62 | Won / won / won; 171 ticks | 7 | N/A |
| 63 | Won / won / won; 255 ticks | 8 | 6 / 6 |

Native UI traces/stats/HP/cells agree exactly with simulation, including the fixed threatened column on the board before the strike. Fixtures granted only legitimate prior clear rewards but did not play all first 60 battles in this test. A separate earned-journey harness should assess progression from a new save. In an early discarded draft, seven water cells at the boss choked the return path: all 12 formation probes lost. Retained three central arrows leaving both flanks dry, retuned only the new stage, and reran each UI speed. These measurements are not player retention data.

## Original 60 campaign parity

With two clean imports of the same Godot version, run `godot --headless --path /absolute/path/to/each/game --script /absolute/path/to/compare_old60.gd` ([script](compare_old60.gd)). Compared exact original/candidate reward-legal party builds, 60 stages × 3 formations. All 180 combined encounter/result/event-stream digests and final earned fixture state matched between the frozen main and candidate. Both complete stdout files were byte-equal, SHA-256 `b74efd385fcff8088e38a1c7fcfce65673e8164f3cd8993ed77c49412f608b12`; [raw common output](old60-traces.log). Compare like-for-like: the separate map/save change has its own versioned-save and gating checks.

## Integrated independent QC, map and persistence

Combined runtime local `7d77a3cf64d211cfca9c3ef16be546e99cea28e9` (exact stage61 remote `8a187994eb0ccd6afee8b78ef19161c4f6735d2d` tree plus stage62/63, all final engine changes and map boss marker). Follow-up test-only precision correction `e5c919174f859daaff92058760072fd216105bf8`. [Receipt](independent/final7d7-share.log), [actual route ×1](independent/final7d7-1.log), [×2 English](independent/final7d7-en.log), [×4](independent/final7d7-4.log): same earned fixture lineage, ticks 72 / 126 / 290, identical per-stage traces between speeds. #63 received 7 warnings, 6 real strikes (last warning can remain unexecuted on terminal strike). Separate loss/retry/reposition [receipt](independent/final7d7-boss-loss.log): same roster/stats, two losses, only positions changed to win, +1360 rice/10 stone and no duplicate grant. [Balanced earned source](../earned/README.md) independently found one win and two losses out of three real formations with no grinding after60.

- [Original 60 trace parity](independent/final7d7-parity.log) 180 encounters/21,642 ticks exact. [Old v4 decoder](independent/final7d7-downgrade.log) and [shorter stage61 v5 decoder](independent/final7d7-old5.log) each refuse future save read/write/archive/erase, preserve both files byte-exact. v4 backup remains through first v5 migration; take independent backup before upgrades. Never downgrade save in place.
- QC caught missing boss marker. #63 now carries presentation metadata, [actual native tile](independent/final7d7-real-boss-tile.log) shows Trùm/Boss 63, real portrait, 96px at VI/EN × 320/390/1280. Reward preview and actual native receipt remain 1360/10, no extra shard. First added regression [36/37](independent/final7d7-devreg.log) hit desktop layout float 96.00002 vs exact 96, corrected to approximate vector comparison only; [actual same test retake 37/37](independent/marker-retake.log). No visual/device judgment based on dimensions alone. Raw QA logs include only synthetic profiles, machine-specific scratch paths replaced with labeled placeholders.
- Known limitation: headless harness exits with pre-existing ObjectDB/resource warnings in some routes; no playback/human/FPS claim. Rights and new art remain separate. No authored stage64, no new dog/gear tier.

**Final independent verdict GO** exact test-corrected `e5c919174f859daaff92058760072fd216105bf8`: clean reimport, 12/12 acceptance runs including repository map-save 37/37. [Final condensed receipt](independent/final-go.log) SHA-256 `76d6ef8a348e2b1e8e3985a84c7a204694d7b2c6e630e03764b0ec68f03bb796`. Runtime identical to candidate above, 180/180 old traces still identical. No CI or physical-device claim.

**Full native regression: 59/59 files exit 0**, including marker retake 37/37, all legacy tests; [full suite log](full-suite.log). The suite began at 7d77a3c and the sole test-only precision correction was applied before that test was executed; independent final exact e5c9191 separately passed. Runtime code unchanged throughout.
