# P055: Fresh-entry Intro audit and bounded UX correction

**Baseline:** live patch014 main `07d114cbdb9f3d84c1e8de0870d3c14f56c43602`, exact game tree `4ffaa2239f55e1933c59bcc6caedf7043abc0fd4`. Official pinned native Godot 4.8 stable (6b1d9928d). Owner reported being stuck on "Cho ăn / Học chơi". Do not interpret this investigation as confirmation of a physical Android/browser root cause.

## Actual baseline observations

- Native clean-save entry, actual mouse and raw ScreenTouch through engine emulation: 36/36 routes, 1296/1296 checks (three starters × 320/360/412 widths × VI/EN × input). Real starter/name/feed/learn, explicit M1 selection and re-open of the written profile. No hard stall.
- 12 native short viewport stress routes, 440/440 assertions: 320/412 portrait, focus and type a name, shrink physical height to 300, intentional Enter or tap Adopt, height380 then landscape480×320. Four actual injected `SaveStore.stop_after="tmp_partial"` failures show retry stripe and recover; this is not a real device I/O error.
- Original permissive rapid-burst diagnostic: 54/54, but two rapid taps at unchanged Adopt location actually advance directly to fed state because the newly created Feed CTA receives the second tap. Real save still valid; undesirable skipped onboarding beat. Exact raw logs and a strict red regression (558/768, 210 failures including 24.375px minimum touch target) are beneath `local-evidence/`. `probe_strict_baseline.gd` is the original pre-scroll-enhancement strict regression; when run against original baseline it is expected to fail.
- On a short physical viewport, the old logical primary height52 scales to 24.375px at height300 and 30.875px at380. The native pointer still works at the center; the physical target is too small. No direct evidence of the user's device hard stall.
- Actual Vàng native 320×568 VI touch campaign through real guided formation 22→17, actual Start + 4x speed buttons, natural engine time (no forced result): M1–M5 wins actual ticks49/58/86/199/77; actual receipt acknowledgements and four suggested Level 2 upgrades, then Yard at claim5/rice640; 252/252 assertions. This was baseline, not evidence of later package or physical mobile play. Independent QA also completed Milo M1–5.
- Browser keyboard hypothesis only: Chrome's default mobile behavior may shrink only visual viewport, while existing Godot official JS tracks window.innerHeight. Native shortened viewport demonstrates accessibility risk, not physical proof of obscured canvas. See [Chrome viewport behavior](https://developer.chrome.com/blog/viewport-resize-behavior). Neither site/browser shell nor web engine was modified here. No claim the reported device problem is solved.

## Scoped correction (owner-approved)

Only product implementation `game/ui/screens/intro.gd` changes. Existing save, combat, quest, map, campaign, reward and economy data remain byte-identical. New CTA is visibly disabled for a monotonic 220ms after Adopt/Feed. Old step checks and fresh/reopened named/fed states still work; deliberate next tap/Enter after release. Old editor focus is released when adoption is complete. Native ScrollContainer keeps same normal full-height presentation and permits vertical overflow; each active Intro button/LineEdit minimum is rounded up from the actual viewport-to-physical transform to >=44px, language/starter flows wrap if required. Focused name or newly shown Feed/Learn control is revealed after the native layout settles. The global save-retry stripe is outside Intro scope; it remains usable in tested fault retries but separately can shrink below 44px at synthetic short height.

New strict regression `game/tests/test_intro_input_guard.gd` uses real native mouse/ScreenTouch/ScreenDrag/wheel/Enter, no manual signal emit to bypass guard, no save fixtures. It checks all three starters, both VI/EN, short 320×300/320×380/480×320 and normal 320×568. It audits all actual Intro control physical sizes and clip reachability, deliberate scrolling and the same intended save. Six existing suites update only their rapid scripted intentional Intro sequence to wait real release; no previous assertions removed or irrelevantly disabled. All local logs are native **CHECKS_ONLY**, not actual screenshots. The hosted branch-scoped workflow performs actual Godot/X11 framebuffer runs, verifies nonblank exact-sized frames and hashes each PNG; no claim until hosted run completes.

Initial candidate lifecycle bug was discovered during actual stress: 440/440 assertions but four actual SCRIPT ERROR null `get_tree().process_frame` when scheduled reveal resumed after save Retry recreated Intro. Preserved raw first failure. Correction schedules reveal via current node's own process-frame deadline; node destruction safely cancels it. No catch-all exception or suppressed output.

## Scope / limitations

Physical Android keyboard / Chrome WebGL, device screen evidence, Windows, controller are NOT_RUN. Global Main save strip, browser shell, engine bootstrap, game mechanics remain out of scope. Actual native source regression and hosted capture do not themselves prove device-specific failure resolved. Continue investigating with owner screenshot/device if still stuck.

### Corrected local candidate

- Intro implementation Git blob `b3fdf4bf1c17ddf82e8ecac4981d822129868dee`.
- Strict guard + native user scrolling + no-test-scroll new CTA auto-reveal: **1182/1182 PASS**, minimum observed physical target **44.0 px**, 24 native fresh routes. 
- Nominal fresh entry: **1296/1296**, 36/36. Short stress including actual save retry and cold resume: **440/440**, 12/12, no GDScript error; four injected save warnings expected.
- Actual official native editor import generated test script UID `uid://bqvsuw8jctrgq`, no parse error. Exact tracked source comparison after import: 1036 of 1043 baseline blobs unchanged; only Intro + six test paths differ, plus new regression script/UID.
- Earlier corrected strict pre-auto-reveal probe passed 1134/1134 but occasionally logged Godot exit resource-cleanup warning; final 1182/1182 run completed without SCRIPT ERROR. No warnings disguised or removed; both raw logs retained.
- Corrected actual native campaign rerun: **252/252**, natural M1–5 wins with identical 49/58/86/199/77 ticks, same four upgrades, same progression and rice640. This native route is actual, not a claim of Android browser success.
