# Chơi thử Cổng A (PC)

Cần 10–15 người lạ để đo Cổng A. Theo [quyết định 24/12](PLAN.md), đội được phát triển Bước 4 trong khi đợi; không có kết quả người thật thì Cổng A vẫn **chưa đo**, không phải đạt hay trượt. Dùng bản PC 20 màn làm baseline, ghi đúng SHA; không gộp kết quả giữa bản này và bản dài hơn.

**Quyền riêng.** Quyền dùng tranh chưa chốt ([sổ quyền](RIGHTS_LEDGER.md)). Chỉ chia sẻ riêng cho người chơi thử, không đăng công khai.

**Người chơi thử.** Không ghi tên, liên hệ hay thông tin nào nhận ra họ. Ghi "Người 1", "Người 2". Người chưa đủ tuổi phải được người giám hộ đồng ý trước. Không quay mặt, không ghi âm.

## Chuẩn bị

- Dùng bản **debug** cho Windows (chỉ bản debug có nhật ký và nút "Người chơi mới"). Chơi bằng chuột.
- Trước mỗi người: Cài đặt → **Người chơi mới** → xác nhận hai lần. Bản lưu cũ nằm trong `player-N`.
- Kiểm tra Cài đặt → **Ghi nhật ký: Bật**. Nói với người chơi: game ghi thao tác vào máy này, không ghi tên, không gửi đi.

## Một buổi (20–30 phút)

1. Chỉ nói: "Bạn chơi thử, cứ làm như tự chơi ở nhà. Nghĩ gì thì nói ra."
2. Im lặng và quan sát. Không chỉ tay, không giải thích. Bị hỏi thì đáp: "Bạn nghĩ là gì?"
3. Kẹt hẳn quá 3 phút thì mới gợi một câu, và ghi lại đã gợi gì.
4. Dừng khi hết giờ hoặc người chơi muốn nghỉ. Hỏi 6 câu bên dưới.

## Ghi trong lúc xem

- Chỗ đứng lại lâu, bấm nhầm, không tìm thấy nút.
- Trận thua đầu tiên: làm gì tiếp (đổi chỗ, nâng cấp, đánh lại, bỏ).
- Có tự đổi chỗ cún trước trận không. Có đọc được vì sao thua không.
- Câu nói tự nhiên, lúc cười, lúc chán.

Số màn, thắng thua, số lần đổi chỗ, gợi ý đã hiện hay đã dùng nằm sẵn trong `playtest/log.csv` (thư mục dữ liệu của game: `%APPDATA%\Godot\app_userdata\` rồi `OverDogs\`). Sau mỗi buổi ghi số phiên trong nhật ký cạnh "Người N".

## 6 câu hỏi sau khi chơi

1. Trận vừa rồi bạn thắng (hoặc thua) vì sao?
2. Đổi vị trí hoặc đổi một con có tạo ra cách thắng mới không? Kể một lần.
3. Con chó nào bạn nhớ nhất, nó làm gì trong trận?
4. Lúc nào bạn không biết phải làm gì tiếp?
5. Bạn còn muốn mang chú chó đầu tiên trở lại không? Vì sao?
6. Nếu mai mở lại, bạn sẽ làm gì đầu tiên?

## Đạt hay không đạt

Ngưỡng lấy từ kế hoạch gốc, chốt trước buổi đầu tiên. Không đổi sau khi đã thấy kết quả.

| Điều cần biết | Cách xem | Đi tiếp khi |
|---|---|---|
| Tự muốn chơi thêm | Hết 20 phút, nói "xong rồi, muốn chơi tiếp thì cứ chơi" rồi im lặng. Đếm người tự vào thêm một màn | Từ 60% số người |
| Có quay lại không | Để máy hoặc bản game cho họ, hôm sau hỏi có tự mở lại không. Không nhắc trước | Từ 40% số người |
| Nhớ tập tính chó | Câu 3, tự kể được một con làm gì trong trận | Từ một nửa số người |

**Dừng lại nghĩ khác** nếu sau hai lần sửa vẫn dưới 30% quay lại.

Lưu ý khi đọc kết quả:

- 10–15 người là ít. Con số chỉ cho thấy hướng.
- Cả 20 màn có thể chơi hết trong một ngày. Người đã xong hết mà không quay lại thì ghi riêng, đừng tính là chán.
- Câu 1, 2 và cột `moves` không có ngưỡng. Dùng để biết phải sửa gì.
