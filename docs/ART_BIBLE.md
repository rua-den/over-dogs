# OverDogs • Art Bible

**P0A.5 · Bản 0.3** · Goal v1 đã chọn cho sân nhà. [Kế hoạch v0.6](PLAN.md) · [Quy trình](ASSET_PIPELINE.md) · [Sổ asset](ASSET_CATALOG.md)

## Định hướng

**ATB · Full Auto mặc định** — Chọn vị trí, bấm Bắt đầu rồi xem trận tự chạy ở ×1, ×2 hoặc ×4.

- Pixel art 2D hoạt hình, độ chi tiết vừa phải. Nhận ra giống chó qua dáng, tai, mõm, đuôi và lông ngay khi không có tên. Nhân vật chính là đàn chó. Chủ không hiện trên sân.
- Sân nhà và chiến trường đều nhìn từ trên xuống. Khung dọc 9:16, thao tác một tay. Năm đồng đội phải đọc được giữa trận 5v5.
- Mở đầu ở nông thôn Việt Nam. Giữ nét hài và tình cảm trong hành động. Thể hiện áp lực sinh tồn bằng môi trường và tài nguyên. Thương tích nhẹ, choáng và bỏ chạy.
- UI tươi, gọn, nút lớn. Từ tre gỗ tới công nghệ vũ trụ, duy trì vị trí, hình hiệu và ý nghĩa của lệnh.
- Trang bị tiến từ đồ đời thường tới giáp toàn thân. Kiểm tra nhận diện chó ở cả hai trạng thái.

## Sân nhà • Goal v1

Mốc hình ảnh là sân sáu cún có Na, góc rộng, sân gạch dưới nắng, mái ngói và cây chuối ở rìa trên, chỉ giữ hai dải HUD nhỏ. Thu nhỏ chiều dài và chiều cao của từng cún còn 85% tỷ lệ tham chiếu. Giữ vùng chạm dễ chọn. Chỉ hiện thông tin nhanh khi chọn cún.

Bản P0A.5-02 thử 5–10 cún tự chơi, 6 cún mặc định. Chuồng có 5 cột × 20 hàng cuộn dọc. Chạm icon để xem thông tin và đổi cún ra vào sân. 100 ô là bố cục thử nghiệm, không giới hạn tổng số chó sở hữu. Đội hình ATB độc lập với danh sách ngoài sân.

## Tham chiếu cũ và giới hạn

Hướng hình 2 được phản hồi tích cực về tổng thể. Giữ màu nắng ấm, sân gạch Việt Nam, bảng xanh đậm và nút vàng làm điểm xuất phát. Không khóa tỷ lệ chó, phối cảnh, mật độ pixel hay chi tiết nền theo ảnh một cún. Giữ vùng chơi thoáng và kiểm tra nhiều cún theo [P0A.5](PLAYER_JOURNEY.md).

Ảnh toàn cảnh do ImageGen tạo từ mô tả. Ảnh sân nhà dùng ảnh toàn cảnh làm tham chiếu cho màn thứ ba. Không có bộ sprite, tileset, atlas hay nguồn phân lớp làm đầu vào. Đây là ảnh phẳng, không dùng trực tiếp như tệp nguồn. Cảnh minh họa có thể chi tiết hơn sprite trong sân và trận đấu.

## Bảng thử P0B

Một bảng cho mỗi hướng sân quê, hài hước và chiến thuật. Giữ cùng bố cục và nội dung. Đặt cạnh nhau chó cỏ, Husky, Corgi, một bộ đồ mặc thử, nhà, cây, năm icon (cơm, nước, xương, sủa, đánh dấu), ba nút (xuất trận, trở về, hủy), thanh HP và hộp xác nhận. Dùng chó cỏ làm mốc so sánh. Hai giống còn lại chỉ cần dáng mẫu. Ghép thêm cảnh sân phơi theo F01C trong kế hoạch.

## Thông số cần thử và cách quyết định

Mọi giá trị trong bảng là phương án. Khi chốt, ghi ID mẫu, phiên bản và phạm vi áp dụng vào nhật ký bên dưới.

| Hạng mục | Thử nghiệm | Dấu hiệu cần sửa |
|---|---|---|
| Bảng màu | So màu nền, đồng minh, địch, chọn, cảnh báo trên sân gạch và nền tối. Ghi mã màu sau duyệt | Phe hoặc trạng thái chỉ phân biệt được bằng màu |
| Mật độ pixel | Thử khung 24, 32, 48, 64 px trên một dáng. So cùng kích thước hiển thị với lọc điểm gần nhất | Nhòe, nét không đều hoặc mất chi tiết ở cỡ ô |
| Tỷ lệ | Đặt chó nhỏ, vừa, lớn cạnh nhau, cùng điểm tiếp đất. So chó con và trưởng thành | Nhầm tuổi với kích thước giống, chó nhỏ khó chọn |
| Góc vẽ | Tách phép chiếu bàn và góc sprite. So thẳng từ trên với nghiêng 3/4 | Không đọc được hướng đầu hoặc chân vượt ô |
| Viền | So viền tối 1 px nguồn với viền theo màu cục bộ | Viền nhân vật lẫn với vòng chọn |
| Ánh sáng và bóng | Thử nguồn sáng trên trái, bóng tiếp đất riêng dưới chân | Đổi hướng làm đảo sáng hoặc bóng trông như vùng kỹ năng |
| Cử động | Thử đứng, chạy, cắn và đánh dấu. Ghi số khung, thời gian từng khung, thời điểm tiếp xúc | Trượt chân, giật vòng lặp, mất hướng |
| Đồ mặc | Neo đầu, cổ, lưng, chân theo dáng, hướng và khung hình. Thử lớp trước và sau thân | Giáp xuyên tai, che mặt hoặc trôi khỏi chân |
| Chữ và UI | Dùng nhãn tiếng Việt thật, kiểm tra theo [UI Gallery](UI_UX_GUIDE.md) | Cắt dấu, nhãn dài làm lệch nút hoặc che mục tiêu |
| Icon và phẩm chất | Thử cùng hình bao ở 16, 24 và 32 px, phối khung và ký hiệu cấp | Phải đọc tên mới hiểu hành động, nhầm cấp với màu phe |
| Xuất tệp | Thử PNG trong suốt, atlas kèm tọa độ, điểm neo, thời lượng. Giữ nguồn sửa được | Quầng nền, lệch gốc, không thể xuất lại |

## Nhật ký quyết định

Dùng một dòng cho mỗi phiên bản đã được xem. Ghi lại cả các điểm bị loại để tránh lặp lại. Tham chiếu bằng ID trong sổ asset.

| Ngày | Mốc | Mẫu và phiên bản | Quyết định của chủ dự án | Phạm vi | Cần thử lại |
|---|---|---|---|---|---|
| 21/12/2026 | P0A.5-02 | od-concept-yard v002 | Chọn Goal v1, giảm cỡ cún 15% | Bố cục sân và HUD | Độ rõ, chuyển động, vùng chạm khi có 10 cún trên máy thật |
