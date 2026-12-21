# OverDogs • Sổ asset

P0A.5 có hai ảnh tham chiếu riêng. Chưa có sprite sản xuất. Xem [quy trình](ASSET_PIPELINE.md) và [nhật ký quyết định](ART_BIBLE.md).

Mỗi phiên bản một dòng. Dùng ID ổn định dạng `od-<nhóm>-<tên>`, phiên bản `v001` tăng dần. Giữ lịch sử khi sửa. Dẫn tới tệp hoặc thư mục có thật, không đưa URL riêng tư, khóa truy cập hoặc nguồn chưa được phép công bố vào đây.

| ID | Phiên bản | Mốc | Trạng thái | Nguồn và quyền dùng | Tệp và cỡ thật | Mẫu phụ thuộc | Duyệt | QA |
|---|---|---|---|---|---|---|---|---|
| od-concept-journey | v001 | P0A.5 | Nháp | ImageGen từ mô tả, chưa đăng ảnh | Bảng sáu màn, khung cuối bị cắt | Không có tệp ảnh đầu vào | Chưa duyệt | Chưa kiểm |
| od-concept-yard | v001 | P0A.5 | Tham chiếu | ImageGen dựa trên bảng sáu màn, chưa đăng ảnh | Sân một chó, ảnh phẳng dọc | od-concept-journey v001 | Phản hồi tích cực về hướng hình | Chưa kiểm sprite |

## Hồ sơ chi tiết khi cần

- Mục đích, nơi hiển thị, mốc và biến thể. Nếu là chó, ghi giống, tuổi, dáng, hướng và biểu cảm.
- Tệp gốc, cách tạo, công cụ, tham chiếu và tình trạng quyền sử dụng. Với hình tạo bằng AI, ghi mô tả có thể dùng lại và phần đã chỉnh bằng tay.
- Kích thước nguồn, kích thước hiển thị, palette, lớp, điểm neo, thứ tự vẽ và thời gian từng khung nếu có.
- ID phụ thuộc kèm phiên bản, quyết định duyệt, ảnh thử ở cỡ thật, kết quả QA, điều chưa kiểm chứng và cách xuất lại.
