# Soát giao diện Godot (nội bộ)
Mở [game-map](../../../prototypes/game-map/index.html#UX-001), chọn **Audit Godot**. Vẫn dùng các khung thiết kế hiện có; ảnh thiết kế không phải hình nghiệm thu runtime. Bảng nối với dữ liệu của game, dùng được qua file://, không gửi ảnh lên mạng.

- **UX-001:** base `046638d`; sửa ở `2c8e954`. [Ba cỡ trước (FAIL)](ux001-before.log.txt) · [hành vi sau (PASS)](ux001-after.log.txt). Luồng nhấn Mặc/Cởi dùng fixture riêng cho đủ 12 chó, không phải 12 chó đều mở từ màn 1. Đọc node/layer không chứng minh hình đẹp, không phải kết quả Android/iOS.
- Linux isolated regression: [21/21 test files at UX-001](regression-ui-slice.log.txt), including 4,572 journey checks. This is not a human playtest.
- **UX-002:** giữ cún ở đầu hồ sơ: 12 cún × 3 cỡ, nhấn vào ô mở đúng túi; 3 biểu tượng SVG riêng 24px kèm nhãn chữ. [Trước](ux002-before.log.txt) · [Sau (252/252)](ux002-after.log.txt). Không đổi chỉ số, giá, luật hay save.
- [Regression sau UX-002: 22/22 file](regression-profile.log.txt). [Chromium 158 file://: 3 cỡ thật](html-browser.log.txt). Có Playwright: chạy `node prototypes/game-map/test-audit.cjs`; có thể đặt `CHROMIUM_BINARY`, `PLAYWRIGHT_MODULE` và `AUDIT_CAPTURE_DIR`. Các ảnh đó là **ảnh của bảng HTML**, không phải game Godot.
- **UX-003:** tên cún 12 ký tự làm tràn ảnh và chữ ra khỏi thẻ; [trước](ux003-before.log.txt) · [sau 651/651](ux003-after.log.txt). Fixture đủ 12 cún sau màn 20, 5 cỡ (320×568, 360×640, 412×915, 1100×700, 640×360), [23/23 bài hồi quy](regression-roster.log.txt); kiểm sân không chắn nút, nút chơi lại 20, danh tính và chặn lưu đội thiếu cún.
- **UX-004:** trong bát cơm thật, thông báo mở làm sân ngắn 38px nhưng cún giữ vùng cũ. [Trước: 78/480 lỗi](ux004-before.log.txt) · [Sau: 480/480 PASS](ux004-after.log.txt), 7 chó đã mở ở màn 20 và fixture 12 chó, 320×568/360×640/412×915. Kiểm cả khi trick đang chạy; không thay luật, không fake ảnh. [25/25 bộ test native sau bản sửa](regression-yard.log.txt) · [HTML 6 issue links và ma trận](html-browser-yard.log.txt).
- **Gear lookup:** bỏ proxy vòng đỏ vốn không còn người gọi, dùng đường dẫn chính xác cho từng chó và món. [290 kiểm tra file + số layer](gear-lookup.log.txt) PASS ở bản riêng 60/144; con số tổng thay đổi khi các gói coat được tích hợp. Đây là bảo trì, không phải một lỗi runtime đã tái hiện.
- **UX-BATTLE-018:** do gameplay lane sửa, commit nguồn d85d906, đã vào main 43da386. [Đỏ](ux-battle-018-before.log.txt), [xanh](ux-battle-018-after.log.txt): 5/8 ô ở nhịp 32/42, bản sửa hiển thị hợp hai vùng. Giữ nguyên cảnh báo cleanup của Godot; chưa kiểm PNG thật. Chạy script capture --verify-only trên hai worktree: [046638d](sweep18-capture-before.log.txt) có 5 ô, [d85d906](sweep18-capture-after.log.txt) có đúng 8 ô ở cả hai nhịp. [5 ID lỗi trên Chromium](html-browser-late.log.txt).
- **UX-005:** tên tối đa + trạng thái gục đẩy hai nút kết quả ra khỏi viewport; [60 lỗi trước](ux005-before.log.txt) · [304/304 sau](ux005-after.log.txt), trận 10 thắng/20 thua thực tế. [Ma trận trạng thái của tất cả màn native](screen-coverage.md) và [468/468 kiểm tra bổ sung](remaining-screens.log.txt). 52 hình thiết kế không phải 52 màn chơi.
- **ART-001:** thiếu 84/144 cặp Idle ở baseline. Sáu chó có 10 lớp, sáu chó chưa có. Hai icon SVG tạm không thay cho áo mặc trên người. Không suy diễn sang Run, chéo tám hướng, clip hay quyền phân phối.
- Thay art/danh mục: chạy `python prototypes/game-map/make-audit.py` rồi `python prototypes/game-map/make-audit.py --check`. Cả PNG nguồn và dữ liệu dẫn tới chúng phải được kiểm tra cùng bản.
- Tái kiểm native: `godot --headless --path game --import` rồi `godot --headless --path game --script res://tests/test_ui_wardrobe.gd`, hoặc bộ `game/tests/run_all.sh`. Windows có thể dùng tên console binary thay cho godot.

## Source art đang làm
- [WIP Vàng Run tám hướng](https://github.com/rua-den/over-dogs/tree/work/overdogs-vang-run8-wip), gallery trong **art/source/vang-run8-v1/review.html** của nhánh. WIP không đồng nghĩa đủ cảnh chạy đã duyệt hoặc đã thay native gameplay.
- [Sáu concept quái từ làng tới vũ trụ](https://github.com/rua-den/over-dogs/tree/51fa08e7f9e80f63a63a26ec6c75af26cfd797ae/art/source/foe-concepts-regions-v01), chỉ thiết kế xa; chưa kích hoạt gameplay stage sau 20. Không công bố Godot/hình cá nhân.
- Cả hai mở từ quyền Github hiện có; link branch/folder không phải website playable.

## Đối chiếu PNG thật
Trong hai checkout riêng (base và bản sửa), với **màn hình thật** và cùng Godot 4.8:
1. Chạy `godot --headless --path game --import` trước.
2. `godot --path game -s res://tests/tools/home_shots.gd -- /absolute/private/ui-before/360x640 360x640`. Bản sau dùng thư mục riêng `ui-after`. Chạy lại cho 320x568 và 412x915.
3. Lấy cùng tệp `13-do.png` của hai bản. Dùng hai ô **Trước**/**Sau** trong bảng để mở PNG cục bộ. Không tải lên dịch vụ. Màn trận dùng `godot --path game -s res://tests/tools/ui_shots.gd -- /absolute/private/battle`.
4. Màn 18: sao chép cùng script capture từ bản đã sửa vào checkout baseline 046638d (không sửa board). Chạy `godot --path game -s res://tests/tools/sweep18_shots.gd -- /absolute/private/sweep-before` và tương tự tại main đã sửa vào sweep-after. Cùng đội Early.arrival(18), ô [16,22,18,25,29], 360×640. Ảnh 32-dual-windup.png và 42-sweep-windup.png phải đối chiếu cùng tick. Chế độ `--verify-only` chỉ ghi log ô nguy hiểm, không sinh ảnh.
5. Ghi lại SHA, cỡ thực, cún/món và verdict sau khi quan sát. Không gắn PASS hình khi chỉ mới chạy headless. Ở đợt này runner không mở được X11, chưa có ảnh/duyệt hình hay phê duyệt Gate A.
