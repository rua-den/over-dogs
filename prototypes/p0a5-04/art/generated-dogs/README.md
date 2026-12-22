# Sổ hình Xóm Nhỏ · v001

[Trình soi tương tác](review.html) · [Ảnh tổng](qa/contact-sheet.webp) · [Ảnh Chromium 390 px](qa/mobile-review.png) · [QA thực tế](qa/validation.json) · [Đo chân trụ](qa/paw-registration.json)

**Phạm vi:** P0A.5-04/P0-F06/P0-F11, HTML prototype. Tài sản thử nghiệm, chưa phải duyệt mỹ thuật hay bộ sprite hoàn chỉnh cho 16 giống. Không có ảnh riêng hoặc raw upload của người dùng trong pack. Dùng trực tiếp các skill **od-dog-design, od-equipment-design, od-icon-design, od-animation và od-asset-qa**, cùng Art Bible/Asset Pipeline/Asset Catalog/Player Journey. Quy tắc chân trụ và bước khung lấy từ main `0d045ff`.

| Asset | Nguồn & phương pháp | Dùng ở đâu / giới hạn |
|---|---|---|
| 10 icon trang bị | Một tấm PNG alpha gốc mới, tạo thực bằng công cụ ChatGPT ImageGen, thứ tự 5×2. [Prompt nguyên văn](source/gear-prompt.txt). Cắt theo khe trong, giữ đủ nút, dây, khóa và cả đôi bọc, xuất WebP lossless 128×128. Không dựng bằng emoji/SVG. | 10 ID trùng `campaign/economy.js`; đường dẫn tương đối `gear/<id>.webp`, cỡ hiển thị 32–48px, giữ nhãn chữ. |
| 6 chân dung | Vàng: đúng ô trên-trái `p0a5-03/dogs.png` được sân nhà dùng cho chó con; Mực/Milo/Bắp/Lạp Xưởng/Bánh Bao: đúng ảnh v003 công khai có sẵn. Mỗi chân dung có crop, mã SHA-256 và tên chỉ dẫn nguồn trong manifest. Không đưa chó lớn vào ô của Vàng, không đổi mặt Na hoặc Milo. | `portraits/<id>.webp` cho hồ sơ. Đây không phải 6 bộ frame chuyển động mới. |
| Milo, đứng thở & đánh dấu | Chỉ lấy **hai atlas đã công bố** ở [commit 9c5671c](https://github.com/rua-den/over-dogs/tree/9c5671c51994b79ee4f465a27f39a81467d01612/assets/milo/v002), không dùng ảnh chó cá nhân. Lưu local cả source PNG để tái xuất offline; [ORA chỉnh sửa theo layer ở commit nguồn](https://github.com/rua-den/over-dogs/tree/9c5671c51994b79ee4f465a27f39a81467d01612/art/source/milo/v002). Giữ từng pose gốc, chỉ đăng ký lại frame nguyên bằng dịch x nguyên pixel. | Hai clip kiểm tương tác; 2×4 và 4×4 pose. Đứng không phải đi; đánh dấu không phải chạy hoặc đòn trong trận. Không thay atlas Na/Milo đang chạy trong sân. |
| Vòng cổ mặc thử | Lấy riêng khóa, dải trước và mặt treo của icon vòng đỏ, ghép trên hai chân dung công khai. Manifest có kích thước, góc, tọa độ neo chính xác theo ảnh vuông 128 px; chủ ý nằm trên thân. Có nút đeo/tháo đối chiếu bên cạnh. | Chỉ hai dáng **đứng tĩnh** Milo và Mực, chưa gắn lên atlas chạy/cắn; chưa thử toàn bộ bốn slot trên mọi giống. |

**Giao tiếp với runtime:** `manifest.json` cung cấp `gear[], roster[], clips{}, staticTryOn{}`. Trường `file` tương đối với thư mục này. `manifest.js` xuất đúng cùng dữ liệu để gallery mở được bằng file:// lẫn HTTP. Không tải ảnh nguồn 2,9 MB khi mở game: UI chỉ tham chiếu ảnh xuất WebP; gallery cố ý không preload mọi atlas.

### Đo thực tế, không suy từ pivot

Clip Mark có bốn hướng xuống/trái/phải/lên; mỗi hướng bốn pose vẽ riêng: đứng trụ, dồn trọng lượng, nhấc chân sau, hạ chân (130/150/310/190 ms). Event hình tại index 2, không phải event gameplay. Clip đứng thở có hai pose, 420/420 ms. Gốc mặt đất chung [128,238] nhưng **chân trụ được nhận diện từ cụm lông sáng của cùng bàn chân** ở dải gần đất y=213–237. Hướng trước theo cả hai chân trước, hai hướng bên theo chân trước gần camera; hướng sau theo chân sau bên trái, bỏ hẳn chân chủ động nhấc. Ghi tâm x/y cho từng pose, biên độ tại nguồn 256 px và quy đổi chính xác sang ô 32/48 px. Tọa độ là tâm mảng lông cùng bàn chân, không phải đo xương dưới da. Dịch nguyên khung ở hai hướng bên để sửa trượt; không tạo chuyển động giả từ việc lật, rung hoặc copy một pose.

**Kiểm:** 16/16 pose đánh dấu khác nhau; biên độ lớn nhất sau sửa ≤2,02 px nguồn (≤0,253 px ở 32; ≤0,379 px ở 48). Trượt nhân tạo ±8px bị phát hiện ở 4/4 hướng. Trình duyệt thử riêng 8 tổ hợp clip/hướng, mỗi lần bấm tiến/lùi đúng một index và wrap; bước tay **không phát event thời gian**. Với đồng hồ phát, ở 1 ms trước/sau mọi đường biên đúng frame, sự kiện đúng index; chạy thật bằng requestAnimationFrame có phát sự kiện. Giới hạn: nhịp thuộc prototype, số lượng pose không phải minh chứng tất cả chuyển động đàn cún; chưa thử điện thoại thật, chưa đo FPS GPU, chưa duyệt đẹp/xấu. Không tự đánh P0B/P0G PASS.

**Tái xuất / kiểm lại** (Python 3, Pillow, NumPy, SciPy; QA thêm Playwright và Chromium):
```sh
python -B build.py
CHROMIUM=/path/to/chromium python -B check.py --screenshots
```
Khi mở `review.html`, mỗi nhấn tiến đúng một khung, kể cả sau khi dừng ở clip có thời lượng khác nhau. Tab / phím mũi tên hoặc nút chạm để chọn; không chạy tự động khi mở. Xem cả nền sáng và tối, kích thước thật 32/48 và bản phóng.
