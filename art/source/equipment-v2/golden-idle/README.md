# Bắp · trang bị Idle bốn hướng

Bộ trang bị dành riêng cho **Bắp, Golden Retriever trưởng thành**. Campaign sở hữu nó dưới khóa `golden`, Classic hồ sơ số **10**. Hình mặc bám atlas [golden-retriever.png](../../../../prototypes/p0a5-04/art/roster-v003/atlas/lab/golden-retriever.png) từ V13 tại `fe7d9a3` (GitHub `cfab2bf`), **không** dùng Vàng con, sprite chạy, ảnh riêng hay hình của cún khác. `pack:1` chỉ là hình giống dùng chung, ví dụ Gạo cũng dùng nó. **Không** gắn đồ lên mọi cún vẽ bằng `golden-retriever`; khi nối runtime chỉ đọc đồ của chủ sở hữu thật là Bắp. Không đổi danh sách hoặc số lượng món.

## Tệp và cách tái xuất

- 10 PNG trong [manifest](../../../../prototypes/p0a5-04/art/gear-golden-idle-v1/manifest.json), mỗi tấm 512×1024 RGBA, 2 cột × 4 hướng down/left/right/up. Ô 256×256, pivot [128,238], cùng gốc [0,0]. Dùng thời lượng **1380 / 120 ms** của dáng đứng và chớp mắt mặc định, cùng `AtlasTexture.region = Rect2(index * 256, row * 256, 256, 256)` trong Godot. Giữ lọc nearest. Lớp: áo → bọc chân → khăn → vòng.
- Tái xuất tại gốc repo: `python -B art/source/equipment-v2/golden-idle/export.py`; kiểm: `python -B art/source/equipment-v2/golden-idle/qa.py` (Pillow, NumPy, SciPy). [Neo](landmarks.json) đo trên gốc 128 px, nhân đôi trên atlas. Tái dùng đúng vật liệu các món trong [nguồn trang bị](../README.md) và các hàm kết xuất dùng chung bên [bộ Milo](../milo-idle/export.py); không dùng neo của Milo. Ấn nút không ảnh hưởng kích thước/pose của con chó.
- Hướng trước giữ mõm/tai và giữ ánh đèn vùng mặt. Hai bên mặt bọc riêng cổ/vai của Golden rộng hơn đầu Cardigan. Hướng sau không vẽ mặt treo; đuôi dài che áo và khăn theo **hai mặt nạ khác nhau** tại hai pose. Thân không cần di chuyển theo nhịp chớp mắt nên vài lớp giữ nguyên khi body đổi mí; đây vẫn là hai pose gốc, không phải hai ảnh chó giả hoặc một idle mới.

## Kiểm

[Xem trước/sau mặc](evidence/before-after.webp) và [từng món ở 44px](evidence/all-items-8-frames.webp). [Pixel QA](evidence/pixel-checks.json): 80/80 lớp, 8/8 bộ bốn món, thay đổi tối thiểu 14 px thấy được tại 44 px, mặt/mõm/tai đều không bị ghi đè, áo/khăn không phủ đuôi phía sau. Kiểm đầu đủ từng khung chớp và hướng.
[Godot 4.8 Linux](evidence/godot.json): hash atlas thân, 88 crop trong suốt gồm thân và 10 lớp, 44/44 hướng chạy hết đúng hai nhịp dùng `AnimatedSprite2D`, thử trộn từng lớp vào đúng ảnh gốc. Chạy lại: `python -B art/source/equipment-v2/golden-idle/verify_native.py`.

Chỉ bản màu và pose Idle; **chưa nối game trên nhánh này**, chưa test trên điện thoại vật lý hoặc cam Run/bite. Không đánh dấu P0G hay duyệt mỹ thuật thay chủ dự án.
