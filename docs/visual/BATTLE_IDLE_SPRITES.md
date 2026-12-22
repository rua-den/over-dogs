# Over Dogs · Idle của cún trong trận

Phạm vi: prototype HTML 2D hiện có. Cùng một PNG + catalog dùng lại trong Godot, không cần Three.js, không đổi luật ATB/save/đội hình. Đây là bàn giao kỹ thuật của sprite thử nghiệm, không tự duyệt art sản xuất hoặc chốt P0G/P1.

## Roster của bản chơi và thư viện

| Nhóm | ID trong catalog | Gate |
|---|---|---|
| Tám cún đồng minh có mặt trong bản chơi | Sáu cún sở hữu được: `vang-battle`, `milo`, `golden-retriever`, `border-collie`, `pug`, `dachshund`; hai khách tutorial `siberian-husky`, `pembroke-corgi` | Gate cho toàn bộ slot đồng minh thật của tutorial/campaign. |
| Thư viện đủ 16 dáng đã chốt và hai cá thể phụ | Cả 8 ID trên + `co-vang`, `beagle`, `cardigan`, `phu-quoc`, `chihuahua`, `dalmatian`, `samoyed`, `poodle`, `schnauzer`, `na` | Đủ 18 mới báo full; Na và Vàng con tách khỏi 16 chân dung. Không thêm vào đội tự động. |
| Sáu sinh vật đối thủ ở Xóm nhỏ | `rat`, `beetle`, `crow`, `bog-toad`, `wisp`, `root-guardian` | Gate cho mọi đối thủ hiện tại; catalog `foes` riêng, không lấy ảnh cún làm dự phòng. Chương ngoài hành tinh nằm ngoài prototype. |

Vàng con giữ đúng tuổi và nhận dạng, không thay bằng chó cỏ trưởng thành. Generic Cardigan không mượn Milo. Hộ Vệ Đa Cổ là quái thực vật, không dùng art Phú Quốc. Giữ các vai trò, stats, stage ID, 5v5 và save; thay sinh vật và trình bày. Một loài sinh vật có thể dùng nhiều lần trên bàn.

## Định dạng dùng chung

- Các ID, đường dẫn từ thư mục prototype, `cell`, pivot, `ms[]` mặc định và `facingMs` tùy hướng đi qua `battle/idle-catalog.json`. Browser tương thích file:// bằng manifest JS tương ứng. ID cún ở `clips`, đối thủ ở `foes`. PNG nền trong suốt: hai hoặc nhiều cột pose, bốn hàng cố định `down,left,right,up`, không xoay, lật hay cắt chặt riêng từng pose. Mẫu mới 128 px cell, pivot [64,119]; nguyên bản 256 px [128,238] giữ như cũ.
- Với hàng y và pose x, crop `[x*cell,y*cell,cell,cell]`; pivot đo trong mỗi cell và đặt tại điểm chân trên ô. Từng thời lượng tính ms; lặp vô hạn và chỉ phục vụ hình. Thử cỡ 48 px, hướng ăn khớp silhouette, tai/mõm/đuôi giữ nhận diện. Milo hướng trước dùng `facingScale.down=0.82` ở pivot chân, không thay pixel/crop/ô chạm. Áp dụng filter nearest và cắt vùng atlas.
- Cần chuyển động ở pixel gốc (chớp, hơi thở, tai hoặc đuôi có chủ ý), không lặp cùng pixel, không dùng ảnh tĩnh phóng to, dịch toàn thân hay lật ngang để tính thành Idle bốn hướng. So chân trụ giải phẫu ở từng hướng; ghi nguồn chỉnh sửa, phiên bản, danh sách pose, vùng chân/cổ và phát sinh động tác riêng. Nếu chưa đủ bằng chứng, giữ nhãn “chưa kiểm”; không ghi “đã duyệt” chỉ vì đã export.
- Tách lớp phụ kiện và các hành động đi/chạy/cắn/đánh dấu; Idle không phát damage, chi phí, đổi lượt, vị trí hay phần thưởng. Đủ Idle không đồng nghĩa có đủ bộ action sản xuất.

## Godot 4 • chạy kiểm và dùng lại

```sh
python3 tools/godot-battle-idle/import_idle.py /tmp/overdogs-godot-idle --coverage stock
# Sau khi chốt toàn bộ thư viện:
python3 tools/godot-battle-idle/import_idle.py /tmp/overdogs-godot-idle-full --coverage full
# Kiểm trước tích hợp, chỉ sáu tệp gốc:
python3 tools/godot-battle-idle/import_idle.py /tmp/overdogs-godot-idle-baseline --baseline
```

Mở `project.godot` được sinh, F5 là preview Idle. Kết quả dùng lại gồm `atlases/*.png` giữ nguyên byte, tài nguyên `sprites/*-idle.tres` chứa `idle_down/left/right/up`, và `preview.tscn` có node `AnimatedSprite2D` với filter nearest và offset = -pivot (đơn vị pixel nguồn). Metadata `faction` và `facing_scale` tách chó đồng minh/quái và giữ tỷ lệ thị giác theo hướng. Giữ các đường dẫn tài nguyên khi chép sang project Godot khác, hoặc remap đường dẫn PNG; không scale từng khung. `godot-idle-verdict.json` và log editor/preview ghi kích thước, hash nguồn, kiểm crop/khung lặp/pivot/duration qua save-load, dữ liệu khác nhau và nhận sự kiện tiến khung tự nhiên trên máy. Cổng này không phát hiện mọi lỗi tỷ lệ hay trượt bàn chân: xem kèm overlay gốc và danh mục asset.

## QA tích hợp

Một gói web đóng băng qua entry chuẩn: 10 slot thật trong setup và combat của tutorial + toàn bộ 5 chặng, kể cả boss; đợi hơn 1.5 s để bắt hai pose Lab; kiểm ô cún chung, hình ở 48 px, không nhầm chó chết, không trượt vùng chạm, chạy ×1/2/4 giữ deterministic trace. Tạm dừng/ẩn tab/giảm chuyển động không phát loop vô ích; không lỗi ảnh, JS hay request. Chạy mới → Vàng → tutorial → campaign/boss → kết quả/tải lại, kèm thua/thử lại, sổ sân và 1/5/10. Giữ ảnh đối chiếu ở 320×568, 390×844 và desktop riêng; **không** gọi Chromium emulated touch là điện thoại thật.

Skill: [od-animation](../../.agents/skills/od-animation/SKILL.md), [od-dog-design](../../.agents/skills/od-dog-design/SKILL.md), [od-asset-qa](../../.agents/skills/od-asset-qa/SKILL.md). [Plan](../PLAN.md) · [Danh mục asset](../ASSET_CATALOG.md) · [Art Bible](../ART_BIBLE.md)
