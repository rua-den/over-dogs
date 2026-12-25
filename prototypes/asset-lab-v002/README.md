# Over Dogs · Gói asset thử v002 cho Godot 4.8

Mở `project.godot`, đợi Godot import, bấm F5. Cảnh chỉ để xem sprite và UI, không phải game. Mở thêm `overdogs_ui/demo/gallery.tscn` hoặc `mobile.tscn` để xem các biến thể UI.

## Copy vào game
- Giữ nguyên thư mục `overdogs_dogs/` và `overdogs_ui/` ở gốc project để không gãy đường dẫn resource.
- Chó: kéo `sprite_frames.tres` của giống vào `AnimatedSprite2D`. Dùng lọc Nearest. `roster.json` chứa pivot của từng giống; nếu node là điểm chạm đất và sprite bật Centered, đặt Offset = (128, 128) trừ pivot. Bản này có 10 ngoại hình riêng được chỉnh thân tròn hơn; không đổi pivot; Cardigan blue-merle là cá thể khác, không thay Milo. Pug là đề xuất thử, chưa khóa canon.
- UI: gán `overdogs_ui/od-ui_v001.tres` vào Control gốc; chọn `Theme Type Variation` theo `UI-BINDINGS.md`. Dùng StyleBoxTexture cho khung để giữ góc khi co giãn. Chữ và gameplay logic để riêng, không nằm trong ảnh.

## Phạm vi
5 giống có Idle chớp mắt/thả lỏng (2 khung mỗi hướng), 5 giống là pose đứng (1 khung mỗi hướng). Chưa có Walk, Run, Bite, Mark hoặc trang bị cho cả bộ. Sprite và UI thử nghiệm, không coi là duyệt mỹ thuật. Chưa đo tải sân lớn hoặc thử điện thoại thật. Không thay đổi repo hay game hiện có.
