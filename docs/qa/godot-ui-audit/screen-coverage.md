# Phạm vi audit màn Godot (Gate A, tự động)
Ứng viên UI `046aafc9d719adaad868c18049bdff62a56b55f3`; code nhánh UI lấy baseline 046638d, các gói gameplay/art/save được QC riêng và OC kiểm lại sau tích hợp. [27/27 bộ test Godot Linux PASS](regression-remaining.log.txt), [HTML board ba viewport PASS](html-browser-remaining.log.txt). Không dùng bảng 52 concept như bằng chứng game chạy.

| Màn thực tế | Những trạng thái đã chạy | Test/issue |
|---|---|---|
| Intro | Tên hợp lệ tối đa; gửi tên; nhập bàn phím để cho ăn; vào trận mượn 5 cún | remaining_screens, ui_journey |
| Sân | Cuối màn 20, xem đủ đàn thật và fixture 12, bát cơm/rương, bấm trò, thay vùng sân khi thông báo nở | ui_roster, ui_yard_bounds (UX-004), ui_journey |
| Bản đồ | Đổi chương, nút khóa/mở, màn chọn và đi trận; probe hình học từng màn 1–20 với/không banner lưu ở 4 viewport (không phát hiện tràn nút) | ui_journey, ui_main |
| Đàn cún | Tên dài, 12 chân dung, chọn đúng danh tính ở 5 viewport | ui_roster (UX-003) |
| Hồ sơ | Giữ cún ở trên khi cuộn, 3 icon chỉ số có chữ, ô đồ mở đúng cún | ui_profile (UX-002), ui_journey |
| Túi | 12×12 cặp tài nguyên Idle, mặc/cởi đúng cún và báo món thiếu, nút thao tác | ui_wardrobe (UX-001), ui_gear_lookup (ART-001) |
| Đội | Chọn/bỏ khác cún, không lưu đội thiếu, tên dài không tràn | ui_roster (UX-003), ui_journey |
| Đón cún/thưởng | Chuyện có/không, bỏ qua, thắng, phần thưởng hết lượt ngày, về sân | ui_remaining_screens, ui_result_width, ui_journey |
| Ảnh đàn | 3 dáng xếp, đủ cún đang có và fixture 12, khung logic không bị cắt, Esc quay lại | ui_remaining_screens, ui_journey. **Chưa có pixel render** |
| Cài đặt | Bật/tắt tiếng, ×4 mặc định, debug/release, hỏi xóa rồi hủy | ui_remaining_screens, ui_main |
| Trận | Xếp ô, bắt đầu, pause/resume, Esc hỏi rời/hủy, ×1/2/4, patch hai vùng quét ở màn 18 | ui_flow, ui_result_width, ui_poses (UX-BATTLE-018), ui_main |
| Kết quả | Win/loss thật, tên tối đa và trạng thái gục, thống kê đủ 5 cún, replay/về thưởng | ui_result_width (UX-005), ui_poses |
| Đo máy (debug) | Đường vào debug, lựa 1/10 phút, luồng thống kê frame | ui_flow, ui_frame_stats, ui_main. **Không phải FPS thiết bị thật** |

Kích thước: 320×568, 390×844, 412×915, 1100×700 ở kiểm thêm; các bài cũ dùng cả 360×640 và 640×360. Vùng chạm được đo từ Control thực (mục tiêu ≥44 px vật lý theo tỉ lệ viewport), kiểm chuỗi button tín hiệu và sự kiện keyboard giả lập qua root. Không nói có cảm ứng điện thoại thật, không đánh giá màu, font, clipping sprite hay ảnh Godot bằng mắt. Những chỗ có fixture đầy 12 cún không mở stage mới hoặc đổi save chủ dự án.

Các bài mới: [result trước](ux005-before.log.txt), [result sau](ux005-after.log.txt), [luồng còn lại](remaining-screens.log.txt). Mọi màn đã có kiểm tự động ít nhất một trạng thái; Gate A vẫn cần 10–15 người chơi lạ, render thật, quyền asset và thiết bị thật.
