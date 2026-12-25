# Milo v002 · trang bị Idle bốn hướng

Bản mặc thử P0-F06/P0-F11 dành riêng cho **Milo lông vện**, không phải chó Cardigan blue-merle trong sổ giống. Dùng đúng atlas gốc [milo/idle.png](../../../../prototypes/p0a5-04/art/roster-v003/atlas/milo/idle.png) (SHA được khóa trong manifest; được đưa từ `9c5671c`, trên base `847c8d9`). Không sửa lông, mặt hoặc từng pose. Không dùng ảnh riêng của chủ nuôi. Không thêm món mới: ba vòng, ba khăn, ba đôi giày và một áo, lấy vật liệu từ [fitted-master.png](../fitted-master.png) và [icon hiện có](../../../../prototypes/p0a5-04/art/generated-dogs/gear/).

## Nguồn và cách lắp

- [landmarks.json](landmarks.json) ghi riêng hai pose của mỗi hướng, tọa độ x/y trên lưới proxy 128 px (nhân đôi ở atlas). Đo chân thấy rõ, mép vai, cổ, vùng mặt/tai cần giữ nguyên và phần đuôi trắng che trang bị ở phía sau. Không cố vẽ phần chân khuất; cổ trước có mặt treo, cổ sau không có. Tách bọc mũi chân trước/cổ gót sau; dùng tấm vật liệu bên trái/phải với quad độc lập, không lật dog sprite. Bộ áo trám bề mặt lưng không phủ đuôi.
- [Manifest](../../../../prototypes/p0a5-04/art/gear-milo-idle-v1/manifest.json) và 10 PNG RGBA 512×1024. 2 cột × 4 hướng theo thứ tự down/left/right/up, khung 256×256, pivot chân [128,238], 420/420 ms của atlas gốc. Đặt các lớp có món đang đeo cùng tọa độ khung và cùng scale với Milo; thứ tự áo → bọc chân → khăn → vòng cổ. Không áp dụng mặt nạ/lớp của Milo sang Vàng, Cardigan chung, các con khác hoặc Run. Godot: dùng `AtlasTexture.region = Rect2(index * 256, direction_index * 256, 256, 256)`, nearest, buffer đồng nhất với sprite thân.
- Để tái xuất: `python -B art/source/equipment-v2/milo-idle/export.py` với Pillow, NumPy và SciPy tại root repo. [Pixel QA](qa.py) chạy bằng `python -B art/source/equipment-v2/milo-idle/qa.py`.

## Minh chứng

[Trước/sau mặc đủ 4 món, tám pose](evidence/before-after.webp) · [Bảng từng món, kích thước thật 44px và phóng to](evidence/all-items-8-frames.webp) · [Số liệu](evidence/pixel-checks.json). Bộ kiểm xác nhận 80/80 lớp và 8/8 bộ bốn món, trong đó ảnh hướng trước giữ đúng scale 0,82 của catalog game. Hình gốc, đầu/mặt/tai được bảo toàn; phần đuôi ở góc sau che cả áo/khăn; lớp không trôi xa khỏi viền cơ thể. Chi tiết vòng sau nhìn kín hơn phía trước vì hình chiếu; ngưỡng tối thiểu chỉ 3 pixel thay đổi tại 44px, không phải đã đọc được hoa văn nhỏ trên điện thoại.

## Bản nối với Classic

Classic dùng đúng ảnh Idle và áp đồ theo chủ sở hữu từ sổ đàn. Mở Sân nhà hoặc xếp Milo vào trận Campaign để xem. Tutorial buổi đầu vẫn chỉ có Vàng và bốn cún hàng xóm; Milo có thể gia nhập sau đó. Khi chạy, Milo trả về atlas `milo256.png` hiện có, không vẽ bộ Idle chồng lên atlas chạy. Các giống khác, quái, catalog/roster và bản lưu không đổi.

`CHROME_BIN=/path/to/chrome python -B prototypes/p0a5-04/qa/worn-milo-idle.py /tmp/worn-milo-qa` kiểm sức chứa bản thử Classic: đi hết tutorial bằng nút game, kết bạn với Milo thật; ba lượt từ kịch bản 10 cún ở 320/390/1280 px với mua/đeo/tải lại/đứng sân/chạy/trận thật/chuyển vòng sang Vàng/tháo. [Kết quả](evidence/classic-browser-checks.json) phân biệt pixel nền, toàn bộ lớp trang bị và sprite Run có byte gốc. Không đo cảm giác trên điện thoại vật lý, không tự đánh P0G hoặc duyệt mỹ thuật thay chủ dự án.
