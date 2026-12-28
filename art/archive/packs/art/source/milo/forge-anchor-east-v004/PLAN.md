# Milo V004 — khóa 4 pose gốc, thử một nhịp Đông

Đây là bản thử trong nguồn, không liên kết vào game. Bắt đầu từ [kết quả V003](../forge-review-2026-12-26/FINAL-REVIEW.md); E2 chạy được nhưng thân dài và sọc quá sáng. Thay vì vẽ lại 12 khung cùng lúc, giữ bất biến các khung đã có.

| Thời điểm | Dữ liệu | Điều kiện |
|---|---|---|
| 0, 100, 200, 300 ms | Bốn ô (256 × 256) nguyên bản ở hàng Đông y = 512 của `assets/milo/v002/run.png` | So RGBA từng ô, giữ nguyên pivot (128, 238), lặp ở 400 ms |
| 33, 67 ms | Chỉ hai pose xen giữa reach_a và gather_a | Có đầu vào hai đầu thật, không mirror, không kéo giãn/tạo thêm khung bằng nội suy |
| 100–400 ms | Nhịp giữ gốc khi chưa có khung mới | Không báo 12 frame nếu thực tế chỉ có 4 + 2 |

**Tiêu chí trước khi nhân rộng:** xác định đúng cùng chân trụ đi từ tiếp đất sang thu chân; không đổi bố cục đầu/đốm lông/đuôi giữa hai key; so màu và vai/hông với mốc gốc, xem 32 và 48 px. Kiểm Godot với đúng thời lượng từng khung, giữ riêng verdict kỹ thuật và art, ghi rõ framebuffer nào có thật. Lưu raw và các lần không đạt. Không thay đổi combat, save, kho đồ, các action hoặc các hướng khác.

**Kiểm khả dụng:** host chỉ công bố ImageGen; local không có /dev/dri hay torch; không có integration image-to-video chuyên biệt đã xác nhận. Dùng đường built-in ImageGen của chính bản Sprite Forge lịch sử đã ghim cho mẫu kiểm soát, không coi đây là đầu ra I2V. Xem kết quả trong biên bản bổ sung khi kiểm thử hoàn tất.
