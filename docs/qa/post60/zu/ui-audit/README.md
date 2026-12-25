# Z-U stage 64: native UI audit, pre-fix

**Exact candidate:** `8f4d5fb1345f0c3bbd950eef39187c1435ac5140`, tree `96d6bfcc487dd196b90322d41f3393fa453661a2` (integrated stage64, corrected static lamp layer, daily preview cap, map/save and EN entries). Godot `4.8.stable.official.6b1d9928d`. Clean checkout/import, XDG QA-only data/config/cache; [probe64.gd](probe64.gd), [raw console](native64.log) sha256 `5bd7972197e92a0801d75c68bd982efe02550985b381228d767b493e42020fb3` (synthetic data only). The first invocation of the harness itself failed GDScript parsing because a fixture helper was named `seed` (global builtin); renaming the helper produced this complete run, no runtime code changes.

**775/781 checks:** six raw-property assertions fail at result title (win/loss × three EN sizes), *not proof of a rendered EN localization defect*. Godot auto-translates Label keys while retaining the raw `.text` property; existing locale tests intentionally check shaped text character count. 90 observations. Headless real scene tree, native controls and simulated button signals; no screenshots, trusted physical touch, human or FPS proof. No DISPLAY/Wayland/Xvfb available. The candidate is not labeled visually approved. The result panel uses 336 logical pixels; 320 physical resolves to 360 logical width and the tested panels/actions fit.

| Existing board card / issue | Evidence |
|---|---|
| C1 `UX-MAP-ZU-01` | 320×568, 390×844, 1280×720 × VI/EN: chapter 8/64 locked at claimed62, unlocked at63; only actual authored stage64, no 65 placeholder. Native route info shows temporary art, localized market title and 1,380 rice/10 stones. Buttons and current node meet tested 44 logical-px height. |
| C3 `UX-FIGHT-ZU-01` | Actual Stage64 setup via map CTA; light cell list [0,4,14,18] matches sim, real board cell button rects, same authored lamp rule; real clicked Bướm Đèn tile card displays proper localized name/rule. Labels checked for visible line counts and key control rects. |
| C4 `UX-FIGHT-ZU-01` | Actual battle receives same light cell set. Nine rendered-node tokens with bars enabled, progress tick46, six real wins tick48 and six real defeats tick59 across sizes/languages. This uses overpowered/underpowered **synthetic** fixtures solely to exercise UI; no claim about natural player's balance. |
| C5/C6 `UX-RESULT-ZU-01` | Geometry of rendered-scene result controls/title/time/reason/contribution and reward CTA passed all tested sizes; actual first-clear +1380/+10, visible native reward amounts; defeat leaves progress/amounts unchanged and pressing formation returns to real setup. **Raw property only:** EN title keys THẮNG/THUA in all sizes; other dynamically formatted result text English. Need shaped display/auto-translation check before a defect can be confirmed. |
| Daily reward regression | First open at claimed63, ledger.basis=0: UI shows exactly 2600 chest rice + 1300 quest rice rather than 2720+1360. **Raw EN heading keys** Quà hôm nay, Rương vắng nhà, Dẫn đàn ra trận alongside formatted English amounts/help. Not included in six property assertions. These are translation keys, not proof of wrong drawn labels. |

### Lamp marker correction: source geometry × real cell metrics

In candidate, `Board._draw_terrain_marks` draws an ivory circle and four radial strokes on a charcoal disc; standalone terrain mark layer is live above native units, below fx and controls (indices 1/2/3). Formula center `(.50,.18)*cell`, radius `clamp(.067*cell,3,6)`, dark outer extent `1.6*r`; compared to actual board cell dimensions and HP/ATB strip start `cell-15` from token drawing:

| Requested viewport | Logical host | Cell | Mark vertical bounds | HP strip starts |
|---|---|---:|---:|---:|
| 320×568 | 360×640 | 68 | 4.95–19.53 | 53 |
| 390×844 | 360×779 | 68 | 4.95–19.53 | 53 |
| 1280×720 | 361×640 | 69 | 5.02–19.82 | 54 |

Marker now avoids earlier overlap with occupied tile bottom bars; this is native layout + source-derived glyph geometry/non-color shape, **not visual inspection** of a drawn screenshot or verification of all possible foreground FX overlap.

### Findings and next action

- `UX-RESULT-ZU-EN-01`: **unconfirmed visual issue**. Raw `TITLES` keys are intentionally localized by Godot auto-translation; catalog contains VICTORY/DEFEAT. Verify shaped char count and translated text rather than requiring raw strings. Check replay/formation/back labels and active-battle pause text too; do not mark all EN text audited simply because route works.
- `UX-DAILY-ZU-EN-01`: same caveat on raw headings; existing English catalog entries. Cap numeric behavior passed. Retake will inspect actual shaped output.
- Separate actual native graphics screenshots/color-independent reading by a human/physical device remain unverified. 65/66 not authored in this frozen candidate, not part of this audit. Add post-fix retake against exact immutable commit and link card in existing game-map if accepted. Human Gate A still separate.

Reproduction (isolated XDG directories, exact candidate checkout):
```sh
godot --headless --path game --import
godot --headless --path game --script /absolute/qa-checkout/docs/qa/post60/zu/ui-audit/probe64.gd
```

## Corrected independent same-SHA retake · 799/799 PASS

No runtime changes; exact same 8f4d5fb. [Raw retake](native64-shaped.log) SHA-256 `14c42b3a002785c8870a415086bc24530648a9737028b9cdff3febe07db06af2`, 120 observations. Replaced invalid raw result-title assertion with Node.tr and Label.get_total_character_count; added 18 shaped daily heading checks. Actual native EN titles VICTORY (7) and DEFEAT (6) at **all three widths**, and Today's rewards (15), Away chest (10), Take the pack to battle (23) all match shaped counts. Thus the original six raw-key assertions were false positives; result/daily EN headings are **not a proven defect**. Original native64.log retained unchanged, previous harness version preserved by Git. No code fix needed for these labels. Test status for this scope: technical UI geometry/numerics/localized shaping PASS; screenshot/readability/physical device still unverified.
