# Z-W 71–72 native UI acceptance and Stage70 regression

**GO in tested native UI scope**, exact c9dbcab935a35892868e61a7a290e996263e4178, tree 790549c7273e22cbf69aba8666b58d03cf47acda. Godot 4.8 official, disposable exact checkout switched from prior imported70 (assets reused and unchanged), separate isolated XDG profiles. [Probe71/72](probe71_72.gd) uses [Stage70 helper](probe70.gd), synthetic canonical budget and explicit formations 71 [15,19,17,25,29] and 72 [15,17,19,25,29]. [Raw log](native71-72.log), SHA256 92330c6616799a5ca721be3782efb0d1df251cec824f15ad4f1d4e37271ab3b5. **828/828 checks, 162 observations**, VI/EN × 320×568, 390×844, 1280×720. Twelve actual winning native routes; not a natural player retention, physical FPS or rendered screenshot test.

## World relay UI

- C1 chapter10 actual route 1/3 at71 and 2/3 at72; 71 normal58px, 72 explicit localized boss96px locked before71, no fake73. VI/EN names, tip, preview +1520/+1540 rice and +10 stone. All actual native CTA positions fit host: physical 320→logical host360×640, x92 y576 w260 h56; desktop centered host361×640, x480 y576 w261 h56; 390→host360×779, x92 y715 w260 h56. Bottom632/640 or771/779, no earlier cutoff; key touch height checked in logical not physical pixels.
- C3 initial actual mirror token guard side +1 (71) or −1 (72), pending0, actual native selected foe card and localized rule including hold goal. C4 71 three stakes [10,12,14], actual 20s hold victory217 ticks. 72 actual boss victory145 ticks. Every viewport/locale observed both real pending and flipped signs:
  - 71: current+1/pending−1 warn tick11 → current−1/pending0 flip tick28; current−1/pending+1 warn58 → current+1 flip70.
  - 72: current−1/pending+1 warn11 → flip23; current+1/pending−1 warn53 → flip65.
  These are measured shown token properties in actual native Board during fight. Damage reduction and side-specific causal behavior belong to independent rule tests, not inferred from display.
- C5 actual shaped VI/EN result title via Node.tr + Label.get_total_character_count; result CTA and contribution bounds fit. Actual reward +1520/+1540 and +10 stone, no extra shards, visible reward agrees with preview. Prior loss/retry and replay cap are independent QC; win route here is actual, not an injected outcome.

## Real layout and nominal marker source geometry, not image review

Mirror badge actual token origin plus center(.5,.18)*cell, half-width max(3,min(.13s,.5s−24)), half-height clamp(.095s,4,8), dark rect + solid side bracket, pending opposite three dots. Actual cell dimensions/marker bounds checked at setup and both native warning/flip states, all marker rects inside board. Smallest EN 71 setup cell58: local x24–34, y4.93–15.95, right status starts36, HP strip43. During battle cell62: x24–38, y5.27–17.05, status40 HP47. Normal72 cells68/69: x25.16–42.84 / 25.53–43.47, y5.78–18.70 / 5.865–18.975, status46/47 HP53/54. Terrain mark layer above units and beneath effects. Nominal source geometry + actual native node state proves shape encodes direction, not relying solely on color; **does not** prove visible pixel quality or zero animated overlap. Real graphical display, human readability, physical input/FPS and Gate A remain unverified.

## Stage70 regression on same complete 72 candidate

Ran the [original Stage70 probe](probe70.gd) independently on same exact c9dbcab with separate XDG QA profile. **780/780, 120 observations, exit0, raw stdout byte-identical** to [native70.log](native70.log) SHA256 ca87c9efa945e128428c7e76198eae41ed52cdbd51ad4083ce5843f95590e8ec (no duplicate artifact committed). All 12 focus/locale/width routes retain ordinary70, exact split/aggregate first reward and no-extra-shards replay preview, full 56px CTA containment even with new chapter nodes, same guard transitions tick11/28 and victory128. No native geometry regression found for this scope.

Reproduction exact candidate and isolated XDG:
```sh
godot --headless --path game --import
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zw/ui-audit/probe71_72.gd
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zw/ui-audit/probe70.gd
```

No art/public web/source changes by this lane.
