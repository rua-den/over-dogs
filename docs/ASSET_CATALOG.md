# OverDogs • Sổ asset

P0A.5 có các ảnh tham chiếu riêng. Chưa có sprite sản xuất. Xem [quy trình](ASSET_PIPELINE.md) và [nhật ký quyết định](ART_BIBLE.md).

Mỗi phiên bản một dòng. Dùng ID ổn định dạng `od-<nhóm>-<tên>`, phiên bản `v001` tăng dần. Giữ lịch sử khi sửa. Dẫn tới tệp hoặc thư mục có thật, không đưa URL riêng tư, khóa truy cập hoặc nguồn chưa được phép công bố vào đây.

| ID | Phiên bản | Mốc | Trạng thái | Nguồn và quyền dùng | Tệp và cỡ thật | Mẫu phụ thuộc | Duyệt | QA |
|---|---|---|---|---|---|---|---|---|
| od-concept-journey | v001 | P0A.5 | Nháp | ImageGen từ mô tả, chưa đăng ảnh | Bảng sáu màn, khung cuối bị cắt | Không có tệp ảnh đầu vào | Chưa duyệt | Chưa kiểm |
| od-concept-yard | v001 | P0A.5 | Tham chiếu | ImageGen dựa trên bảng sáu màn, chưa đăng ảnh | Sân một chó, ảnh phẳng dọc | od-concept-journey v001 | Phản hồi tích cực về hướng hình | Chưa kiểm sprite |
| od-concept-yard | v002 | P0A.5-02 | Goal v1 | ImageGen, ảnh riêng | Sân sáu chó, Na có vòng chọn | od-concept-yard v001 và bảng chín giống | Chọn bố cục, giảm cỡ chó 15% | Chưa duyệt sprite |
| od-yard-clean | v001 | P0A.5-02 | Nháp | ImageGen | yard.png, nền dọc không HUD | od-concept-yard v002 | Thử nghiệm | Chờ kiểm tra trên máy |
| od-dog-run | v001 | P0A.5-02 | Nháp | ImageGen | pack.png, 1024×1536, 6 giống × 4 tư thế, lật ngang | Bảng chín giống | Thử nghiệm | 24 khung, chưa kiểm chứng bốn hướng |

| od-dog-milo | v002 | P0A.5/P0-F11 | Chờ duyệt mỹ thuật | 5 tấm ImageGen, ảnh tham chiếu riêng không đăng | [5 atlas, 72 khung và 5 nguồn OpenRaster](qa/milo-v002/README.md) | Milo P0A.5-03, không phải Na | Chưa duyệt sản xuất | Tái xuất, alpha, đăng ký chân và Chromium PASS; máy thật chưa kiểm |

## Hồ sơ chi tiết khi cần

- Mục đích, nơi hiển thị, mốc và biến thể. Nếu là chó, ghi giống, tuổi, dáng, hướng và biểu cảm.
- Tệp gốc, cách tạo, công cụ, tham chiếu và tình trạng quyền sử dụng. Với hình tạo bằng AI, ghi mô tả có thể dùng lại và phần đã chỉnh bằng tay.
- Kích thước nguồn, kích thước hiển thị, palette, lớp, điểm neo, thứ tự vẽ và thời gian từng khung nếu có.
- ID phụ thuộc kèm phiên bản, quyết định duyệt, ảnh thử ở cỡ thật, kết quả QA, điều chưa kiểm chứng và cách xuất lại.
