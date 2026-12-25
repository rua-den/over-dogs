# Gate A cũ, tuyến tự kiếm →77 · OC

Baseline `902e8d4459525d061f22b6c29ea81cbb021f1992`: canonical `GODOT=godot bash game/tests/run_all.sh` **76/76 PASS** (76 scripts, not 76 levels tested by a person); [fresh 1→60](earned-fresh-60.log), game tree `28a6d14cd228a69d9039c5b158525bf5741dd61e`. Existing design audit and data baselines unchanged. Save 60 `d063136657bf2c4f72c20da685f21c2f1e0b9127fd5eb8cb380e387742b773d5`; independent 60→63→66→69→72→75 reproduced the archived **exact** save 75 SHA256 `8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88`. Neither the actual save file nor private image sources are published.

77-only candidate `d1d9a9be5270efd692b4bed72906fd1e8c74627d`, game tree `fa7e80e7ec785347e14e100eee600cdace983f6d`. Natural team Vàng/Mực/Milo/Bắp/Lạp Lv22; same saved team/gear, no additional spend. Independent Godot 4.8 Linux headless scene traversal, same fixed 13 formations, actual earnings/shard accounting, no net claim across branch wins. 76 12W/1L; replay 486/3. **77 8W/5L**, all 13 resolve by hold-target; victories pay 1640/10, losses remain76/no payout. The default formation loses; moving to cells 20,16,18,26,28 wins at tick 186. The test is repeatable proof of route and formation differences, not player winrate. Field `hatches` counts child spawns, not attempts. No full 78 claim at this checkpoint.

```sh
godot --headless --path game --script "$PWD/docs/qa/post60/earned/probe.gd" -- --from75 --end=77 --all-zs-layouts --check-replay76
```

| Stage | Formation | Speed | Result | Reason | Ticks | Rice/stone | Claimed | Hatches |
|---|---|---|---|---|---:|---|---:|---:|
76 | 22,16,18,25,29 | ×1 | won | elimination | 114 | 1620/10 | 76 | 0
76 | 20,16,18,26,28 | ×2 | won | elimination | 114 | 1620/10 | 76 | 0
76 | 16,18,15,25,29 | ×4 | won | elimination | 152 | 1620/10 | 76 | 1
76 | 17,16,18,22,27 | ×1 | won | elimination | 104 | 1620/10 | 76 | 0
76 | 15,19,17,25,29 | ×2 | won | elimination | 128 | 1620/10 | 76 | 0
76 | 18,16,20,28,26 | ×4 | lost | elimination | 179 | 0/0 | 75 | 1
76 | 22,20,24,27,17 | ×1 | won | elimination | 168 | 1620/10 | 76 | 1
76 | 15,17,19,25,29 | ×2 | won | elimination | 122 | 1620/10 | 76 | 1
76 | 24,20,22,25,29 | ×4 | won | elimination | 133 | 1620/10 | 76 | 0
76 | 25,26,27,28,29 | ×1 | won | elimination | 174 | 1620/10 | 76 | 1
76 | 15,17,19,26,28 | ×2 | won | elimination | 124 | 1620/10 | 76 | 1
76 | 15,17,19,20,24 | ×4 | won | elimination | 124 | 1620/10 | 76 | 1
76 | 19,17,15,29,25 | ×1 | won | elimination | 128 | 1620/10 | 76 | 1
76 | 22,16,18,25,29 | ×1 | won | elimination | 114 | 486/3 | 76 | 0
77 | 22,16,18,25,29 | ×1 | lost | hold-target | 108 | 0/0 | 76 | 2
77 | 20,16,18,26,28 | ×2 | won | hold-target | 186 | 1640/10 | 77 | 2
77 | 16,18,15,25,29 | ×4 | won | hold-target | 250 | 1640/10 | 77 | 2
77 | 17,16,18,22,27 | ×1 | won | hold-target | 197 | 1640/10 | 77 | 2
77 | 15,19,17,25,29 | ×2 | lost | hold-target | 165 | 0/0 | 76 | 2
77 | 18,16,20,28,26 | ×4 | lost | hold-target | 142 | 0/0 | 76 | 2
77 | 22,20,24,27,17 | ×1 | won | hold-target | 145 | 1640/10 | 77 | 1
77 | 15,17,19,25,29 | ×2 | lost | hold-target | 139 | 0/0 | 76 | 2
77 | 24,20,22,25,29 | ×4 | won | hold-target | 186 | 1640/10 | 77 | 1
77 | 25,26,27,28,29 | ×1 | won | hold-target | 214 | 1640/10 | 77 | 1
77 | 15,17,19,26,28 | ×2 | won | hold-target | 202 | 1640/10 | 77 | 2
77 | 15,17,19,20,24 | ×4 | lost | hold-target | 139 | 0/0 | 76 | 2
77 | 19,17,15,29,25 | ×1 | won | hold-target | 235 | 1640/10 | 77 | 2

The run exited 0 with `Z-S PASS through 77`. Fast harness shutdown also logged 4 ObjectDB instances/2 resources still in use, as intermittently on the baseline probes. Not asserting leak-free runtime, native device performance, audio, pixels, or Human Gate A. The pace of four virtual days for the 60-stage path is not an observation from people.

<details><summary>Canonical baseline transcript (76 test scripts)</summary>

```text
ĐẠT   tests/test_balance_stages.gd
PASS test_balance_stages
ĐẠT   tests/test_battle_rules.gd
PASS luật trận chung (1108 phép kiểm)
ĐẠT   tests/test_battle_skills.gd
PASS 12 chiêu, số tính tay (65 phép kiểm)
ĐẠT   tests/test_battle_speed.gd
PASS tốc độ (1 phép kiểm)
ĐẠT   tests/test_campaign_corn.gd
PASS test_campaign_corn: 162/162
ĐẠT   tests/test_campaign_epilogue_ui.gd
PASS test_campaign_epilogue_ui: 31 checks, actual boss60 and saved once story
ĐẠT   tests/test_campaign_granary.gd
PASS test_campaign_granary: 223/223
ĐẠT   tests/test_campaign_kiln.gd
PASS test_campaign_kiln: 163/163
ĐẠT   tests/test_campaign_route_save.gd
PASS test_campaign_route_save: 66 checks (native route, v2 save continuity)
ĐẠT   tests/test_campaign_well.gd
PASS test_campaign_well: 275/275
ĐẠT   tests/test_challenges.gd
PASS Challenges: 417 checks; 30/30 tower floors cleared and replayed, 4/4 weekly fights; rewards 585 coins / 6 tower treats / ["tuyet"]; failures 0
ĐẠT   tests/test_coc_tia_art.gd
PASS: native stages 19/20 bind real distinct Cóc Tía atlas; 8 distinct grounded poses, normal Cóc bùn unchanged
ĐẠT   tests/test_daily_gameplay.gd
PASS Daily native v4 route: 31 checks, 0 failures; v3 -> home -> campaign -> chest+quest -> refused write -> retry -> reload
ĐẠT   tests/test_daily_quests.gd
PASS Daily quest budget: 757 checks, 0 failures (isolated; no store/UI)
ĐẠT   tests/test_daily_ui.gd
PASS Daily UI component: 42 checks, 0 failures
ĐẠT   tests/test_exchange_locale.gd
PASS Exchange localization: 14 checks, 0 failures
ĐẠT   tests/test_exchange_shop.gd
PASS deterministic native reward exchange: 49 checks, 0 failures
ĐẠT   tests/test_floodplain_current.gd
PASS floodplain/current 87/87
ĐẠT   tests/test_floodplain_route.gd
PASS floodplain/route 107/107
ĐẠT   tests/test_floodplain_rules.gd
PASS floodplain/rules 12/12
ĐẠT   tests/test_golden_legacy_run_assets.gd
PASS Golden legacy Run asset import: 590 checks, 160 body/layer pose pairs, 64 real body clock samples, 0 failures (not Yard runtime)
ĐẠT   tests/test_golden_yard_run_layers.gd
PASS Golden Yard Run: 1582 checks, 0 failures (actual Bag/YardDog/draw plan/reload)
ĐẠT   tests/test_late_terrain.gd
PASS late terrain helper 2859 checks (not DogBattle runtime)
ĐẠT   tests/test_late_terrain_runtime.gd
PASS late terrain runtime 95 checks (actual DogBattle isolated mechanics)
ĐẠT   tests/test_leather_vest.gd
PASS leather-vest: 28 checks, 0 failures (native menu signals/resources, headless)
ĐẠT   tests/test_locale_daily_photo.gd
PASS locale Daily/photo/bench 38/38
ĐẠT   tests/test_locale_playable_route.gd
PASS locale playable route 61/61
ĐẠT   tests/test_locale_preferences.gd
PASS locale preferences/UI 680 checks
ĐẠT   tests/test_locale_yard_route.gd
PASS locale yard route: 429 checks
ĐẠT   tests/test_magnet_launch.gd
PASS magnet/launch 264/264
ĐẠT   tests/test_magnet_satellite.gd
PASS magnet/satellite 101/101
ĐẠT   tests/test_magnet_shield.gd
PASS magnet/shield 124/124
ĐẠT   tests/test_meta_meals.gd
PASS test_meta_meals: 14 kiểm tra
ĐẠT   tests/test_meta_player.gd
PASS test_meta_player: 183 kiểm tra
ĐẠT   tests/test_meta_stats.gd
PASS test_meta_stats: 231 kiểm tra
ĐẠT   tests/test_mirror_ice.gd
PASS mirror/ice 97/97
ĐẠT   tests/test_mirror_port.gd
PASS mirror/port 113/113
ĐẠT   tests/test_mirror_signal.gd
PASS mirror/signal 128/128
ĐẠT   tests/test_playtest.gd
PASS test_playtest: 68 kiểm tra
ĐẠT   tests/test_raincoat.gd
PASS rain-coat: 28 checks, 0 failures (native menu signals/resources, headless)
ĐẠT   tests/test_review_fixes.gd
PASS test_review_fixes: 102 kiểm tra
ĐẠT   tests/test_save_migration.gd
PASS test_save_migration: 63 kiểm tra
ĐẠT   tests/test_save_store.gd
PASS test_save_store: 281 kiểm tra
ĐẠT   tests/test_sim_parity.gd
PASS 361 trận, 45761 nhịp khớp trạng thái (22 trận so từng sự kiện, 339 so hash) kết cục={ "won/elimination": 211, "lost/elimination": 49, "draw/duration-guard": 40, "won/hold-target": 42, "lost/hold-target": 8, "draw/hold-timeout": 5, "lost/hold-timeout": 5, "won/hold-timeout": 1 } sự kiện={ "move": 4511, "hit": 24244, "wait": 111, "mark": 732, "guard": 4996, "windup": 218, "splash": 206 }
ĐẠT   tests/test_sim_rules.gd
PASS 47 kiểm tra luật (lỗi push_error phía trên là chủ ý)
ĐẠT   tests/test_split_spores.gd
PASS split/spores 137/137
ĐẠT   tests/test_tower_ui_save.gd
PASS test_tower_ui_save: 47 checks, actual Godot battle/UI/save
ĐẠT   tests/test_ui_battle_audio.gd
PASS test_ui_battle_audio
ĐẠT   tests/test_ui_flow.gd
PASS test_ui_flow
ĐẠT   tests/test_ui_frame_stats.gd
PASS test_ui_frame_stats
ĐẠT   tests/test_ui_gear_lookup.gd
PASS gear lookup: 290 checks, 64 matching files; 0 failures
ĐẠT   tests/test_ui_journey.gd
PASS test_ui_journey: 4789 kiểm tra
ĐẠT   tests/test_ui_main.gd
PASS test_ui_main: 42 kiểm tra
ĐẠT   tests/test_ui_poses.gd
PASS test_ui_poses
ĐẠT   tests/test_ui_profile.gd
PASS profile: 252 checks; 0 failures
ĐẠT   tests/test_ui_remaining_screens.gd
PASS remaining screens: 548 checks; 0 failures (no rendered screenshot)
ĐẠT   tests/test_ui_result_width.gd
PASS result layout: 304 checks; 0 failures
ĐẠT   tests/test_ui_roster.gd
PASS roster: 712 checks; 0 failures
ĐẠT   tests/test_ui_skills.gd
PASS test_ui_skills: 12 chiêu
ĐẠT   tests/test_ui_wardrobe.gd
PASS wardrobe: 585 checks, 0 failures
ĐẠT   tests/test_ui_yard_bounds.gd
PASS yard bounds: 480 checks; 0 failures
ĐẠT   tests/test_urban_cable.gd
PASS urban/cable 116/116
ĐẠT   tests/test_urban_light.gd
PASS urban/light 89/89
ĐẠT   tests/test_vang_legacy_run_assets.gd
PASS Vang legacy Run native assets: 695 checks, 160 synchronized pose indices, 40 four-frame clips, 0 failures (import proof; not Yard runtime)
ĐẠT   tests/test_vang_yard_run_layers.gd
PASS Vang Yard Run integration: 2037 checks, 0 failures (headless actual bag+YardDog+draw plan)
ĐẠT   tests/test_weekly_main_save.gd
PASS test_weekly_main_save: 74 checks, real battles + old save/reload/rollback
ĐẠT   tests/test_weekly_ui.gd
PASS Weekly chooser: 69 checks, 0 failures (buttons, loan ownership, receipts, 3 sizes; component scope)
ĐẠT   tests/test_wind_lagoon.gd
PASS wind/lagoon 95/95
ĐẠT   tests/test_wind_lighthouse.gd
PASS wind/lighthouse 105/105
ĐẠT   tests/test_wind_pass.gd
PASS wind/pass 103/103
ĐẠT   tests/test_zn_map_save.gd
PASS ZN MAP SAVE 192/192 actual authored route
ĐẠT   tests/test_zo_map_save.gd
PASS ZO MAP SAVE 225/225 actual authored route
ĐẠT   tests/test_zr_map_save.gd
PASS ZR MAP SAVE 37/37 mode=authored native route
ĐẠT   tests/test_zs_map_save.gd
PASS ZS MAP SAVE 150/150 actual authored route
ĐẠT   tests/test_zu_map_save.gd
PASS ZU MAP SAVE 163/163 actual authored route
ĐẠT   tests/test_zw_map_save.gd
PASS ZW MAP SAVE 326/326 actual authored route
Đã chạy 76 tệp kiểm tra
```
</details>
