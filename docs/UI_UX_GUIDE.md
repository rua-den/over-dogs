# OverDogs • UI/UX và UI Gallery

**P0A.5 · Đặc tả** · Đã có concept tĩnh. Bắt đầu từ [luồng người chơi và sân nhiều cún](PLAYER_JOURNEY.md). Chưa có bản bấm thử. Xem [kế hoạch](PLAN.md) và [Art Bible](ART_BIBLE.md).

## Bố cục và tương tác

- Bắt đầu với 360×640, kiểm tra 320×568 và màn hình dài. Trừ vùng an toàn trước. Trên máy tính căn giữa khung dọc và hỗ trợ chuột, không phụ thuộc rê chuột.
- Thử 8% thông tin, 60% sân, 32% điều khiển theo công thức trong kế hoạch. Kiểm tra cả lưới 5×6 và 6×7. Tách vùng chạm khỏi kích thước hình.
- Năm chân dung giữ vị trí. Chạm chân dung để chọn, thấy viền và đích lệnh, hủy để trả AI. Thử lệnh nhanh ở đáy cho mục tiêu hàng xa. Chạm ngoài vùng hợp lệ không được tiêu hao kỹ năng.
- Kiểm tra chuỗi “Đánh dấu lãnh thổ”, “Không đủ thức ăn”, “Đã nhận thưởng”. Tránh nhãn nằm chết trong ảnh nút. Thử chữ dài và số 0, 999, 10.000.

## UI Gallery dự kiến ở P0D

Mỗi hàng trưng bày một component ở kích thước thật trên nền sáng và tối. Dùng lại cùng thành phần trong màn hình. Ghi tên, vùng chạm, khoảng đệm, biểu tượng, nhãn, màu theo vai trò và trạng thái. Thử giao diện gỗ và hologram.

| Nhóm | Mẫu | Trạng thái cần xem |
|---|---|---|
| Nút | Xuất trận, quay về, từ bỏ | Thường, nhấn, khóa kèm lý do, đang xử lý |
| Điều hướng | Tab, thanh đáy, đóng, quay lại | Chọn, chưa chọn, thông báo |
| Khung | Panel, hộp xác nhận, chú thích | Ngắn, dài, tràn nội dung, hủy |
| Thanh chỉ số | HP, EXP, đói, năng lượng, hồi chiêu | Rỗng, nguy cấp, đầy, đang hồi |
| Thẻ | Chó, trang bị, stage | Chọn, khóa, đang sử dụng |
| Ô | Túi, kỹ năng, mặc đồ | Trống, có đồ, không tương thích |
| Huy hiệu | Cấp, hạng, độ hiếm, thông báo | Có và không màu, số dài |
| Nhập liệu | Thanh kéo, công tắc, hộp chọn, danh sách | Bật, tắt, khóa, giá trị biên |
| Phản hồi | Đang tải, nhận thưởng, thông báo lỗi | Chờ, thành công, thử lại |
| Combat | Chân dung, mục tiêu, hiệu ứng, sát thương | Chọn, ít máu, bị choáng, nhiều hiệu ứng |

## Bản đồ màn hình

Sáu cụm cần duyệt trước gồm M03 sân nhà, M05 hồ sơ, M09 bản đồ, M08 đội hình, M11 chiến đấu và M12–13 kết quả thắng hoặc thua. M04 cũng là lối chọn chó khi sân đông trong bản thử P0A.5. M16 là trạng thái trở lại sân sau khi vắng mặt. Dùng dữ liệu giả ở P0.

Các màn mở rộng gồm M01 mở đầu, M02 menu chính, M04 bộ sưu tập, M06 mặc đồ, M07 túi, M10 chọn stage, M14 cửa hàng, M15 huấn luyện và M17 cài đặt. Có thể thử dạng bảng con trước. Điểm vào game còn mở ở câu 54.

## Biên bản thử

Ghi thiết bị, kích thước vùng dùng được, tay thuận, lưới, nhiệm vụ, lần chạm nhầm, lần đổi tay, điểm bị kẹt và ảnh minh chứng. F03–04 thử lệnh xa và hủy. F12 nối sáu cụm, bao gồm thắng, thua, cạn kho và quay lại. Ghi rõ thử bằng chuột hay cảm ứng thật.
