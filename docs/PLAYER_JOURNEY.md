# P0A.5 • Từ lúc mở game đến khi trở về sân

**Trạng thái — Có [prototype HTML chơi được](../prototypes/p0a5-04/index.html) và [bằng chứng QA](../prototypes/p0a5-04/tests/CLASSIC_MVP.md).** Còn mở: điện thoại thật, cảm nhận một tay và duyệt mỹ thuật/chuyển động trước khi chốt P0A.5. [Kế hoạch v0.6](PLAN.md) · [Art Bible](ART_BIBLE.md) · [UI/UX](UI_UX_GUIDE.md) · [Quy trình asset](ASSET_PIPELINE.md)

Mở đầu bằng một bản bấm thử dọc trên điện thoại. Dùng cùng sân nhà cho cả lần đầu, lần trở lại và lúc đàn lớn. Dùng dữ liệu giả, các trạng thái trận và phần thưởng được dựng sẵn. Để người thử chuyển giữa các kịch bản và đặt lại dữ liệu. F12 sau này kiểm tra đủ sáu cụm màn hình với UI đã duyệt.

## 1. Lần đầu mở game

| Bước | Người chơi thấy gì | Thao tác và kết quả |
|---|---|---|
| Khởi động | Logo OverDogs, cảnh xóm nhỏ, tiến độ tải khi cần | Kiểm tra bản lưu. Tải xong tự đi tiếp. Lỗi đọc có nút thử lại, không tự ghi đè bản lưu |
| Gặp Vàng | Chó con trước cổng, tên gợi ý và nút Đón về | Giữ hoặc sửa tên. Sau khi xác nhận, lần mở kế tiếp không nhận trùng |
| Vào sân | Một bát trống, Vàng, một phần cơm ban đầu, gợi ý Cho ăn | Cho ăn trừ một phần, tăng độ no và mở gợi ý đi Bản đồ |
| Bản đồ xóm | Sân phơi, mục tiêu đẩy lùi 5 quái phá sân, phần thưởng dự kiến | Xem thưởng rồi Xuất phát. Có thể quay về sân |
| Xếp đội | Vàng cùng bốn cún mượn đối đầu năm quái phá sân | Chọn chó, chạm ô trống để chuyển hoặc đồng đội để đổi chỗ. Lưu đội hình rồi bấm Bắt đầu |
| Trận hướng dẫn | ATB 5v5, HP, nhật ký, Full Auto | Không cần bấm. Tùy chọn ×1, ×2, ×4 hoặc tạm dừng. Cún đẩy lùi hết quái thì thắng; cả năm cún rời sân thì thua |
| Kết quả | Thắng nhận ba phần cơm. Thua có gợi ý và nút Thử lại hoặc Về sân | Chỉ cộng khi nhận. Với kho 0, chạm Nhận một lần lên 3, chạm lại vẫn là 3. Thua bài hướng dẫn không làm kẹt người chơi ở kho rỗng |
| Về nhà | Sân giữ nguyên tên chó và số cơm. Chỉ dẫn tiếp theo là chăm chó hoặc đi bản đồ | Chọn chó để mở hồ sơ, mở túi, nhiệm vụ hay quay lại bản đồ |

Đây là số liệu thử luồng. Sửa hai vấn đề của concept khi dựng bản bấm được: nút Cho ăn cần có khẩu phần ban đầu và phần thưởng chưa nhận phải tách khỏi số đang có.

## 2. Người chơi quay lại

- Có bản lưu hợp lệ thì thử mở thẳng sân nhà. Đây là phương án cho câu 54. Khi không có thu nhập, bỏ qua bảng thưởng. Nếu đang dở hướng dẫn, tiếp tục từ bước đã lưu.
- Nếu có phát sinh, hiện một thẻ gọn về sản lượng, thức ăn đã dùng và thay đổi lãnh thổ. Có thể thu gọn để xem đàn. Phân biệt khoản tự hạch toán với thưởng còn chờ nhận. Mở lại, đóng thẻ và bấm hai lần đều không nhân đôi tài nguyên.
- Thanh dưới giữ Nhà, Túi, Nhiệm vụ, Bản đồ. Từ sân vào Đàn chó để lọc, chọn cá thể, mở hồ sơ, huấn luyện và trang bị. Từ bản đồ mở chi tiết đất, đội hình rồi xuất trận. Cài đặt ở góc trên. Nút quay lại giữ lựa chọn và vị trí cuộn.

- **Chạy 4 hướng** mở đường chạy thử Na và Milo trên chính sân Goal v1. Nút hướng hoặc phím mũi tên đổi hướng; có tốc độ một nửa, tạm dừng và xem từng khung bằng album riêng. Chạm khoảng trống sân để ném bóng cho tối đa ba cún chuyển động gần nhất, không đổi chó đã chọn hay sổ đàn. Nếu máy bật giảm chuyển động, chỉ xem dáng đứng.
- **Cài đặt → Thư viện 16 cún** là thư viện hình tham chiếu và sprite đang có, không phải danh sách cún đã kiếm được trong campaign. Nút Về sân trở lại đúng lượt chơi; mẫu 1/5/10 không đổi lượt lưu chính.
- **Cài đặt → So sánh bàn cờ** là [bài thử P0B F03–04](P0B_GRID_COMPARE.md) opt-in, không đổi đội đã lưu và không đóng mốc P0A.5. Phần cầm máy thực tế vẫn chưa kiểm.


## 3. Sân nhà khi đàn lớn

Hình 2 gợi ý chất liệu, ánh sáng và cảm giác trở về nhà. Bố cục dùng cho một chó cần được dựng lại để chừa sân. Giữ mái ngói, xe và cây ở rìa. Tách nền sạch, đạo cụ, lớp che phía trước, bóng, từng chó, phản hồi chọn và HUD. Không gắn sẵn chó, bát dùng được, chữ hoặc nút vào nền.

| Kịch bản | Cách bố trí thử | Thao tác để đánh giá |
|---|---|---|
| 1 cún | Khung gần, một bát, lời nhắc ngắn | Tìm Vàng và cho ăn |
| 5 cún | Mở rộng phần sân thấy được, chia điểm đứng, nghỉ và ăn. Giữ nguyên cỡ nút | Chọn đúng con đói giữa đàn, cho ăn riêng rồi theo nhóm |
| 10 cún | Thử tải với nhiều dáng và hai con chen cạnh bát. Chỉ hiện chỉ số chi tiết của con đang chọn | Chọn cả hai bằng danh sách hoặc chân dung khi bị che. Kiểm tra thẻ thưởng không chặn lệnh |
| Kho 50 hoặc 200 cá thể | Chỉ dựng nhóm đang hiện, hiển thị số đang ở sân và tổng sở hữu. Dùng lọc, tìm và đổi nhóm | Tìm một cá thể ngoài sân, đưa vào sân và đổi lại. Kiểm tra đội ra trận vẫn giữ nguyên |

Số chó hiển thị, số sở hữu và năm vị trí chiến đấu là ba khái niệm riêng. Mười là ca thử tải, chưa phải giới hạn sân. Nếu khó chọn, ưu tiên chia khu và chuyển nhóm thay vì thu nhỏ chó liên tục. Chỉ hiển thị một bảng chỉ số chi tiết, dùng dấu hiệu ngắn cho nhu cầu khẩn cấp. Thử nhãn hành động theo ngữ cảnh và ghi số chó trước khi cho ăn hàng loạt.

## 4. Thử khả năng làm sprite trước khi chốt mỹ thuật

1. Chuẩn bị một nền sân sạch, một chó cỏ vàng có nguồn chỉnh sửa được, một vòng cổ tách lớp và bóng riêng. Ghi rõ bước nào do AI tạo và bước nào vẽ lại thủ công. Thử một dáng ở khung 32 và 48 px, đặt ở đúng cỡ nhìn trong sân và ô chiến đấu. Chọn một cỡ cho bước chuyển động.
2. Thử đứng 2 khung và bước đi 4 khung theo bốn hướng. Kiểm tra từng hướng, chỉ lật khi các dấu nhận dạng và hướng sáng vẫn đúng. Ghi điểm chân, neo cổ, thời lượng, vùng cắt và thứ tự lớp. So đầu, tai, đuôi và màu lông qua vòng lặp.
3. Xuất nền trong suốt và bảng khung. Mở lại nguồn, xuất lần hai, ghép trên nền sáng và tối. Tháo vòng cổ, thay màu rồi gắn lại mà không phải vẽ lại thân. Xem ở tốc độ thường và từng khung. Loại khung có viền nền, trượt chân trụ, nhảy neo hoặc biến dạng.
4. Dùng lại mẫu để thử 1/5/10 cá thể ở các nhịp khác nhau. Xếp lớp theo chân, kiểm tra che khuất và vùng chọn. Trên điện thoại thật ghi thiết bị, kích thước, thời gian khung hình, số lần bấm nhầm và chỗ phải đổi tay. So với sân một chó. Ghi riêng giới hạn của HTML, đo lại ở Godot P1.
5. Bàn giao tệp nguồn, PNG, bảng khung và neo, ảnh ba mật độ, bản xem chuyển động, thời gian sửa tay, số khung phải làm lại và kết quả [QA](../.agents/skills/od-asset-qa/SKILL.md). Một mẫu lặp lại chỉ chứng minh khả năng ghép cảnh, chưa chứng minh chi phí cho mọi giống. P0C thử thêm dáng khác, P0G kiểm tra sản xuất hoàn chỉnh.

**Nếu không đạt** — Giảm chi tiết lông, giữ mảng màu và dấu hiệu nhận dạng, dành độ chi tiết cao cho chân dung. Nếu ảnh sinh ra không giữ dáng giữa các khung, vẽ lại mẫu gốc và khung chính trên lưới pixel, tái dùng lớp phụ kiện. Nếu chi phí vẫn cao, trình phương án đơn giản hơn kèm so sánh trước khi nhân rộng.

**Điều kiện chuyển bước** — Có thể đi trọn hai luồng bằng dữ liệu giả, nhìn và chọn đúng chó ở ba mật độ, xuất lại và xem được một vòng chuyển động giữ dáng. Ghi từng phần Đạt, Cần sửa hoặc Chưa kiểm. Còn thiếu thử nghiệm thì ghi rõ thay vì suy ra từ ảnh tĩnh.
