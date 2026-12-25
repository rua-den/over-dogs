# Những khác biệt còn lại: prototype HTML ↔ Godot

Nguồn thiết kế trong repo là [canvas 52 khung](../../prototypes/game-map/index.html) và [nội dung từng khung](../../prototypes/game-map/screens.js). Bảng dưới là đối chiếu **hành vi**, không phải so ảnh hay cam kết khớp từng pixel. Baseline: main `02a6c5e4` (patch002). Không dùng bản mẫu HTML thay bản chơi Godot.

| Khung | Khác biệt còn thấy | Quyết định |
|---|---|---|
| A1/A2 | Người mới được hướng dẫn cho ăn, chọn màn, xem kỹ năng, xếp cún và tự bấm bắt đầu. Chưa có nhịp dạy ngay khi kỹ năng đặc trưng của cún đầu tiên thật sự nổ. | Ứng viên trải nghiệm sau; không tự tạo một skill event giả. Không thêm nút khôi phục đè save. |
| C3 | Màn Đội có thông tin phối hợp, nhưng ngay bàn xếp trận chưa tóm tắt vai trò của các cún đang chơi. | Đề xuất tooltip/biểu tượng dựa trên đội thực tế. |
| C4 | Bàn thật có HP, thanh hành động và tốc độ; không có đồng hồ trôi luôn hiển thị như mẫu. | Đề xuất đọc đúng thời gian trận từ mô phỏng, không dùng số minh họa của mock. |
| C5/C6 | Chỉ đạo mới ưu tiên **Về sân** và **Thống kê**; hành động khác theo ngữ cảnh. Lần thua đầu chưa đảm bảo có gợi ý phân tích ngay. | Giữ hai nút chính, chỉ khuyên lại vị trí/đổi cún nếu có căn cứ thật. |
| C1/C5 | Thưởng chương theo sao/mốc 10–20–30 trong bản phác không thuộc kinh tế hiện tại. | Không tạo thêm cơ chế, tiền, rương hay yêu cầu thanh toán chỉ để giống bố cục. |

Mục tiêu đợt Kho đồ riêng: B1 (dock), D2/D4 (hồ sơ, kỹ năng), D5/D6 (đang mặc/đồ trong kho, nâng **một ô đã chọn**). Chỉ đạo bỏ nút trang bị trùng trên hồ sơ có ưu tiên cao hơn các phác thảo cũ. Preview mỹ phẩm P4 và các món đồ gameplay không dùng chung luật.
