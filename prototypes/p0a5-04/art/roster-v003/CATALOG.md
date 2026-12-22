# Over Dogs · Thư viện dáng và sprite có thật

[Mở thư viện 16 cún](gallery.html) · [Manifest JSON](canonical-manifest.json) · [Git object / checksum](upstream-blobs.tsv)

**P0A.5-04.** Gom đúng ảnh đã có để xem từ bản web, **không vẽ lại** và không cấp chó mới vào save. Dùng [od-dog-design](../../../../.agents/skills/od-dog-design/SKILL.md), [od-animation](../../../../.agents/skills/od-animation/SKILL.md), [od-asset-qa](../../../../.agents/skills/od-asset-qa/SKILL.md), Art Bible, Asset Pipeline và Asset Catalog. Phân biệt ảnh chọn giống và asset thử chưa nghiệm thu.

| Có gì | Đếm | Nguồn / ranh giới |
|---|---:|---|
| Chân dung đã chọn | 16 | [Khóa dáng 48af5ff](https://github.com/rua-den/over-dogs/blob/48af5ffe0e355eb8279c163ddf53e2c32e76aca2/docs/visual/dog-roster-lock-v003/manifest.json), 15 giống và Milo riêng. 16 WebP đã có trên main, xác nhận nguyên byte, không đổi. Duyệt **hình ngang**, không duyệt chuyển động. |
| Asset Lab bốn hướng | 10 bộ | [Godot Asset Lab 48af5ff](https://github.com/rua-den/over-dogs/tree/48af5ffe0e355eb8279c163ddf53e2c32e76aca2/prototypes/asset-lab-v002/overdogs_dogs). 5 idle có chớp mắt (2 khung mỗi hướng), 5 stand mỗi hướng 1 khung. Không gọi bộ nào là chạy. Không copy project Godot, UI hay source chưa cần. |
| Milo v002 | 72 khung | [Bộ 9c5671c](https://github.com/rua-den/over-dogs/tree/9c5671c51994b79ee4f465a27f39a81467d01612/assets/milo/v002): 5 clip × 4 hướng, đúng PNG xuất bản; giữ rect, pivots, ms, loop và event thị giác như nguồn. Chưa duyệt chuyển động, chưa kiểm trang bị động. |
| Chạy sân đã dùng | 6 atlas | [Nhánh main 54fd39c](https://github.com/rua-den/over-dogs/tree/54fd39cb42e454d52a9af2a8877a3bea4fb221e5/prototypes/p0a5-04/art/run), giữ nguyên 4×4 và timing hiện hành. Không suy ra pivot giải phẫu nếu nguồn không ghi. |
| Atlas sân gốc | Na và Milo | [prototype-supper c4ef6c4](https://github.com/rua-den/over-dogs/tree/c4ef6c4bace5a79a5173887abcb5ec3fe558183f/prototypes/p0a5-03), hai file 4×4 nguyên byte. Vàng con lấy đúng ô PNG riêng của phần đầu; **không giả hướng hoặc dùng mẫu chó cỏ trưởng thành**. |

**Trong danh sách 16:** 12 cún có tối thiểu một bộ bốn hướng (không hẳn clip chạy); Dalmatian, Samoyed, Poodle và Schnauzer chỉ có chân dung. Cardigan blue-merle là giống riêng với Milo vện. Hình Pug nhìn ngang đã chọn; pose Pug 4 hướng vẫn là mẫu Lab chưa duyệt. Không có phép làm giả chuyển động bằng lật hoặc nhân pose.

Chỉ trỏ hoặc chép file PNG/WebP đã có trên các ref công khai của chính dự án. Không vendor ảnh cá nhân, tệp gốc riêng, prompt, source layer hoặc thư viện binary thừa. Ghi nguồn/cách cấp quyền như repo gốc, **không cấp lại một giấy phép mới** cho các file. Nhãn “thư viện” không đồng nghĩa với sưu tập gameplay, đánh dấu asset production hay chấp thuận mỹ thuật ngoài phạm vi nguồn.

## Dùng đường dẫn

- `gallery.html` tự vận hành từ file cục bộ hoặc HTTP khi các đường dẫn tương đối vẫn nguyên cấu trúc. Query `scene=one|five|home|ten|return` được giữ ở nút **Về sân**, mặc định trỏ bản lưu thường. Không đọc/ghi localStorage.
- `canonical-manifest.json` có `roster[]`, `household[]` và từng `clips[]`: `asset.file`, `cellPx`, `directions`, `framesPerDirection`, `frames[].rect` (x, y, width, height), `pivot`, `ms`, `event`. `canonical-manifest.js` là bản dựng cùng dữ liệu cho file://, thêm `window.OverDogsCanonicalArt.byId[id]` và `assetHref(path)`. Hướng theo thứ tự **down, left, right, up**. Không gán `fps` giả cho dáng đứng hay suy khung từ tên file.
- Gói web giữ `*.webp`, `atlas/lab/*.png`, `atlas/milo/*.png`, hai manifest và `gallery.{html,css,js}` dưới thư mục này; giữ thêm `../run/*.webp` và `../../../p0a5-03/{dogs,na256,milo256}.png` đã có sẵn. Chỉ cần nạp từng atlas khi chọn. Không tải tệp Python, QA hay tài sản Godot.
- `upstream-blobs.tsv` liệt kê mọi ảnh, đích, source commit/path, Git blob, SHA-256 và kích thước. Tích hợp Git có thể tái dùng cả 15 blob PNG trên remote, không cần upload lại.

## Tái tạo / kiểm

`vendor_catalog.py` yêu cầu Git có 4 ref đã ghim (main, prototype-supper, art/visual-lock-v002, art/over-dogs-milo) và Python/Pillow. Script chỉ sao chép đầu ra tĩnh đã công bố; các byte nếu có sẵn bắt buộc khớp Git oid. Từ thư mục này:

```sh
python -B vendor_catalog.py
python -B verify_catalog.py
CHROMIUM=/path/to/chromium python -B verify_catalog.py --browser
```

QA tách checksum/giải mã, khung thật, bước đơn và lịch chạy. Lượt trình duyệt đối chiếu canvas với ô của atlas nguồn, giữ nguyên các viewport nhỏ và no-save. Bấm tiến/lùi đúng một index trước khi vòng lại; bộ tĩnh không chạy. Đây là kiểm Chromium/Linux, không suy FPS hay thao tác từ thiết bị vật lý. Bàn chân và cảm giác từng clip gốc không được nghiệm thu thêm qua lần gom này.

Bằng chứng Chromium 158 trên Linux: **40** tệp đúng checksum, **23** atlas tải được, **260** crop khớp pixel nguồn và **92** lượt đổi hướng/bước/wrap đúng. Các khung chỉ-đứng không bật Phát; Cắn phát một lần rồi tự dừng. Viewport 320×568, 390×844 và 900×720 không tràn ngang; thao tác chạm là giả lập. Không lỗi JS/HTTP hay sửa save trong lượt này.
