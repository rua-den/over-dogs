# OverDogs · MVP xóm nhỏ
Bản HTML/CSS/JS riêng, đối chiếu kế hoạch v0.6 P3/P4, dựng từ mã trình bày công khai 4c5e54f nhưng không chứa bình chọn, API, D1, tài khoản hay mã bản lưu của bản khách. MVP localStorage: `overdogs.mvp.lab.economy.v001`, riêng âm thanh và vị trí đội. Mở `dist/index.html` trên trình duyệt (hoặc dùng bản Sites riêng do root đăng).

## Luồng chơi
Đón Vàng một mình, cho phần cơm đầu. Trận mở màn mượn bốn cún và miễn phí. Thắng nhận ba phần cơm, sau đó đón bốn bạn miễn phí để có đội năm. Qua Ngõ tre để tuyển Đậu (10 xu), chuyển đeo vòng cổ thật sự đổi chỉ số, tới sân phơi và hai vùng sau. Có tổng cộng năm trận chiến dịch ở ba vùng gồm một boss, không tính phần hướng dẫn. Giữ sân phơi thắng bằng giữ tối thiểu hai cọc trong 20 giây cộng dồn hoặc hơn đối thủ khi hết giờ 90 giây. Boss báo đòn rồi cắn lan; tách cún ở hàng đầu. Kết quả thắng chỉ trả khi nhấn nhận; hòa hoàn phí; thua/retreat không trừ thêm. Khi hết cơm, Túi có cơm cứu trợ. Vào Đàn chó → hồ sơ để cho ăn, huấn luyện và mặc trang bị.

## Gợi ý khi muốn qua đủ 5 màn
Engage trận mở đầu; đón Mực, Mây, Bắp, Bơ theo thứ tự. Dùng mặc định cho năm trận. Sau Ngõ tre, mặc vòng cổ đỏ cho Vàng và có thể đón Đậu làm dự bị. Sau Giữ sân phơi mặc khăn vải cho Bắp, tập mỗi cún một lần. Sau Bờ mương mặc bọc chân mềm cho Mây, tập mỗi cún thêm một lần. Sau Bến nước mặc khăn canh sân cho Vàng, cho mỗi cún ăn và tập thêm một lần rồi đánh boss. Không chi tài nguyên ngoài game.

## Thời gian và giới hạn
Nguồn đất mở khi nhận thưởng Ngõ tre; sản lượng thật 1 phần cơm/5 phút, đội và cún giữ đất ăn theo mốc 30 phút; trần 6 giờ khi offline, phát hiện lùi đồng hồ. Xem riêng cơm chờ nhận và tiêu hao. Mất mạng không gây chết đói, tải lại không trả thưởng trùng. Trận đang dở bị bỏ khi đóng/tải lại, không phát sinh trả thưởng hoặc hoàn phí.

Các số là tạm; chưa xác minh trên điện thoại thật và chưa đo trọn một phiên chơi người thật 15–25 phút hoặc tỷ lệ 70:30. Đồ có 10 mẫu chỉ số; chưa có lớp art giáp đúng từng dáng. Các vùng mới và boss mượn nền/sprite có sẵn. Không có PvP, quảng cáo hay nút bình chọn.

## QA
`node --test *.test.cjs`: 17 checks, gồm bộ economy 14 và app+combat 3. Đi thật bằng lựa chọn UI mô phỏng + engine thực, thắng cả năm trận và nhận phần thưởng một lần; combat trong harness lần lượt 25.8, 53.4, 33.3, 28.8, 26.4 giây mô phỏng (tổng 167.7 giây). Không coi đó là thời lượng người chơi. `qa-battle.json` bao gồm kết quả ×1/×2/×4, lưới, boss, mô phỏng đội hình, hòa/thua.
