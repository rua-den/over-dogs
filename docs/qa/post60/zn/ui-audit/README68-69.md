# Z-N native UI acceptance, 68–69

## Pre-fix audit: real native geometry finding

Exact e83110c5d0e5ad3f66d6ddc199ef872ee4014d2c tree e71e3119429ef6206a9fc97dd25bca341e2210c9. Godot 4.8 clean import, synthetic budget fixtures with fixed formation 68 [16,18,17,26,28] and 69 rear row [25,26,27,28,29], actual UI and battle. [Harness](probe68_69.gd) and [raw log](native68-69-before.log) SHA256 2297927c6931e88c11422f68cfb2da69e74d516c71daf321036b69b8ba26ca3a. **842/846 checks, 4 real layout failures, 102 observations.** Not a gameplay failure; not a raw translation-key false positive. No graphical screenshot, physical FPS/touch, human or commercial release claim.

**UX-MAP-ZN-02: fight CTA clipped at 640 logical height in English, both stages68/69**. Native global control bounds at 320×568 physical x92,y597,width260,height56; 1280×720 physical x480,y597,width261,height56. Logical host height 640; CTA bottom 653 (13 logical px clipped, even with 1px rounding tolerance). VI and taller 390×844 okay. Long localized tip and map trail minimum height likely combine to overflow. Dev2 notified; shorten advice while preserving mechanics or adjust responsive trail minimum, keep full 44+px control visible. Candidate not GO on layout until rechecked.

## Passing pre-fix areas

- C1 correct ordinary 68/boss69 and locked 69 before68, real localized names and reward preview, no fake 70.
- C3 exact patterns: 68 rows2 east/3 west; 69 rows3 east/4 west. Actual foe card, arrows, native layout and level tips. C4 68 real 3 stakes [10,12,14], native hold 20s and win tick210, 69 win tick168. In every locale/viewport, actual armed board danger cells equal both authored rows, first warnings tick11/53 with indices0/1 and opposite directions. Actual 12 win routes in fixture only, no earned balance extrapolation.
- C5 real reward +1460/1480 and +10 stones matches preview, shaped VI/EN titles, result control and contribution rectangle geometry all pass. Defeat/retry tested in prior stage67/64 receipts and independent QC.
- Corrected narrower static/live arrow source geometry r=max(2.5,min(.09s,(.5s−24)/1.2)), rect halfwidth1.2r and y=.18s. Actual 62px cells (68 at shorter physical sizes), 68/69px elsewhere: x24.30–37.70, y5.58–16.74 at 62 (HP strip47, right status starts40); x26.66–41.34/y6.12–18.36 at 68 (HP strip53/right status46); x27.05–41.95/y6.21–18.63 at 69 (HP strip54/right status47). Nominal geometry clears faction/HP/status and layer above units/below FX; dark badge plus line and directional arrowhead is non-color shape source, not tested rendered pixel readability.
- Stage67 prior [audit](README67.md) passed 666/666 on 67-only snapshot. Retake on final narrowed-arrow candidate before concluding regression status.

## Reproduction

Use isolated XDG paths, no user saves, clean import of exact candidate:
```sh
godot --headless --path game --import
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zn/ui-audit/probe68_69.gd
```

## Corrected retake · GO in tested UI scope

Exact integrated 95ea3cf9d2088aeae6e7cb9c9b979737b6b77e9c, tree d0ce2fbd24d7af5ab24fa1a0f70a344c5ab87931; game tree 6491430f09d1314a59ca1fc3618b6ffb406141d3 identical to Dev2 isolated 88245956d14bbc47fdd6893b875dc69095254822. Only two compact EN advisory strings and native regression test changed in this correction; rules/data untouched. [Raw retake](native68-69-after.log), SHA256 659c456793d8b56629bb5804fdd2ee06878971dd2df4e3eac83df8accd8fc978. Reused imported assets (unchanged) of exact prior audit checkout, switched clean tracked game files to exact corrected SHA, separate isolated QA save dirs and same harness with explicit successful CTA rect logging. **846/846 PASS, 114 observations**. All four prior genuine layout failures now clear; no reduction of hitbox, controls fully inside host. Before/after same progression and stage selection, both stages:

| Physical / locale | Before CTA y..bottom (host) | After CTA x,y,w,h | After bottom / host |
|---|---|---|---|
| 320×568 EN (68 and 69) | 597..653 (640) | 92,576,260,56 | 632/640 |
| 1280×720 EN (68 and 69) | 597..653 (640) | 480,576,261,56 | 632/640 |
| 390×844 VI/EN (68 and 69) | fit | 92,715,260,56 | 771/779 |
| 320 VI / 1280 VI (68 and 69) | fit | same corresponding width as EN corrected | 632/640 |

UI-MAP-ZN-02 resolved in native headless geometry scope. EN 68 still explains alternating post/behind rows and watch arrows; 69 retains spread rows, barkers back, avoid wind rows. Actual twelve hold/boss victories still ticks210/168, both armed directions at tick11/53, same nominal marker bounds, reward +1460/1480 and +10, VI/EN shaped titles and native result layouts. [Stage67 same complete 69-game regression](README67.md#same-mechanics-regression-on-69-stage-candidate) 666/666 on pre-fix gameplay (fix touches only 68/69 text). Real graphics capture, physical devices/measurements, human playtest and rights remain unverified. No additional runtime or public web changes by audit lane.
