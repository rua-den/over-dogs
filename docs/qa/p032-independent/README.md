# P032 Wave 3 — independent QA

**Private candidate GO**, exact `29a870baf06e59c5febeaaff10807daf37cf596b` / game tree `de2df3fdb6d036ad5a7c208c3efa59a0cba5702e`. Baseline `ccf0b61929cec0d35e20c5fb963d5910bf385a72`; all 12 changed game blobs independently checked against remote. No product edits, no public deployment.

## Genuine WebGL2 comparison (same tracked M90 fixture, 320×568 VI)

| Before | After |
|---|---|
| ![Before profile](before-profile.png) | ![After profile](after-profile.png) |
| ![Before settings](before-settings.png) | ![After settings](after-settings.png) |

Before frames from Design's exact P031 official baseline PCK c7c5318f…; after frames from independent actual P032 release touch route with strict full positive PCK body before input. No generated mockups.

- Profile: four actual read-only gear slots visible around real equipped hero, pinned at physical bottom143.775px; current skill/stat content intact. SkillDetails y295.54, card bottom436.65, previously approximately301/442. [Read-only tier40](after-tier40.png).
- Settings: language y76.325 vs177.5, audio y145.55 vs248.5, default battle pace y237.85 vs344.35; Handbook visible before diagnostics. Existing settings only. [English state after changes](after-settings-en.png), [actual debug benchmark and local diagnostics](debug-en-settings.png), [actual English empty-log toast](after-no-log.png).

## Independent evidence

- **141/141 native scripts, first full sweep, exit0.** Supplemental actual-event headless checks **1,285/1,285** across VI/EN320×568, VI/EN412×915 and desktop1280×720 VI. Includes actual milestone 1/10/25/40 inspection and directional/Tab/Esc focus, exact full/partial/empty and longest gear item labels, raw custom name, current and next stats, original hint and actual paid upgrade/save-refusal retry, language/audio/default pace, local log and dual cancel paths. Positive erase only in intentionally isolated earned-save copy after both deliberate confirmations. Source fixture untouched.
- Official release VI320 touch and debug EN412 mouse both strict PASS, 17 real canvas frames each. Every full uncached GET and independent server digest verified before interaction, including cold reload. Skill reads no write; only two explicit sound/pace writes rev9→11, pace4/sound disabled, locale EN local preference cold persists; all other game state unchanged. Both actual downloaded CSVs had exact header and safe local event fields; Clear log removed file and subsequent click produced no download and rendered English "No log yet." Native synthetic-name test separately checks private raw names are excluded. Initial intermittent local transport-abort attempt retained in receipt; retry same unchanged payload without weakening transfer checks.
- Actual 130 old traces byte-exact: campaign91, tower30, weekly3, expedition6. Official release/debug PCK both `fa29405ad76af9765ad91d5def50803cb827bf342f13140b4f1ee6d2a3741f58` 23,352,976 B (+2,768), 647,024 below24M, 397,024 above reserve250k. 802 unchanged resource paths, 299 packed textures and UID bytes exact; five UI/version/scene payload changes only.
- Physical Android, owner Windows and public deployment: **NOT_RUN**. No human-usability or physical-device claim. Native framebuffer matrix is maintained separately by Design/Dev; this lane's screenshots are direct WebGL2 canvas captures.

[Sanitized independent receipt](receipt.json) · [130-trace digest evidence](parity.json)
