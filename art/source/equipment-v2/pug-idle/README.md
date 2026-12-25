# Bánh Bao · trang bị Idle bốn hướng

Bánh Bao (`pug`, Classic hồ sơ **14**) là cá thể Pug trưởng thành của Campaign. Dùng đúng [Idle gốc](../../../../prototypes/p0a5-04/art/battle-idle-v1/pug.png), SHA-256 `94b96989c775cc6f0e57f2f60e0dcaa786740b5c0060ea80abee1bc98939b43b`. Base public V15 `602f047c89caaa7cd144adc62d2fc10d60cf972f`, bản checkout base local `c10a012d85ff2c55dcab3b879d7803e03484dc69`, chung tree `e6883f9e99c23bfd71aec61d5473cafb9aec22a8`. Không đổi sprite gốc, tên, chủ cảnh, Run hay attack. Không áp đồ chung cho Pug chỉ vì giống mặt.

## Nguồn và kích thước

- [Manifest](../../../../prototypes/p0a5-04/art/gear-pug-idle-v1/manifest.json) + 10 tấm 256×512 RGBA, mỗi sprite 128×128. Hai cột là pose mở mắt 1060 ms và chớp 160 ms; bốn hàng **down / left / right / up**. Pivot [64,119]; lớp trước/sau chung gốc [0,0] với thân và thứ tự áo → bọc chân → khăn → vòng. Trong Godot và HTML, nearest filter; crop `Rect2(frame * 128, direction * 128, 128, 128)`.
- [Mốc giải phẫu tám ô](landmarks.json) riêng của Bánh Bao: vòng mỏng nằm thấp bên dưới mõm, tránh nếp mặt và hai tai; dáng chân bè/thấp, những bàn chân sau chỉ vẽ khi thấy; áo/khăn dừng dưới phần cổ và lui sau đuôi ở từng bên và hai pose sau. Mặt treo vòng chỉ thấy ở phía trước hoặc cạnh, không thể lộ từ phía sau. Một số dáng chớp không đổi neo vì chuyển động chỉ ở mặt; tác phẩm luôn giữ hai body frame gốc.
- Tái dùng đúng [vật liệu 10 món sẵn có](../README.md), [brush/cách vẽ đế giày](../milo-idle/export.py) và reset tất cả geometry riêng từ [Pug](landmarks.json), không dùng ảnh riêng hay sinh một con Pug mới. Không thêm item/shop/paywall mới.

## Tái tạo và kiểm

Từ repo root, với Pillow, NumPy, SciPy và Godot 4.8:

```sh
python -B art/source/equipment-v2/pug-idle/export.py
python -B art/source/equipment-v2/pug-idle/qa.py
python -B art/source/equipment-v2/pug-idle/verify_native.py
```

[Xem trước và sau khi mặc](evidence/before-after.webp), [từng món trên đủ tám pose tại 44px](evidence/all-items-8-frames.webp), [kiểm pixel](evidence/pixel-checks.json), [kiểm Godot](evidence/godot.json). Phạm vi: 80/80 lớp lắp đúng khung, 8/8 bộ đủ bốn món, phụ kiện không lơ lửng hay che nếp mặt/đuôi đã khoanh; item nhỏ nhất thay đổi 11 px ở cỡ 44. Godot 4.8 Linux nhập các tấm, blend đủ 88 crop gồm thân và đồ, chơi hết 44/44 hướng animation ở 1060 / 160 ms. Đây là asset có thể lắp được, chưa mặc trong bản game ở nhánh này; chưa nghe cảm nhận người chơi trên thiết bị vật lý, không tự đánh P0G hay duyệt art thay chủ.
