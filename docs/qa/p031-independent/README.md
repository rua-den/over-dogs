# P031 Wave 2 — independent QA

**Private candidate GO**, source `383e00bdb5ed643e8d2c4d3cffbbbee0dcf56b8c`, game tree `5572e590578a9ec98432fab83ef1d1fee3ac9975`. Baseline `c55df899737c2651e452212ec2486346bc5e718c`. No product changes or public deployment by this QA lane.

## Visual comparison — actual Godot WebGL2, VI 320×568, same earned v5 M90 fixture

| Before | After |
|---|---|
| ![Before team](before-team.png) | ![After team](after-team.png) |
| ![Before inventory](before-bag.png) | ![After inventory](after-bag.png) |

- Team: 9 complete roster cards (previously 6), same board 5×3 pinned, full details available via explicit action. [Detail](after-details.png).
- Inventory: grid y=227.20 rather than 260.92 physical pixels. Five complete rows retained; VI320, EN412 both tested. EN412 y=293.17 instead of 336.68; eight rows. Category switch is a selected slot, not a filter or purchase. [Selected category](after-bag-category.png).
- All these PNGs are original browser framebuffer captures, not generated visual mockups. Actual native frame matrix is maintained by Design/Dev separately.

## Execution

- Exact candidate independent suite **141/141 PASS in one sweep**. Previous interim candidate failures were not discarded: initial six directional modal focus escapes corrected; interim 76px long-name containment corrected to 82.
- Additional 448/448 independent actual-input Godot headless assertions across VI320, EN412 and desktop VI. Active/bench/loan tap and drag, blocked refusal, signed synergy, modal keyboard confinement and exact duplicate-focus restore; atomic Team save failure and retry; 100 cells, billion-stack bounds; explicit category upgrade, cost 45 stones; actual unequip and one nontrivial Quick Equip. Native headless probe teardown resource warnings are documented; not a native pixel claim.
- Both actual Web routes strict positive full-body PCK check across two cold GETs each. Release VI320 touch, debug EN412 mouse, 36 real PNGs and existing same exact IndexedDB transaction/cold state as baseline. Earlier intermittent CDP ERR_ABORTED attempts are retained in receipt; untouched package retried with strict assertion, no interception, proxy, or cache workaround.
- 130 all old battle traces (campaign91, tower30, weekly3, expedition6) byte-exact. PCK release and debug both `c7c5318f2931cf50bb52ba4cdd8b911c49c58a478ae7b3fba8bd3c991253b8f5`, 23,350,208 bytes (+4,192), 649,792 bytes under soft 24 MB, 399,792 above 250 kB reserve; all 299 CTEX and UID index unchanged.
- **Physical Android, physical Windows, public deploy: NOT_RUN.** No claim of human retention or touch hardware certification.

[Sanitized independent receipt](receipt.json) · [130-trace digest evidence](parity.json)
