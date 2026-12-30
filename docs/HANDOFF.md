# Cập nhật 30/12/2026 · Đợt gameplay (patch002)

Nhánh `work/gameplay-p034`, bản `30.12.2026-patch002`, **chưa publish Web**.

**Đã làm**

- “Nâng tối đa” hiện tổng cơm và hỏi lại trước khi tiêu.
- Thắng chiến dịch có nút “Màn tiếp” (trừ lúc có cún mới cần đón hoặc đang chờ chuyện kết).
- Thẻ quái hiện Máu, Lực, Tốc; 8 loại quái trước chỉ ghi “Quái.” đã có mô tả.
- Cún ngoài đội tự lên bằng con mạnh thứ năm khi nâng cấp hoặc đổi đội.
- Màn 22–78: chỉnh `tune_pm` (`tools/balance/tune_campaign.gd`). Người **không cày** giữ thế mặc định thua ở mọi màn đố; `test_balance_campaign.gd` canh.
- Tháp đèn: quái `2200 + 90×tầng` (trước `1250 + 35×tầng`, đội màn 20 leo hết 30 tầng). Trùm tuần: hệ số riêng 3650/3250/3800 (trước 1300, cả 792 đội thắng cả ba).

**Chưa đạt, cần quyết định**

- Người chơi giả không bao giờ đổi đội hình nhưng chơi 20 trận/ngày (đánh lại, quà ngày) **vẫn qua hết 91 màn** (10 ngày, 7 trận thua; trước đợt này 7 ngày, 4 trận). Cơm từ đánh lại và quà ngày lớn hơn nhiều thưởng màn, nên chỉnh sức quái không chặn được. Cần đổi kinh tế (giảm nguồn lặp) hoặc đổi quái/luật.
- Màn 79–91 giữ nguyên: có test yêu cầu đội mặc định qua được (màn dạy luật).
- Màn 45 chỉ còn đúng một nước đi thắng (chỉnh 2 điểm tune là đổi từ quá dễ sang quá khó).
- Món ăn miễn phí và không có mặt trái: ăn đúng món thì thế mặc định qua được 6–11 trong 40 màn đố. Tốt nhất: Cháo 20, Xương hầm 16, Cơm nắm 4.
- Viễn chinh vẫn thưởng 470–1.200 cơm mỗi đợt, không giới hạn ngày (muốn chặn phải thêm trường vào bản lưu).

**Chưa làm:** gợi ý nâng cấp ở lần thua thứ hai khi còn cơm; làm trận đánh dễ đọc hơn (chen chúc, số chồng nhau); màn đòi cún cụ thể; luật Viễn chinh xoay vòng.

**Kiểm tra:** 146/146 tệp đạt trên bản checkout LF, Godot 4.8 Windows. Nhiều lộ trình thắng cũ đã đổi sang đội hình khác vì thế cũ giờ thua; chưa chụp ảnh các màn hình mới, chưa thử trên Web hay điện thoại.

Chưa có người chơi thật; mọi số là mô phỏng.

---

# Cập nhật 30/12/2026 · Mobile UX đợt 4 (Bản đồ, Kết quả)

Nhánh `work/ux-map-result-p033`, bản `30.12.2026-patch001`, đã merge `main` 30/12, **chưa publish Web**. [Spec](design/MOBILE_HIERARCHY_WAVE4_MAP_RESULT.md) · [ảnh trước/sau](qa/p033-ux/README.md).

- Trước đó: đợt 1–3 (Sân/HUD, Đội/Kho, Hồ sơ/Cài đặt) đã vào main; bản public patch003 được kiểm trên nhánh `qa/p032-public-approved`.
- Còn mở: desktop reflow, kho dạng tấm trượt dưới; Android thật và người chơi thật vẫn NOT_RUN.
- Windows với `core.autocrlf=true` làm hỏng các test so từng byte. Chạy test trên bản checkout LF (`git -c core.autocrlf=false worktree add ...`).

---

# Cập nhật 28/12/2026 · patch029

Viễn chinh vô tận đã triển khai theo [đặc tả](EXPEDITION.md), sau M90 đã đọc kết; M91 tùy chọn, không thêm màn campaign. Xem [kết quả thật & cách chơi native](qa/patch029/README.md). Đây là game source đã qua cổng native/local Web; không đồng nghĩa public Site đã cập nhật. Save v6 chỉ khi thắng Viễn chinh lần đầu; dùng Godot 4.8 mới, không downgrade.

---

# Bàn giao • 24/12/2026

**Bước 4 có bản kỹ thuật đủ 60 màn, 12 cún và các mode chính** từ đợt phát triển 24/12/2026 (chủ dự án cho code 14:47 ICT). Chưa nghiệm thu phát hành, nghệ thuật/thiết bị/người chơi thật. Bản PC 20 màn tại `14be91d` vẫn là mốc để thử với người lạ, **chưa có kết quả Cổng A**. [Quyết định và phạm vi](PLAN.md).

## Run8 · nguồn mở rộng (không thay dàn cún)

[20 giống, ảnh 8 hướng, manifest và SHA của từng gói](../art/source/run8-expansion-v1/SOURCE_INDEX.md). 160 master nguồn → 1.920 pose đã qua [kiểm độc lập ở 128px/48px và xem native Yard](qa/run8-source-audit/native48/README.md). Đây là 20 **pack thân trần**; chưa phải 20 slot trong game, không ép gear 4×4 lên Run8 và không thay 16 mẫu gia đình. Vàng NE R3 được ưu tiên xem thử riêng (không phải chứng nhận chân trụ). Cổng A/thử người thật chưa chạy.

## Mẫu sau màn 60 · Đồng nước

- Chương 7 Đồng nước là mẫu native 61 Bến phà → 62 Ruộng nổi → 63 Kênh sau bão, mở sau khi thắng 60 và ghi được đoạn kết. Dòng nước đẩy một ô trống lên cuối lượt; Bọ bèo bám cọc, Cò Sương mổ mục tiêu xa. 62 giữ hai cọc; trùm Lươn Mang Lưới báo trước cột cố định bằng vây chữ V rồi lướt. Hình/nền là tạm dùng từ tài nguyên hiện có. Không thêm đồ, cún hay bậc trang bị.
- Đọc/ghi tiếp save v4; thắng 61 mới nâng v5, giữ backup v4. Không mở lại save v5 bằng build cũ chỉ biết 60 màn; build 61 cũng từ chối save đã đi qua 63 thay vì cắt tiến độ. [Biên bản mở khóa, kiểm độc lập và log](qa/post60/stage61/README.md), [thử từ save kiếm thật](qa/post60/earned/README.md), [luật và log 62–63](qa/post60/zr/README.md).
- Chủ dự án đã cho không chặn việc code vì Cổng A; vẫn chưa có kết quả người thật, thiết bị hoặc quyền phát hành. Không phải hoàn tất roadmap vũ trụ.

## Mẫu Đô thị · Z-U

- Chương 8 mở sau thắng 63; màn 64 Chợ sớm là gói dạy luật đèn: Bướm Đèn tấn công trước, nếu phải tiến thì ưu tiên bước hợp lệ sáng trên đường cùng độ dài; Cua Sắt cùng vật cản tạo lối hẹp còn sườn bên phải. 65 Ga trên cao giữ hai trong ba cọc đủ 20 giây; 66 Trạm bơm có Nhện Cáp cảnh báo đoạn giữa 16–18, phóng ở lượt kế tiếp; hai mép bàn an toàn. Tranh/nền mượn từ tài nguyên cũ, không có art mới.
- Kiểm replay, save v5 cũ, bản trước chỉ biết 63 từ chối tiến trình thắng64, bản 64 từ chối save đã thắng66; lần đầu 1.380/1.400/1.420 cơm và 10 đá, replay 414/420/426 cơm và 3 đá. Sửa UI quà ngày hiển thị đúng trần60 đã có (logic không đổi). [Biên bản](qa/post60/zu/README.md), [tuyến kiếm thật](qa/post60/zu/earned/README.md), [kế hoạch 64–66](qa/post60/zu/PLAN.md).

## Mẫu Liên vùng Việt Nam · Z-N

- Chương 9 mở sau thắng 66; 67 Đèo mây dạy luật gió: Bọ Kèn Gió báo trước hàng3 hướng phải, lượt kế mới đẩy ngang từng cún còn đứng trong hàng nếu ô đích trống từ đầu. Không đẩy chuỗi, ra ngoài bàn hay đuổi mục tiêu rời hàng. Cua San Hô giáp vỏ; 68 Đầm phá giữ hai cọc 20 giây với gió luân phiên hàng2 phải/hàng3 trái; 69 Hải đăng Cá Đuối Mùa Gió đánh và đẩy ở hàng3 phải/hàng4 trái đã báo trước. Tranh/nền dùng tạm nguồn cũ.
- 67–69 lần đầu 1.440/1.460/1.480 cơm+10 đá, replay432/438/444+3 còn quota, v5 giữ save/backup; build66/67 từ chối tiến trình mới. [Biên bản](qa/post60/zn/README.md), [kế hoạch](qa/post60/zn/PLAN.md), [save kiếm thật](qa/post60/zn/earned/README.md).

## Mẫu Mạng tiếp sức thế giới · Z-W

- Chương 10 mở sau thắng69; màn70 Cảng trung chuyển dạy Bọ Gương che một sườn, giảm35% damage từ cột phía che; ba chấm báo sườn kế, lượt sau mới đổi; bên hở/cùng cột không giảm. 71 Trạm băng giữ hai cọc 20 giây; 72 Đài tín hiệu trùm Cự Giáp Cực Quang đổi sườn gương cùng luật. Sứa Đèn đánh xa thường, không có kỹ năng đánh dấu cột riêng; hình dùng tạm nguồn cũ.
- Mốc70 là màn thường, giữ thưởng theo cadence cũ: 1.500 cơm+10 đá, 10 mảnh cún focus +15 Vàng (nếu focus Vàng thì tổng25 Vàng), replay450/3 không mảnh. UI hiển thị đúng và nút vào trận không bị cắt với cả hai focus. 71/72 lần đầu 1.520/1.540 cơm+10 đá, replay456/462+3, không mảnh mới. Save v5, decoder69/70 từ chối progress mới. [Biên bản](qa/post60/zw/README.md), [plan](qa/post60/zw/PLAN.md), [earned](qa/post60/zw/earned/README.md).

## Mẫu Phòng tuyến quỹ đạo · Z-O

- Chương11 mở sau thắng72. 73 Bệ phóng dạy Bọ Từ báo một lượt trước khi kéo các cún còn nằm trong bán kính Manhattan quanh cọc neo12; mỗi cún đúng một ô hợp lệ về phía cọc, dùng snapshot trống ban đầu và thứ tự gần-ID, không đẩy chuỗi/chồng quân/đuổi theo cún đã rời vùng. 74 Vành đai vệ tinh giữ hai cọc 20 giây với lực kéo; 75 Trạm chắn Kén Nhật Thực dùng cùng cọc bán kính3 và hai dải che theo luật cũ cần áp sát; còn đường bên. Sứa Quỹ Đạo đánh xa thường, không giả vật lý 0g. Hình cũ dùng tạm.
- 73–75 lần đầu1.560/1.580/1.600 cơm+10 đá, replay468/474/480+3 còn quota, không thêm shard/cún/đồ. V5 giữ backup, decoder72/73 từ chối save mới. [Biên bản](qa/post60/zo/README.md), [kế hoạch](qa/post60/zo/PLAN.md), [earned](qa/post60/zo/earned/README.md).

## Mẫu Không gian sâu · Z-S 76–78

- Chương12 mở sau thắng75: 76 Vườn bào tử có Bào Tử Sao báo trước các ô11/13 một lượt, sinh tối đa một Bào Tử Con đúng ô trống; lượt tách chỉ một lần, không sinh chồng hoặc khi đã gục. Bọ Vỏ Trăng dùng vỏ cũ, hình tạm. Thưởng lần đầu1620 cơm+10 đá, replay486+3 còn quota; không thêm cún/đồ/mảnh. Save v5 và backup; old75 từ chối save mới. [Biên bản](qa/post60/zs/README.md), [plan 76–78](qa/post60/zs/PLAN.md), [earned](qa/post60/zs/earned/README.md).

- Gói 77 Cổng bụi sao giữ 2/3 cọc; 78 Tổ mẹ kết thúc chiến dịch. Khi Mẫu Sào Tinh xuống ≤50% HP, đến lượt của trùm mới hạ giáp gương/báo tách; lượt sau thả 0–2 con, rồi đánh thường. Không có màn79 hay Vô tận. [Combat & regression 1–76](qa/post60/zs/combat-77-78/README.md), [Cổng A / đường tới 77](qa/post60/zs/continuation/77-checkpoint.md), [40 trận thực qua giao diện 75→78](qa/post60/zs/continuation/earned-75-to-78.log), [quái + art còn thiếu theo vùng](qa/post60/zs/planning/README.md). Save v5 giữ nguyên. Phần thưởng 77/78: 1640/1660 cơm +10 đá; replay còn lượt: 492/498 +3, không mảnh. Đây là nhánh tích hợp, không phải lịch phát hành APK/web.

## Đã có

- Bản Godot trong `game/`: đặt tên Vàng, sân nhà, bản đồ 78 màn (mốc 1–60 cũ giữ nguyên), trận đấu, lên cấp, lên sao, mặc đồ, chọn đội, bát cơm, rương, chụp ảnh đàn.
- Luật trận 12 cún, 12 chiêu có hình riêng, trùm báo trước ô sắp quét, gợi ý đổi chỗ sau hai lần thua liên tiếp.
- Bản lưu v5 cho tiến trình thắng 61, đọc v1/v2/v3/v4, bản dự phòng và chống hai cửa sổ ghi đè. Tháp đèn có tiến độ riêng. Sổ mua hàng nằm riêng, chưa có hàng bán.
- Máy cân bằng: [BALANCE](BALANCE.md). Phiếu chơi thử: [PLAYTEST_A](PLAYTEST_A.md).
- [Ứng viên 78 `e9a5af5`: 82/82 tệp test Godot 4.8 Linux đạt; tuyến kiếm thật tới kết truyện không đổi. Có bằng chứng mở app lần nữa và sửa Túi mặc nhầm cún bằng bàn phím](qa/post60/zs/continuation/README.md). Trên baseline riêng `902e8d4` đủ 76 màn, 76/76 tệp đạt, gồm lưu tiến độ, cảnh báo hai boss, UI, art Cóc Tía, Áo mưa và Áo da; HTML audit chạy 3 kích thước. [Bảng rà từng màn](qa/godot-ui-audit/screen-coverage.md) ghi phạm vi tự động; không phải kết quả chơi thử người thật.

## Mở và kiểm tra

- Giữ bản sao save của build 20 màn trước khi cập nhật. Bản 20 màn cũ (save v2) giới hạn `claimed` theo số màn nó biết, nên **không dùng build cũ để mở rồi ghi lại save đã đi qua màn 20**. Mỗi build thử dùng thư mục save riêng hoặc bản backup; không chép ngược save mới vào build cũ.

- Mở `game/project.godot` bằng Godot 4.8, bấm F5. Kiểm tra: `game/tests/run_all.sh`.
- Xuất Windows: cấu hình "Windows" trong `game/export_presets.cfg`. Dùng bản debug để có nhật ký chơi thử.

- Chương 3 (21–30): trận native và lưu thưởng/chuyển màn đã kiểm ở ×1/2/4; [raw logs và giới hạn](qa/step4/chapter3/README.md). Ốc bươu dùng hình tạm; gạch nóng và giáp Cua Gốm có luật thật.

- Chương 4 (31–40): [biên bản](qa/step4/chapter4/README.md), đường bị chắn và quái gọi thêm thật, 3 tốc độ, lưu 30→40 và cứu Xoáy đúng một lần. [Save mới→40](qa/step4/earned-campaign/README.md) là một lượt tự động có thua và nâng cấp hợp lệ, không phải người chơi thật.

- Tháp đèn đủ 30 tầng, mở khi qua20, Tuyết ở tầng30; thử native 30 trận và mở lại save, [biên bản](qa/step4/tower/README.md). Trùm tuần có [luồng menu native, mượn cún và thưởng tuần](qa/step4/weekly/README.md), mở sau30.

- Chương 5 (41–50): [biên bản](qa/step4/chapter5/README.md), bụi ngô che mục tiêu, đòn lùi thật, thua46/đổi thế/thắng, Bông cứu một lần.

- Chương 6 (51–60): [biên bản](qa/step4/chapter6/README.md), giảm tầm khi tối (không vô hiệu cắn), cứu Xù, trùm cuối, replay60 không trả thưởng lần đầu lần nữa. [Hai tuyến save mới→60 và ma trận 24 seed](qa/step4/earned-campaign/full60/README.md) xác nhận đường tiến độ không kẹt với chiến lược thử, nhưng nhanh hơn mục tiêu khoảng 25 ngày; chưa gọi cân bằng người thật.

- Nhiệm vụ ngày mở từ ngày chơi thứ hai: rương 2 phần + hoàn thành 1 trận chiến dịch được 1 phần + 1 xu, tổng 3 phần cơm/đá theo luật; [biên bản và save v4](qa/step4/daily/README.md). Ngày đầu giữ rương cũ; trận tháp/tuần không tính nhiệm vụ.

- Shop đổi phần thưởng đã dùng được: Xu đổi mảnh cún đã có hoặc đá, bánh thưởng đổi mảnh cho cún chọn; [bằng chứng](qa/step4/shop/README.md). Không tiền thật/gacha; giá thử nghiệm, mũ chưa có.

- Tiếng Việt/English chọn từ intro hoặc Settings, lưu riêng tùy chọn; [native QA](qa/step4/locale/README.md) qua Intro/Home/Map/Battle/Result, hồ sơ/túi/đội, Tower/Weekly/Daily/Shop và epilogue. Đây là phạm vi đã thử, chưa chứng nhận mọi dòng thoại/glyph/pixel.

## Chưa làm hoặc chưa biết

- Chưa có người thật nào chơi. Vui hay không, có quay lại không: chưa biết.
- Chưa ai nghe âm thanh, mới đo độ lớn bằng số.
- Độ mượt của bản có động tác mới chưa đo được vì màn hình máy bị khóa. Chạy lại khi mở khóa: `godot --path game -s res://tests/tools/bench_run.gd`.
- Chưa thử trên điện thoại thật (hoãn có chủ ý), chưa thử trên một máy Windows khác.
- Nhiều tranh chưa rõ quyền dùng thương mại: [sổ quyền](RIGHTS_LEDGER.md). Chỉ chia sẻ riêng.
- Có [atlas riêng Cóc Tía](../art/source/coc-tia-v01/README.md) và [Áo mưa](../art/source/rain-coat-v001/README.md) vừa Idle Vàng/Milo. [Áo da](../art/source/leather-vest-v001/README.md) cũng có lớp Idle Vàng/Milo; 64/144 cặp đồ có lớp Idle, chưa ghi duyệt hình native và còn thiếu đa số lớp Run/Bite. [10 lớp Run Vàng legacy](../art/source/native-vang-run-gear-v001/runtime-evidence/README.md) đã gắn Yard theo exact 4×4 pose/nhịp; 2 áo mới và Milo chưa có Run fit, không ghép sai. [10 lớp Run Bắp legacy](../art/source/native-golden-run-gear-v001/README.md) đã chạy Yard native, dùng khớp body/pivot/clock (1.582 kiểm tra). Battle/Bite và Run8 chưa đổi.
- Cân bằng còn lệch: đội Vàng, Mực, Milo, Lạp Xưởng, Xoáy vẫn trội ở cuối game. Màn 21–30 đã đưa luật vào game; độ khó được thử tự động, chưa cân bằng bằng người thật. Màn 31–40 đã triển khai bao thóc chắn đường, Vua Chuột gọi đàn và cứu Xoáy; 41–50 đã triển khai bụi ngô, Bù Nhìn Rơm dọa lùi và Bông ở47; 51–60 đã triển khai giếng tối, Xù ở52 và Thuồng Luồng ở60. Tuyến chính đủ 60 màn; [Vệt sáng sau chiến thắng hiện một lần](qa/step4/epilogue/README.md), khôi phục nếu thoát trước khi đọc.

## Việc kế tiếp

1. Chủ dự án tự chơi một lượt, nghe âm thanh.
2. Đo lại độ mượt khi màn hình mở khóa.
3. Tìm loại tài khoản và ngày tạo tranh để điền sổ quyền.
4. Chạy Cổng A với 10–15 người theo phiếu.
5. Mẫu Đồng nước 61–63 là gói chức năng của vùng sau 60. Đô thị 64–66 hoàn tất gói kỹ thuật; Z-N 67–69 hoàn tất kỹ thuật; Z-W 70–72 hoàn tất mẫu Mạng tiếp sức thế giới; Z-O 73–75 phòng tuyến quỹ đạo hoàn tất mẫu; Z-S 76–78 có tuyến đến đoạn kết Trái Đất an toàn trên nhánh tích hợp; chưa làm chế độ Vô tận. Tiếp tục QA trên thiết bị và sản xuất art, không mở màn 79 giả. Tách việc cân nhịp 25 ngày và đánh giá người chơi thật khỏi mở rộng kỹ thuật.
