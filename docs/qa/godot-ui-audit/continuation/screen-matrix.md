# 52 khung thiết kế ↔ giao diện Godot thật
**Baseline:** `902e8d4459525d061f22b6c29ea81cbb021f1992`, Godot 4.8 Linux. Đây là 52 khung từ `prototypes/game-map/{screens,screens-later,screens-unique}.js`, **không phải 52 màn game**. Đếm khớp ID nguồn; cột **native** chỉ có nghĩa luồng/tác vụ tồn tại trong game, không hứa giống hình hoặc mỗi ID là một scene riêng. **Partial** chỉ rõ phần khác/thiếu. **Absent** có khung HTML nhưng không có luồng tương đương trong game trên SHA này. Không xem HTML, bộ lọc preview hay các vùng nội suy là ảnh chụp native.

**Phân loại ở baseline:** 23 native, 13 partial, 16 absent. Cùng đối chiếu `game/ui/main.gd` (registry), `game/ui/screens/`, `game/ui/battle_screen.gd` và các route tests thật. Bài cũ: [ma trận screen từng route](../screen-coverage.md) và [evidence Step 4](../step4/README.md).

|ID|Tên trên thiết kế|Native ở SHA trên|Bằng chứng/điều khác với thiết kế|
|---|---|---|---|
|A1|Gặp Vàng|native|intro.name_edit + đón về; điều khiển «đã có bản lưu» của concept không có.|
|A2|Bữa đầu và trận đầu|native|intro: cho ăn → mượn bốn bạn → trận thật.|
|B1|Sân nhà|native|home có đàn, HUD, mục tiêu, bản đồ và đi tiếp.|
|B2|Rương vắng nhà|partial|Rương/quà ngày thực; không có kinh tế AFK theo giờ, quảng cáo nhân đôi hay màn minh họa này.|
|B3|Nhiệm vụ ngày|native|daily từ ngày thứ hai: nhiệm vụ/thưởng đã có, luật không phải ba nhiệm vụ trong concept.|
|B4|Quà 7 ngày|partial|Mây đến ngày chơi thứ bảy. Không có lịch và thao tác chọn mỗi phần quà trong concept.|
|C1|Bản đồ chương|native|map với chương cuộn + nút khóa/mở, nền tạm được ghi ngay ở màn.|
|C2|Chi tiết màn|native|Tên/luật/mục tiêu/thưởng/CTA cùng một màn map, không phải một scene riêng.|
|C3|Xếp đội|native|Battle setup: đội, chạm ô đổi chỗ, bắt đầu.|
|C4|Trận đấu|native|Auto battle, tốc độ, tạm dừng, cảnh báo và kết quả.|
|C5|Thắng|native|Result thắng → reward có thưởng thực; epilogue tùy mốc.|
|C6|Thua|native|Result thua → đội hình/đánh lại, không phát thưởng khi thua.|
|C7|Cún mới về đàn|native|reward hiện chuyện đón cún và có thể bỏ qua.|
|C8|Đổi cún|partial|Có đổi/lưu đội từ sân. Không có bảng thay cún ngay trong trận đang xếp rồi quay về nguyên setup như concept.|
|D1|Đàn cún|native|dogs: chọn chân dung đúng cá thể, kể cả tên dài.|
|D2|Hồ sơ cún|native|dog: ảnh, chỉ số, đồ đã mặc, ô xem túi theo cún.|
|D3|Nâng cấp|native|dog: chi cơm lên cấp và hiển thị chỉ số sau; không cần màn con riêng.|
|D4|Kỹ năng|partial|Hồ sơ và card trong trận có tên/mô tả chiêu thực. Không có trang học/đổi chiêu độc lập.|
|D5|Trang bị|native|dog → bag cho đúng slot; đưa đồ lên chính cún đang xem. Không xem lớp thiếu là lớp đã vẽ.|
|D6|Túi và nâng ô|native|bag: kho, 4 slot, nâng rãnh, mặc/cởi. Xem before/after lỗi quay lại bên dưới.|
|D7|Lên cấp xong|partial|Sau tăng cấp, hồ sơ dựng lại và hiện cấp/chỉ số mới; chưa có màn ăn mừng như mẫu.|
|D8|Lên sao|native|dog: số mảnh + nút lên sao theo luật thật; không có chuyển scene riêng.|
|E1|Tháp đèn 30 tầng|native|tower: chọn/tiến tầng và mở lại tiến độ; 30 tầng, không phải Vô tận.|
|E2|Trùm tuần|native|weekly: vào đánh trùm, cún cho mượn và quà tuần.|
|E3|Qua tầng tháp|native|tower_reward: kết quả và hành động theo tầng.|
|E4|Kết quả trùm tuần|native|weekly: kết quả trên màn tuần; không khẳng định HUD/medal giống concept.|
|F1|Cửa hàng|partial|shop chỉ đổi tài nguyên kiếm được; không bán vật phẩm tiền thật hoặc gacha.|
|F2|Chi tiết gói|absent|Không có trang chi tiết gói bán/checkout.|
|F3|Mua ngoại hình|absent|Không có luồng mua mỹ phẩm/thanh toán.|
|F4|Kết quả mua hàng|absent|Sổ giao dịch nội bộ không phải màn pending/success/failure mua hàng.|
|G1|Cài đặt|native|settings: ngôn ngữ, tiếng, tốc độ, xác nhận xóa bản lưu; debug khác release.|
|K1|Mở game|partial|Main tự vào intro hoặc sân hoặc phục hồi phần thưởng từ save local, không cần login. Không có màn splash riêng như khung K1.|
|K2|Mời lưu tiến độ|absent|Không có lời mời liên kết lưu cloud.|
|K3|Tài khoản|absent|Không có trang tài khoản trực tuyến.|
|K4|Chọn bản lưu|absent|Không có công cụ so hai save cloud. Khôi phục backup local là tính năng khác.|
|K5|Xóa tài khoản|absent|Chỉ có xóa bản lưu local; không có tài khoản hay xóa tài khoản.|
|K6|Hộp thư|absent|Không có hòm thư.|
|K7|Tuổi và riêng tư|absent|Không có luồng khai tuổi/quyền riêng tư native.|
|P1|Tập tính|partial|Hồ sơ/chiêu và hành vi sân mang tập tính từng cún; không có trang so lợi/hại như mẫu.|
|P2|Bày trận quái|absent|Không có bản bày trận quái gửi cho xóm khác.|
|P3|Giải trận xóm khác|absent|Không có đấu xóm người chơi bất đồng bộ.|
|P4|Tủ đồ và mặc thử|partial|Có thử/mặc đồ hệ thống trong bag; không có tủ mỹ phẩm mũ/kính/khăn như concept.|
|P5|Sàn diễn xóm|absent|Không có sàn diễn/chấm điểm cộng đồng.|
|P6|Chụp ảnh đàn|native|photo: 3 kiểu xếp và lưu PNG cục bộ; headless chỉ kiểm luồng, không xác nhận pixel ảnh.|
|W1|Bản đồ hành trình|partial|Các chương xóm→quỹ đạo→không gian sâu nằm trên map; không có màn toàn hành trình theo các khoảng trong mẫu.|
|W2|Thành phố|partial|Có chương Đô thị 64–66 với luật đường sáng/cọc/cáp; không phải địa hình ba cột/hẻm của concept.|
|W3|Phóng tàu Mái Tôn|absent|Không có màn đóng và phóng tàu Mái Tôn.|
|W4|Bản đồ vũ trụ|partial|Có chương quỹ đạo/không gian sâu khi đủ tiến độ; không có bản đồ năm hành tinh riêng.|
|W5|Trận trên Mặt Trăng|partial|Có trận quỹ đạo/không gian sâu khác luật; không có trận trọng lực thấp trên Mặt Trăng.|
|W6|Trùm cuối|absent|Ở SHA khảo sát 902e8d4 chỉ có màn 76; trùm Tổ mẹ 78 chưa vào baseline. Không đồng nhất với Kẻ Nuốt Sao của concept.|
|W7|Về nhà, rồi đi tiếp|absent|Ở SHA khảo sát 902e8d4 chưa có đoạn kết chiến dịch 78; vệt sáng sau màn 60 không phải kết hữu hạn.|
|W8|Vô tận|absent|Không có mode Vô tận; đánh lại màn chiến dịch hoặc Tháp 30 không thay thế.|

## Bằng chứng lần này

- [11 bài kiểm native trên baseline](base-routes.log): danh tính 12 cún × 12 món, mặc/cởi, hồ sơ/đàn, result, menu còn lại, locale ảnh/sân, Tháp/Tuần/đổi quà. 64/144 cặp có layer **Idle** khớp chính xác; 80 cặp chưa có. Không dùng số này để kết luận đủ Run/Bite hoặc duyệt mỹ thuật. Test dùng save riêng, có fixture để mở muộn.
- **D5/D6, lỗi nút Quay lại:** đi từ sân, đổi ô/chọn Milo rồi lùi bị đẩy vào hồ sơ Milo thay vì sân; đi từ hồ sơ Vàng, mặc cho Milo rồi lùi cũng mất hồ sơ gốc. [Trước](wardrobe-origin-before.log): 12 lỗi trên 24 kiểm. [Sau](wardrobe-origin-after.log): cả hai đường qua được ở 320×568, 390×844, 1280×720, VI/EN. Hành động vẫn mặc trên **Milo** khi quay về đúng **Vàng**. Không đổi số liệu, save, tranh hoặc mở tính năng bị khóa.
- Giới hạn: Godot `headless` xác thực scene, nút, state và bộ xử lý thật, **không render pixels**. Lần đầu Xorg chỉ có local socket [không mở được](xorg-display.log). Đã chụp riêng 10 PNG viewport thật 320×568 bằng X11 có xác thực và Mesa llvmpipe: [biên bản native](native-receipt.md). Không dùng ảnh rỗng của photo headless. Điện thoại, native Windows, FPS/cảm ứng, nghe âm thanh, playtest người thật/Cổng A: **NOT RUN**. Không deploy web gia đình.

## Thay đổi trên ứng viên 78
W6 có trùm hai pha Mẫu Sào Tinh trong Tổ mẹ, không phải Kẻ Nuốt Sao của concept; W7 có kết chiến dịch trở về sân, không mở Vô tận. Vì vậy hai dòng W6/W7 chuyển **absent → partial** trên ứng viên 78; phân loại mới **23 native, 15 partial, 14 absent** (52 tổng). Xem [probe native](finale_route.gd) và [kết quả headless](finale-route-headless.log).

[Phân loại từng dòng trong 15 partial và 14 absent; hai lỗi trên tuyến đã hỗ trợ và bằng chứng sửa](disposition-78.md).
