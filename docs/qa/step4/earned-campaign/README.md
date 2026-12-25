# Bản lưu mới: 1–40 qua game thật

**Bản được chạy:** `90b61c60fbf9b9c4f0a2ef40e6d01f9c0a00c727`, Linux Godot `4.8.stable.official.6b1d9928d`. Đây là kiểm tra đường chơi tự động; không phải playtest người dùng, không đo FPS, không thay Gate A.

```bash
godot --headless --path game --import
godot --headless --path game --script "$PWD/docs/qa/step4/earned-campaign/earned.gd"
```

Bắt đầu ở bản lưu mới, đặt tên Vàng, cho ăn, chạy qua màn đầu. Mỗi lần qua màn đều phát sinh từ `fight_finished` của màn thật; không gọi `claim_stage` để bỏ trận, không sửa ví, không tua lịch. Chỉ mở 1 rương ngày khi tính năng đã mở, nâng cấp và mặc đồ qua API của Player với tài nguyên có thật. Bắt đầu bằng thế đội hiện có; nếu thua, thử thế hợp lệ bằng mô phỏng trong bộ nhớ rồi phải đánh trận thật để nhận phần thưởng. Hỗ trợ lên tới ba lượt đánh lại nếu kẹt; lượt đo này không cần. Bản lưu 20, 30, 40 được mở lại và so toàn bộ đàn/ví/mốc.

**Kết quả:** 40 màn / 48 trận, thua lần đầu ở 6, 8, 10, 14, 15, 16, 17, 20 rồi đổi vị trí và thắng. Không ăn buff, không farm, không sang ngày mới. 21–29 đi qua liên tiếp không ngã cún trên thế vừa thắng màn 20; stage 30 còn ba cún, stage 35 và 40 còn hai. Chương 3 giữa chặng dễ với đội này. Chưa thể suy ra nhịp 20 trận/ngày hoặc độ khó đối với người mới từ một lộ trình tự động không giới hạn số trận.

**Log gốc**: [run-40.log](run-40.log). Các số ở từng dòng là sau khi trận kết thúc; cún mới nhận trong phòng thưởng có thể làm đổi danh sách cấp in ra.
