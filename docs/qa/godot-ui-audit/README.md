# Soát giao diện Godot (nội bộ)
Mở [game-map](../../../prototypes/game-map/index.html#UX-001), chọn **Audit Godot**. Vẫn dùng các khung thiết kế hiện có; ảnh thiết kế không phải hình nghiệm thu runtime. Bảng nối với dữ liệu của game, dùng được qua file://, không gửi ảnh lên mạng.

- **UX-001:** base `046638d`; sửa ở `2c8e954`. [Ba cỡ trước (FAIL)](ux001-before.log.txt) · [hành vi sau (PASS)](ux001-after.log.txt). Luồng nhấn Mặc/Cởi dùng fixture riêng cho đủ 12 chó, không phải 12 chó đều mở từ màn 1. Đọc node/layer không chứng minh hình đẹp, không phải kết quả Android/iOS.
- Linux isolated regression: [21/21 test files at UX-001](regression-ui-slice.log.txt), including 4,572 journey checks. This is not a human playtest.
- **UX-002:** giữ cún ở đầu hồ sơ: 12 cún × 3 cỡ, nhấn vào ô mở đúng túi; 3 biểu tượng SVG riêng 24px kèm nhãn chữ. [Trước](ux002-before.log.txt) · [Sau (252/252)](ux002-after.log.txt). Không đổi chỉ số, giá, luật hay save.
- [Regression sau UX-002: 22/22 file](regression-profile.log.txt). [Chromium 158 file://: 3 cỡ thật](html-browser.log.txt). Có Playwright: chạy `node prototypes/game-map/test-audit.cjs`; có thể đặt `CHROMIUM_BINARY`, `PLAYWRIGHT_MODULE` và `AUDIT_CAPTURE_DIR`. Các ảnh đó là **ảnh của bảng HTML**, không phải game Godot.
- **ART-001:** thiếu 84/144 cặp Idle ở baseline. Sáu chó có 10 lớp, sáu chó chưa có. Hai icon SVG tạm không thay cho áo mặc trên người. Không suy diễn sang Run, chéo tám hướng, clip hay quyền phân phối.
- Thay art/danh mục: chạy `python prototypes/game-map/make-audit.py` rồi `python prototypes/game-map/make-audit.py --check`. Cả PNG nguồn và dữ liệu dẫn tới chúng phải được kiểm tra cùng bản.
- Tái kiểm native: `godot --headless --path game --import` rồi `godot --headless --path game --script res://tests/test_ui_wardrobe.gd`, hoặc bộ `game/tests/run_all.sh`. Windows có thể dùng tên console binary thay cho godot.

## Đối chiếu PNG thật
Trong hai checkout riêng (base và bản sửa), với **màn hình thật** và cùng Godot 4.8:
1. Chạy `godot --headless --path game --import` trước.
2. `godot --path game -s res://tests/tools/home_shots.gd -- /absolute/private/ui-before/360x640 360x640`. Bản sau dùng thư mục riêng `ui-after`. Chạy lại cho 320x568 và 412x915.
3. Lấy cùng tệp `13-do.png` của hai bản. Dùng hai ô **Trước**/**Sau** trong bảng để mở PNG cục bộ. Không tải lên dịch vụ. Màn trận dùng `godot --path game -s res://tests/tools/ui_shots.gd -- /absolute/private/battle`.
4. Ghi lại SHA, cỡ thực, cún/món và verdict sau khi quan sát. Không gắn PASS hình khi chỉ mới chạy headless. Ở đợt này runner không mở được X11, chưa có ảnh/duyệt hình hay phê duyệt Gate A.
