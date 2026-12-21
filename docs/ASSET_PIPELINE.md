# Quy trình hình ảnh OverDogs

**P0A** chuẩn bị khung làm việc. Tất cả skill dưới đây nằm trong repo. Có thể mở trực tiếp từng tệp. Các bước yêu cầu hình, chuyển động hoặc thiết bị chỉ thực hiện khi mốc tương ứng được triển khai.

## Thử sớm tại P0A.5

Dùng [quy trình thử một mẫu](PLAYER_JOURNEY.md) trước khi nhân rộng. Tách hai việc kiểm tra luồng người chơi bằng dữ liệu giả và kiểm tra có thể tạo lại sprite từ nguồn. Ảnh minh họa đẹp không thay thế bằng chứng chuyển động. Ghi đầu vào trực tiếp, nguồn tham chiếu, lớp phải vẽ lại, số giờ chỉnh tay và giới hạn kiểm thử. Giữ tệp cá nhân ngoài repo công khai khi chưa được phép đăng.

## Chọn skill

| Skill | Khi cần | Đầu ra |
|---|---|---|
| [od-art-direction](../.agents/skills/od-art-direction/SKILL.md) | Chọn phong cách | Bảng phương án, điểm đánh đổi và câu hỏi duyệt. Tách sở thích khỏi khả năng đọc. |
| [od-dog-design](../.agents/skills/od-dog-design/SKILL.md) | Thiết kế chó | Phiếu nhân vật, hướng nhìn, thông số tỷ lệ, ảnh cỡ thật và phóng to khi đã có mẫu. |
| [od-equipment-design](../.agents/skills/od-equipment-design/SKILL.md) | Thiết kế đồ mặc | Bảng neo, lớp, ngoại lệ theo dáng và cặp hình trước sau nếu có. |
| [od-icon-design](../.agents/skills/od-icon-design/SKILL.md) | Thiết kế icon | Ma trận icon theo cỡ và trạng thái, kèm nhãn văn bản và cặp dễ nhầm. |
| [od-environment-design](../.agents/skills/od-environment-design/SKILL.md) | Thiết kế cảnh | Sơ đồ lớp, danh sách tile và vùng đi được, che khuất hoặc tương tác. |
| [od-ui-design](../.agents/skills/od-ui-design/SKILL.md) | Thiết kế UI | Bảng trạng thái, bố cục và kịch bản bấm. Chỉ dựng prototype dữ liệu giả khi đến phạm vi tương ứng. |
| [od-animation](../.agents/skills/od-animation/SKILL.md) | Chuyển động | Bảng khung, tọa độ, pivot, thời lượng, sự kiện, lớp và quy tắc lặp. Không cài đặt logic chiến đấu. |
| [od-vfx-design](../.agents/skills/od-vfx-design/SKILL.md) | Hiệu ứng | Bảng thời gian và lớp, vùng cấm che, biến thể giảm chuyển động và cảnh thử đông nhất. |
| [od-asset-qa](../.agents/skills/od-asset-qa/SKILL.md) | Kiểm tra asset | Biên bản từng tiêu chí gồm kết quả, minh chứng, cách tái hiện, lỗi và đề xuất sửa. Ghi riêng duyệt mỹ thuật. |

## Từ yêu cầu đến kiểm chứng

1. **Đặt bài** — Ghi mốc, mục đích, số mẫu, cỡ dùng thật, biến cần thử, yếu tố phải giữ và câu hỏi cần trả lời. Đọc [kế hoạch](PLAN.md), [Art Bible](ART_BIBLE.md) và [hướng dẫn UI](UI_UX_GUIDE.md) nếu có giao diện.
2. **Khám phá** — Khi được giao thử hình, bắt đầu với bộ nhỏ nhất đủ so sánh. Có thể dùng ImageGen cho concept, Stitch hoặc Figma để thử layout, HTML cho thao tác và Aseprite cho nguồn pixel. Ghi đúng công cụ đã dùng. Không phụ thuộc kết nối Stitch.
3. **Ghi nhận** — Thêm mẫu có thật vào [sổ asset](ASSET_CATALOG.md). Giữ nguồn sửa được, ảnh xem ở kích thước thật và bản phóng riêng. Mỗi lần sửa tạo phiên bản mới, ghi phụ thuộc.
4. **Duyệt hình** — Dùng trạng thái Nháp → Chờ duyệt → Đã duyệt hoặc Cần sửa. Ghi người duyệt và phạm vi vào nhật ký Art Bible. Duyệt concept không tự động duyệt sprite xuất bản.
5. **Kiểm tra** — Dùng od-asset-qa cho đúng phiên bản. Ghi Đạt, Cần sửa hoặc Chưa kiểm riêng từng tiêu chí. Thay mẫu phụ thuộc thì kiểm lại phần bị ảnh hưởng. Một nút đổi kích thước cần thử lại các màn dùng nút đó.
6. **Thử sản xuất ở P0G** — Chọn một chó, một món đeo, một động tác, một icon và một nút. Thử xuất lại từ nguồn, ghép trong một cảnh và đối chiếu phiên bản. Ghi chi phí sửa từng loại trước khi quyết định nhân rộng.

## Quy ước khi có tệp

- Dùng tên chữ thường không dấu, ví dụ `od-dog-co-vang_v001_adult_front.png`. Phiên bản độc lập với tên bản kế hoạch.
- Dự kiến đặt thử nghiệm tại `art/concepts/`, tham chiếu được phép chia sẻ tại `art/references/`, bản duyệt tại `art/approved/`, nguồn tại `art/source/`, bản xuất theo loại tại `assets/` và prototype tại `prototypes/`. Chỉ tạo khi có nội dung.
- Ví dụ phối hợp khi thiết kế nút mặc giáp cho chó con. Dùng od-dog-design để xác định dáng, od-equipment-design cho neo, od-icon-design cho biểu tượng, od-ui-design cho nút và od-asset-qa để kiểm tra cỡ thật. Không cần chạy cả chín skill cho mọi yêu cầu.
