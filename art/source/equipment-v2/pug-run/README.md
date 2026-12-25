# Bánh Bao · 10 món đồ trên Run gốc

Bản vẽ lớp đồ riêng cho Bánh Bao trưởng thành, campaign owner `pug` / Classic roster index `14`. Chỉ lắp khi cá thể dùng đúng **`pug.webp`** của bản V16 `38d04be1a92a8a0a04f01fcae0f0b6d9fb6a7d18`; không gán theo tên hiển thị hoặc một chó Pug khác. Không áp dụng cho Idle, tấn công hoặc bất kỳ động tác khác.

- `landmarks.json` lưu mốc trên 16 ô chuyển động gốc: cổ chùng dưới mõm, áo ngắn ở phần sườn, cổ áo không xuyên tai, chân gần/xa, đuôi cuộn che áo phía sau. Bản xem: [44 px](evidence/worn-44px.png) và [soi chi tiết](evidence/worn-detail.png).
- Dùng lại bảng màu/material và bộ đồ hiện có, không mượn khung thân/Idle của chó khác. Không sửa nguồn hình, xét cả bốn hướng, không thêm món đồ. Xuất 10 atlas PNG trong suốt kèm manifest/hàm băm tại [gear-pug-run-v1](../../../../prototypes/p0a5-04/art/gear-pug-run-v1).
- Cùng ô 128×128 và attachment [0,0] với thân, giữ pivot **null** của manifest kho gốc (chưa đo pivot; không suy diễn neo mới). Thứ tự áo → chân → khăn → vòng cổ. Thời lượng gốc cho Godot là 95/95/105/105 ms, 400 ms mỗi hướng. Sân web cũ chọn nhịp theo quãng đường; khi ghép, lấy chỉ **cùng chỉ số khung** đang hiển thị và cùng geometry. Không mở timer riêng, không gán chân giả.

## Tái xuất và kiểm

Từ gốc repo, Python 3 có Pillow, NumPy, SciPy, DejaVu Sans và Godot 4:

```sh
python3 art/source/equipment-v2/pug-run/export.py
python3 art/source/equipment-v2/pug-run/qa.py
python3 art/source/equipment-v2/pug-run/native.py
```

[Kiểm atlas](evidence/atlas-qa.json): 160/160 lớp khác với thân ở 44 px (tối thiểu 2 pixel thay đổi đáng kể); ba biến thể mỗi nhóm khác nhau từng tư thế, không chạm vùng mõm/tai được bảo vệ, áo/khăn không che đuôi. [Godot 4.8 Linux](evidence/godot.json): nhập chính WebP gốc + PNG; 176 crop, 44/44 vòng AnimatedSprite2D, cả 26 nhịp lấy mẫu giữ thân/lớp cùng chỉ số. Mốc đối chiếu là nguồn đã cam kết; không có ảnh riêng tư. Chưa đấu game, chưa ghép runtime web, chưa thử điện thoại vật lý và chưa duyệt mỹ thuật.
