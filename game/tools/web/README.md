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

### Site build tiết kiệm dung lượng, giữ nguyên pixel (patch024+)

Chỉ dùng đường xuất dưới đây cho bản Web Site playtest khi kiểm đủ các cổng
release. Không dùng global WebP method6 cho cả project: phép thử từng texture
đã phát hiện 19 texture lossy thay đổi pixel. Phép thử riêng method6 cho đúng
278 texture lossless mode0 đã xuất được hai PCK 23.103.768 byte từ patch022
(gain thực 559.344 byte), với toàn bộ 297 texture xuất giữ nguyên pixel/mipmap,
19 lossy giữ nguyên byte. Đây là báo cáo khả thi, không phải chứng nhận
release: [bằng chứng QA](https://github.com/rua-den/over-dogs/tree/07f371ecd0791ca5119f1f2a01a0da3a2fed0e5e/docs/qa/p022-selective-capacity-probe).

Cần bản Linux x86_64 **Godot 4.8 official.6b1d9928d** đúng SHA-256
`282e94c68452b889e85f8ce42bc08ddc3bab8fce0633c567ddd4856c02e1942a`,
Python 3.10+ và template Web chính thức cùng phiên bản. Không tái sử dụng
cache có sẵn, thư mục làm việc phải là một đường dẫn mới, thật, nằm ngoài
checkout game. Không tự chọn mode6 nếu danh sách art/import/preset thay đổi:
cần review cập nhật `lossless_cache_manifest.json` và xác minh lại bản xuất.

Ví dụ chạy từ repo root trên Linux. `GODOT` phải trỏ engine chính xác,
`TEMPLATES` trỏ thư mục template 4.8.stable đã được đối chiếu hash, và
`WORK` không tồn tại trước khi chuẩn bị:
```bash
GODOT=/path/to/official/Godot_v4.8-stable_linux.x86_64
TEMPLATES=/path/to/verified/4.8.stable
WORK="$PWD/build/site-lossless-release"
python3 game/tools/web/prepare_lossless_cache.py prepare \
  --source "$PWD/game" --work-dir "$WORK" --godot "$GODOT"
mkdir -p "$WORK/data/godot/export_templates/4.8.stable" "$PWD/build/site-web"
cp -a "$TEMPLATES"/. "$WORK/data/godot/export_templates/4.8.stable/"
XDG_CONFIG_HOME="$WORK/config" XDG_CACHE_HOME="$WORK/cache" \
  XDG_DATA_HOME="$WORK/data" "$GODOT" --headless --path "$WORK/game" \
  --export-release "Web Playtest" "$PWD/build/site-web/index.html"
python3 game/tools/web/prepare_lossless_cache.py verify-cache --work-dir "$WORK"
python3 game/tools/web/package_web.py "$PWD/build/site-web" --site-release
```

Tương tự dùng work root **mới** riêng cho debug và một lần xuất lặp độc lập.
Helper tạo bản sao source, chạy stock import method2/factor95, kiểm đúng 299
texture CTEX (278 exported mode0, 19 exported mode1, 2 aliases loại khỏi PCK),
dùng EditorFileSystem.reimport_files chính thức chỉ với danh sách mode0 sorted
unique sau khi editor idle. Method6 chỉ dùng trong RAM; khôi phục method2,
project.godot byte-for-byte và xóa plugin tạm trước xuất Godot bình thường.
Không sửa .import, không downscale, không sửa PCK. Helper kiểm bằng Godot native
mọi 297 texture xuất đầy đủ mip/pixel/format/size; giữ cả 19 lossy và hai alias
encoded bytes. Bất kỳ lỗi, cache drift, source drift hoặc marker thiếu đều HOLD,
không fallback sang global method6. Sau export bắt buộc kiểm cache hash lần nữa.

Bằng chứng riêng trong `$WORK/proof/`: receipt.json (stock/selected hash,
source manifests, timings), default-import.log, selective-import.log,
native-decode.log, post-export-cache.json. Cần giữ output này trong CI và
kiểm cả PCK actual: mọi MD5, path/UID, 19 lossy và 297 decoded pixel, runtime
bytes cũ (trừ version), các shell/engine templates, lặp lại hai clean builds,
WebGL2 route và startup/transfer performance. Không dùng helper thay cho
kiểm định độc lập. Native và host khác dùng đường stock ở phần đầu như cũ.
