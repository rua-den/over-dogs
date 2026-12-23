# Bản đồ gắn nút + hộp · P0A.5-04

Mỗi dòng là binding có thật; nhiều nút dùng chung một nền, không bake chữ. Xem JSON để lấy selector, Theme variation và hành vi.

1. **global · Cơm · {rice}** → `ODResource`  
   `header [data-a=bag]`. Open bag, not claim.
2. **global · Chọn kịch bản thử** → `ODRound`  
   `header [data-a=settings]`. Open scenarios; fixed 44×44 + icon-settings.
3. **global · Nhà / Chuồng / Túi / Bản đồ** → `ODTab / ODTabSelected`  
   `nav .dock button[data-a=home|kennel|bag|map]`. Select tab via aria-current=page. Map remains tappable to explain the first-feed lock.
4. **ledger screens · Quay lại** → `ODBack`  
   `.bookhead button[data-a=home|welcome|kennel]`. Go to caller; preserve kennel selection and scroll. Use icon-back.
5. **welcome · Tên cún** → `ODField`  
   `#nickname`. Edit; limit 14 characters. Unconfirmed data, not a button.
6. **welcome · Đón cún về sân** → `ODPrimary`  
   `[data-a=adopt]`. Accept once; open yard.
7. **save error · Thử lại / Chơi tạm** → `ODPrimary / ODSand`  
   `[data-a=reload] / [data-a=guest]`. Retry read or temporary guest without overwriting original.
8. **yard · Chọn {tên cún}** → `ODHotspot / ODHotspotSelected`  
   `.pet[data-a="dog:{id}"]`. Sprite+shadow above clear target. For selected dog draw ring, name tag; mature yard opens profile.
9. **yard · Cho cún ăn từ bát cơm** → `ODHotspot`  
   `.foodBowl[data-a="feed:0"]`. Place prop-feed-bowl above transparent hitbox. Trigger feed, not a second reward.
10. **yard, profile · Cho {tên cún} ăn / Cho ăn · 1 cơm** → `ODPrimary`  
   `[data-a="feed:{id}"]`. If no rice or already full, keep tappable and show reason via ODToast; do not silently disable.
11. **yard · Xem hồ sơ / Nhiệm vụ** → `ODPrimary / ODSand`  
   `[data-a=profile] / [data-a=quests]`. Open selected dog record or quest log.
12. **yard · Xem bản đồ xóm** → `ODPrimary`  
   `[data-a=map]`. Open map; first-feed lock explains why.
13. **yard, result · Nhận 3 phần cơm** → `ODPrimary`  
   `[data-a=claim]`. One-time claim. In mature/claimed result omit CTA; never count twice.
14. **away card · Nhận {n} phần / Để sau / Mở lại thẻ thu hoạch** → `ODPrimary / ODSand / ODPrimary`  
   `[data-a=collectAway] / [data-a=hideAway] / [data-a=showAway]`. Collect only once; hide / re-open without changing pending award.
15. **kennel · Tìm cún… / Tất cả · Ngoài sân · Trong chuồng** → `ODField / ODSelect + ODPopup`  
   `#search / #filter`. Filter live. Place text/chevron separately. Normalize new grid scroll; preserve focus.
16. **kennel · {tên cún} / {ô trống}** → `ODCrate / ODCrateSelected / ODEmptyCrate`  
   `.kenGrid button[data-a="pick:{id}"] / .crate.empty`. 5 columns; 100 slots in unfiltered sample. Empty slots are not actions. Separate yard dot and long accessible name.
17. **kennel · Hồ sơ** → `ODUtility`  
   `[data-a=profile]`. Open selected dog. Back restores scroll.
18. **profile · Vào chuồng / Ra sân** → `ODUtility`  
   `[data-a=swap]`. Change residency only. Block last dog or >10 outside with toast; team is independent.
19. **bag · Chọn cún để chăm** → `ODPrimary`  
   `[data-a=kennel]`. Open kennel, no purchase.
20. **map · Sân phơi** → `ODMapPin`  
   `.mapPoint[data-a=stage]`. Map marker with separate flag opens same stage as CTA.
21. **map · Xem điểm đến** → `ODPrimary`  
   `[data-a=stage].action`. Stage detail.
22. **stage · Xếp đội / Quay lại** → `ODPrimary / ODSand`  
   `[data-a=battle] / [data-a=map]`. Open prebattle formation or back to map.
23. **missing module · Về bản đồ** → `ODSand`  
   `[data-a=map]`. Back safely; do not change progress.
24. **quests · Mở bản đồ / Về sân cho ăn** → `ODPrimary`  
   `[data-a=map|home].action`. Choose map or yard according to first meal.
25. **settings · Lần đầu / Sân 1 cún / Sân 5 cún / Sân 6 cún / Sân 10 cún / Trở về có quà / Kết quả thua / Trận thua mẫu** → `ODSand`  
   `[data-a="example:welcome|one|five|home|ten|return|loss|loss-battle"]`. Eight separate scenario buttons. Open isolated demo; no overwrite of ordinary save.
26. **settings · Về lượt chơi đã lưu** → `ODUtility`  
   `[data-a=goOriginal]`. Return from sandbox fixture.
27. **result · Xếp đội lại / Về sân** → `ODPrimary / ODSand`  
   `[data-a=retry] / [data-a=home]`. Restore formation on retry, no first-loss cost. Home remains available after win/loss.
28. **formation · ‹ Bản đồ / Xếp lại / Bắt đầu** → `ODBattle / ODBattle / ODPrimary`  
   `[data-action=back] / [data-action=reset] / [data-action=start]`. Back, restore formation, then start Full Auto.
29. **formation · Ô {16…30} · {cún|trống}** → `ODCell / ODCellAvailable / ODCellSelected`  
   `[data-action="cell15" … "cell29"]`. Lower half is interactive; move/swap/deselect. Upper 15 use ODAwayCell; neither team is targetable while fighting.
30. **formation · {tên cún} · {giống}** → `ODPortrait / ODPortraitSelected`  
   `button[data-portrait="0" … "4"]`. Select portrait or tap same again to clear; preserve focus. During battle no click; out state uses ODOutPortrait.
31. **battle · ×1 / ×2 / ×4** → `ODBattle / ODBattleSelected`  
   `[data-action=speed1|speed2|speed4]`. Choice remains selected; no per-turn input.
32. **battle · Tạm dừng / Tiếp tục** → `ODBattle / ODPrimary`  
   `[data-action=pause]`. Pause freezes the current match. Resume keeps HP and ATB; icon-pause/play optional alongside live text.
33. **battle · Rút lui** → `ODBattle`  
   `[data-action=retreat]`. Open modal and suspend fight while asking.
34. **retreat modal · Ở lại / Về bản đồ** → `ODBattle / ODPrimary`  
   `[data-action=stay] / [data-action=leave]`. Stay restores prior pause state; leave returns to map. Use ODConfirm over ODScrim.
35. **standalone module fallback · Về bản đồ / Xếp lại** → `ODBattle / ODPrimary`  
   `[data-action=back] / [data-action=retry]`. Standalone harness result only; embedded host normally renders result screen instead.

## Framed displays / meters / non-assets

- `slab`: welcome, yard care, mature yard, away/harvest, pending reward, map, stage, win/loss, save error and module-error bodies.
- `book`: kennel, profile, bag, quest list and test-scenario sheet.
- `confirm`: retreat dialog; panel above scrim.
- `dock`: bottom navigation group.
- `brand`: wordmark plaque; text + paw separate.
- `combat-head`: fight/formation header and living score.
- `combat-dock`: portrait rail container, instruction/event log, clock and action rows.
- `board`: 5×6 perimeter, transparent center, never bake dogs or cell labels.
- `ticket`: kennel selected dog, pending bag award, settings note.
- `row`: bag rice and coin strips.
- `quest`: journal task row; checkbox/check glyph separate.
- `portrait-mat`: profile illustration ground; dog is separate.
- `caption`: chapter / yard location plaque.
- `name-tag`: selected dog name.
- `toast`: runtime errors and notices, long strings wrap.
- `scrim`: retreat dimmer, full-rect noninteractive background under modal.
- `yard-seal`: slab/result emblem backing, fixed-aspect texture + separately placed rice/flag/leaf/clock/home.
- `rail-empty`: spare rail background / optional; corrected game uses per-portrait boxes.
- `meter-track`: back for hunger, HP and action time; keep individual UI node.
- `meter-hunger`: profile fullness (0–100).
- `meter-hp`: ally/enemy HP; cut from left.
- `meter-hp-low`: low HP; combine with numeric/readout and threshold.
- `meter-atb`: separate ATB clock; do not recolour HP as ATB.
- `cue-ground-ally/foe/acting`: under-token ally/foe/selected/acting outlines; marker shape is independent of colour.
- `cue-shadow / cue-yard-dot`: point of contact and kennel occupancy badge; neither is a button.
- `identity-free wrappers`: No new texture for structural .shell, .view, .scroll, .kenGrid, .actionrow, .row, text-only clock/score/instruction; lay out with Containers..

Ngoài phạm vi: không thêm màn shop, cây kỹ năng, giáp hologram, thanh EXP hoặc rút thăm; đó là mục tương lai, không có trong bản 557352a.
