# Over Dogs · Nhập Run thật vào Godot 4

Từ gốc repo, trên máy có Godot 4 (không cần thư viện Python ngoài chuẩn):

```sh
python3 tools/godot-yard-run/import_run.py /tmp/overdogs-run-preview --godot godot
```

Mở project vừa xuất rồi F5. Các hàng là từng cún; bốn cột là xuống, trái, phải, lên. Dùng `sprites/*-run.tres` cùng `atlases/` và `run_manifest.json` để đưa vào dự án Godot. Công cụ nhập đúng bản Run mà sân dùng của Na, Milo, chó cỏ trưởng thành, Golden Retriever, Border Collie, Dachshund và Pug. Khi bản sân có catalog chạy của Vàng con, công cụ cũng nhập riêng Run 360 ms của Vàng; bản sân dùng nó lúc đuổi bóng sau bữa đầu. Không nhầm chó cỏ trưởng thành với Vàng con, không dùng animation Idle làm Run, không sinh thêm khung.

Mỗi atlas giữ nguyên tệp PNG/WebP; công cụ đối chiếu SHA, crop trong Godot, mở lại resource đã ghi và kiểm tra chạy qua điểm lặp với cả bốn hướng. Bản ghi thời lượng và neo lấy từ sổ roster; pivot null ở một số bản cũ vẫn là **chưa đo** (ảnh xem thử chỉ neo dưới-giữa). Việc nhập qua không tự chứng minh giữ nguyên chân trụ, giống thật hoặc FPS trên điện thoại.

Để xem thử 6 pose mỗi hướng của Milo, dùng `--review milo` (không thay bản Milo đang chơi). Trên nhánh chỉ có nguồn Vàng, `--review vang-battle` mở bản xem riêng. Các cờ này đọc `prototypes/p0a5-04/art/run-v2/<id>.json` và PNG cùng ID. Đây là xem bản ứng viên, không tự thay ảnh trong sân hoặc chốt mỹ thuật. JSON chứa hướng, chỉ số từng pose, crop, pivot, thời lượng ms và sự kiện chân nếu có; giữ cả nguồn vẽ và script xuất trong repo. Không nhập tệp gốc riêng tư và không coi ảnh lật/đúp/tịnh tiến là tư thế mới.
