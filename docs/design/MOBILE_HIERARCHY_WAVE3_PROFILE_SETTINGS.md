# Mobile UX Wave 3 — Dog Profile + Settings (plan only)
**Anchor:** ccf0b61929cec0d35e20c5fb963d5910bf385a72, game tree 5572e590578a9ec98432fab83ef1d1fee3ac9975 (Wave2 product). Scope: actual Profile/Settings clarity and screen-local spacing only. Docs only; no product edits, assets, gameplay, economy, unlocks, save schema, global HUD. One OC-led implementation/verification lane. Public HOLD unless separate release gate passes.

## 1. Approved design references and existing UI
- [Owner-approved HTML screens D2 Hồ sơ cún, D4 Kỹ năng, G1 Cài đặt](../../prototypes/game-map/screens.js). D2's hero has four surrounding gear icons → keep actual equipped/empty gear slots near dog; identity/role, vital stats, skill explanation, one primary growth action. D4 explains skills and milestone previews. G1 groups control rows. **Do not implement prototype-only functionality** (separate audio sliders, accounts/cloud saves, purchases, mailbox, reduced-motion setting, wardrobe management). Gear swaps stay in Inventory only per owner feedback.
- [Riot TFT Mobile](https://teamfighttactics.leagueoflegends.com/en-gb/news/riot-games/teamfight-tactics-mobile-update/) for compact meaningful status/control hierarchy, [Super Auto Pets official store screenshots](https://play.google.com/store/apps/details?id=com.teamwood.spacewood.unity) for card hierarchy and icon+useful values, previously reviewed. Do not copy art.
- Exact current game-tree Godot4.8 baseline, genuine M90 fixture game/tests/fixtures/c16-pilot/0/save.json SHA256 75f16bd9b440c438e7f563f1d9e48542b3198615552620512e4e78df0868b3d4 (11 owned dogs, Mực Lv27 with 4 actual gear items). Five native headless geometry matrices (not screenshots). Exact independently qualified Wave2 Web release PCK c7c5318f2931cf50bb52ba4cdd8b911c49c58a478ae7b3fba8bd3c991253b8f5, 23,350,208B. All five actual WebGL2 matrices PASS (VI/EN320×568 touch, VI/EN412×915 touch, VI1280×720 mouse), full positive PCK GET and verified 40/40 PNG SHA256+dimensions, zero runtime/request errors, unchanged gameplay save; actual profile initial/skill tier40/modal/scroll, settings initial/bottom. Independently inspected visible frames in each matrix; no physical-device/public-site or human usability claim. 

| Baseline physical px | VI/EN320×568 | VI/EN412×915 | VI1280×720 portrait region |
|---|---:|---:|---:|
| Profile pinned portrait y / height | 44 / 99 | 57 /160 |56 /126|
| Profile scroll y..bottom |151..508|227..837|191..644|
| Stats card y..bottom |185..276|270..388|234..350|
| Skill card y..bottom |301..442|420..602|381..560|
| Read-only gear strip y..bottom |467..533 (clipped)|634..720|592..676 (clipped)|
| Settings standalone mascot y / height (native no debug) |44 /92|110 /119|56 /117|
| Language buttons y |178|282|225|
| Sound toggle y |249|373|315|
| Default battle pace y |344|497|437|
| Pinned Settings version y |529|865|671|

Observed VI320 genuine Web: Profile hero alone on shaded yard; gear icons visible at bottom but names clipped, require scroll. Existing Skill modal renders proper icon, milestone states1/10/25/40, exact numerical preview and full text; preserve. Profile bottom has actual item names and read-only gear, not quick-equip. Settings decorative large mascot wastes 92px; common controls clear but low, Handbook sits *below* conditional playtest logs; preserve real local privacy wording and destructive warning. Actual EN412 playtest footer shows untranslated „Tải log CSV“; fix localization for this *existing* action (e.g. Download CSV log) and missing no-log toast „Chưa có nhật ký.“ only, no feature changes. Yard header already56.8px with ≥44px tap targets and separate46px tasks; **no Yard/global frame/HUD change**. Scope local contrast/density, no unrelated Team/Bag regressions.

## 2. Profile: compact pinned character sheet
Proposed layout (example existing Mực data, not new stats):

    Mực · Border Collie                   wallet
    [Vòng đỏ]       [equipped Mực]       [Áo mưa]
    [Khăn xanh]       [sprite]           [Giày mềm]
    role/range        (existing compact context)
    Cấp27 + stars | HP739(+15) | Power106(+2) | Speed111
    Tốc cao → thanh lượt đầy nhanh
    [exact skill icon   Lùa bầy   ›]
    full explanation, numerical effect, ATB meaning
    lower growth/shards actions (scroll)
    [←] [Lên cấp · 1.080]

- game/ui/screens/dog.gd build, _big_view, _equipped_strip: retain pinned ProfilePortraitRow + existing real equipped sprite. Move the four existing read-only ProfileLoadout slots around central hero per D2: left collar+band, right vest+paws. Existing art/category(empty) icons and localized exact item captions; gear actually equipped only, no fake picture or + equip affordance. Use 26–32 logical icons and 12–13 logical captions with two real readable lines, full accessibility/tooltip. At320 viewport logical content~344, reserve each rail ~88–100 wide with hero112; two slots ~50–55 high each. Keep group no taller than current112 small if feasible (current140 tall), full silhouette incl ears/paws, no overlapping hero, text, wallet or badges. No arbitrary extra assets; side rails use existing opaque/dark contrasting surface. Narrow/long-name fallback use readable wrapping or compact single pinned4-slot strip near portrait, no clipping or hiding. Single canonical ProfileLoadout with four actual Slot_<key> node children if practical; if layout requires nesting, adapt tests to count four actual named controls, no fake hidden duplicates or Button descendants. No gear changes, new gear popup, profile shortcut or Quick Equip here. Existing identity name+breed remains full raw name/translated breed, tooltip/accessibility and rare wrapping if needed. Role/range context stays meaningful and readable; reuse space, no duplicate line. Screen-local heading/spacing only, no global frame edits.
- Preserve _build_level_hint as FIRST scroll card, immediately after pinned group. All target-cost, valid retry context, recovery/reduced-relay and refusal semantics unchanged; never put gear scroll card ahead of hint. At ordinary no-hint entry keep actual level/star, current HP/PWR/SPD + next-level gains and all three named stat icons; explicit ProfileSpeedContext explanation stays. Existing high-contrast paper stat/skill cards readable; only compact local spacing (e.g. body8→4–6), not rigid shrinking. Ordinary level footer one primary CTA, exact prices and disabled state. Current max-level, star and shard-focus actions lower, existing unlocks/cost/state intact.
- _build_skill, _skill_steps, _show_tier: exact SkillDetails icon/button≥44px physical, full localized skill paragraph, current SkillPreview and ATB meaning. All milestones1/10/25/40 remain read-only previews, exact reached/locked semantics and actual multiplier/effect. No fabricated skilltree, no replacement of meaningful explain text. Existing modal keyboard Tab/ShiftTab/Enter/Esc and return focus retained; explicitly confine all four direction keys to modal controls (same defect class as Wave2), no accidental Level/Max/Star underneath, no spend/action/save. Scope focus-neighbor change to this modal only.
- Ordinary VI/EN320 targets: all 4 actual item icons+readable captions initially visible; current stats, SkillDetails, full skill prose/effect fit without scroll on representative Mực/Vàng/Milo; skill button y≤301 baseline (aim≤285 if space), skill bottom≤445; pinned group bottom≤146 ordinary screen; long/custom names fallback readable, no loss of full scroll reach. CTA pinned. At412/Desktop preserve complete hero/slots and readable skill/stats. Tested hint case may deliberately require scroll; first hint always wins. Preserve existing paper/dark UI style, labels 13–16 logical for actual stats/skill, ≥44px targets, no icon-only ambiguity.

## 3. Settings: actual options before decoration/debug

    Cài đặt                             wallet
    Ngôn ngữ     [Tiếng Việt] [English]
    Trò chơi
    [icon Âm thanh: Bật/Tắt]
    Tốc độ trận mặc định     [×1] [×2] [×4]
    [icon Sổ tay ›]
    Bản thử / Nhật ký (conditional flags)
    exact local privacy explanation
    log switch, download CSV (Web only), clear log
    Người chơi mới (existing 2 confirmations)
    Dữ liệu / Xóa bản lưu (existing warning)
    [←]              Phiên bản dd.mm.yyyy-patchxxx

- game/ui/screens/settings.gd: remove standalone104 logical decorative mascot row or keep compact ≤44–52 inline only if control targets still fit; top-align body (remove tall vertically centered gap). Group existing language, combined audio toggle, default pace first, then Handbook. No separate volume/FX sliders, fake account/motion controls, or extra language. Use existing icons+actual text, selected indication not color alone, compact 4–8 logical gaps and ≥50–52 logical control height (~44 physical at320). Short headings only where helpful; maintain wallet/header and pinned Back+version, no shared frame/theme change. Sổ tay before diagnostics; preserve same route, existing guide icon allowed.
- Keep sound_button, language_buttons, speed_buttons and BuildVersion fields; existing apply_sound/save_now, SaveStore.SPEEDS default only, OdLocale.change locale preference/error toast; no semantics/price/schema changes. Locale switching must update headings and preserve raw user name/game save. Add scoped actual-catalog translation entries for existing ‘Tải log CSV’ and ‘Chưa có nhật ký.’; verify English Web screenshot no Vietnamese command leakage. Diagnostic bench_enabled remains exact debug-only; playtest_enabled unchanged (debug or web_playtest). Actual Web local log/CSV action remains conditional and available. Full current privacy statement (local playtest/log.csv, no upload/no names) retained, no fake telemetry. Group lower diagnostic/log controls and data actions, clear distinction Xóa nhật ký ≠ Xóa bản lưu. New-player archive warning + both confirmations unchanged. Delete-save separate lower danger with full loss warning and existing two confirmation/cancel paths, no accidental destructive action.
- 320 targets: first language buttons y≤105 old178, sound y≤177 old249, speed y≤255 old344, Handbook fully visible before conditional lower diagnostics where possible; regular controls fit first viewport VI/EN while version/back pinned. Existing logs/danger still scroll-reachable. 412/Desktop top-aligned, no empty decorative gap; all regular actions readable. No font smaller than current 13–15, no control <44 physical.

## 4. Scope / independent acceptance
Allowed runtime dog.gd, settings.gd, localization catalog only as needed (local helpers inside screens). No global screen.gd frame/theme, Yard, Bag, Team, combat, stats, save, growth, economy or asset change. Keep all meaningful existing regressions: test_ui_profile.gd (all dogs, portrait pinned, stat icons), test_dog_skill_milestones.gd (full text/icon/numeric equality every threshold both langs, keyboard), test_ui_icon_dog_gear.gd, test_inventory_dock.gd (4 slots read-only), test_ui_wardrobe_origin.gd, test_locale_preferences.gd, test_locale_yard_route.gd, test_build_version.gd, hints/recovery and existing full suite. Adapt actual containment only if real layout requires it, never weaken behavior or use dummy nodes.
- Exact base/candidate native actual framebuffer A/B five matrices VI/EN320×568, VI/EN412×915, VI1280×720, pinned engine. Genuine M90 Mực 4 items; other Vàng/Milo, empty/partial/full gear, all dog roles/skills, long item/breed/raw custom names. Full item caption and silhouette, no artwork/control overlap; 4 distinct actual read-only slots initially, no duplicate actions; pinned portrait/gear while scroll, ≥44px touch. Current exact stats + hint/price/first card and retry/cancel/refusal; existing growth only on explicit action. Actual SkillDetails opens full skill; preview reached/locked1/10/25/40 no spend; Arrow/Tab/Enter/Esc/Close focus stays in modal and opener receives focus, save and wallet unchanged. Native tests of every skill; screenshots representative rather than claim fake game-wide visuals.
- Settings normal/debug/Web feature-gate states. Actual native UI language, sound and default-speed controls/cold reload correct; no accidental battle speed change, raw profile names intact. Actual settings entry and scroll each viewport; version always visible. Debug bench and conditional log toggles, CSV only actual Web, data erase/new-player confirmation1/2 cancel safe (destructive test only isolated test copy). No fake settings or feature gate claims. Read-only inspect leaves save bytes unchanged; explicit existing toggles affect only intended field. Actual official Web release/debug WebGL2 VI320, EN412 at least, verified full PCK normal GET and no JS/script/network errors. Preserve all old texture/gameplay/save bytes and Web pack capacity policy; physical Android/owner Windows/human usability NOT_RUN unless actually tested.
- Evidence and independent Design/QA/Advisor verdict at exact head; merge/public only OC gate, do not duplicate runner/branch with competing lanes. Map/results, desktop reflow and inventory bottom-sheet study later separate waves.


## Execution handoff
- Sole runtime branch `work/ux-profile-settings-p032`, from exact main `ccf0b61929cec0d35e20c5fb963d5910bf385a72`. Independent approved design plan `53f4187405bedbe86a5d56e64f825c78eaf5a063`. Display version `29.12.2026-patch003`.
- Only scoped native UI/test/catalog code, independent exact-source QA/design/advisor, actual native and official Web, all old traces/save compatibility and PCK gate. OC owns main gate; no public deploy from this work.
