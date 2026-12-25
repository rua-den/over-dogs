# OverDogs · backlog sản xuất hình 24/12/2026

**Đích:** giữ bản Godot hiện tại sẵn sàng Cổng A, nâng kho Run từ 4 hướng × 4 khung lên 8 hướng × 12 khung thật, bổ sung 20 giống mới vào **kho hình riêng**, tích hợp từng gói đã kiểm tra. Đây là danh sách giao việc, không phải danh sách art đã sinh hoặc đã nghiệm thu. Đọc [roadmap dài](ROADMAP_SPACE_2026-12-24.md), [PLAN](PLAN.md), [quy trình/skill](ASSET_PIPELINE.md), [sổ asset](ASSET_CATALOG.md) và [sổ quyền](RIGHTS_LEDGER.md). Gate A và số slot gameplay giữ nguyên.

## 1. Sổ kiểm kê gốc, không đếm lặp danh tính

Đối chiếu cây `046638d9c94c955a07004aab248fcaf8ee830859`: [data chó](../game/data/dogs.json), [native SpriteDb](../game/ui/sprite_db.gd), [roster gallery](../prototypes/p0a5-04/art/roster-v003/gallery.html), [catalog Run](../prototypes/p0a5-04/art/run-v2/yard-catalog.js), [kiểm Run và đồ](RUN_AND_GEAR_CHECKLIST.md). Recount các tệp qua git trước mỗi lần nhận việc; không dùng baseline làm báo cáo live.

| Danh tính Godot | ID art, cũng có trong kho HTML 18 | Số đồ Idle sẵn / 12 | Wave Run |
|---|---|---:|---|
| vang · Vàng | vang-battle (Vàng nhỏ) | 10 | W1 |
| milo · Milo | milo (Cardigan cá thể, tai/mõm/vệt mặt riêng) | 10 | W1 |
| may · Mây | siberian-husky | 0 | W1 |
| muc · Mực | border-collie | 10 | W2 |
| tuyet · Tuyết | samoyed | 0 | W2 |
| lap · Lạp Xưởng | dachshund | 10 | W2 |
| xoay · Xoáy | phu-quoc | 0 | W2 |
| bap · Bắp | golden-retriever | 10 | W2 |
| dau · Đậu | beagle | 0 | W2 |
| xu · Xù | poodle | 0 | W2 |
| bao · Bánh Bao | pug | 10 | W2 |
| bong · Bông | pembroke-corgi | 0 | W2 |

Sáu danh tính chỉ trong kho hình HTML hiện tại: `co-vang` (chó cỏ trưởng thành, không thay Vàng nhỏ), `na` (Na riêng), `cardigan` (Cardigan blue-merle chung, **không phải Milo**), `chihuahua`, `dalmatian`, `schnauzer`. Cả sáu giao W3, **không thêm slot Godot hoặc đồ mặc khi chỉ có hình thư viện**. Tập 18 = 12 native + 6 HTML-only; không đếm Milo hai lần do có cả atlas cũ lẫn v002.

Số mục dự kiến theo yêu cầu Run: hiện hữu 18 × 96 = **1.728** khung; bổ sung 20 × 96 = **1.920** khung; cộng **38 danh tính / 3.648 khung Run**. Trong đó native hiện có là 12 × 96 = 1.152 khung. Đây là số khung đích, chưa tính Idle/Walk/Bite, prompt, master, preview, đồ mặc hoặc biến thể tuổi. Không đánh dấu đã hoàn thành khi chỉ có chân dung, 4 hướng, hay 8 ảnh đứng. Không lấy lớp áo làm một giống chó.

## 2. Việc chặn chất lượng hiện tại (hai lane song song, không chờ W5)

- **FOE-A-020 · Cóc Tía**: thay tranh boss tạm ở trận Bờ mương. Dùng ID/runtime và mốc giao tiếp đòn đang có, nguồn hình mới, neo thật, đọc được mắt–mõm–tư thế trùm ở bàn 5×6. Xuất bản chờ QC gồm ảnh trước/sau và log đúng trận. Không chỉnh gameplay vì thay tranh.
- **ITEM-A-LEATHER · áo da (`leather-vest`)** và **ITEM-A-RAIN · áo mưa (`rain-coat`)**: hai entry `art: ""` ở [data đồ](../game/data/gear.json), icon và layer tạm/chưa có. Làm icon riêng và fit thực tế; một bảng ảnh hai tư thế/giống có độ tương phản hình dáng trước khi nhân rộng. Giữ item/slot/set/tier và save.
- **Gear Idle**: kiểm kê gốc **60/144** cặp art-id × item (6 chó × 10 món có PNG, không suy ra 60 đã duyệt). 84 thiếu = 24 cặp hai áo × 12 chó + 60 cặp mười món còn lại × 6 chó thiếu cả bộ (Tuyết, Xoáy, Đậu, Xù, Mây, Bông). Thu hụt theo từng file đã render hợp lệ, tổ chức 2 áo và bộ còn thiếu thành hai nhóm không trùng. Không nhân 3 lần theo tier nếu art giống nhau. Icon 12 món và layer 144 cặp là hai chỉ số riêng.
- **Run/Bite Gear**: [DogView](../game/ui/screens/dog_view.gd) gốc chỉ vẽ layer khi không chạy; [HTML có tài nguyên Run fit cũ](RUN_AND_GEAR_CHECKLIST.md) không chứng minh bản Godot đang mặc đồ khi Run. Lấy nguồn cũ hợp quyền để thử lại; chạy P1 trên Vàng/Milo/Mây khi tương ứng master và clip 8×12 được chấp nhận. Đảm bảo không dùng một layer static dán lên mọi khung. Tách trạng thái “tệp đã có”, “đã gắn renderer”, “đã nhìn thấy trên runtime”, “QC đạt”. Không thay renderer khi nhiệm vụ chỉ vẽ.

## 3. Năm wave chuyển động và 20 giống mới (ID đề xuất, chưa gameplay)

W1 mở bằng **một** mẫu Vàng. QC đủ vòng chạy thấy đúng rồi mới làm Milo và Mây. Khi ba dáng chuẩn khác nhau đã qua, mới cho thêm giống/nhân rộng. Các lane concept, quyền, icon, sửa lỗi runtime có thể chạy trước gate QC này. W2–W3 hoàn tất kho cũ trước khi dồn sức W4/W5; mỗi wave chia job một danh tính, không giữ nhánh lớn chờ đủ số. 20 giống là danh tính mới không trùng 18 ID trên, không tính biến thể màu.

| Wave | Cún gốc | Bốn giống mới (ID art đề xuất · hình dáng/động tác cần vẽ, không phải chỉ số gameplay) |
|---|---|---|
| W1 · Chuẩn hình/chân | Vàng, Milo, Mây (3) | `new-basset-hound` · lưng thấp, tai dài đong; `new-greyhound` · bụng thắt, chân dài, sải duỗi lớn; `new-french-bulldog` · tai dơi, thân ngắn chắc; `new-shiba-inu` · gò má bầu, đuôi cuộn, bước gọn. |
| W2 · Native còn lại | Mực, Tuyết, Lạp Xưởng, Xoáy, Bắp, Đậu, Xù, Bánh Bao, Bông (9) | `new-german-shepherd` · tai nhọn, đuôi thấp và mõm dài; `new-labrador-retriever` · lông ngắn, đuôi tròn và thân chắc (khác Golden lông dài); `new-saint-bernard` · thân lớn, đầu rộng, tai cụp; `new-boxer` · ngực rộng, bụng gọn, mõm ngắn, tai tự nhiên. |
| W3 · Kho HTML | co-vang, na, cardigan, chihuahua, dalmatian, schnauzer (6) | `new-papillon` · tai cánh bướm, dáng nhẹ; `new-yorkshire-terrier` · nhỏ, dải lông thẳng rủ; `new-pomeranian` · cổ bồng, thân tròn tí hon; `new-english-springer-spaniel` · thân vừa, tai dải dài, lông chân rủ. |
| W4 · Cỡ cực khác nhau | Không tạo lại gói W1–3 đã đạt | `new-great-dane` · rất cao, sải chân dài và tai tự nhiên; `new-afghan-hound` · dải lông dài, đầu thon cao; `new-irish-wolfhound` · khung to cao, bờm thô, dáng bước nặng; `new-australian-cattle-dog` · khung chắc, tai dựng, lông ngắn đốm (khác Border Collie lông rủ). |
| W5 · Hoàn thiện đa dạng | Kiểm hợp đội 1/5/10 cún, không sinh lại cùng frame | `new-xoloitzcuintli` · không lông, tai lớn, đường chân rõ; `new-shar-pei` · tai nhỏ, nếp mặt, thân vuông; `new-hmong-bobtail` · đuôi cụt tự nhiên, hình thân vuông vừa; `new-bac-ha` · bờm dày, đuôi xù, thân núi rừng chắc. |

Mỗi giống có thẻ silhouette đối chiếu cả hàng 18 gốc ở 44–64 px; ảnh CPU/GPU đẹp ở 512 px là phụ. Đặc tả anatomy/phối màu chỉ là thiết kế thị giác, không suy ra tính cách, sức chiến đấu hay độ hiếm thật; với hai giống Việt Nam kiểm mẫu nhận diện hợp quyền trước khi sinh. Giữ các chân dung đã được chốt, thêm ảnh tuổi mới chỉ như biến thể nguồn, không ghi đè cá thể.

## 4. Hợp đồng nguồn, 12 pha, và QC thật

1. Theo skill `od-dog-design`, `od-animation`, `od-equipment-design`, `od-asset-qa`. Gói một dog-id/version: tệp master có thể sửa (.ora/.aseprite hoặc nguồn từng lớp có thật), bản xuất PNG alpha không nén mất nét và ảnh so; lưu prompt/tham chiếu được phép dùng, tool/version/ngày, cách xuất và SHA-256 nguồn/PNG. Dữ liệu theo `art/source/<pack>/<version>/` và vị trí xuất do Asset Creator chốt với native; không vẽ mọi gói vào một atlas khổng lồ.
2. **Tám hướng đồng nhất** N/NE/E/SE/S/SW/W/NW; manifest ghi tên và ánh xạ native `up`/`down`/`right`/`left`, không tự suy ra row. Xuất 8 hàng/strip mỗi hướng 12 ảnh; một PNG 12×8 hoặc 8 strip là hai cách đóng cùng 96 frame. Giữ pixel density, góc, hướng sáng, neo chân, bounding box và cỡ thật như [Art Bible](ART_BIBLE.md). Giữ đúng đuôi/tai/mặt/vệt lông bất đối xứng khi đổi góc.
3. **12 bước trong một chu kỳ chạy mỗi hướng**: chọn gait hợp dáng, đánh dấu pha duỗi, cặp chân chạm, chịu lực, đẩy, thu chân, chuyển trọng tâm, pha qua chân và rời đất nếu phù hợp. Vẽ 12 tư thế liên tiếp có vị trí chân và nhịp. Manifest từng khung: direction/index/rect/pivot/ms/pose/contactMask; thêm neo collar, vest, band, paws và clip/layer version khi có. Hai lần chạm hoặc bob giống nhau không được dùng frame copy. Không bóp kéo, nội suy, mirror làm bằng chứng có hướng mới; left/right và các đường chéo phải được xem riêng. Thời lượng 12 khung không phải lấy thời lượng 4 khung cũ nhân ba: giữ nhịp chu kỳ/sải chạy hợp tốc độ hiển thị, đo trước/sau.
4. **Mẫu đầu phải qua QC trước khi nhân rộng**: (a) đủ 8×12 crop distinct, không alpha rỗng/chạm cắt mép, không pivot trôi; (b) xem vòng đầy từng hướng, cinematic 1/4-speed và tốc độ thật; (c) chuyển tất cả hướng kế tiếp, kiểm chạm đất/nhận diện/reduced motion và x1/x4; (d) đo front/side/diagonal cùng kích thước hiển thị, không cho Milo mặt trước phình to; (e) giữ atlas cũ nếu native không đọc đúng direction/timing. `SpriteDb` và `DogView` gốc có bốn hướng mặc định và ứng dụng timing theo clip; riêng import thành công chưa chứng minh chuyển động x8 đúng, dev cần chứng minh renderer chọn chéo thực và tôn trọng metadata. Kiểm 1/5/10 chó và 5v5 ở Linux có hình, frame timing p50/p95, khung giật và lỗi atlas; báo rõ chưa thử Android/iOS/Windows nếu chưa chạy.
5. **Fit đồ cùng thân**: lưu mặt nạ từng pose/điểm bám và thứ tự lớp trước/sau tai/đuôi/chân; thử 4 slot đồng thời, đổi hướng, run, idle, quần áo ẩn đúng khi chưa sở hữu và từ chối mượn layer giống khác. Kiểm equip → yard → bố trí đội → battle → reload → unequip, cùng bộ đồ/nhân vật; không đổi bất kỳ logic/stat/save khi giao art. Chỉ đếm cặp state/direction đã kiểm đúng.
6. **Mỗi pack chốt/push riêng**: nguồn + asset + manifest + ảnh/clip review + sổ quyền đi cùng một commit. Sau QC tổng hợp SHA và ý kiến, OC tích hợp ngay phần đạt vào kho đã phân quyền; art đang nháp giữ ở nhánh riêng/private thích hợp. Runtime chỉ chuyển path/renderer sau test hồi quy. Không chờ toàn bộ 3.648 khung. Chưa rõ quyền từ trước: ghi cụ thể nguồn thiếu, không mở rộng phân phối, thay bằng hình gốc có hồ sơ; không đăng ảnh cá nhân tham chiếu Milo. Không gọi art “đã duyệt thương mại” vì đẹp hoặc test pass.

## 5. Quái và map: chuẩn bị hình trước, đưa vào game theo Gate

Cóc Tía đã có atlas riêng ở baseline 20 màn. Từ 24/12 14:47 ICT, chủ dự án cho phát triển gameplay chương 21–60 không đợi Cổng A hoặc ImageGen; không mở bản public. Giữ nguồn art nháp riêng, dùng hình sẵn có ghi rõ là tạm. Khi quay lại lane art, chốt theo [roadmap](ROADMAP_SPACE_2026-12-24.md), ưu tiên Sân lò gốm (Cua Gốm), Kho thóc (Vua Chuột), Ruộng ngô (Bù Nhìn Rơm), Giếng cổ (Thuồng Luồng): so sprite cũ trước, chỉ vẽ cái thiếu. Không tự mở chơi chung 21–60 bằng tài liệu.

| Job vùng hậu 60 | Hai quái thường + 1 boss gắn review ID | Đầu ra đầu tiên |
|---|---|---|
| FOE-Z-R · Đồng quê | Bọ bèo, Cò Sương, Lươn Mang Lưới | Bản đồ bến phà/ruộng nổi/kênh, dấu V và silhouette thân nước |
| FOE-Z-U · Đô thị | Bướm Đèn, Cua Sắt, Nhện Cáp | Cảnh chợ/ga/trạm bơm, đường dây có tín hiệu nhìn được |
| FOE-Z-N · Liên vùng Việt Nam | Cua San Hô, Bọ Kèn Gió, Cá Đuối Mùa Gió | Đèo/đầm/hải đăng, hướng gió có hình hiệu |
| FOE-Z-W · Mạng tiếp sức thế giới | Bọ Gương, Sứa Đèn, Cự Giáp Cực Quang | Cảng/trạm băng/đài tín hiệu, mặt giáp mở đọc được |
| FOE-Z-O · Phòng tuyến quỹ đạo | Bọ Từ, Sứa Quỹ Đạo, Kén Nhật Thực | Bệ phóng/vệ tinh/trạm chắn, bóng/neo trên sàn quỹ đạo |
| FOE-Z-S · Không gian sâu | Bào Tử Sao, Bọ Vỏ Trăng, Mẫu Sào Tinh | Vườn bào tử/cổng bụi/tổ mẹ, silhouette hai pha trùm |

Mỗi vùng thử trước **một** quái thường và tín hiệu boss ở cỡ ô thật trên một nền. Sau khi mẫu phân biệt được bằng dáng/dấu, tạo đủ Idle/di chuyển (nếu dùng), báo đòn, đánh, bị đánh/gục, pivot/timing, nền tách layer (passability không nằm trong tranh), provenance. Số frame quái theo hành vi thiết kế, không áp 96 máy móc. Không dùng chó làm đối phương, không thêm luật AI khi đang duyệt hình. Những asset này được chuẩn bị riêng cho tương lai; triển khai màn và unlock sau mốc đã quy định, không thay ID hoặc save hiện tại.

## 6. Hàng đợi duy nhất và đối chiếu Figma có sẵn

Dùng [game-map (52 màn, zoom/layer)](../prototypes/game-map/index.html), [Visual Lock](visual/overdogs-visual-lock-v002.html), [roster](../prototypes/p0a5-04/art/roster-v003/gallery.html), [review đồ](../prototypes/p0a5-04/art/generated-dogs/review.html) và gallery 8 hướng của Asset Creator; UIUX chỉ cập nhật/link vào canvas đã có. Trang kiểm art không thay screenshot native. Với mỗi việc đặt review ID như `DOG-<art-id>-RUN8`, `ITEM-<art-id>-<item-id>-<state>` và `FOE-Z-…`; các ID ổn định, ràng đúng version/commit.

OC giữ một bảng trạng thái từ các nguồn trên (không tạo hai backlog cho cùng tệp): **chưa bắt đầu / đang làm / source đã lưu / chờ QC / lỗi / đã đạt / đã tích hợp**. Giữ phạm vi quyền như trước: nếu quyền chưa rõ thì review riêng, không công bố link mới. Cột người phụ trách, SHA nguồn/đích, báo lỗi, evidence path, thời điểm. Hai bảng progress khác nhau: code/20 màn thật + Gate A riêng; art hiện hữu 18 / 20 mới, từng pack đúng 96 frame; gear Idle 144 cặp, Run theo cấu hình hỗ trợ. Báo cáo mỗi 30 phút ở phạm vi công việc đã xác nhận, không cộng hai loại %.

Lịch ưu tiên lớp tiếp theo: sửa lỗi playtest ngăn sử dụng → placeholder/dáng/quyền → QC và integrate gói đạt → pack tiếp trong wave → concept quái vùng mới. Không giữ agent rảnh để ngâm nhánh: OC giao ngoài phạm vi xung đột; khi nhận job mới kiểm trạng thái đầu tiên để không vẽ lại asset vừa được push.
