# Mobile UX đợt 4 · Bản đồ và Kết quả trận

**Gốc:** `c856a29` (đợt 3 đã vào main). Phạm vi chỉ là giao diện; không đổi luật trận, thưởng, save, mở khóa hay hình vẽ.

## Thấy gì trên ảnh thật

Chụp bằng Godot 4.8 trên Windows ở 320×568, 412×915 (VI/EN) và 1280×720 (VI).

1. **Bản đồ, khi còn đoạn kết chưa đọc:** dòng trạng thái chen cạnh “Tháp đèn” và “Trùm tuần”, xuống 5–6 dòng và kéo hai nút cao theo. Ở EN 320×568, đường mòn chỉ còn 117 px. Trạng thái này chỉ gặp sau màn 60, 78… khi chưa đọc đoạn kết.
2. **Bản đồ, nút trùm:** nhãn “Trùm ✓ 60” tràn ra ngoài vòng tròn.
3. **Kết quả thua:** “Về sân” là nút duy nhất được tô nổi, còn “Đổi đội hình” mờ hơn.

## Sửa

- Lời nhắc đoạn kết thành một dòng riêng (`route_note`) dưới hàng nút; hai nút chế độ giữ cao 52.
- Mặt trùm trên đường mòn nhỏ lại (76 → 58) để nhãn nằm trong vòng.
- Thua chiến dịch: tô nổi “Đổi đội hình”; khi có gợi ý hoặc “Chuẩn bị” thì tô nút đó thay. Mỗi lúc chỉ một nút. Bàn phím bắt đầu từ cùng nút. Thắng, Tháp đèn, Trùm tuần và Viễn chinh giữ như cũ.

## Không làm

- Thẻ thông tin màn giữ nguyên: tên, mẹo, quái, thưởng đã đọc được và nút Đánh đã ghim. Thu gọn mẹo chỉ lấy lại khoảng 17 px mà giấu thông tin chiến thuật.
- Chưa thêm nút “Màn tiếp” sau khi thắng.

## Nghiệm thu

`game/tests/test_ui_map_header.gd` và `test_ui_result_width.gd`, toàn bộ `game/tests/run_all.sh`, ảnh trước/sau trong [docs/qa/p033-ux](../qa/p033-ux/README.md). Android thật, Web và người chơi thật: **NOT_RUN**.
