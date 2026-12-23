# Bắp · trang bị Run bốn hướng

Bộ 10 món sẵn có chỉ cho **Bắp Golden Retriever (`golden` trong Campaign, Classic số 10)**. Bắp và Gạo (Classic 4) có cùng art `pack:1`, nhưng Gạo không phải chủ đồ; PNG thân vẫn để trần và không đổi. [Manifest và atlas](../../../../prototypes/p0a5-04/art/gear-golden-run-v1/manifest.json). Không dùng Vàng con, Golden Idle hoặc đổi chuyển động gốc.

### Đúng atlas và đồng hồ

V16 public `38d04be1a92a8a0a04f01fcae0f0b6d9fb6a7d18`, checkout local `c64690985bd828409f9e6b9201c79bdb8272e195`, tree `ec1f76d02427a72cb3ce3793c13b0d8e03a0ac06`. CSS stock `pack:1` tải đúng [golden-retriever.webp](../../../../prototypes/p0a5-04/art/run/golden-retriever.webp) SHA `817b32fae2bf30ff210c697fc8a6bb49f73cc0727b9cf89aa21b6f3fb259c3d2`, nguồn `54fd39c`, blob `dff1fa3`. Bốn hàng down/left/right/up, bốn cột; 512×512, cell 128×128, origin [0,0]. Kho stock không biết pivot nên manifest giữ `pivot:null`; [64,119] là **chỉ neo giả định cho màn xem**, không khẳng định đo nhịp chân hay thay đổi CSS gốc.

- Web giữ scale mặc định 1 và dùng phase có thật của Yard (0,43 đơn vị mỗi quãng đường hiện có, modulo 4). Khi nối runtime, đọc cùng frame đang vẽ của thân rồi chồng layer theo áo → bọc chân → khăn → vòng; không thêm interval hoặc lấy timing native áp vào Yard.
- Native/gallery dùng nhịp từ catalog **84 / 77 / 84 / 77 ms**, nearest; `AtlasTexture.region = Rect2(frame * 128, row * 128, 128, 128)`.
- [Neo giải phẫu 16 pose](landmarks.json) đo ở chính canvas 128 px. Giữ kiểu Golden lông dài: mảng ruff dưới cổ/mắt/mõm được khoanh, đuôi lông xòe che vai/hông theo từng góc; chứng minh riêng lớp boot ảnh hưởng tới cue pixel của các bàn chân hiện thật. Bàn chân xa và vùng bị lông che không phát sinh chi giả; đế pad riêng ở pose thấy từ trước/sau, cùng màu/chất liệu món thật. Tái dùng [nguồn vật liệu 10 kiện](../README.md) và hàm brush vẽ mặt trong/mặt ngoài, không dùng lại neo của Milo.

### Tái xuất

```sh
python -B art/source/equipment-v2/golden-run/export.py
python -B art/source/equipment-v2/golden-run/qa.py
python -B art/source/equipment-v2/golden-run/verify_native.py
```

[Xem 16 pose ở cỡ 44](evidence/run-grid.webp) · [từng món](evidence/all-items-16-frames.webp) · [loop xem nhanh theo nhịp catalog](evidence/run-comparison-loop.webp). [Pixel QA](evidence/pixel-checks.json): 160/160 lớp, 16/16 kit, mức nhỏ nhất 8 pixels thay đổi ở 44 px. [Godot 4.8 Linux](evidence/godot.json): 176 crop thân + 10 món, 44/44 vòng qua đủ bốn frame với nhịp catalog, không lỗi. Chưa nối runtime, test điện thoại, đánh giá cảm giác ngoài sân hoặc một hành động khác.
