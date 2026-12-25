# Xóm nhỏ: classic prototype + playable campaign

Entry: serve the repository root, then open `prototypes/p0a5-04/index.html`.
No launch page or ballot. The original gate, naming, feeding, yard, kennel, tutorial map, lineup, ATB and three-rice reward remain. Campaign unlocks only after claiming that reward. The original save namespace is unchanged. Campaign state is written as an extension in the same record, in the same transaction. Never imports the archived MVP save. Corrupt campaign extension is not reset. This is a local, one-tab prototype, not concurrent/multi-device persistence.

**Yard.** Bounded, independent targets, pauses, separation and travel, not just sprite bobbing. Up to six earned residents visible (the isolated Settings → Sân 10 cún crowd test shows ten); no animation frame loop on other views, when hidden or when reduced motion is requested. The mature example under Settings → Sân 6 cún has Mận (adult chó cỏ), Milo, Bắp (Golden), Mực (Border Collie), Lạp Xưởng and Bánh Bao (Pug). Six run sheets are the existing approved-variant-compatible motion candidates, not newly approved production art. On an earned fresh save Vàng stays a puppy: four-way juvenile Idle before the first meal and when no ball is in play. After the first bowl Vàng can join the nearest-three runners, using the four authored juvenile Run poses per facing only while chasing. It stops by the ball, then holds Idle at its new yard location until the next toss. Reduced motion or an undecodable Run sheet leaves juvenile Idle, never the adult chó cỏ, Na or a translated portrait.

**Player loop.** One owned puppy → four tutorial guests → claim 3 rice → recruit four friends individually, bring five to Ngõ tre → clear, claim first land / coins / collar → recruit the sixth and choose five. Five stages in three regions include timed 3-stake control and a telegraphed boss; retry and retreats, training, four equipment slots/ten items, and an offline territory ledger with capped time and single claims. Free recovery at zero rice. The fixture roster is deliberately different from an earned starting household. No ads, PvP or backend; clothing art overlays and final game balance aren't signed off.

## Reproduce from this folder

Run from `prototypes/p0a5-04`:

    node battle/battle-test.cjs
    node tests/yard-roam.test.cjs
    node --test tests/economy.test.cjs
    node tests/campaign-battle.test.cjs
    node tests/classic-campaign.test.cjs

- Classic tutorial: ×1/2/4 same trace, win 72 ticks / 55 actions, loss 115 / 74. No campaign engine replaces it.
- Real browser preview: normal entry → adopt, move Vàng's actual hit target (595,369 → 740,388 CSS pixels) → feed → original 5v5 → win and claim → four individual recruits → Ngõ tre win / claim → territory → sixth Pug → train Vàng / equip red collar → reload six outdoors → live three-stake board with two clocks. No save injection on this journey.
- Economy suite 18/18. Seeded matches compare every action at ×1/2/4 in all five stages; a contested 90 s draw and an alternative formation loss, boss cue/splash. Save/routing integration runs all 5 wins, reward reloads, duplicate claims, team changes, recovery and view teardown. Winning route battle durations: 25.8 + 53.4 + 33.3 + 28.8 + 26.1 = 167.4 simulated seconds, excluding tutorial and time in menus.
- 15–25 min natural first-time **human** session, physical iPhone/Android, production Godot performance and animation/gear visual sign-off: NOT RUN. Functional HTML MVP is testable; these gates are open.

## P3/P4 courtyard and care completion

The visual reference is the project's own `prototypes/p0a5-03/index.html` and its Goal v1 atlas/courtyard. Its HUD, four bottom actions and warm tile scene match the observed HK01 example. The HK01 public deployment SHA/edit access was not verified; **this build is Xóm nhỏ, not a write to HK01**. No re-vote, new art or third-party downloads. Normal saves still start with a single Vàng; see Settings → Sân 6 cún for the separate example. Primary buttons: Chuồng, Túi, Bản đồ, Xếp đội; use Về sân on the map. Throwing the ball retargets the dogs without advancing their stats; 4 hướng previews Na and Milo independently, with exact paused frame stepping, without changing ownership.

- One portion/active dog per half hour **after** the first manual bowl. With land, Vàng also guards; count a guard on the team once. Non-guard reserves are free. No feeding debt for the unadopted/unfed tutorial; no guessed elapsed time if a legacy household lacks all timestamps. Old land meal deadlines are inherited, not restarted. A return card opens elapsed time, rice consumed/short, unclaimed production, next meal and whole meals affordable. Positive earnings require a separate claim. Without earnings you can acknowledge the care-only ledger. No offline growth or death. Six-hour cap per uninterrupted interval. A local single-tab toy, not tamper-resistant multiplayer.
- Vàng can train at 25 fullness vs the usual 35; Mực +10 HP; Milo +4 ATB speed; Bắp +2 power; Lạp Xưởng pays 1 rather than 2 coins to train; Bánh Bao spends 10 rather than 15 fullness. Check Chăm sóc for rules/current stats. Stats flow through the actual battle snapshot, care rules apply in the same economy transaction as payment.
- Stale-reward regression: wait 90 min on the first victory with zero rice, then claim → 3 rice, 0 spent, 3 missed. Repeat/rewind cannot pay past bills with future rice. Checked before land, at exactly 30 minutes, after legacy migration, insufficient stocks, bench/guard overlaps and an extended absence.
- Earned, same-strength capture-stage retry: clear Ngõ tre, equip Vàng's red collar, no training. Deployed [28,26,15,24,20] loses at 90.0 s; standard [22,16,18,25,29] wins by holding two stakes at 53.4 s. Zero-based cells; test uses real battle mount callbacks and compares results.
- Browser QA of this edition: normal entry resumed a saved six-dog yard and showed the actual away summary; isolated fresh slot through original guided battle, 3-rice reward, all four recruits, Ngõ tre, first land, Pug purchase and reload (6 present, 5 on team, 6 rice/2 coins). Actual button clicks for ball, four-direction preview and Bản đồ → Về sân. Phone-size browser frames: 320×568 (earned six) and 390×844 (one puppy). Test harness is not included in the game. No physical-device or human pacing claim.

## Xóm nhỏ: kiểm đúng bản sẽ đưa lên web

Từ gốc repo, đóng gói rồi test chính các tệp tĩnh, không đưa asset nguồn, QA hoặc thông tin Git lên web:

    python3 tools/package-xom-nho.py ../xom-nho-public
    CHROME_BIN=/path/to/chromium python3 -B prototypes/p0a5-04/qa/smoke-xom-nho.py ../xom-nho-evidence --repo ../xom-nho-public --candidate-art --density

Script mở link gốc, kiểm luồng thật từ nhận Vàng tới đủ năm chặng bằng nút cảm ứng, nhận từng thưởng rồi tải lại, chọn cún, trang bị và trở về sân. Trận thua/Thử lại, lượt vắng mặt và sân 1/5/10 chạy trong lượt mẫu riêng. Kết quả JSON/ảnh được lưu ở thư mục bằng chứng do người chạy chọn. Dùng test sân riêng để kiểm cún bị che ở nhiều độ rộng. Đây không phải chơi thử trên thiết bị thật.

### Vàng con · Chạy theo bóng

`python3 tools/export-vang-run-catalog.py --check` checks that the one allowed web Run sheet and timing bundle match the Godot-source JSON exactly. The public bundle includes only `art/run-v2/vang-battle.png` and its generated JS, not the Godot metadata, review-only atlases, raster boards or tests.

Run the actual touch checks against the repository or a served package:

    CHROME_BIN=/path/to/chromium python3 -B prototypes/p0a5-04/qa/vang-yard-run.py --base http://127.0.0.1:8080 --width 320 --height 568 --output ../vang-320
    CHROME_BIN=/path/to/chromium python3 -B prototypes/p0a5-04/qa/vang-yard-run.py --base http://127.0.0.1:8080 --width 390 --height 844 --output ../vang-390

The browser test uses the real gate, adoption, first feeding and tap target. It samples world position, source canvas crop, return to Idle, reduced motion, a wrong-grid negative, and unchanged earned save after the actual ball loop. An interaction with a toy does not create an item, consume a meal or grant a reward. Four-direction showcase and Milo remain unchanged.
