# Audit OverDogs · 25/12/2026 — 38 mục art ≠ 38 cún chơi được

**Kết luận tại main `3f5c32688ad216896609e5e164089ec2c04ac294` (patch008):** **12/12 cún native có thể sở hữu và ra trận, chỉ có 4 hướng. 0/12 có Run8 trong game.** Với kho hình, có 18 danh tính/biến thể legacy và 20 bộ Run8 nguồn mới; Vàng có một bộ Run8 WIP riêng. Chưa con nào đạt chuẩn **tất cả action của Milo + 8 hướng + layer đồ** trong runtime. Không tích hợp đồ hình chỉ vì đủ file.

![So sánh source crop từng hướng, không phải screenshot gameplay](source-crop-comparison.png)

Ảnh này cắt lại nguyên pose từ atlas trên cùng ô 64px; hàng Milo để trống bốn đường chéo, không lật hay dựng giả. Quan sát: Whippet/Boxer có chân/thân mảnh, tỉ lệ thiên hiện thực hơn Milo chibi đầu/ mắt lớn; Basset, Afghan và Shar Pei cũng khác cách phóng đại dáng/chất liệu, độ phủ trên màn nhỏ không đồng đều. Cần duyệt phong cách/tỷ lệ và contact pose lúc chạy thật trước release; ảnh tĩnh không chứng minh gait, loop, lực tỳ hoặc tái sử dụng đồ.

## Phân biệt số đếm

| Mẫu số | Đã kiểm | Không suy ra |
|---|---|---|
| 18 work items legacy | 12 native + 6 HTML-only; 18 Run4×4, 288 vị trí Run legacy | 18 giống khác nhau/chơi được/Run8 |
| 16 mục gallery ngoại hình đã chọn | Milo cá thể và Cardigan blue-merle là cùng giống; 15 nhãn giống, gallery không phải catalog gameplay. Na, Vàng nhỏ là mục cá thể/tuổi ngoài gallery. | 16 slot game, duyệt toàn bộ motion |
| 20 giống mới (catalog Run8 thực tế) | 20/20 pack R1 bare body, 160 master khác SHA, 8 hướng × 12 pose = 1.920 pose. Kiểm tra SHA, hộp alpha/điểm neo, khác pixel ở 128/48 và Godot decode; 0 trùng mirror-pixel literal giữa các hướng đối xứng đã kiểm. | Artistic independence bằng checksum, motion approval, 20 recruit, gear, idle/bite |
| Vàng Run8 WIP | 8×12 = 96 pose khác ở 128/48; manifest PRIVATE_CANDIDATE_NOT_RUNTIME | Không cộng thành giống thứ 21 hoặc thay atlas native |
| Tổng backlog 24/12 | **38 danh tính / 3.648 pose đích Run** = 18×96 +20×96. Đang có 20 source pack + 1 WIP (2.016 vị trí nguồn kỹ thuật), 17 legacy còn thiếu Run8. **0 game Run8**. | Không có mục tiêu 38 giống chơi được đã phê duyệt |

Nguồn kế hoạch: [ART_PRODUCTION_BACKLOG](../../ART_PRODUCTION_BACKLOG_2026-12-24.md) và [catalog thực tế](../../../art/source/run8-expansion-v1/catalog.json). Danh sách wave ban đầu 20 giống là đề xuất; catalog source thực tế trùng 8 tên (Basset Hound, Boxer, Papillon, English Springer Spaniel, Great Dane, Afghan Hound, Australian Cattle Dog, Shar Pei); không nhận nhầm 12 giống đề xuất khác đã vẽ. Giữ mẫu số thực tế 38 work-item; 15 nhãn giống gallery + 20 nhãn expansion không trùng là 35 nhãn giống, không cộng Na/Vàng tuổi hay Milo lần hai.

## 12 cún thực sự trong game

Chuẩn đối chiếu Milo v002: [manifest gốc](../../../art/source/milo/v002/manifest.json), 256px/cell, pivot (128,238), Idle 2 khung/hướng, Walk/Run/Bite/Mark 4 khung/hướng, toàn bộ 4 hướng = 72 pose. Native Milo giữ atlas Idle/Run/Bite đúng byte gốc = 40 pose; Walk/Mark nguồn chưa map, không có Sit/Sleep atlas. `UnitToken` chọn Bite riêng trong chuyển động heel của Milo, nhìn right; các cử động khác có biến hình/di chuyển theo code, không phải atlas thật đủ 8 hướng. `YardDog.run_toward` chọn trục ngang/dọc. `DogView._draw_plan` khi đưa hướng NE chưa có thì rơi về row0, không được tính là animation NE. Mọi hero có Idle 4×2 và Run 4×4 (cộng 304 cell: 96 Idle + 192 Run + 16 Bite).

| Dog ID / tên / art ID | Cách nhận (Vàng starter mặc định) | Idle cell/pivot; Run cell/pivot | Action có trong SpriteDb | Idle/Run đồ trên 12 món |
|---|---|---|---|---:|
| vang · Vàng · vang-battle | Starter | 128:(64,119); 128:(64,119) | Idle, Run; Run8 WIP ngoài game | 12/10 |
| muc · Mực · border-collie | Màn 1 | 256:(128,238); 128:(64,115) | Idle, Run | 10/0 |
| tuyet · Tuyết · samoyed | Tháp 30 | 128:(64,119); 128:(64,119) | Idle, Run | 0/0 |
| milo · Milo · milo | Màn 2 | 256:(128,238); 256:(128,238) | Idle, Run, Bite | 12/0 |
| lap · Lạp Xưởng · dachshund | Màn 4 | 128:(64,119); 128:(64,113) | Idle, Run | 10/0 |
| xoay · Xoáy · phu-quoc | Màn 40 | 128:(64,119); 128:(64,119) | Idle, Run | 0/0 |
| bap · Bắp · golden-retriever | Màn 3 | 256:(128,238); 128:(64,114) | Idle, Run | 10/10 |
| dau · Đậu · beagle | Màn 20 | 128:(64,119); 128:(64,119) | Idle, Run | 0/0 |
| xu · Xù · poodle | Màn 52 | 128:(64,119); 128:(64,119) | Idle, Run | 0/0 |
| may · Mây · siberian-husky | Ngày 7 (đã thắng màn) | 256:(128,238); 128:(64,119) | Idle, Run | 0/0 |
| bao · Bánh Bao · pug | Màn 8 | 128:(64,119); 128:(64,113) | Idle, Run | 10/0 |
| bong · Bông · pembroke-corgi | Màn 47 | 256:(128,238); 128:(64,119) | Idle, Run | 0/0 |

Đối chiếu đúng `game/assets/sprites` trong [assets.txt](assets.txt); từng atlas có path, SHA256, cell/size, pivot, hash khác nhau trong clip; không có L/R frame trùng literal mirror. Con chọn lúc đầu có thể là Milo/Bắp, lúc đến mốc của nó hệ thống đổi arrival thành Vàng. Ảnh portrait đúng từng art ID, được test bằng native profile. Không đếm alias `vang/collie/golden` thành cún mới. `Samoyed` và `Poodle` tuy bản gallery cũ ghi portrait-only, runtime mới có Idle và Run thật. Cả 12 vào Home, profile và battle setup ở bài kiểm thử bên dưới.

Gear: 64/144 cặp Idle có PNG trong `game/assets/gear/<art>/<item>.png`; 20/144 Run có PNG thực và đăng ký trong `DogView` chỉ Vàng/Golden. Không suy ra tất cả layer gắn khớp mỹ thuật; không có Bite/Run8 gear, native UnitToken không phải proof gear chạy/thực chiến. Prototype có một số lớp Milo/Collie/Dachshund/Pug Run cũ nhưng runtime không đăng ký. Không dùng lớp Run4 cho Run8.

### Sáu mục legacy chỉ có thư viện
| ID | Hình đứng | Run nguồn 4×4 | Godot roster/Run8 |
|---|---|---|---|
| co-vang | lab Idle 4×2 256px | run/co-vang.webp 128px, pivot legacy chưa ghi | Không |
| na | battle-idle-v1/na.png / prototype | p0a5-03/na256.png 256px, pivot (128,238) | Không |
| cardigan | gallery stand + battle-idle | run-v2/cardigan.png 128px (64,119) | Không, không thay Milo |
| chihuahua | gallery stand + battle-idle | run-v2/chihuahua.png 128px (64,119) | Không |
| dalmatian | portrait gallery + battle-idle | run-v2/dalmatian.png 128px (64,119) | Không |
| schnauzer | portrait gallery + battle-idle | run-v2/schnauzer.png 128px (64,119) | Không |

Nguồn từ `prototypes/p0a5-04/art/{run,run-v2,battle-idle-v1,roster-v003}` và `prototypes/p0a5-03`. Tất cả 6 run được kiểm file/pose, vẫn thiếu 8 hướng.

## 20 expansion Run8 source, từng giống

Mỗi dòng có 8 master thật + 8 strip PNG 1536×128 (12 cell 128×128), pivot (64,116), loop 376ms, 96/96 pixel hash khác ở 128px và 48px, Godot đọc đủ 96 crop. Mọi dòng thiếu Idle/Walk/Bite/Mark/Sit/Sleep & gear tương đương Milo; **0 native map, không có reward/ID/save**. Mỗi manifest và từng SHA nằm ở [assets.txt](assets.txt), [SOURCE_INDEX](../../../art/source/run8-expansion-v1/SOURCE_INDEX.md) có bảng 20 giống/8 hướng và điểm QC; không lấy ảnh tổng R1 làm quyết định cuối cho biến thể sửa.

| Mục source ID | Hướng/bộ Run | Ghi chú QC (từ native-size source review, không phải điểm gait) |
|---|---:|---|
| whippet | 8×12 | Chuyển NE1→2 mạnh; SE R2 HOLD |
| basset-hound | 8×12 | Tai/chân thấp, kiểm footprint thật |
| bedlington-terrier | 8×12 | SE7→8 lớn; rà loop |
| bull-terrier | 8×12 | NW wrap, NE5→6 lớn |
| papillon | 8×12 | E7→8 lớn, giữ tai đặc trưng |
| komondor | 8×12 | Lông dây che chân |
| basenji | 8×12 | R2 W có cải thiện wrap nhưng hỏng lân cận; HOLD |
| shih-tzu | 8×12 | Lông chân che contact/khả năng trượt |
| pharaoh-hound | 8×12 | NW wrap lớn, chân khó đọc trên sân |
| borzoi | 8×12 | W6→7, SW1→2 thay silhouette mạnh |
| newfoundland | 8×12 | Màu thân tối, chân chìm |
| chow-chow | 8×12 | Màu ấm trên nền sáng |
| boxer | 8×12 | NE wrap lớn; tỷ lệ khác Milo |
| australian-cattle-dog | 8×12 | E9→10 và SE6→7 lớn |
| afghan-hound | 8×12 | Lông dài che chân; tỉ lệ thiên hiện thực |
| airedale-terrier | 8×12 | NW wrap lớn |
| great-dane | 8×12 | Kiểm độ phủ tỷ lệ/cỡ game |
| english-springer-spaniel | 8×12 | Kiểm lông/nhịp chân và nhận diện |
| shar-pei | 8×12 | Vai/lưng sau sáng khác hướng bên |
| bergamasco | 8×12 | Cụm lông che bàn chân |

Vàng WIP: `art/source/vang-run8-v1/manifest.json`, 96 pose/digest khớp, trạng thái `PRIVATE_CANDIDATE_NOT_RUNTIME`, pivot (64,119), 360ms; không thay 4×4. So sánh source art [ảnh](source-crop-comparison.png).

## Kiểm chứng tại đúng main (không có thay đổi game)

- [audit_assets.py](audit_assets.py) + [assets.txt](assets.txt): Python/Pillow đọc từng cell và SHA từ checkout; source expansion: 160 master khác SHA/160 strips, validates manifest source boxes, alpha bbox/ground pivot, timings 1.920 pose và 48px crop SHA; literal mirror comparison, **không** là chứng nhận độc lập tuyệt đối về ảnh. Native 304 cell và archived Milo 72 cell.
- [native_audit.gd](native_audit.gd) + [native.txt](native.txt): Godot **4.8 stable official 6b1d9928d**, Linux headless, **2.874/2.874 test PASS**. Disposable profile, sequential claim APIs đến 52 (không tuyên bố chơi thắng toàn bộ 52 trận), ngày thứ 7 Mây; trận Tháp floor30 **won 43 ticks** từ fixture tầng29, đội cấp60/sao5, nhận Tuyết qua Main. 12 cún sở hữu từ grant thật, không inject dog records. Native Home dựng 12 YardDog, kiểm plan Idle/Run theo từng hướng/pha, nonempty, unique; 12 profile mở bằng pressed signal của nút thật; 3 squad hợp lệ dựng encounter thật, mỗi cún có đúng native body. Godot đọc tất cả 20 expansion source strip, tạo ImageTexture/SpriteFrames đủ 96 pose/giống ngoài game. Log đã bỏ prefix đường dẫn workspace. Expected warning "Thiếu hình cho art" do gọi Db.get_art đối chứng (source chưa map). Không chạy toàn bộ trận campaign hay Android/Windows, không coi native headless như screenshot.
- Bằng chứng trước về **rendered native 48px** nguồn 20 pack: [native48 audit](../../qa/run8-source-audit/native48/README.md), [full-twenty.log](../../qa/run8-source-audit/native48/full-twenty.log), [bảng nguồn đủ 20 giống](../../../art/source/run8-expansion-v1/checkpoints/twenty-run8-48.png). Không phải live roster hoặc approval cho từng gait.
- Rerun từ root (Pillow installed, Godot đúng pin):
  ```sh
  python docs/qa/roster-audit-2026-12-25/audit_assets.py
  godot --headless --path game --import
  XDG_DATA_HOME=/tmp/overdogs-roster-audit-isolated godot --headless --path game --script "$(pwd)/docs/qa/roster-audit-2026-12-25/native_audit.gd"
  ```

## Kế hoạch có thể giao Dev/Art team, không tự sửa data

1. **Milo pilot trước, rồi Vàng và Mây** (điều chỉnh W1 theo yêu cầu lấy Milo chuẩn). Giữ v002 ngoại hình màu/vệt mặt/tai/size/pivot đã khóa. Tạo 8 sheet thật cho action Idle, Walk, Run, Bite, Mark; Sit/Sleep cần riêng để đáp ứng nhu cầu nếu owner chốt (không giả procedural). Chuẩn Run 8×12 độc lập, kiểm 12→1, loop đúng cadence native, pivot/foot-contact ổn định; các action còn lại giữ đầy đủ pha chức năng/events so v002 và viết rõ frame count/timing trước khi nhân rộng. Tách source masters, image alpha/pivot, gear anchor; không mirror/copy để đếm cho đủ. Duyệt 8 phía cùng size 48/64/100 trên nền sáng/tối/sân/battle, loop video và ảnh thật; kiểm độ giống Milo, foot travel, frame identity, không duyệt theo hash. Chuẩn artist và quyền nguồn, owner approval phải rõ. Nếu Milo pilot không qua, HOLD toàn wave.
2. **Presentation-only pilot runtime**: mở hướng/clip contract sau khi pilot nguồn pass; kích hoạt dần cho art có đủ **mọi state yêu cầu**, dùng octant NE/E/SE… rõ ràng, typed metadata, fail-closed; giữ nguyên art legacy của các con còn lại (fallback 4dir rõ ràng, không đếm 8), nguyên combat tick/hit/ATB, tốc độ run world, save và logic recruit. Test cơ học 4dir cũ, 8dir quay qua wrap, 1/5/10 cún, gear đúng layer/pivot, profile/battle/yard ở cùng camera. Chỉ merge sau QC độc lập và owner duyệt.
3. **W1 tiếp Vàng (WIP hiện hữu nhưng gait QC) và Mây**, chuẩn hóa consistent scale/chibi với Milo; W2 9 native còn lại, W3 6 HTML legacy: bổ các action, frame, góc và đồ; ưu tiên 80/144 cặp Idle và 124/144 cặp Run chưa có trong native; ưu tiên theo từng cún. Không sửa stats/ID để tiện art. **20 expansion**: review lại dáng/chất liệu với Milo pilot, chọn orientation master được duyệt, giữ candidate nguồn/hash; bổ đủ action + gear anchors trước khi mapping; chỉ một batch nhỏ sau gate, không batch 20 cùng lúc.
4. **30+ giống để nuôi** là lane gameplay/kinh tế separate: roster IDs, reward/recruit điều kiện, save migration, skill/role/balance/ui unlock theo quyết định owner; không mặc nhiên tạo slot vì đủ Run. Mục tiêu kho 38 work item có thể đạt 35 nhãn giống concept, nhưng số sở hữu trong game hiện đúng 12. Không thay code gameplay/theme/save/stat trong audit này.
