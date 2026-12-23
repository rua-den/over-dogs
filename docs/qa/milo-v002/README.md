# Milo v002 · Cardigan vện
**Ứng viên kỹ thuật, chờ duyệt đẹp/xấu.** [Bảng 20 dáng](milo-contact.png) · [Chuyển động](milo-motion.gif) · [Xem, dừng và bước từng khung](index.html) · [Ảnh sân thật trong prototype](yard-browser.png).

| Clip | Khung / hướng | Ứng dụng |
|---|---:|---|
| Đứng thở | 2 | Sân P0A.5-03 dùng hai khung riêng, 420 ms/khung |
| Đi bộ | 4 | Gallery/atlas, 145 ms/khung. Không giả làm chạy |
| Chạy | 4 | Sân thử; atlas tương thích cũ, nhịp tham chiếu 100 ms |
| Cắn | 4 | Chuẩn bị, há miệng, tiếp xúc, hồi. Event thị giác tại khung 2 |
| Đánh dấu | 4 | Trụ, dồn trọng lượng, nhấc chân sau, hạ chân. Event thị giác tại khung 2 |

Tổng **72 khung**: 4 hướng (xuống, trái, phải, lên). Cột theo thứ tự thời gian. Không nhân khung bằng phép lật. Tai dựng lớn, mõm trắng và vệt trán mảnh, ngực/vớ trắng, thân dài chân ngắn và chóp đuôi sáng; không có chữ trên ngực, không ép cổ đỏ của mẫu Vàng lên Milo. Bóng phần sân tách khỏi thân. Gợi ý neo cổ **không phải** chứng nhận trang bị đã thử. Cỡ ô nguồn 256; mục tiêu đọc thử nhỏ 32/48 px. Chủ dự án chưa phê duyệt sprite sản xuất.

### Nguồn và xuất lại
- **Trạng thái trên main:** chỉ nhập nguồn, atlas và bằng chứng. `prototypes/p0a5-03/` giữ `milo256.png` cũ vì sân P0A.5-04 và đồ mặc của Milo khớp theo đúng file đó. `export_milo.py` sẽ ghi đè file này, còn `qa_milo.py` và `browser_milo.py` cần bản sân v002; chỉ chạy cả ba trên commit `9c5671c`.
- Dùng trực tiếp ba SKILL.md trong repo: od-dog-design, od-animation, od-asset-qa; mốc là P0A.5/P0-F11. Xem ASSET_PIPELINE, ART_BIBLE, PLAYER_JOURNEY. Skill là quy trình có thể mở trực tiếp; ImageGen tích hợp là công cụ thực hiện thực sự, không phải một skill khác. Không dùng VOID Production Art, Tripo hay vẽ 72 pose bằng code.
- Đầu vào: chân dung Milo riêng do chủ cung cấp (không đăng trong Git), và atlas Milo trước đây ở commit c4ef6c4. Năm tấm do ImageGen tạo thực, một lần mỗi động tác. Bản gốc có metadata nguyên vẹn giữ riêng ngoài Git; SHA-256 và kích thước theo từng tấm trong manifest. Prompt tại art/source/milo/v002/prompts.json.
- Hậu kỳ: ngưỡng alpha 118, tách từng mảng cơ thể kết nối, bỏ nhiễu ngoài nhân vật, xếp ô đúng hướng, đặt điểm chân (128,238) và tái lấy mẫu nearest-neighbor. Không vẽ thêm pose bằng thuật toán. Có căn chỉnh theo chân thật cho Mark và Bite sau lần duyệt đầu (xem bảng dưới). Không đo riêng số giờ người vẽ tay; không báo thời lượng ước tính là số đo.
- art/source/milo/v002/*.ora: năm nguồn OpenRaster chỉnh sửa được, mỗi khung một layer RGBA có tên và offset. assets/milo/v002/*.png: năm atlas chạy thực. art/source/milo/v002/manifest.json ghi rect, hướng, pivot, gợi ý cổ, thứ tự lớp, ms, sự kiện và ID nguồn. Không sửa nguồn riêng của người dùng để xuất lại.
- Chạy từ gốc repo: python tools/art/export_milo.py; python tools/art/qa_milo.py; python tools/art/check_milo_landmarks.py (cần lịch sử checkpoint trong Git); đặt CHROMIUM thành đường dẫn trình duyệt khả dụng rồi python tools/art/browser_milo.py. Cần Python/Pillow/NumPy/SciPy; test web cần Playwright.
- Thử độc lập: chạy python -m http.server từ gốc repo, mở /docs/qa/milo-v002/index.html cho đủ clip. Hoặc phục vụ riêng prototypes/p0a5-03/ để chạy sân; các atlas Idle/Run của sân nằm ngay cạnh index.html. Bản sân chưa có gameplay Cắn/Đánh dấu và không tự dùng đủ năm clip.

### Bằng chứng
- 5 nguồn ORA mở lại, ghép layer và xuất 2 lần: byte và pixel giống hệt. 72/72 rect/pivot khác nhau theo clip/index, đủ hình, không tràn, alpha sạch (0/255); chân thấp nhất y=237 trong khung. Ảnh sáng/tối và 32/48 trong bảng xem. Xem validation.json.
- Đo tâm cụm lông trắng của cùng bàn chân ở dải y=217–236: Mark trước 17.19/15.75 → **1.49/1.72 px**, Mark sau 17.55 → **0.61 px**. Hai chân trụ Bite trái 17.61/19.43 → **0.74/0.88 px**, phải 9.72/11.56 → **1.71/1.81 px**. Tầm mõm ở pose tiếp xúc tiến 19 px trái/12 px phải, không vẽ giả một cú tấn công mới. Xem support-registration.json để biết từng điểm/khung và quy đổi ở 32/48.
- Chromium Linux headless 390×844: gallery decode 5 atlas, quan sát đủ từng index cho cả 20 tổ hợp, 100 lượt kiểm chứng bước đơn chính xác, trở về đúng index qua wrap. Kiểm tra nền sáng/tối, nút dừng; sân nạp từ gốc thư mục con, chọn Milo ra thẻ đứng, nhảy chế độ 4 hướng, đủ bốn hàng khi chạy; Na vẫn dùng ảnh riêng, không lỗi JS/HTTP. Xem browser.json và yard-browser.png.
- **Chưa kiểm:** iPhone/Android thật, hiệu năng sân 10 cún thật, fit phụ kiện, đối kháng trong Godot, chất lượng mỹ thuật đã duyệt bởi chủ và độ chính xác sinh học chi tiết mọi chân trong mọi vòng. Cú cắn nhìn từ phía sau khó đọc hơn bên hông; sprite không biến thành hitbox hay logic đánh dấu. Không có pose ngồi riêng trong 5 clip này.

