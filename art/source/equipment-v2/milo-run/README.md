# Milo Classic · đồ mặc thật khi chạy

10 món sẵn có, mỗi món 16 lớp trong suốt bám **đúng named Milo lông vện** (`ownerId:milo`, Classic số 2). Không phải Cardigan blue-merle, clip gallery v002, bản Run R2, hoặc dáng Idle phóng/lật. [Runtime manifest và PNG](../../../../prototypes/p0a5-04/art/gear-milo-run-v1/manifest.json).

## Nguồn gốc và vị trí khung

- V16 public `38d04be1a92a8a0a04f01fcae0f0b6d9fb6a7d18`, checkout local `c64690985bd828409f9e6b9201c79bdb8272e195` có tree `ec1f76d02427a72cb3ce3793c13b0d8e03a0ac06`. [yard-roam.js](../../../../prototypes/p0a5-04/yard-roam.js) chỉ đúng [milo256.png](../../../../prototypes/p0a5-03/milo256.png) (RGBA 1024×1024, SHA `0485a75ec89f9b274027748977eba94068c8a341535cb72060cc8196f43a71b8`, gốc `c4ef6c4`, blob `b50d0d7`). Canonical catalog `classic-run`, **không** lấy `atlas/milo/run.png` khác SHA.
- Hàng down/left/right/up, 4 cột frame gốc mỗi hướng; `AtlasTexture.region=Rect2(frame*256,row*256,256,256)`, pivot [128,238], cùng origin [0,0] với thân. Web giữ body CSS: hướng trước scale 0,82 quanh pivot 50% 92,96875%; hướng khác 1. Dùng đúng frame đang vẽ của stock (`phase += travel * 0.43` modulo 4) rồi chồng layer, không đặt thêm đồng hồ. Godot/gallery độc lập dùng thời lượng gốc **100×4 ms** mỗi hướng, lọc nearest. Không suy rằng Yard dùng 100 ms.
- [landmarks.json](landmarks.json) đo cổ, ngực, vai, tail mask và từng bàn chân trong từng pose trên lưới 128 px (nhân đôi khi xuất). Chân xa phủ trước, không vẽ chân bị khuất từ góc trước/sau; mũi giày, cạnh và mặt đế gồng thay hướng theo bàn chân thực tế, có góc khớp khác nhau khi đang đạp. Thân/mõm/mắt/đuôi từ đúng PNG gốc, không vẽ lại. Reuse [nguồn 10 món và chất liệu](../README.md) cùng [các brush Milo](../milo-idle/export.py), không dùng bộ neo Idle. Lớp mặc: áo → bọc chân → khăn → vòng cổ.
- Scope Run **asset-only**. Chưa nối vào web nhánh này, không chạm Idle/đòn đánh, save economy, auto-play hay đồ cún khác. Tích hợp chỉ cho chủ mặc có đồ được equip thật. Tiếp tục mặc Idle từ pack Idle riêng.

## Tái xuất và kiểm

```sh
python -B art/source/equipment-v2/milo-run/export.py
python -B art/source/equipment-v2/milo-run/qa.py
python -B art/source/equipment-v2/milo-run/verify_native.py
```

[Grid 16 pose trước/sau + ô 44px](evidence/run-grid.webp), [từng món](evidence/all-items-16-frames.webp), [clip lặp 4 frame của cả 4 hướng](evidence/run-comparison-loop.webp) (chạy theo 100ms như gallery, không giả lập tốc độ Yard). [Pixel QA](evidence/pixel-checks.json): 160/160 lớp, 16/16 thiếu/đủ kit đối chiếu; chi tiết nhỏ nhất đổi 3 pixel ở cỡ 44 sau scale hướng trước, không đồng nghĩa hoa văn li ti đọc được trên điện thoại. Từng bọc chân làm thay đổi vùng pixel lông/đệm thấy được ở bàn chân tương ứng; mặt/đuôi bảo toàn các vùng bảo vệ. [Godot Linux](evidence/godot.json) 176 crop từ thân + 10 món, 44/44 vòng qua thực `AnimatedSprite2D`, đúng rectangle, size, durations. Chưa kiểm thiết bị thật hay chất lượng cảm giác sau khi có dây nối runtime.
