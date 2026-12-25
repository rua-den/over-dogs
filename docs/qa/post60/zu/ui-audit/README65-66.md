# Z-U stage 65/66 native UI acceptance

**GO in tested headless native UI scope**, candidate `292e89aef79149252a7f630fd83d70b6a91a7315` tree `1b9bb3eac25e82cbca1ecad3bca8958c55ee12b8`. Clean import Godot 4.8. [Probe](probe65_66.gd) extends [stage64 probe](probe64.gd), [raw result](native65-66.log) SHA-256 `4eedc967b4a6351b32dfea916797b1a6245cc8270dc8c7e17e49b287837d32f1`. **636/636, 84 observations**; VI and EN at 320×568, 390×844, 1280×720, actual Main→map→setup→native battle→real result/reward. Separate synthetic fixtures use regular progression/claim budget + chosen formations; this does not independently prove earned progression or balance, which belong to QC and earned lanes. Tested stage64 defeat/formation and raw/shaped language correction in [earlier receipt](README.md).

- C1: Stage65 at 58px ordinary node, 66 96px explicit localized boss tile locked before65; stage65/66 selected/open with correct chapter8 1/3 and 2/3 progression. Native preview labels +1400/1420 rice and 10 stones. No stage67 placeholder.
- C3/C4 stage65: real map CTA, light marker list [0,4,9,15,19], three native stakes [10,12,14], tip in VI/EN, live hold status, card on actual foe tile; six native wins at tick187 with exact 20 seconds hold. Stage66: actual poles [16,18], localized fixed-span tip/foe card; six native warnings at tick11 (token shown armed) all return board.danger_cells() [16,17,18]. All three dangerous tile rects within board; edge cells 15 and 19 excluded. All six actual wins tick163. Strike damage/empty miss/turn semantics are separate gameplay-rule tests, not inferred from marker.
- C5: title translations checked via actual shaped Label character count plus tr() (VI THẮNG/EN VICTORY); contribution and replay/formation/return CTA rectangles fit host; actual victory receipt and animated native reward labels agree with shown numeric preview. Tested 44 logical-px height for key CTAs. Actual game has canvas stretch: physical 320→360 logical; no physical touch sizing assertion.
- C6: exact candidate stage65/66 audit exercised winning route; previous stage64 actual loss/formation and dedicated QC stage66 loss cases are separate, not repeated here.

## Marker geometry and non-color structure (not graphical screenshots)

Both markers on native layer ordered above units below effects; source geometry uses center within top of tile at x=.50s, y=.18s. Lamp shape dark disc with rays/ivory center; poles dark square and vertical capped strokes (different shapes, not just hue). Bounds checked against actual layout in all viewports, independent of language:

| Physical viewport | 65 cell VI/EN | Lamp vertical extent | 66 cell | Pole vertical extent |
|---|---:|---:|---:|---:|
| 320×568 | 62/58 | 4.51–17.81 / 4.22–16.66 | 68 | 5.44–19.04 |
| 390×844 | 68/68 | 4.95–19.53 | 68 | 5.44–19.04 |
| 1280×720 | 62/58 | 4.51–17.81 / 4.22–16.66 | 69 | 5.52–19.32 |

Health/ATB strip starts at 43–54 logical px, below all badges. At smallest 58px hold cell, lamp disc geometry x22.8–35.2, left faction nominal bound x13.4, right marked-status circle starts x36 (stroke/subpixel visibility still needs graphics). On 68px poles center x34 ±6.8, left nominal faction end x15.24, right status starts x46. These are nominal source geometry, not claim all movement/FX overlays or rendered silhouettes assessed. Actual danger cells measured during warning, not reconstructed mockup. Real rendering, text glyph visual quality, color-disabled human reading, physical FPS and Gate A remain explicitly untested.

Copy opportunity, not blocker: foe help "kể cả khi cún đã rời đi" / "even if pups have moved away" means **the span itself stays fixed**, not that it tracks victims. Future phrasing could say only pups still in the span when strike happens are hit. This audit did not change code or assert damage semantics from wording.

Reproduce with fresh isolated XDG directories in same exact candidate:
```sh
godot --headless --path game --import
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zu/ui-audit/probe65_66.gd
```
