# Kho đồ và hồ sơ cún: căn cứ thiết kế patch004

Người chơi mở **Kho** cần trả lời ngay: *có mấy món, bao nhiêu món đang mặc, món này của con nào?* Mở **Hồ sơ Milo** thì câu hỏi khác: *riêng Milo đang mặc gì?* Dùng cùng dữ liệu nhưng không lặp các nút quản lý.

## Đối chiếu với game và bản HTML

| Nguồn | Hành vi có căn cứ | Áp dụng cho OverDogs |
|---|---|---|
| HoYoverse, [Genshin Impact 1.1, phần tối ưu hiển thị trang bị](https://genshin.hoyoverse.com/m/en/news/detail/6638) | Nhà phát triển ghi nhận hiển thị chân dung nhân vật đang dùng ngay trên món trang bị. | Gắn huy hiệu chân dung cún trên **đúng bản đang mặc**. Bản dự phòng cùng loại không có huy hiệu. Có tên đầy đủ ở chi tiết để không cần đoán qua chân dung nhỏ. |
| Com2uS, [Summoners War: Chronicles, Equipping Equipment](https://community.summonerswar.com/chronicles/en-us/board/31/15584) | Hướng dẫn chính thức mô tả Auto Equip trong thẻ trang bị của túi; hệ thống so sánh món đang mặc với món trong túi. | Giữ một nơi sửa đồ: chọn món, so sánh và Mặc nhanh trong Kho. Hồ sơ cún chỉ xem; quay về sân để mở Kho; không mở thêm một bộ nút quản lý nữa. |
| [HTML game-map, D2/D4](https://github.com/rua-den/over-dogs/blob/fd2fa2b0be519ff366d9d617c5b5e2e2fab4331e/prototypes/game-map/screens.js#L152-L170) | D2 đặt bốn ô quanh chân dung, hai bên, cho thấy ba món và một ô trống bên cạnh chỉ số và đường vào chiêu; D4 dành cho kỹ năng. | Đưa đủ cả bốn ô thật về hồ sơ, kể cả ô trống. Không bỏ stats/chiêu để nhường chỗ cho quản lý trang bị. |
| [HTML game-map, D5/D6](https://github.com/rua-den/over-dogs/blob/fd2fa2b0be519ff366d9d617c5b5e2e2fab4331e/prototypes/game-map/screens.js#L173-L183) | D5 có so sánh đang mặc/thay bằng, khung phẩm chất và lưới minh hoạ bốn cột; D6 nêu nâng **ô**, đổi món không mất cấp ô. | Giữ tranh món, khung, so sánh và cách tính cấp; 5 cột × 20 hàng là quyết định mới của Huy, không phải con số rút ra từ game khác hay bản HTML. |

Đây là nghiên cứu nguồn thiết kế, không phải playtest phiên bản hiện tại của hai game tham chiếu. Không sử dụng hình ảnh, nội dung hoặc mã của game khác.

## Quy tắc triển khai

- **Năm ô mỗi hàng; tối thiểu 20 hàng cuộn dọc.** 100 là số vị trí để trình bày ban đầu, không phải giới hạn chứa đồ. Khi có món 101, mở trang kế tiếp (mỗi trang 20 hàng), với nút chuyển ở cả đầu lẫn cuối lưới; không cắt danh sách, bán, gom mất bản sao hay hiện cảnh báo “kho đầy”.
- **Đếm bản thật, không đếm số mẫu hay số ô trống.** Patch003 [đọc kho rảnh từ bag và đọc trang bị riêng từ dog.gear](https://github.com/rua-den/over-dogs/blob/fd2fa2b0be519ff366d9d617c5b5e2e2fab4331e/game/ui/screens/bag.gd#L242-L261). Tổng sở hữu = số bản rảnh + số ô đang mặc của toàn đàn. Ví dụ có ba vòng cổ cùng bậc, Mực và Milo mỗi con đeo một: **3 món · Đang mặc 2**; ba ô hiện hai huy hiệu khác nhau và một ô không huy hiệu. Đổi vòng từ Milo sang cún khác không thể sinh thêm một bản.
- **Ưu tiên tranh, không giấu nghĩa.** Khung khác phẩm, tên phẩm/ô/hiệu ứng đọc được khi chọn; số trên món nếu là phẩm thì ghi phẩm ở chi tiết. Không biến cấp nâng ô dùng chung thành cấp riêng của món, không lấy màu viền làm thông tin duy nhất. Dùng icon có sẵn của game thay ký tự Unicode dễ rớt glyph.
- **Giữ nhịp thao tác.** Mở Kho từ sân thấy toàn bộ danh mục, không chỉ vòng cổ của cún đang chọn. Quản lý một ô thì chỉ hiện thao tác liên quan ô đó. Khi đi từ hồ sơ, giữ ngữ cảnh đúng cún; thao tác chọn/xem không tự mặc hay tiêu tài nguyên. Nếu phải kéo xuống đáy lưới mới thấy món vừa chọn hoặc thao tác của nó, cần chỉnh lại vị trí vùng chi tiết.

## Ca kiểm thử chấp nhận (không phải kết quả chạy)

1. Kho trống / một món / ba bản trùng với hai cún mặc / đúng 100 / hơn 100. Kiểm năm cột, hàng cuối có thể tới, tổng đúng trước và sau đổi, bỏ mặc, tải lại save.
2. Hồ sơ chỉ thấy bốn ô của **đúng** cún; cún chưa mặc có bốn ô trống dễ nhận biết. Xem hồ sơ không thay save; mở Kho không áp nhầm cún hay ô.
3. 320×568 và 360×640; VI và EN. Chọn món góc phải và hàng cuối; cuộn không tự kích hoạt mặc, đường vào so sánh/ngược lại không mất hướng. Thử tên dài “Lạp Xưởng”.
4. Kiểm bằng mắt nếu có framebuffer: huy hiệu không che hình món, không chỉ dựa màu, nút chạm không tranh cử chỉ cuộn. Kiểm trong Godot headless không thay bằng chứng trên Android thật.
