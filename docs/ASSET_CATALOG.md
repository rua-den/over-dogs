# OverDogs • Sổ asset

P0A.5 có các ảnh tham chiếu riêng. Chưa có sprite sản xuất. Xem [quy trình](ASSET_PIPELINE.md) và [nhật ký quyết định](ART_BIBLE.md).

Mỗi phiên bản một dòng. Dùng ID ổn định dạng `od-<nhóm>-<tên>`, phiên bản `v001` tăng dần. Giữ lịch sử khi sửa. Dẫn tới tệp hoặc thư mục có thật, không đưa URL riêng tư, khóa truy cập hoặc nguồn chưa được phép công bố vào đây.

| ID | Phiên bản | Mốc | Trạng thái | Nguồn và quyền dùng | Tệp và cỡ thật | Mẫu phụ thuộc | Duyệt | QA |
|---|---|---|---|---|---|---|---|---|
| od-bg-deep-space | v001 | C12 M76–78 | Ứng viên playtest, visual GO | ImageGen một lượt sau reset; nguồn gốc và refs xác minh | [Master / board640²](../art/source/maps/deep-space-ground-2026-12-26/manifest.json) | Board M76–78; không dùng crop map gốc đã HOLD | Chưa duyệt thương mại/thiết bị thật | [Native 28 actual frames](https://github.com/rua-den/over-dogs/actions/runs/51911461373). |
| od-bg-deep-space-map | v001 | C12 M76–78 | Ứng viên playtest, visual GO | Cắt từ cùng raw, không sinh mới, flat native tint/parallax | [Map640² và crop box](../art/source/maps/deep-space-ground-2026-12-26/manifest.json) | Map C12; giữ nguyên route/UI | Chưa duyệt thương mại/thiết bị thật | [Native 6 actual maps](https://github.com/rua-den/over-dogs/actions/runs/51911461373). |
| od-item-collie-run-legacy | v001 | 26.12.2026 – Mực | Ứng viên playtest | 10 PNG nguồn đã có, giữ nguyên byte | [Layer và provenance](../game/assets/gear/border-collie/run/manifest.json) | Native body hash, 4×4 ×128px, pivot [64,115], 95ms/pose | Chưa duyệt thương mại/thiết bị | [Native validation](qa/run-wear-recovery/IMPLEMENTATION.md). |
| od-item-dachshund-run-legacy | v001 | 26.12.2026 – Lạp Xưởng | Ứng viên playtest | 10 PNG nguồn đã có, giữ nguyên byte | [Layer và provenance](../game/assets/gear/dachshund/run/manifest.json) | Native body hash, 4×4 ×128px, pivot [64,113], 95ms/pose | Chưa duyệt thương mại/thiết bị | [Native validation](qa/run-wear-recovery/IMPLEMENTATION.md). |
| od-item-pug-run-legacy | v001 | 26.12.2026 – Bánh Bao | Ứng viên playtest | 10 PNG nguồn đã có, giữ nguyên byte | [Layer và provenance](../game/assets/gear/pug/run/manifest.json) | Native body hash, 4×4 ×128px, pivot [64,113], 95ms/pose | Chưa duyệt thương mại/thiết bị | [Native validation](qa/run-wear-recovery/IMPLEMENTATION.md). |
| od-vfx-void-contact | v001 | OC005 | Ứng viên playtest | Bộ găng R01 của VOID REBIRTH, giữ nguyên atlas | [384×128, hash, credit, đăng ký](../game/assets/SOURCES.md#vfx-tiếp-xúc-oc005--od-vfx-void-contact-v001) | Tín hiệu mất HP thật | Chưa duyệt mỹ thuật/thiết bị | Kiểm tra receipt, frame và ngân sách ở `test_void_contact.gd`. |
| od-item-golden-run-legacy | v001 | Godot PC Bước 4 | Yard Bắp Run legacy | 10 PNG authored cũ byte-identical với nguồn HTML | [Native Bắp legacy Run](../art/source/native-golden-run-gear-v001/README.md) | Native 4×4, pivot [64,114], 380ms loop | Chưa duyệt hình native/thiết bị | Godot 590/590 import, [1582/1582 Yard](../art/source/native-golden-run-gear-v001/runtime-evidence/README.md), 160 pose, 64 clock samples. |
| od-item-vang-run-legacy | v001 | Godot PC pre-Gate A | Yard Vàng Run legacy | 10 PNG authored cũ byte-identical với nguồn HTML, không sinh mới | [Native Vàng legacy Run](../art/source/native-vang-run-gear-v001/README.md) | Thân Vàng exact 4×4 pose/pivot/clock | Chưa duyệt hình native/thiết bị | Godot 695/695 import + [2037/2037 Yard](../art/source/native-vang-run-gear-v001/runtime-evidence/README.md); 160 pose, 40 clips. |
| od-item-leather-vest | v001 | Godot PC pre-Gate A | Ứng viên playtest kín | Dẫn xuất pixel từ ImageGen, giữ prompt/hash | [Icon & lớp Idle Vàng/Milo](../art/source/leather-vest-v001/README.md) | 2 cún × 8 pose | Chưa duyệt thương mại | Equip/cởi/reload 28/28; chưa Run/Bite hoặc viewport máy thật |
| od-item-rain-coat | v001 | Godot PC pre-Gate A | Ứng viên playtest kín | Dẫn xuất pixel từ ImageGen, giữ prompt/hash | [Icon & lớp Idle Vàng/Milo](../art/source/rain-coat-v001/README.md) | 2 cún × 8 pose | Chưa duyệt thương mại | Godot equip/cởi/reload PASS 28/28; chưa Run/Bite hoặc viewport máy thật |
| od-foe-coc-tia | v001 | Godot PC pre-Gate A | Ứng viên playtest kín | ImageGen từ mô tả, [sổ quyền](RIGHTS_LEDGER.md) | [8 pose + nguồn](../art/source/coc-tia-v01/README.md), PNG 256×512 | Không tái tô atlas Cóc bùn | Chờ duyệt mỹ thuật/phát hành | [Linux native màn 19/20](../art/source/coc-tia-v01/proof/stages-19-20-linux.txt); chưa cap viewport máy thật |
| od-concept-foes-six-zones | v001 | Sau 60, kế hoạch | Chỉ concept | ImageGen từ chữ; chưa rõ quyền thương mại | [6 quái / master 1536×1024, prompt, hash](https://github.com/rua-den/over-dogs/tree/51fa08e7f9e80f63a63a26ec6c75af26cfd797ae/art/source/foe-concepts-regions-v01) | Roadmap sáu vùng | Chưa duyệt sản xuất | Chưa là atlas động, không thay đổi trò chơi |
| od-concept-journey | v001 | P0A.5 | Nháp | ImageGen từ mô tả, chưa đăng ảnh | Bảng sáu màn, khung cuối bị cắt | Không có tệp ảnh đầu vào | Chưa duyệt | Chưa kiểm |
| od-concept-yard | v001 | P0A.5 | Tham chiếu | ImageGen dựa trên bảng sáu màn, chưa đăng ảnh | Sân một chó, ảnh phẳng dọc | od-concept-journey v001 | Phản hồi tích cực về hướng hình | Chưa kiểm sprite |
| od-concept-yard | v002 | P0A.5-02 | Goal v1 | ImageGen, ảnh riêng | Sân sáu chó, Na có vòng chọn | od-concept-yard v001 và bảng chín giống | Chọn bố cục, giảm cỡ chó 15% | Chưa duyệt sprite |
| od-yard-clean | v001 | P0A.5-02 | Nháp | ImageGen | yard.png, nền dọc không HUD | od-concept-yard v002 | Thử nghiệm | Chờ kiểm tra trên máy |
| od-dog-run | v001 | P0A.5-02 | Nháp | ImageGen | pack.png, 1024×1536, 6 giống × 4 tư thế, lật ngang | Bảng chín giống | Thử nghiệm | 24 khung, chưa kiểm chứng bốn hướng |
| od-dog-milo | v002 | P0A.5/P0-F11 | Chờ duyệt mỹ thuật | 5 tấm ImageGen, ảnh tham chiếu riêng không đăng | [5 atlas, 72 khung và 5 nguồn OpenRaster](qa/milo-v002/README.md) | Milo vện, không phải Na; chưa thay ảnh chạy ở P0A.5-03 | Chưa duyệt sản xuất | Tái xuất, alpha, đăng ký chân và Chromium PASS; máy thật chưa kiểm |

## Gói dùng trong Xóm nhỏ P0A.5-04

| Gói | Ở đâu trong game | Nguồn, phiên bản và ranh giới |
|---|---|---|
| [Bốn nền đấu](../prototypes/p0a5-04/art/generated-yard/README.md) | Ngõ tre, Bờ mương, Bến nước, Đầu làng | 4 tranh sinh riêng, cùng lưới 5×6; [manifest và cách xuất](../prototypes/p0a5-04/art/generated-yard/manifest.json). Sân phơi và sân nhà Goal v1 không thay hình. |
| [Sổ cún và trang bị](../prototypes/p0a5-04/art/generated-dogs/README.md) | Sáu chân dung ở Sổ đàn, mười món ở Trang bị | Giữ cá thể và ảnh công khai đã chọn; icon mới là cutout từ tấm gốc. [Xem hai mẫu vòng đỏ](../prototypes/p0a5-04/art/generated-dogs/review.html) ở cỡ thật, không coi mẫu thử là mười bộ đồ đang đeo trong trận. |
| [Thư viện roster v003.1](../prototypes/p0a5-04/art/roster-v003/CATALOG.md) | Cài đặt → Thư viện 16 cún | 16/16 chân dung đã chốt giữ nguyên từng byte. Manifest v003 ghi các clip ban đầu; thư viện hiện cũng đọc bộ Idle mới từ catalog trận. Idle không đồng nghĩa có Run. [Đối chiếu từng khung](../prototypes/p0a5-04/art/roster-v003/gallery.html) không đổi đàn đang nuôi. |
| Milo + Na, bốn hướng | Sân → Chạy 4 hướng → Xem từng khung | Chuyển động trong sân và album đều dùng atlas gốc. Thư viện còn có 5 clip Milo v002 (đứng, đi, chạy, cắn, đánh dấu) với 72 khung thật, không đổi luật trận. Các clip thử chưa thay việc duyệt animation sản xuất. |
| Run thật trong sân → [Godot 4](../tools/godot-yard-run/README.md) | Na, Milo, chó cỏ trưởng thành, Golden, Border Collie, Dachshund, Pug | Godot 4.8 Linux kiểm byte nguồn, 112 crop trong suốt khác nhau và 28 hướng chạy qua vòng lặp của 7 atlas ban đầu. Các cún chưa có Run dùng Idle. |
| [Vàng con · Run](../art/source/vang-run-v1/README.md) | Sân nhà, sau bữa đầu, lúc đuổi bóng | 4 hướng × 4 pose thật, vòng 360 ms, neo [64,119]; [PNG và manifest](../prototypes/p0a5-04/art/run-v2/) nhập Godot, không dùng dáng chó lớn. Cổng và sân trước bữa đầu vẫn dùng Idle. |
| [Milo · Run thử 6 pose mỗi hướng](../tools/milo-run-r2/README.md) | Chỉ xem/nhập thử; không đổi sân hoặc bản web | Pose ngang nối mượt hơn theo so sánh mặt nạ, chính diện/sau chưa tốt hơn. Giữ bản Milo cũ để chơi và lưu nguồn dựng lại trong repo. |

Xem [bằng chứng chạy](../prototypes/p0a5-04/tests/CLASSIC_MVP.md). Việc đã tích hợp ảnh vào prototype không thay quyết định duyệt mỹ thuật; chưa có số liệu cảm giác hoặc hiệu năng trên điện thoại vật lý.

## Hồ sơ chi tiết khi cần

- Mục đích, nơi hiển thị, mốc và biến thể. Nếu là chó, ghi giống, tuổi, dáng, hướng và biểu cảm.
- Tệp gốc, cách tạo, công cụ, tham chiếu và tình trạng quyền sử dụng. Với hình tạo bằng AI, ghi mô tả có thể dùng lại và phần đã chỉnh bằng tay.
- Kích thước nguồn, kích thước hiển thị, palette, lớp, điểm neo, thứ tự vẽ và thời gian từng khung nếu có.
- ID phụ thuộc kèm phiên bản, quyết định duyệt, ảnh thử ở cỡ thật, kết quả QA, điều chưa kiểm chứng và cách xuất lại.

### Nhạc và phản hồi bản thử

[Ngân hàng âm thanh Xóm nhỏ v001](../tools/original-media-v1/README.md): ba vòng nhạc gốc (sân, đường đi, trận), bảy âm báo và hiệu ứng điểm ảnh nhỏ tại nhân vật. Có nguồn dựng, Ogg dùng lại cho Godot và biên bản kiểm trên Linux. **Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật.**

## Biểu tượng ứng dụng OverDogs · Milo

Logo dùng chính Milo Welsh Corgi Cardigan vện đã nhập vào game, không dùng Vàng, ảnh vẽ lại hay tài nguyên ngoài. Nguồn `game/assets/sprites/milo_idle.png`, SHA-256 `3cde1b5cee9eacb7e53a74ae522d117c52a6f1777fd43e4c23d478d69106934d`; catalog Idle xác định khung down đầu ở (0, 0), ô 256×256. Crop viền trong suốt của ô, scale nearest-neighbor vừa 352×352, căn giữa nền xanh thương hiệu cũ `#2f6b55` trên canvas RGB 432×432. Giữ cả tai, vệt trắng, chân và đuôi Milo; không đổi pixel art gốc.

Tái tạo từ thư mục gốc repo (ImageMagick 7):

```sh
magick game/assets/sprites/milo_idle.png -crop 256x256+0+0 +repage -trim +repage \
  -filter point -resize 352x352 -background '#2f6b55' -gravity center \
  -extent 432x432 -alpha remove -alpha off -define png:color-type=2 game/assets/icon.png
```

Project Godot dùng cùng `res://assets/icon.png` cho icon và ảnh khởi động; Web export sinh favicon và Apple touch icon từ nguồn này. Không đổi ảnh hay chuyển động của Milo trong trận.

### Hồ sơ kỹ năng cún

[12 biểu tượng hiệu ứng kỹ năng](visual/DOG_SKILL_ICON_SOURCES.md) dùng lại tài nguyên VOID REBIRTH; OC008 dùng khóa mốc OverDogs mới, giữ tệp khóa Void gốc để đối chiếu nguồn. Ô mốc chỉ xem, không mua kỹ năng.

### OC008 Illustrated UI pictograms

[Original 45-icon family](visual/OC008_ICON_ART.md): replacement vector shapes, no third-party paths, intentional original Kenney HUD and Void special skill art retained.

### OC009 Soft rounded HUD

[Rounded HUD adaptations](visual/OC009_SOFT_ROUNDED_HUD.md): curved button/card outlines, softer state panels and rounded HP/ATB backing; same source license, icons, hit targets and gameplay.

## Terrains độc lập · Chapter 12, 4–6 · 26/12/2026

C12 patch007 đã hợp nhất và live; C4/C5/C6 là bản đề cử patch008. Mỗi chương đúng một master ImageGen gốc, nguồn/prompt/hash trong repo, board và map dùng hai crop khác nhau nhưng chung master. Không sửa cơ chế, cảnh báo, đội hình, dữ liệu lưu hay thưởng. Final gate của ba chương còn chờ, không cam kết thử trên điện thoại thật/Windows/gamepad.

| Chương | Board (các màn) | Map | Duyệt |
|---|---|---|---|
| [12 · Không gian sâu](../art/source/maps/deep-space-ground-2026-12-26/ART-BRIEF.md) | `ground-khong-gian-sau.webp` (76–78) | `map-khong-gian-sau.webp` | patch007; native/QA GO |
| [4 · Kho thóc](../art/source/maps/kho-thoc-ground-2026-12-26/ART-BRIEF.md) | `ground-kho-thoc.webp` (31–40) | `map-kho-thoc.webp` | [26 ảnh native](https://github.com/rua-den/over-dogs/actions/runs/51912968479); Design/QA visual GO, final gate pending |
| [5 · Ruộng ngô](../art/source/maps/ruong-ngo-ground-2026-12-26/ART-BRIEF.md) | `ground-ruong-ngo.webp` (41–50) | `map-ruong-ngo.webp` | [26 ảnh native](https://github.com/rua-den/over-dogs/actions/runs/51914580312); Design/QA visual GO, final gate pending |
| [6 · Giếng cổ](../art/source/maps/gieng-co-ground-2026-12-26/ART-BRIEF.md) | `ground-gieng-co.webp` (51–60) | `map-gieng-co.webp` | [28 ảnh native](https://github.com/rua-den/over-dogs/actions/runs/51915726398); Design/QA visual GO, final gate pending |

## C7 Đồng nước · in-review art candidate

[Source and exact correction archive](../art/source/maps/dong-nuoc-ground-2026-12-26/ART-BRIEF.md): board `ground-dong-nuoc.webp` and map `map-dong-nuoc.webp` M61–63. C4–6 are now qualified patch008 main (d56bbf3); C7 corrected preview [native 26 frames/669 checks](https://github.com/rua-den/over-dogs/actions/runs/51918113365) independently GO, final flag/EN320 CTA and combined campaign batch native qualification pending. No new rules or progress claims.

## C8 Đô thị · in-review art candidate

[Source and manifest](../art/source/maps/do-thi-ground-2026-12-26/ART-BRIEF.md): M64–66 Board and Map distinct urban shutter/awning, independently approved [22 real native frames](https://github.com/rua-den/over-dogs/actions/runs/51919714571), final isolated flag/CTA reflow and exact late-batch gate pending. C7 isolated final actual [26 frames](https://github.com/rua-den/over-dogs/actions/runs/51918890978) and [strict EN320 first/replay CTA](https://github.com/rua-den/over-dogs/actions/runs/51918890987) passed without UI code change. Not yet shipping combined late batch.

## C9 Liên vùng · in-review candidate

[Chapter base](../art/source/maps/lien-vung-ground-2026-12-26/ART-BRIEF.md): approved mountain Map M67–69 + default Board M67. [Distinct coastal override](../art/source/maps/lien-vung-ven-bien-ground-2026-12-26/ART-BRIEF.md): separately generated shared Board M68 lagoon/M69 lighthouse, both native crops independently GO with actual [30-frame proof](https://github.com/rua-den/over-dogs/actions/runs/51921493836), mapping existing override IDs preserved. C9 flag false candidate only; final reflow/native exact gate pending. C7+C8 final targeted QA already GO; full late-batch gate remains pending.

## C10 Mạng tiếp sức · in-review candidate

[Chapter base](../art/source/maps/mang-tiep-suc-ground-2026-12-26/ART-BRIEF.md): actual approved port depot Map M70–72 and default M70 Board. Distinct [M71 Trạm băng](../art/source/maps/tiep-suc-tram-bang-ground-2026-12-26/ART-BRIEF.md) and [M72 Đài tín hiệu](../art/source/maps/tiep-suc-dai-tin-hieu-ground-2026-12-26/ART-BRIEF.md) Board-only assets, independently actual both widths GO, separate original masters; existing stage override IDs preserved. C10 flag false only in candidate, final actual reflow/native targeted pending. C7–9 targeted/visual fully GO. No mechanics or save changes.

## C11 Phòng tuyến quỹ đạo · complete campaign candidate

[Base/Map](../art/source/maps/phong-tuyen-quy-dao-ground-2026-12-26/ART-BRIEF.md) và [cảnh riêng M74 Vành đai vệ tinh](../art/source/maps/quy-dao-vanh-dai-ground-2026-12-26/ART-BRIEF.md): native Map M73–75/default Board M73/M75 và riêng Board M74 đều được Design/QA/Advisor duyệt. Bản map crop đầu HOLD lưu nguyên, sửa bằng chính ảnh gốc. [30 ảnh thật M74/các màn còn lại](https://github.com/rua-den/over-dogs/actions/runs/51926221194). C7–11 candidate patch009 hoàn tất art campaign 78/78 stage paths, 12 chapters have no temporary flags in candidate; full exact QA+reflow+export còn chờ. Tháp đèn, foe sprites and dog motion/wear remain separate backlog.


## Ốc bươu regular v001 · native preview pending

[Original source and calibrated derivative](../art/source/foes/oc-buou-v001/ART-BRIEF.md), Design approved for native preview only. Ten existing stage IDs M21–30; no new encounter, no boss alias, no attack animation claim. Actual native and Web gates pending.


## Rắn nước regular v001 · native preview pending

[Original source/derivative](../art/source/foes/ran-nuoc-v001/ART-BRIEF.md), source and exact native-size contact independently Design GO for actual Godot preview. 15 existing stage IDs M41–59,19 initial placements, no leader alias or combat/map changes. Actual native/pack release gates pending.
