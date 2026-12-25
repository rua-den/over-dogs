# Inventory / profile · Patch 003 review
Design baseline: `prototypes/game-map/index.html` with `screens.js` and `screens.css` (documented design canvas in `docs/ROADMAP_SPACE_2026-12-24.md`). Baseline game source candidate c2c8d5c96170808d65e52cde7840001ca1e47288.

| Canvas ID | Native behavior |
|---|---|
| B1 | Forest dock, short labels under icon-first buttons, visible **Kho đồ** entry; no hover needed. A full team/shop mock is not duplicated. |
| D2/D4 | Pinned dressed dog portrait, cream stat and skill cards, level/star progression. Per owner's latest direction, no four gear shortcuts, equipment list, or Quick Equip on profile (deliberate deviation from D2 mock). |
| D5 | One inventory route: choose a dog and category, compare equipped item and stock, accurate tier border, quantity on every stock item, intrinsic % and actual signed net prediction separately. Confirm empty inventory and already worn duplicate items; keep wearing/cởi callbacks. |
| D6 | Upgrade *only* the category selected: before→next, next intrinsic percentage-point increment calculated using the existing slot formula and per-slot factors, stone cost and available balance, one upgrade CTA. At cap, no false next level. Shared across pack. One Quick Equip in warehouse remains. |
 
The cream paper/green ink, gold selected/equipped states and tier borders use the checked-in canvas color system. Gear unlock is unchanged: before acquisition, no spending/callback effect. No new resources, monetization or arbitrary inventory stats; no changes to saves, economy, progression calculations, story, or combat. Native Godot headless interaction and geometry are not a rendered Android/WebGL2 visual acceptance test.
