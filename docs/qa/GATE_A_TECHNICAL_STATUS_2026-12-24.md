# Cổng A · bàn giao kỹ thuật 24/12/2026

**Phạm vi:** Godot 4.8 PC 20 màn, trước Cổng A. Tách rõ phần đã tích hợp, ứng viên và việc chưa có kết quả. Tài liệu này không thay [PLAN](../PLAN.md), [HANDOFF](../HANDOFF.md), [phiếu chơi thử](../PLAYTEST_A.md) hay quy trình phát hành. Không lấy số PASS mã nguồn làm tỷ lệ hoàn thành toàn game.

> **Cập nhật phạm vi, 24/12 14:47 ICT:** các kết luận “chưa mở Bước 4” bên dưới là lịch sử tại các SHA đã ghi. [Quyết định mới](../PLAN.md) cho phát triển Bước 4 trong khi chờ người thử; không cấp PASS Cổng A hay quyền công bố.

## 1. Mốc Git và kết quả thực

| Mốc main đã xác minh | Thay đổi | Minh chứng kỹ thuật |
|---|---|---|
| `046638d9c94c955a07004aab248fcaf8ee830859` | Bản 20 màn cho Cổng A; Godot ở game/. | Handoff gốc ghi 20 tệp test. Đây là baseline cũ, không phải kết quả mới. |
| `89a514d`, `761194a` | [Roadmap tới vũ trụ](../ROADMAP_SPACE_2026-12-24.md) và [backlog 38 pack art](../ART_PRODUCTION_BACKLOG_2026-12-24.md). | Chỉ plan, không mở màn 21–60 hay slot cún mới. |
| `b9cedd9` | Chặn cửa sổ giữ save cũ ghi khôi phục sau khi người khác chọn **Người chơi mới**; bản lưu được cất vẫn nguyên. | Regression test_playtest.gd và test_save_store.gd, bằng chứng ở bộ dưới. |
| `43da386` | Cảnh báo boss màn 18 khi hai đòn quét đồng thời: hợp các ô báo trước, không chỉ hiện một vùng. | [Trước](godot-ui-audit/sweep18-capture-before.log.txt) 5/8 ô ở tick 32/42; [sau](godot-ui-audit/sweep18-capture-after.log.txt) 8/8. Verify-only, không phải ảnh GPU. |
| `6e57e59`, `ec6deb5`, `4db533d152617cb2b3910ae779a914cc6b282694` | UX-001 giữ cún hiện trong túi và thử đủ 12 cún/12 món; UX-002 giữ hồ sơ cún ở trên, nhãn + icon stat; UX-003 sửa tên dài tràn thẻ. Mở rộng [game-map](../../prototypes/game-map/index.html) hiện có, không làm bản khác. | [23/23 tệp Godot](godot-ui-audit/regression-roster.log.txt); 585 wardrobe, 252 profile, 651 roster, 63 playtest, 273 save. 361 trận/45.761 nhịp parity. [Chromium 3/3](godot-ui-audit/html-browser-late.log.txt): 320×568, 390×844, 1280×720; 52 khung, 144 cặp đồ/cún, 60 link PNG lớp Idle. |
| `1904df119494222b4d52b87f3aa425b2440a583e` · tree `ed51d2f69f39911fb1b0e1136e68a697bbf742e5` | Đã tích hợp rain-coat: icon WebP mới, layer Idle riêng Vàng và Milo, cập nhật ma trận audit. | OC xác nhận cây kết hợp: 24/24 tệp Godot, 28 rain-coat, 68 playtest, 585 wardrobe, 651 roster, 252 profile; HTML 3/3 ở ba viewport trên. [Raw rain-coat 28 check](../../art/source/rain-coat-v001/godot-linux.log). Đã đối chiếu ref main, tree, 24 test file và 62 PNG layer trực tiếp cây Git. |

| `d3f3be595c5ccc8615ad2b9e0bf6a162323910a9` · tree `4ef133f6101cadb4a26c505d4a052209c9363530` (**main xác minh mới nhất**) | Cóc Tía có atlas riêng, chỉ boss 19/20; cập nhật HANDOFF, PLAN và provenance. | OC xác nhận **25/25** Godot Linux, test resource boss 19/20, parity 361 trận/45.761 nhịp; cùng chứng cứ HTML ba cỡ. [Log lane trước khi tích hợp](../../art/source/coc-tia-v01/proof/full-linux-b90e6d8.txt) và [màn 19/20](../../art/source/coc-tia-v01/proof/stages-19-20-linux.txt). Đã kiểm ref, tree, 25 script, 62 fitted PNG. |

Số trên là log đã có và biên nhận QC của OC, không nói planner vừa chạy lại suite. Xem [README audit](godot-ui-audit/README.md). Godot headless xác nhận resource/luồng node/nút/save; ảnh ghép atlas và ảnh browser của 52 khung không thay bằng chứng viewport Godot thật. Chưa có dữ liệu máy thật cho build này.

## 2. Art theo phạm vi, không báo đủ khi mới có tệp

| Việc | Trạng thái ở mốc d3f3be5 | Phạm vi / giới hạn bằng chứng |
|---|---|---|
| Áo mưa (rain-coat) | **Main**; nguồn lane 4bfed02 + 1eca1e3 | Hai cún × 4 hướng × 2 Idle, 16 tư thế, icon riêng, kỹ thuật equip/reload/unequip. [Nguồn và review](../../art/source/rain-coat-v001/README.md). Tổng fitted Idle tăng 60 → **62/144**, còn 82; Run/Bite và mười cún còn lại chưa nằm trong gói. |
| Áo da (leather-vest) | **Ứng viên cục bộ 71f987a**, chưa tích hợp ở mốc này | Nguồn lane có 28 check headless và review hình 16 pose; audit độc lập/runtime gộp đang chờ. Nếu hai cặp được xác nhận và merge, mới tính 64/144 (80 thiếu). Không gọi render Godot vì hình review là composite. |
| Cóc Tía (coc-tia) | **Main d3f3be5**; nguồn b90e6d8 + supplement 2388032 | Sprite riêng boss màn 19/20, 4 hướng × 2 Idle, pivot và scale cố định; không đổi Cóc bùn hay cơ chế tấn công. Lane có full 21/21 riêng, log ba lượt màn 19/20; suite gộp 25/25. Supplement giữ provenance và log đúng SHA; chưa có native screenshot/duyệt mỹ thuật. |
| Vàng Run 8×12 | **WIP đã lưu nhánh riêng** [19735ef043c6585a95a800832520b197daa14a1b](https://github.com/rua-den/over-dogs/tree/19735ef043c6585a95a800832520b197daa14a1b/art/source/vang-run8-v1) | Bốn master hướng thô được lưu; ứng viên đông cứng local d9507b5 có 8/8 atlas hash, 96 khung riêng, 9 F5 preview và Chromium ở hai cỡ theo QC; vẫn HOLD vì motion/duyệt hình, chờ upload WIP. Không tính 96/96 đã nghiệm thu hoặc nói hướng chéo đã vào gameplay Godot. Giữ atlas sản xuất cũ; cần shape/cadence/loop QC đủ 8 hướng trước khi dùng/nhân rộng. |
| Concept theo vùng hậu 60 | **WIP đã lưu nhánh riêng** [0bfffbc60b63a57c02d7ba9ebd38187a698e1dd7](https://github.com/rua-den/over-dogs/tree/0bfffbc60b63a57c02d7ba9ebd38187a698e1dd7) | Sáu concept quái thường + sáu tư thế báo đòn boss = 12 concept đã lưu, chưa là bộ sản xuất 6 vùng/12 quái + 6 boss; không mở map/gate mới. |
| 20 giống mới | **Plan** | Chưa có 20 pack art hoàn tất; mục tiêu 18 cũ + 20 mới = 38 × 96 khung Run. Không tự cộng giống mới vào 12 slot gameplay. |

Coverage Idle chỉ là cặp có tệp fit native thực và ma trận audit; không suy ra đẹp, thương mại hay hỗ trợ các clip khác. Mỗi pack phiên bản riêng, push asset/metadata/source/provenance cùng nhau sau QC, không chờ hết roadmap.

## 3. Hồ sơ chính: OC đã cập nhật rain-coat/Cóc Tía tại d3f3be5; tái kiểm khi đóng slice tiếp

Đã có cập nhật HANDOFF, PLAN, ASSET_CATALOG, SOURCES và RIGHTS_LEDGER cho rain-coat/Cóc Tía ở ref d3f3be5. Bảng này là checklist bảo trì cho lần sau, không phải danh sách lỗi còn thiếu của hai gói đã merge. Không sửa theo trạng thái dự kiến; dùng exact SHA main, đúng đường dẫn, regression cùng tree và nguồn log. Giữ lịch sử và supplement boss.

| Tài liệu | Delta sau khi có ref thực |
|---|---|
| [HANDOFF](../HANDOFF.md) | Đã ghi 25 tệp, 62/144 Idle và boss riêng. Tái cập nhật số test, checkbox placeholder từng gói, số cặp Idle, khác với Run/Bite khi có receipt. Giữ Cổng A, PC/Android và ghi “chưa đo” theo thực tế. |
| [PLAN](../PLAN.md) | Đã sửa “Tình trạng 24/12/2026” về Cóc Tía; giữ link roadmap/backlog; không đánh dấu Bước 4/Cổng A PASS. |
| [SOURCES](../../game/assets/SOURCES.md) | Đã bổ sung WebP rain-coat, 2 PNG layers và nguồn derivative. SVG lịch sử fallback vẫn ở tree; không xóa nhầm. Leather thêm sau merge; giữ dòng bog-toad (quái thường) riêng coc-tia (boss). |
| [RIGHTS_LEDGER](../RIGHTS_LEDGER.md) | Đã ghi rain-coat và boss; rain-coat ImageGen từ prompt, không ảnh ngoài, PNG gốc không có container trong repo, master sửa được từ pixel derivative, không gọi nó bản gốc. Leather đối chiếu provenance sau merge. Giữ bổ sung boss từ 2388032, ghi private playtest, không cấp quyền thương mại. Không đăng ảnh tham chiếu cá nhân. |
| [ASSET_CATALOG](../ASSET_CATALOG.md) | Đã có ghi rain-coat và boss; mỗi gói mới/version riêng cần link source/review và phạm vi QC native headless, giữ boss supplement. WIP Run8 và concept chỉ là source mẫu; không tự nâng thành production. |
| [game-map + audit](../../prototypes/game-map/index.html) | Chạy lại make-audit và --check sau update tệp; 144 cell là ma trận scope, số PNG theo tree mới. Phân biệt composite, verify-only, browser, native screenshot; không gắn check hình trước khi thực thấy. |

Nhánh WIP có thể thay đổi; dùng commit bất biến để reviewer kiểm. Không thay bản HTML đang public bằng Godot hay phân phối art khi còn chưa rõ quyền.

## 4. Còn thiếu trước Cổng A và trước bước xa hơn

- [x] PC 20 màn có luồng game; test tự động liên quan save reset, UI, combat và parity đã có trên mốc §1.
- [x] Tích hợp rain-coat và Cóc Tía theo regression gộp, xác minh ref main d3f3be5.
- [ ] Áo da và các slice systems/UIUX tiếp theo: QC gộp, kiểm nguồn và xác minh ref trước khi đổi coverage/placeholder.
- [ ] Mở phiên Godot có display, lấy cùng tick/cỡ trước/sau từ [script audit](godot-ui-audit/README.md). Thực thấy UI hồ sơ/mặc đồ, telegraph 18, boss 19/20; đội 5 cún và sân 10 cún. Native screenshot, nét và nhận diện món còn chờ; không dùng headless để thay.
- [ ] PC benchmark: godot --path game -s res://tests/tools/bench_run.gd sau mở display; đo frame p50/p95/count và spike ở tốc độ ×1/×4, ghi máy/GPU/driver/build SHA. Không tuyên bố FPS điện thoại hay Windows nếu chỉ có Linux/HTML.
- [ ] Kiểm máy Windows khác theo HANDOFF khi có điều kiện; debug export cô lập SaveStore/playtest logs. Owner có thể tự thử; không trì hoãn việc Linux vì chưa có Windows.
- [ ] Bước 1 mobile chưa nghiệm thu, hoãn PC trước: [phiếu Android](../ANDROID_CHECK.md) gồm máy yếu/Mali, 10 phút ×4, 20 lần tắt mở, 95% frame ≤33ms và không mất save. Không đổi thành PASS vì 3 viewport desktop browser.
- [ ] Chủ dự án tự chơi/nghe một lượt; đã đo độ lớn âm ở mốc cũ nhưng chưa duyệt cảm nhận.
- [ ] Truy nguồn điều khoản/tài khoản/nguồn hình trước phân phối; bản debug Cổng A chỉ chia sẻ riêng theo ledger.
- [ ] Cổng A **10–15 người thật chưa quen game**, không tên/contact/audio, observer không chỉ tay; 20–30 phút/người theo phiếu. Reset từ lượt mới, lưu log phiên cục bộ; phân biệt người hoàn thành 20 màn và người chán. Không điền số giả.
- [ ] Gate A chỉ đạt với ≥60% tự chơi thêm, ≥40% tự quay lại hôm sau, ≥50% nhớ một tập tính cún. Hai vòng sửa vẫn <30% quay lại thì xét lại thiết kế. Chưa có số liệu, chưa nhảy Bước 4.

OC ưu tiên lỗi thực ảnh hưởng playtest, chốt từng art candidate và checklist §3, không đợi full pack. Planner duy trì [backlog](../ART_PRODUCTION_BACKLOG_2026-12-24.md) và [roadmap](../ROADMAP_SPACE_2026-12-24.md). Báo cáo tách 20/20 màn đã có code, cặp Idle tại ref đã xác minh, WIP Run8 và Cổng A chưa có số liệu. Không tổng hợp thành một % tiến độ game.

## 6. Addendum · áo da đã vào main, art Run8 vẫn HOLD

Mục 1–5 ở trên giữ nguyên như biên bản lịch sử tại d3f3be5. Mốc mới đã xác minh trực tiếp ref/tree Git là **main `a541918947027629230b0ea3b5a02dd34360882f`**, tree `3af4f8fa802c1ed8c120de513bbfdca53e548565`.

- **Áo da**: đã tích hợp nguồn 71f987a, icon riêng và thêm hai lớp fit Idle (Vàng, Milo); [master/nguồn/review](../../art/source/leather-vest-v001/README.md), [log lane 28 check](../../art/source/leather-vest-v001/godot-linux.log). Dữ liệu, slot, tier và save không đổi vì slice art. Tree native có 26 tệp test và 64 fitted PNG: **64/144 cặp, 80 còn thiếu**; Vàng/Milo đủ 12/12 mỗi cún. Không cộng vào Run/Bite. Handoff/source/quyền/asset catalog đã được OC cập nhật cho boss và cả hai áo; art chỉ dùng thử kín.
- **QC gộp:** theo biên nhận OC, lần đầu 25/26 (một tệp thoát mà không in PASS, không tự gọi đạt hoặc suy đoán nguyên nhân), targeted mới đạt 39/39, cả suite sạch chạy lại **26/26**. Đây là kết quả tự động, không phải Cổng A hay kết quả FPS vật lý.
- **Vàng Run8:** [nhánh WIP đã xác minh 8ffe00746421acd195aabec7a22f5876354d2585](https://github.com/rua-den/over-dogs/tree/8ffe00746421acd195aabec7a22f5876354d2585/art/source/vang-run8-v1), đủ nguồn 8 hướng/96 khung, 8/8 hash, 9 F5 preview và Chromium ở hai viewport theo QC. Facing PASS, motion **HOLD**, chưa thay atlas game. Trial SE03 ở local b5c534a đang chờ upload; sai khác silhouette XOR/union ở 48 px cho SE 11→12 giảm 43,89% xuống 31,85%, không phải một mình thước đo gait hay điểm match. Còn cần kiểm chân/trọng tâm/chuyển vòng thực của cả tám hướng. Công cụ sinh ảnh trả 429; không dự tính sinh thêm trước thời điểm mở lại báo 27/12/2026 13:37 ICT. Trong lúc đó QC/chuẩn bị source và các lane code độc lập tiếp tục, không copy/mirror khung để giả tiến độ.
- **Concept tương lai:** [0bfffbc60b63a57c02d7ba9ebd38187a698e1dd7](https://github.com/rua-den/over-dogs/tree/0bfffbc60b63a57c02d7ba9ebd38187a698e1dd7) đã xác minh ref, 6 quái thường + 6 tư thế báo đòn boss chỉ concept, chưa runtime. 20 giống mới chưa sinh đủ.
- **Ứng viên code/UI đang làm:** map/day 0935f72 + 7fc78ad (refresh/save ngày mới khi mở sân/map; bảo vệ callback cuộn khi Escape), yard/gear a472105 + 21ee067 + 37da7fd (tra lớp đúng cặp món/cún thay proxy vòng cổ; giữ cún trong biên sân động; cập nhật game-map và evidence). Chưa tích hợp ở a541918, chờ QC/ref gộp; không tính advance coverage hoặc đóng issue dựa vào SHA local.

Cổng A chưa có người lạ thử; 20 màn PC vẫn là scope hiện tại. Mọi điều kiện người thật, native screenshot, quyền sử dụng và máy thật tại §4 vẫn áp dụng; 26/26 không mở Bước 4.

## 7. Addendum · sửa map/day, sân và lookup trang bị đã vào main

Mốc mới nhất tại lượt kiểm này: **main `f8c674268b1cf28d9055e1f4bf352f49a47825c4`**, tree `38cb4b28d313d62771a3ccff38504b4b59af4891`. Ref đã đối chiếu ls-remote, tree ứng viên tích hợp trùng với biên nhận OC, 28 test file và 64 PNG. Biên nhận full combined **28/28**, HTML 3/3 ở 320×568 / 390×844 / 1280×720, 52 khung, 144 cell, 64 link fitted Idle. Không tăng số lượng cặp đồ vì sửa UI.

- Map/day 0935f72 + 7fc78ad: ngày 7 lưu thực và Mây **102/102** (trước 7 fail); Escape ngay trong map **42/42** (trước SCRIPT ERROR). Yard/gear a472105 + 21ee067 + 37da7fd: biên sân động **480/480** (QC trước 76 fail); lookup chính xác từng cặp chó/món **290/290**. [Log yard trước/sau](godot-ui-audit/ux004-before.log.txt), [sau](godot-ui-audit/ux004-after.log.txt), [lookup](godot-ui-audit/gear-lookup.log.txt). Log trong lane ở baseline cũ có 60 link và 25 test file; số 28/64 ở trên lấy từ biên nhận cuối cây kết hợp, không sửa lịch sử. UX-005 và gói chuyển đổi layer gear cũ của Vàng đang làm, chưa có receipt main.
- **Bản export Windows riêng**, mốc sớm hơn `0add355e272888d164179e68755ca5ed75961bf7`: OC xác minh template chính thức Godot 4.8 bằng checksum; debug EXE 112.426.904 byte, SHA-256 `3f429f1d271887552058055f681907929b1967e98e3c0e22f5332324762df5da`. 402 đường dẫn runtime, loại docs/tests/tools. Godot Linux mở embedded pack từ thư mục trống tới intro thành công; **không phải chạy EXE trên Windows**. Chưa phải bản export của f8c6742; cần xuất/kiểm lại ở mốc main cuối. Chỉ chia sẻ riêng theo quyền.
- **Nguồn Vàng Run8 riêng**: checkpoint SE03 [4ae9f4401fd5da0e676037ef5c7a4b7d9c4868e8](https://github.com/rua-den/over-dogs/tree/4ae9f4401fd5da0e676037ef5c7a4b7d9c4868e8); ref mới [669436c7e135edbc3d7be685cc3f37c74bd89a72](https://github.com/rua-den/over-dogs/tree/669436c7e135edbc3d7be685cc3f37c74bd89a72), tree `6ff6b86daaa5c72a8fe72acf3731169154b77351`, đã xác minh remote. Bằng chứng chạy sân stock bare thực: ô 100px, 34px/s, 12,24px/360ms, tám heading đầu vào trên renderer cũ **bốn hướng**; có thể tái lập từ cây game b9cedd9. Tiếp đất trước/sau vẫn HOLD; không phải tám hướng runtime, chưa thay atlas và chưa có nghiệm thu motion/gear. Giữ quy định cooldown sinh hình từ addendum §6.
- Kỹ thuật PC đang tiến triển; **không** chốt Cổng A, không mở 21–60 hoặc public Godot, không tự đánh dấu đạt FPS/máy Windows thật. Quyền và phép thử người thật theo §4 giữ nguyên.
