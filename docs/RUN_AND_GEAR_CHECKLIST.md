# Xóm nhỏ: mở lên xem gì?

Trang này phân biệt **đủ asset Run** với **đủ cún có thể nuôi**, và **ảnh mặc đồ** với **hoạt ảnh mặc đồ**. Mốc bên dưới là cây `5eb7b1d` (gói HTML thử); không thay lịch P0–P11 hoặc là chứng nhận chơi trên điện thoại thật.

| Muốn xem | Thử ở đâu | Điều thật sự kiểm được |
|---|---|---|
| Mây (Husky) và Đậu (Beagle) chạy | Cài đặt → Sân 10 cún; chạm chỗ trống ném bóng, hoặc đợi cún tự chạy. Bông (Pembroke) ở trong chuồng: cho một cún vào, chọn Bông đưa ra. | Chỉ những cún đủ điều kiện, tối đa ba cún gần bóng đuổi theo. Cún không đồng loạt chuyển sang một phim lặp. |
| Run của một giống không có mặt ngoài sân | Cài đặt → Thư viện 16 cún → chọn cún → Run sân nhà → chọn hướng. Tắt “phát” để bước từng khung. | Kho sprite có 16 giống/biến thể trong thư viện cùng 2 nhân vật Vàng nhỏ và Na. 18 danh tính × 4 hướng × 4 pha Run, không phải 18 slot nhận nuôi, cũng không phải 18 con đồng loạt ra sân. |
| Giáp chân, dây cổ, khăn và áo | Trang hồ sơ thú đủ điều kiện: mặc/tháo món đã sở hữu, chọn **Soi đồ** xem rõ hơn. | 6 hồ sơ x 10 món thực; áo và chân vừa theo từng hình. Ở mốc này **chỉ Vàng nhỏ** tiếp tục hiện đồ khi Idle ở sân, dàn đội và trận; Run vẫn chưa mặc, trang bị trên đòn đánh chưa có. |
| Cua Gốm ngay, không chơi qua năm chặng | Cài đặt → Thử Sân lò gốm · lượt riêng (hoặc `?scene=kiln`). Thử thua, đổi đội hình, thắng rồi tải lại. Bấm **Về lượt chính**. | Biển “SÂN THỬ · Lưu riêng” luôn hiện. Dấu Giữ lửa nằm trong lượt thử đó. Trong lượt chính, vẫn phải nhận thưởng Đầu làng. Không cộng quà hoặc mở khóa hộ đàn thật. |
| Godot có dùng lại được art không? | [Importer Run](../tools/godot-yard-run/README.md) · [Preview trang bị Idle của Vàng](../tools/godot-worn-idle/README.md) | Godot 4.8/Linux đọc PNG, pivot và timing, chạy 72 clip qua đủ vòng; mẫu tách các lớp trang bị có thể F5 riêng. Đây là công cụ nhập/xem, **chưa phải gameplay Godot**. |

## Đợt trang bị kế tiếp

- **Vàng nhỏ**: mặc thật khi Idle ở sân/trận và trong cả 16 pha Run đuổi bóng. Bốn lớp lấy đúng đồ của Vàng theo từng pha, không dán một tấm hình lên toàn bộ chuyển động.
- **Milo**: mặc trên đúng bộ Idle của Milo ở sân và trận. Khi Milo chạy, vẫn dùng Run gốc không có lớp đồ; trở lại Idle thì hiện đồ lại. Cardigan blue-merle không mặc ké.
- Kiểm trực tiếp: mua đồ trong sổ, mặc cho đúng cún, về sân ném bóng, đổi đội hình, mở trận, tải lại rồi tháo. Không dùng ảnh profile để chứng minh đòn đánh có đồ. Bốn hồ sơ khác vẫn là hình mặc đồ tĩnh.

## Còn thiếu, để không đếm nhầm “100%”

- Asset Run: 18/18 có đủ dữ liệu và đã chạy native; không đồng nghĩa mọi giống đã vào đội hình/campaign, mọi biểu cảm đã được chủ dự án duyệt, hoặc mọi động tác tấn công đã có.
- Cần duyệt trực tiếp dáng và cỡ từng giống ở cỡ sân chơi. Thiết bị Android/iOS thật và cảm giác một tay/FPS chưa được chứng nhận bằng các test Linux.
- Tách nghiệm thu trang bị theo danh tính × trạng thái × hướng. Dữ liệu cho Vàng không thay trang bị vẽ riêng cho Milo; Milo không thay Cardigan blue-merle. Kiểm chân, đuôi, tai và đừng coi chuyển vị trí cả tấm hình là thay đổi tư thế.
- Save và bản đồ cũ: Sân lò gốm là ngoại truyện. Game chính vẫn là 5 chặng; làm mẫu chơi thử và thêm ảnh quái không tự mở một chương mới.

## Tái kiểm từ repo

1. Đóng gói đúng danh sách runtime bằng `python3 tools/package-xom-nho.py /tmp/overdogs-web` (đích mới).
2. Dùng `CHROME_BIN` trỏ tới Chromium và chạy [kiểm Run thật](../prototypes/p0a5-04/qa/authored_runs.py) hay [kiểm lượt thử và save](../prototypes/p0a5-04/qa/kiln-trial.py), truyền thư mục đã đóng gói rồi thư mục output mới. Bài Run so pixel cả canvas mẫu to lẫn mẫu nhỏ với đúng nguồn, không chỉ nhìn trạng thái nút.
3. Theo [ngưỡng nghiệm thu Wave 2](WAVE2_ACCEPTANCE.md) để báo đúng phạm vi: thu hình trực tiếp khác với so màu/hitbox, và bản web khác với công cụ Godot.
