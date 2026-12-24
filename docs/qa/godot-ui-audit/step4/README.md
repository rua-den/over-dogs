# Bảng native 60 màn / Tháp / ứng viên tiếp theo

Mốc 24/12/2026. Main receipt `db5e627ef3efa9ce0dbf01511a389a7d0a946bb2` xác nhận 60 màn + Tháp + weekly + daily v4 (48/48); weekly receipt 12297a8d (45/45). Main receipt `c8d65e2474fc65719ba772922a07ea8a261f2a13` thêm epilogue (49/49), Shop lên main `8c409070` với 50/50; bản tích hợp kế tiếp gồm [Việt/Anh 55/55, kiểm intro sửa 44px](../../step4/locale/README.md). Đây là phần mở rộng của [canvas 52 khung](../../../../prototypes/game-map/index.html#NATIVE-MAP-060), không phải board mới, không phải bản chơi web. Các hình/khung thiết kế không phải ảnh chụp Godot. Màu cũ trong canvas mô tả concept, trạng thái native xem các card Audit Godot. Không chạy public hoặc bổ sung art/nhạc vào game.

## Ma trận audit theo bản đã kiểm

| Thẻ / khung | Phạm vi đã quan sát | Trạng thái còn thiếu |
|---|---|---|
| NATIVE-MAP-060 / C1, C2 | Checkout `e076d2a77d7f247cea7732777d5d507553b20e57`: [map60 native layout](map60_layout.log), đủ 6 chương thực, 11 mốc tiến độ × 3 viewport 320×568, 390×844, 1280×720. Kiểm 10 màn/chương, khóa, tab đang mở, CTA trong viewport, tab trước/sau. | Fixture chỉ đặt progress để kiểm geometry, không tự nhận là đã chơi thắng. GameData không thay, CH3 dùng nền riêng sẵn có, CH4–6 ghi Nền tạm. PNG duyệt mắt/FPS còn thiếu. |
| NATIVE-BATTLE-060 / C3, C4, C6 | [CH3](../../step4/chapter3/README.md) 585; [CH4](../../step4/chapter4/README.md) 795; [CH5](../../step4/chapter5/README.md) 708; [CH6](../../step4/chapter6/README.md) 708 native checks trên các frozen tree. [Save trắng 60/60](../../step4/earned-campaign/full60/README.md) 77 trận thật và 24-seed pacing. | Không cộng các số thành tỷ lệ người hoàn thành, tempo ngày 5 nhanh hơn target25, chưa thử người thật, không stage61. |
| NATIVE-TOWER-030 / E1 | Main đã có Tháp (receipt 932ec014); [native c252116](../../step4/tower/README.md) 551/551 từ save40, xuyên 30 tầng; view test 47. | Duyệt ảnh và cân bằng từng tầng chưa có. |
| NATIVE-WEEKLY-001 / E2 | ứng viên tích hợp local `adf2a8363828b156c39e71c6af323030020112de` 91 native QC trong [raw log](weekly-adf2a836.log); component source `91683a6a09f3853efa13173001e7ea467d274962` kiểm 69 ở ba kích thước. Mã test ở candidate: `game/tests/test_weekly_ui.gd`, `game/tests/test_weekly_main_save.gd`. | Đã lên main, 45/45 exact combined. Còn PNG/thiết bị/retention. |
| NATIVE-DAILY-001 / B1/B2/B3 | [32 native](daily-5f8ce7d.log) trên source 5f8ce7d; [43/43 suite](daily-weekly-cdc2558-suite.log) trên local `cdc2558bbe2439c8ce2693798a690bb3654d4688`. Mã test: `game/tests/test_daily_gameplay.gd`, `test_daily_quests.gd`, `test_daily_ui.gd`. | Không nhầm Quà 7 ngày. Đã lên main, 48/48 exact combined 0df0ac4a; không xác nhận full60 trên cdc2558. |
| NATIVE-EPILOGUE-060 / C5 | ứng viên `be84ff7acc418c569c92c3e68b66778d4c357b33` [46/46 suite](epilogue-be84ff7-suite.log). [Native 31](epilogue-earned59.log) dùng save59 đã kiếm, lần đầu và replay win tick146, thêm fixture lỗi thoát trước xem. Test `game/tests/test_campaign_epilogue_ui.gd`. Text 320×568 thực có giao scroll viewport. Combined 298f2c4 có [old v2 QC](epilogue-combined-oldv2.log) và [v4 QC](epilogue-combined-v4.log), [full serial 49/49](epilogue-combined49.log), main c8d65e2. | Dòng dẫn không phải cutscene/ màn61. Không PNG render. |
| NATIVE-GEAR-BAP / D5, D6 | [Suite chương3](../../step4/chapter3/chapter3-combined-fixed-suite.log) chứa native Bắp1582 và Vàng2037; Bắp 10 lớp mặc ×4 hướng ×4 frame Run gốc, đúng body Golden. | Không coi PNG Idle là Run/tiến độ 8 hướng hoặc lớp đủ mọi chó. |
| NATIVE-LOCALE-001 / G1 | Source `e6bd33ad5b98db0989cc0b99139126dfe7a034c7`, dynamic `6c6febc4c5c1742420faa552c8abc8551caa820b`, [566 preference](locale-pref.log) + [57 route](locale-playable.log) actual intro→màn1→map/side menus. | 320×568 thực logic layout; [Final native 55/55](../../step4/locale/README.md), các tuyến chính; chưa full mọi copy, không PNG. |
| NATIVE-SHOP-001 / F1 | Local source `73645f12d387fbfc962248e837eae1cf80779850` [49 native](shop-73645f1.log), EN `98bd321` [14](shop-en-98bd321.log); exchange cố định, save fail retry. | Main `8c409070` [50/50](../../step4/shop/README.md); giá provisional, chưa mũ/ảnh duyệt; không tiền thật, RNG. |

Additional local combined receipts: [weekly 45 files](weekly-combined45.log), [daily 48 files](daily-combined48.log), [daily old40 native 32](daily40-combined.log). Chỉ xác nhận merge remote nếu đã có receipt cụ thể.

## Cách kiểm

```sh
godot --headless --path game --import
godot --headless --path game --script "$PWD/docs/qa/godot-ui-audit/step4/map60_layout.gd"
python3 prototypes/game-map/check-audit.py
CHROMIUM_BINARY=/path/to/chromium node prototypes/game-map/test-audit.cjs
```

Chạy bản QA 60 màn, Godot Linux 4.8 `6b1d9928d`. Native probe độc lập dùng thư mục save fixture mới và không phát thưởng. Lượt ban đầu của chính audit [6 lỗi](map60-layout-first-test.log) do giả định sai rằng nền của chương3 cũng có nhãn tạm, không phải bug game. Chỉnh điều kiện theo dữ liệu thật: Sân lò gốm có nền riêng; CH4–6 dùng nền tạm. Không đổi gameplay trong commit audit.

Bằng chứng ở đây giữ log gốc của ứng viên tuần/ngày/epilogue (bao gồm cảnh báo teardown và trường hợp ghi save lỗi có chủ đích); không đọc hay đính kèm save của người chơi. Các test chạy headless, không tuyên bố render. Browser test chỉ là kiểm **bảng HTML**, không phải gameplay web hoặc chụp màn Godot. [8 thẻ trước khi thêm Shop](html-board-eight.log); [9 thẻ đủ](html-board.log) ở 320×568, 390×844, 1280×720. Hệ thống thiếu binary sau wrapper Chromium ([lỗi](html-browser-wrapper-fail.log)); chạy được bằng Chrome Headless Shell thực có sẵn. Không coi screenshot HTML là hình native.

Bản cập nhật badge cuối (Shop/main, Việt/Anh) đã kiểm lại [3 viewport Chromium](html-board-final.log): 52 khung, 9 thẻ, 27 jump/biên modal, 144 cặp và 64 PNG Idle thật. Không phải ảnh chụp Godot.
