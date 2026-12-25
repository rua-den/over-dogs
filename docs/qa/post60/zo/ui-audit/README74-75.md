# Z-O Stage74/75 native UI acceptance + Stage73 regression

**GO in audited native headless UI scope.** Exact 6300d1e6b249ca3b25d80368c1bf7840ca3fd6f2, tree 799a854674209e539d0a480f31cc31c3cf1acd02; final Stage75 tune575 (not earlier draft600). Godot 4.8 official, isolated QA dirs and exact disposable checkout switched from prior imported73 with unchanged reused assets. [Probe](probe74_75.gd) extends [Stage73 helper](probe73.gd); canonical-reward-budget synthetic fixture [16,18,15,25,29] at each stage, actual formation and battle from Main. [Raw log](native74-75.log) SHA256 6926aec2b6b8f873a5caa1b693e7e23c5137b42d924c04fb8063ac50fc5833b5. **1002/1002 checks, 114 observations**, VI/EN × 320×568 /390×844 /1280×720, twelve actual wins; neither natural player pacing nor graphical/physical metrics.

## Native map/setup/battle/reward

- C1 chapter11 active tab fully in ScrollContainer, 74 ordinary58px, 75 explicit localized boss96px locked before74, no fake76. Native preview1580/1600 rice +10 stones; actual full map CTA 56px logical in host, bottom632/640 at physical320/1280 (x92/w260 or centered x480/w261), 771/779 at390. No short-host clipping. Language, card titles and authored stage labels validated.
- C3 74 radius2: 12 cells [2,6,7,8,10,11,13,14,16,17,18,22], 75 radius3: 21 cells [1,2,3,5,6,7,8,9,10,11,13,14,15,16,17,18,19,21,22,23,27]. Anchor12 separate, independent expected Manhattan set; actual Board.magnet_warning_cells() matches. Board.danger_cells() empty, even 75 with authored conceal strip [6,7,8,11,12,13]; localized conceal advice and actual foe card. C4 actual 74 three stakes [10,12,14], hold20s and wins190 ticks. 75 actual boss wins140 ticks on all sizes/locales.
- At both stages every actual route shows live warning tick11 exactly respective fixed footprint and empty damage danger, then shown footprint clear tick23 (sim event may precede playback). No retarget inferred from color. Real pull counts/blocked occupancy/damage semantics and loss/retry are independent rule/QC work; this audit records actual board state and geometry, not fake screenshot. 75 conceal strips are preexisting rule, native separate data and tip; no new hazard claimed.
- C5 actual shaped VI/EN victory titles (Node.tr + Label.get_total_character_count); result controls and contribution/reward Home CTA full bounds. Actual +1580/1600 rice and +10 stone, no shard change, displayed native reward matches. Earlier 73 actual defeat/formation/replay and independent integrated QC cover distinct loss/replay flows.

## Marker layout (nominal geometry × real cell sizes)

Anchor ring and four cardinal arrows as source non-color glyphs, footprint outlines/corner ticks beneath unit layer and ring/arrows above units below FX. Ring center (.5,.18)*s, radius max(3,min(.10s,.5s−24)), ring extent1.08r. At74 smallest setup cell58: local x23.60–34.40,y5.04–15.84, right status36, HP43; at live62: x24.304–37.696,y4.464–17.856,status40,HP47. 75 setup62/66/68 as locale/size varies, actual nominal ring/arrow rects stay within board and clear side/bar coordinates. 74 cardinal [10,14,2,22], 75 [10,14,2,27] (edge-limited from anchor). All setup and actual warn source bounds checks passed; actual footprint separate from danger. Conceal and footprint overlap in logical cells but use distinct source marker shapes; **not** claiming rendered pixel readability or absence of animated visual overlap. No real graphical screenshots/physical FPS/human/rights/publication.

## Prior73 regression

Ran original [Stage73 probe](probe73.gd) on same exact 6300d1e candidate in separate XDG. **888/888 PASS, 90 observations, stdout byte-identical** to prior [native73.log](native73.log) SHA256 dd8160691400673ccf6067c89b3466556dbe338f121ad45067241f49b150e6b0, verified after exit0 (known cleanup warnings unchanged). Thus actual 73 map, unlock, warning/clear, first/replay preview and win/loss/retry routes preserved with later stages present. No duplicate stdout file committed.

Reproduce exact candidate with separate QA dirs:
```sh
godot --headless --path game --import
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zo/ui-audit/probe74_75.gd
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zo/ui-audit/probe73.gd
```
