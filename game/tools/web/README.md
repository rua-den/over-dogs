# OverDogs · Web Playtest

Dùng Godot 4.8 stable với export template Web cùng phiên bản và Python 3. Chạy từ thư mục gốc của repo.

```bash
mkdir -p build/web
godot --headless --path game --export-release "Web Playtest" "$PWD/build/web/index.html"
python3 game/tools/web/package_web.py build/web
```

Phục vụ toàn bộ thư mục build/web qua HTTPS. Bản này dùng WebGL2, WebAssembly và DecompressionStream. Tệp engine.bin chứa WASM nén gzip, cần phục vụ dưới dạng nhị phân thô. Trình nạp giải nén khi tải. Mỗi lần đóng gói cần xuất lại từ Godot.

Bản Web Playtest bật nhật ký ban đầu. Chọn Cài đặt → Tải log CSV để lấy overdogs-log.csv. Có thể tắt hoặc xóa nhật ký tại đó. Dữ liệu nằm trong trình duyệt của thiết bị đang chơi, cùng nguồn với bản lưu. Chế độ riêng tư hoặc xóa dữ liệu trang có thể làm mất nhật ký. Game không gửi log tự động.

Khi kiểm tra, chọn cún, cho ăn, đổi vị trí rồi hoàn tất một trận. Kiểm tra starter, feed_intro, stage_start và win hoặc loss. Cột seconds ghi số giây từ đầu phiên. Cột detail dùng mã cún, không dùng tên tự đặt.

Nếu chỉ đổi màn hình khởi động của một **bản Web đã đóng gói** bằng script này, chạy
`python3 game/tools/web/package_web.py --bootstrap-only build/web`.
Lệnh này chỉ sửa `index.html`, `index.png` (ảnh cún sẵn có ở `game/assets/icon.png`) và `milo-run.png` (atlas gốc của Milo), không xuất lại game, không thay JS/PCK/engine, favicon hoặc Apple touch icon, và có thể chạy lại. URL ảnh dùng mã băm nội dung để tránh lấy lại logo cũ từ bộ nhớ đệm. Bản native dùng hình cún này làm ảnh khởi động và cho Godot co giãn theo tỉ lệ để không bị cắt trên màn hình nhỏ; bản web giới hạn kích thước trong CSS.
Khi đổi gameplay vẫn phải xuất đúng `index.pck` từ commit cần phát hành, đối chiếu phiên bản Godot và preset.

Nếu trình duyệt không khởi động được, người chơi có thể thử lại hoặc tự sao chép trạng thái hỗ trợ WebGL 2, WebAssembly và bộ giải nén. Không gửi chẩn đoán tự động; nội dung không chứa đường dẫn, thông tin thiết bị hay dữ liệu người chơi.
Chạy test hai luồng đóng gói: `python3 -m unittest discover -s game/tools/web -v`.
Kiểm tra luồng JavaScript trên HTML đã đóng gói bằng Node 18+:
`node game/tools/web/smoke_packaged_shell.cjs build/web/index.html`.
Đây là test shell với DOM/engine giả, không thay cho chạy Godot trong trình duyệt thật.

Milo chạy từ trái sang phải dựa trên callback tải thật của Godot; nếu chưa biết tổng dữ liệu, Milo chạy tại chỗ và thanh tiến độ không có phần trăm. Atlas được sao chép nguyên byte (hàng 2, khung 0–3, 100ms/khung), dùng URL theo băm nội dung. Giảm chuyển động trong hệ điều hành sẽ tắt animation. Bản xuất mới dùng cùng icon dự án cho favicon/Apple touch; chế độ cập nhật splash không đổi các icon đó.

Bảng màu khởi động OC006 dùng nền lạnh #13272D, panel #1B353B, ngọc #6DE2CE và chữ sứ sáng như UI native. Lớp CSS cuối áp dụng cả gói mới và gói cũ khi chạy bootstrap-only, không nâng phiên bản trò chơi hay thay nội dung tiến độ/thông báo.

### Cổng kiểm dung lượng cho Site playtest

Bản đăng lên Site dùng đúng export Godot mới, với tham số opt-in:
`python3 game/tools/web/package_web.py build/web --site-release`.
Giới hạn mỗi tệp tải lên là 25 MiB (26.214.400 byte); riêng `index.pck` phải
không vượt 24.000.000 byte để còn khoảng trống cho bản sau. Đo tệp PCK thực
trên đĩa, không dựa kích thước ảnh nguồn. Mọi tệp sau đóng gói (kể cả engine
gzip, HTML, JS và atlas) phải đạt giới hạn. Lỗi kích thước được phát hiện
trước khi sửa shell, và toàn bộ tệp được kiểm lại sau khi đóng gói. Không chia
PCK, không thay logic loader hay game. Với host khác không có giới hạn này,
lệnh mặc định không thay đổi. Không upload nếu cổng kiểm báo lỗi.

Sau export, giữ SHA-256 của PCK thô và đã đóng gói bằng nhau; kiểm phiên bản
trong PCK/metadata HTML, gzip giải nén engine đúng WebAssembly từ template
chính thức, và các checksum resource PCK. Cổng dung lượng chỉ là một kiểm tra
phát hành, không thay kiểm tra Godot native hoặc hình ảnh.
