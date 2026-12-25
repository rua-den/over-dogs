# OC011 · Mobile profile and map clarity

**Base:** published OverDogs `76136ad300dfe2e8fb0852b8cbb80a7099ff7fed` (patch010). Scope deliberately limited to presentation and a disposable test; no combat, data, economy, save, version, art or sound change.

## Measured defect and fix

- At physical 320×568 (360×640 logical), an ordinary Vàng/Mực profile had the HP/Power/Speed icons near the bottom and their numeric values cut off by the scroll/footer. The portrait stays pinned but is 112 logical px on short hosts (previously 140); taller phones retain 140. Exact current stats and next-level gains now appear before the full skill description and read-only equipment strip. One-level footer, optional maximum, stars and bag route remain. The exact-target hint card is still first, including original quoted cost and retry formation.
- The Speed tooltip and short visible context explain why Speed matters: faster turn gauge fill, full gauge triggers an action. Skills whose existing exact numeric preview contains ATB keep those numbers and receive a short localized explanation next to the preview and in the milestone popup. The original skill description, 1/10/25/40 thresholds, art, event calculation, and keyboard focus/return remain.
- Reproduced user-tapped boss10 at the scroll window's top: selected button y146, scroll top y145, cropped 10px highlight. In the candidate y192 with the same 96×96 hitbox. On 320 EN, tapped stage77 previously touched the bottom edge and cut its highlight; candidate centers it after the info card wraps. Final boss78's bouncing lead dog could extend above the map window even with the button itself visible. Extra route-end padding and a compact marker variant protect the complete ring and lead marker. Revealing only occurs on deliberate selection/chapter/real viewport resize, after layout settles; manual route scrolling stays put. Route nodes, locks, boss dimensions 96 and regular dimensions 58, full 56-high fixed battle CTA, rewards, chapter data and progression are unchanged. Explicit localized stage accessibility labels state locked/cleared/ready.

## Evidence

`game/tests/test_mobile_clarity.gd` runs a disposable progression fixture plus actual input press/release and real controls at physical 320×568 and 390×844 in Vietnamese and English. It compares initial icon/value and skill geometry, exact current and projected stats, exact skill preview, no-spend skill open/close, existing Mực target/retry quote, selected map halo and marker, locked click, valid lesson click, late stage 77 and boss78 reselection, no nonexistent 79, and manual scroll stability.

- Earlier same-state native framebuffer regression: base **583/624** (intentional failures show defects and previously absent context), candidate **624/624**. Follow-up adds exact numeric checks; final headless **636/636**.
- Existing scoped native suites passed: profile **288/288**, dog skill milestones **2232/2232**, verified level target **120/120** (same M11 hint 1→10, 1800 rice, same formation, actual win), remaining screens **608/608**, end chapter route/save **228/228**, icon dog/gear **218/218**, inventory dock **237/237**.
- Genuine software-GL Godot 4.8 windowed framebuffer captures were collected for both languages/sizes on the actual release and candidate, including before/after ordinary profiles, skill modal, exact target hint, actual boss10 tap and final boss78. Review boards show unchanged raw 320 and 390 images side by side (not mocked UI). Native Linux input and rendering evidence, **not** a physical Android or human retention measurement.

To reproduce:
```sh
godot --headless --path game --editor --import --quit
godot --headless --path game --script res://tests/test_mobile_clarity.gd
# On a native display, set an empty output directory to capture PNGs:
OD_MOBILE_CLARITY_EVIDENCE=/tmp/oc011-mobile godot --path game --script res://tests/test_mobile_clarity.gd
```
The test's stage receipts and roster are deliberately fixture progression, never a claim to have completed those stages in a real player account. No tests touch the user's saves.
