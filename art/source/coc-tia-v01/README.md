# Cóc Tía v01 · trùm Bờ Mương

Tranh mới của riêng boss Cóc Tía (màn 19 và 20), không đổi Cóc bùn thường. Mày lồi hình lá, ba u gáy ánh vàng, bướu tím mận và yếm cam phồng tạo silhouette khác cóc thường. Không dùng trang phục hay vũ khí.

- Nguồn: ChatGPT ImageGen, 2026-12-24. Sinh mới từ mô tả bằng chữ, không đưa ảnh bên thứ ba vào. Giữ tệp RGBA gốc byte-for-byte ở [imagegen-master.png](imagegen-master.png) và [prompt gốc](prompt.txt).
- Xuất lại: chạy `python art/source/coc-tia-v01/export.py` từ repo, cần Pillow. [manifest.json](manifest.json) có kích thước, thứ tự, thời lượng, từng crop và SHA-256.
- Godot: tấm `game/assets/sprites/coc-tia_idle.png` được GameData chọn qua ID `coc-tia`; 2 cột × 4 hàng, 128px/ô, neo (64,119), 480/420ms. Giữ scale 1,7× có sẵn. Đòn lấy đà, đòn quét và chuyển động tấn công dùng cơ chế cũ, không phải khung tấn công mới.
- [Bảng xem kích cỡ trong ô](board-scale-comparison.png): từ trên xuống nhìn trước/trái/phải/lưng; hai cột trái là Cóc bùn, hai cột phải là Cóc Tía. Đây là so sánh atlas tĩnh, không phải screenshot game.
- Trạng thái: **ứng viên cho playtest kín**. Chưa ghi nhận chủ dự án duyệt mỹ thuật, không đổi ledger thành public/production, không tự xuất bản.

## Kiểm tra riêng của lane

Godot 4.8.stable.official.6b1d9928d, Linux headless: [log trận 19 và 20](proof/stages-19-20-linux.txt). Ba lần chạy đều kiểm đủ 8 pose, tài nguyên texture riêng cho boss và Cóc bùn trên cùng màn 20; sân bên trên là bảng ghép atlas, không phải cap từ viewport Godot. Chưa kiểm trên thiết bị người chơi.

Full suite Linux tại đúng commit `b90e6d8`: [log nguyên bản (21/21 tệp, 361 trận / 45.761 nhịp parity)](proof/full-linux-b90e6d8.txt). SHA-256 của log: `2a5ae0f216594a5f6a1dc7a5f0fac8a40cc286c66c5060be85f98b04bcfe21c9`.
