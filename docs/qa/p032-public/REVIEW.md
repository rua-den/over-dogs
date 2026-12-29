# Public release QA: 29.12.2026-patch003
**GO.** Public Site version 45, source `c856a29681ec9b20d2482e71e0a7ec44ace81215`. Unauthenticated normal HTTPS. [Hosted Chromium run: 3/3](https://github.com/rua-den/over-dogs/actions/runs/52465918472). No changes to main, product code or owner data by this QA lane.

| Route | Result | Evidence |
|---|---|---|
| Fresh, reduced motion | Vàng adopted, fed and coached; placed dog, defeated M1, recruited Mực, returned to Yard, cold reopened the same save | [16 real frames and receipt](https://github.com/rua-den/over-dogs/actions/runs/52465918472/artifacts/18121138493) |
| Fresh, normal motion | Same complete flow in a separate untouched browser profile | [16 real frames and receipt](https://github.com/rua-den/over-dogs/actions/runs/52465918472/artifacts/18121826243) |
| Earned M90, Vietnamese touch | Preview stays v5; first W1 win commits before Next (+470 rice/+3 stone), W2 adds +490/+3, cold resumes at W3 without another grant | [15 real frames and receipt](https://github.com/rua-den/over-dogs/actions/runs/52465918472/artifacts/18121097530) |

The mature route initialized a separate browser's local storage from the committed earned M90 QA fixture before startup. The two fresh routes had no injected progress. Actual Godot + WebGL2 (software renderer); no game methods invoked to force wins and no public server mutations. PCK loads verified against SHA-256 `c94730c725ab16205295604949a72f16c331b76f260c11aab0823bb9a5603fce`, 23,352,976 B. Primary release ZIP verified by CRC, all ten members and SHA-256 `0ebdc151151d1ad9feab11b9366f7bc6ec5473a77f6a42b5c9b450bd7912da2d`.

## Recovery rehearsal
Godot 4.8 loaded exact new/old/new distributed PCKs against one disposable profile. An ordinary save preserved the original v5 body. The first W1 win committed v6; a deliberately failed save was retried once. Public patch027 detected the higher version, refused a write, and left both save files byte-for-byte unchanged. Returning to the v6-capable package restored the exact W1 wallet, then W2 paid only once. Do not roll back live play to patch027 for v6 users or clear browser data. Keep the verified v6-capable package for recovery at the same origin.

Independent local receipts: genuine M90 W1 tick 37, W2 tick 44; wallet 24,100/160 → 24,570/163 → 25,060/166. Fresh native checks: 116/116 receipt/store, 96,208/96,208 generator, 103/103 UI wins, 94/94 save failure/retry, 145/145 first-fight coach. An additional native timing stress had two over-150-ms witnesses under shared CPU contention; isolated same-PCK rerun passed 1,590/1,590. Local browser retry addressed a screenshot timeout and RAF wait on the shared runner; the independent hosted public cases passed.

Physical Android, Windows hardware, and human acceptance: NOT_RUN. Browser images do not certify hardware frame time.
