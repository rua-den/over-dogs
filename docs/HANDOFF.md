# Bàn giao • 24/12/2026

Dừng ở **trước Cổng A**: bản 20 màn trên PC đã sẵn sàng cho người lạ chơi thử. Chưa qua cổng thì chưa làm Bước 4 ([kế hoạch](PLAN.md)).

## Đã có

- Bản Godot trong `game/`: đặt tên Vàng, sân nhà, bản đồ 20 màn, trận đấu, lên cấp, lên sao, mặc đồ, chọn đội, bát cơm, rương, chụp ảnh đàn.
- Luật trận 12 cún, 12 chiêu có hình riêng, trùm báo trước ô sắp quét, gợi ý đổi chỗ sau hai lần thua liên tiếp.
- Bản lưu có phiên bản, bản dự phòng, chống hai cửa sổ ghi đè. Sổ mua hàng nằm riêng, chưa có hàng bán.
- Máy cân bằng: [BALANCE](BALANCE.md). Phiếu chơi thử: [PLAYTEST_A](PLAYTEST_A.md).
- 33 tệp kiểm tra Godot 4.8 Linux đạt, gồm lưu tiến độ, cảnh báo hai boss, UI, art Cóc Tía, Áo mưa và Áo da; HTML audit chạy 3 kích thước. [Bảng rà từng màn](qa/godot-ui-audit/screen-coverage.md) ghi phạm vi tự động; không phải kết quả chơi thử người thật.

## Mở và kiểm tra

- Mở `game/project.godot` bằng Godot 4.8, bấm F5. Kiểm tra: `game/tests/run_all.sh`.
- Xuất Windows: cấu hình "Windows" trong `game/export_presets.cfg`. Dùng bản debug để có nhật ký chơi thử.

## Chưa làm hoặc chưa biết

- Chưa có người thật nào chơi. Vui hay không, có quay lại không: chưa biết.
- Chưa ai nghe âm thanh, mới đo độ lớn bằng số.
- Độ mượt của bản có động tác mới chưa đo được vì màn hình máy bị khóa. Chạy lại khi mở khóa: `godot --path game -s res://tests/tools/bench_run.gd`.
- Chưa thử trên điện thoại thật (hoãn có chủ ý), chưa thử trên một máy Windows khác.
- Nhiều tranh chưa rõ quyền dùng thương mại: [sổ quyền](RIGHTS_LEDGER.md). Chỉ chia sẻ riêng.
- Có [atlas riêng Cóc Tía](../art/source/coc-tia-v01/README.md) và [Áo mưa](../art/source/rain-coat-v001/README.md) vừa Idle Vàng/Milo. [Áo da](../art/source/leather-vest-v001/README.md) cũng có lớp Idle Vàng/Milo; 64/144 cặp đồ có lớp Idle, chưa ghi duyệt hình native và còn thiếu đa số lớp Run/Bite. [10 lớp Run Vàng legacy](../art/source/native-vang-run-gear-v001/runtime-evidence/README.md) đã gắn Yard theo exact 4×4 pose/nhịp; 2 áo mới và Milo chưa có Run fit, không ghép sai. [10 lớp Run Bắp legacy](../art/source/native-golden-run-gear-v001/README.md) đã nhập kho khớp body/pivot/clock native, chưa nối renderer Bắp. Battle/Bite và Run8 chưa đổi.
- Cân bằng còn lệch: đội Vàng, Mực, Milo, Lạp Xưởng, Xoáy vẫn trội ở cuối game. Màn 21–60 chỉ là ước lượng.

## Việc kế tiếp

1. Chủ dự án tự chơi một lượt, nghe âm thanh.
2. Đo lại độ mượt khi màn hình mở khóa.
3. Tìm loại tài khoản và ngày tạo tranh để điền sổ quyền.
4. Chạy Cổng A với 10–15 người theo phiếu.
5. Đạt thì mới sang Bước 4. Chưa đạt thì sửa theo ghi chép rồi thử lại.
