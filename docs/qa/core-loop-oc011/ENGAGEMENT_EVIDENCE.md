# OC011 — tactical onboarding and earned-receipt usability

Runtime pin: [`76ce582`](https://github.com/rua-den/over-dogs/commit/76ce58220971ba328d6fac268efda4440099a082), tree `f937dc979345ed573fc4d0290086087f9891dba1`; parent main `76136ad300dfe2e8fb0852b8cbb80a7099ff7fed`. Developer scope lives in [DEV_IMPLEMENTATION.md](DEV_IMPLEMENTATION.md). No combat/economy/ownership mechanics, balance, assets, or save schema changed.

## Observable improvements — not a 10/10 player verdict

- Selected starter's portrait/name persists, with role icon and a tactical sentence; role accessible name is localized. Tutorial explicitly explains the four temporary helpers. On board, loan icons and count reflect the real squad; the MVP and contribution rows retain **pre-bout** loan ownership, so even Mực joining after the win does not rewrite the past. The next battle correctly shows three loans rather than four.
- Result retains Yard + Stats, adds a direct receipt only for an actual saved first-clear arrival or item. Show the existing receipt/story, not a second grant. Meaningful first rescue route was Result→Stats→receipt→acknowledge story→Map→setup (5 taps); now Result→receipt→acknowledge story→setup (3). This is not faster than skipping the receipt entirely; the old Yard/Map/Stats options remain.
- The reward footer offers explicit next-stage setup (never auto-start) and Map for ordinary first clears only where the **exact canonical tip** is visible in setup. Complex terrain/hold stages keep Map rather than losing their tactical clue; M7→M8 actual pointer reaches the hold preview with its precise tip. Replays, capped, pending epilogues, finale, and unsaved cases preserve old route. Date mismatch uses the old Map refresh/save route; failed story acknowledgement offers existing unsaved UI.
- Cumulative ATB report explains total gauges can exceed 100%, not a single overfilled bar; automatic turn wording is explicit. No extra simulation action.

## Real captures and route

Godot **4.8.stable.official.6b1d9928d**, native Linux X11, OpenGL 4.5 Mesa llvmpipe, actual `InputEventMouseButton` through the engine. Fresh independent disposable profiles, no owner's saves or device. VI 320×568 and EN 390×844 for the focused route, native 320×568 for extended route. The framebuffers are unretouched native images:

- [Starter role, VI 320](vi_320-starter-role.png)
- [Actual temporary allies, VI 320](vi_320-loan-formation.png)
- [Result with earned direct receipt and borrowed MVP, VI 320](vi_320-direct-receipt.png)
- [Completed reward reveal / next formation & Map, EN 390](en_390-next-formation.png)
- [Actual M7→M8 tactical preview, VI 320](vi_320-m7-to-m8-preview.png)

The final `test_engagement_route.gd` covers first clear with actual UI pointer events, same grant 120 rice/10 stones, exact M2 preview/direct placement, no auto-start, 4→3 loans, VI/EN, and clock/save fixtures. Day6→7 on the earned receipt reaches Map first, refreshes and persists Mây; rollback does not add a played day; simulated interrupted story save (`tmp_written`) does not show the direct placement CTA, without adding loot. Predicate checks all 21 hold stages in the 78-stage canonical campaign. Actual M7 receipt→M8 preview assertion also runs in the extended route below.

Extended same-input [route](guarded-320-route.json) and [auto log](guarded-320-log.csv): M1–11, **27 actual bouts, 11 wins/16 losses, 22 assist moves/317 skill events, 238 pointer clicks, 48 native captures**, 6 dogs, 2260 rice/110 stones, reload exact. Original OC010 patched baseline [route](../core-loop-oc010/fixed-320-route.json) (blob `8777a1f643b5fc8495e16ec600aaf166bce1437c`) and [log](../core-loop-oc010/fixed-320-log.csv) (blob `370fa4349024dc64669c1c7dc3a816325a3650f3`) were hash-verified locally. All 27 bout records match except nondeterministic wall-runtime `route_ms`; all 87 non-screen auto-log events match session/event/detail excluding wall-second. One added screen event deliberately exercises M7 receipt→M8 Map. M11 target hint trains Mực 1→2→3, then legal Vàng/Bắp switch wins the 46.8s bout. This intentional repeated-loss scripted path is a regression, not average human win rate or preference.

The [extended script](oc_core_pointer_route_guarded.gd.txt) is the existing OC010 route plus M7 Map guard checkpoint; copy to a throwaway game/tests path, launch with a fresh XDG profile and `OD_CORE_OUT` set to a writable evidence directory, `OD_PATCHED=1 OD_CORE_BACK_COACH=1`, real Godot `--resolution 320x568 --audio-driver Dummy --script res://tests/oc_core_pointer_route_guarded.gd`. Focused native route `OD_ENGAGEMENT_OUT` optional directory; headless with `godot --headless --path game --audio-driver Dummy --script res://tests/test_engagement_route.gd`.

## Verification

Final guard: focused native **232/232**, headless **222/222**; first-fight coach **118/118**; locale playable **69/69**, locale yard **539/539** (M22 hot terrain stays Map); epilogue **31 checks**; UI journey **6295 checks**. Earlier runtime pin ac0c648: inspector **1098/1098**, result layout **408**, campaign attempt log **39/39**, strict sim parity **361 encounters / 45,761 ticks**; reviewer guards only navigation/hints (no simulation changes). Initial relative-XDG profile reset harness was corrected by absolute paths; final journey runs clean. The deliberate save-stop fixture emits the expected failed-save warning. Some Godot exit-time resource leak warnings also occur in earlier baseline; no script/parse errors or failed assertions. See [focused logs](focused-tests.txt) and [full route log](guarded-320-run.txt).

These evidence runs use real rendering and engine pointer controls, not physical Android touch, WebGL, or owner acceptance. Remaining visual/general issues belong to the separate advisor plan. No new art or audio generated.
