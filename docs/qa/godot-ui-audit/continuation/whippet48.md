# Whippet v1 · kiểm độc lập ở đúng 48px (chưa đưa vào game)

**Đạt cho hướng / HOLD cho chuyển động mượt.** Linux Godot 4.8, Mesa OpenGL llvmpipe, viewport native 648×452 không stretch, lọc nearest. Mỗi ô 128×128 từ atlas nguồn được vẽ vào đúng **48×48 pixel**. Source manifest SHA256 `c5303477e086756b757e8e1eb4c737374b58fd23f3dfe8f6e2c2745268f3d12e`; 8 hướng × 12 pose ở hàng có mã A–H khác thứ tự compass. Có nền tối #273c38 và nền sân native san-nha.png thật. Không lấy hình HTML hay phóng screenshot 48 lên để chấm, không chèn code vào game, không dùng sprite proxy.

**Quan sát:** SE/SW hướng mõm đúng và thuận nhìn hơn khi thấy mặt, chân trước hạ. NE/NW thiên nhìn từ sau, hông cao, đuôi kéo ra; không thấy đảo nhầm hai bên. Thân mảnh vẫn đúng Whippet. Ở nền sân vốn nhiều chi tiết, đặc biệt mép cổng, tai/mõm và cẳng chân trước dễ hòa nền. Nhìn N so với S chỉ có dải thân khoảng 10–12 và 12–14 px; khác nhau nhờ mặt/ngực/tai chứ không nhờ khối cơ thể lớn. Hướng E không có cú giật cuối chu kỳ tương đương W. Chưa đạt để nhân rộng thẳng vào game.

|Hướng|Footprint nhìn thấy (px; các khoảng độc lập)|F12→1 / median bước kế: khác silhouette (% diện tích union)|
|---|---|---:|
|N|10–12 × 29–33|26.7 / 24.1|
|NE|29–38 × 24–29|59.6 / 38.3|
|E|34–37 × 18–20|28.8 / 34.0|
|SE|28–38 × 25–28|56.4 / 39.4|
|S|12–14 × 27–33|17.2 / 18.4|
|SW|32–38 × 23–27|51.3 / 35.4|
|W|36–38 × 16–20|68.7 / 41.3|
|NW|28–35 × 29–33|52.2 / 38.3|

Ở đây cột cuối lấy mask 48px từ framebuffer **cùng draw call với/không có sprite**: tỉ lệ số pixel đổi trong XOR / pixel hợp của hai silhouette. Không phải số đo chân trụ thế giới, không phải FPS, không dùng nó một mình để chấm mỹ thuật. **Sửa có mục tiêu:** W frame 11/12→1, sau đó NE và SE. Tạo rõ hơn vệt ngực/viền chân trắng ở góc nhỏ, giữ nguyên dáng thon và nguồn E. Cần xem lại cùng native setup trước khi khẳng định hết giật; chưa thử đồ mặc/va chạm/dưới camera xuất bản. Đây là phản biện độc lập cho artist, không phải duyệt thay gia đình.

[Script render độc lập](whippet48.gd) / [log thật](whippet48.log). Dựng project Godot trống fixed 648×452 no-stretch, không đăng ký bất kỳ cún nào. Truyền đường dẫn `whippet/`, thư mục PNG riêng và ảnh nền sân cho script sau `--`. Mã hàng A SE, B N, C SW, D NE, E W, F S, G E, H NW. SHA256 ảnh 8×12 thật: nền tối `5c6ae3900023a1bc34fdff31e1ec14ece56840f4c428010b53dfcfd0225943c6`, nền sân `5ee68da6c7c6705f7439df75f644fc607393d77a3ec6ac0f9eae7691e07b1d88`. Mười hai ảnh isolate kèm hai ảnh bg trống. Nguồn đặt nhịp 376ms, phép thử tốc độ/timed loop thuộc lane art; kiểm này là **pixel ở từng index/heading**.


## R2 · chỉ so W11/W12 được vẽ lại

Dùng cùng renderer 48px, viewport và nền; 7 hướng ngoài W nguyên byte. Đối chiếu W10→11, W11→12, W12→1 trên ảnh native (XOR/union như trên): R1 **30.9 / 26.7 / 68.7%**, R2 **38.5 / 50.0 / 27.1%**, trung vị vẫn **41.3%**. Trên cả nền tối và sân, W12 vươn chân nối W1 thay vì nhảy từ chân thu sang chân duỗi; W11→12 vẫn chuyển khá nhanh. Ưu tiên **R2 riêng cho vòng W**; không duyệt cả pack, không kết luận chân trụ, NE/SE chưa đổi. Tiếp tục HOLD runtime/các layer đồ mặc. Log và 16 PNG riêng: `OverDogs-Whippet-W-R2-private.zip`, 1,762,713 byte, SHA256 `341eb78f5c243d950e8ac8affc3442ff06980018160819abef1a72a51c81e6eb`.
