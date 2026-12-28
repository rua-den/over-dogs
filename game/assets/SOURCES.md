# Nguồn asset trong game/assets

Các tài nguyên kế thừa được chép nguyên byte trừ khi từng dòng ghi rõ có master mới. Trạng thái theo [sổ asset](../../docs/ASSET_CATALOG.md); không tệp nào được ghi là đã duyệt sản xuất.

| Tệp | Nguồn | Trạng thái |
|---|---|---|
| sprites/vang-battle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/vang-battle.png | Sổ asset không có dòng riêng; thuộc bộ Idle mới của catalog trận (nhắc ở "Thư viện roster v003.1": "Idle không đồng nghĩa có Run"). Không ghi duyệt sản xuất |
| sprites/vang-battle_run.png | prototypes/p0a5-04/art/run-v2/vang-battle.png | "Vàng con · Run": atlas 4 hướng x 4 pose; sổ asset không ghi duyệt mỹ thuật |
| sprites/vang-battle_run.json | prototypes/p0a5-04/art/run-v2/vang-battle.json | Metadata của Run Vàng con |
| sprites/border-collie_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/lab/border-collie.png | Thư viện roster v003.1: chân dung đã chốt, clip Idle không được ghi là duyệt |
| sprites/golden-retriever_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/lab/golden-retriever.png | Như trên |
| sprites/dachshund_idle.png | prototypes/p0a5-04/art/battle-idle-v1/dachshund.png | Bộ Idle của catalog trận; battle-idle-v1/DESIGN-B.md: "chưa duyệt thành asset sản xuất" |
| sprites/milo_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/milo/idle.png | od-dog-milo v002: "Chờ duyệt mỹ thuật", chưa duyệt sản xuất |
| sprites/milo_run.png | prototypes/p0a5-04/art/roster-v003/atlas/milo/run.png | od-dog-milo v002: "Chờ duyệt mỹ thuật", chưa duyệt sản xuất |
| sprites/milo_bite.png | prototypes/p0a5-04/art/roster-v003/atlas/milo/bite.png | od-dog-milo v002: "Chờ duyệt mỹ thuật", chưa duyệt sản xuất |
| sprites/rat_idle.png | prototypes/p0a5-04/art/battle-idle-v1/rat.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/beetle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beetle.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/crow_idle.png | prototypes/p0a5-04/art/battle-idle-v1/crow.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/bog-toad_idle.png | prototypes/p0a5-04/art/battle-idle-v1/bog-toad.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/coc-tia_idle.png | [Master, prompt và hồ sơ Cóc Tía v01](../../art/source/coc-tia-v01/README.md) | Tạo mới bằng ImageGen, atlas riêng cho trùm ở màn 19–20; bản playtest kín, chưa duyệt phát hành. |
| sprites/wisp_idle.png | prototypes/p0a5-04/art/battle-idle-v1/wisp.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/root-guardian_idle.png | prototypes/p0a5-04/art/battle-idle-v1/root-guardian.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/kiln-crab_idle.png | prototypes/p0a5-04/art/battle-idle-v1/kiln-crab.png | Bộ Idle của catalog trận; sổ asset không có dòng riêng, không ghi duyệt |
| sprites/idle-catalog.json | prototypes/p0a5-04/battle/idle-catalog.json | Dữ liệu khung, hướng, điểm neo |
| sprites/roster-manifest.json | prototypes/p0a5-04/art/roster-v003/canonical-manifest.json | Dữ liệu clip run/bite của Milo |
| bg/san-phoi.webp | prototypes/p0a5-04/battle/assets/od-san-phoi_v001-play.webp | od-san-phoi v001, bản chơi; sổ asset chỉ ghi "Sân phơi và sân nhà Goal v1 không thay hình", không ghi trạng thái duyệt |
| icon.png | cắt từ prototypes/p0a5-04/art/battle-idle-v1/vang-battle.png, ghép nền xanh | Icon tạm để thử APK, chưa duyệt |
| fonts/regular.woff | prototypes/p0a5-04/ui/fonts/regular.woff | Yard Sans (tập con Noto Sans 2.004), SIL OFL 1.1; không thuộc sổ asset |
| fonts/bold.woff | prototypes/p0a5-04/ui/fonts/bold.woff | Như trên |
| fonts/OFL.txt | prototypes/p0a5-04/ui/fonts/OFL.txt | Giấy phép phông |
| sprites/samoyed_idle.png | prototypes/p0a5-04/art/battle-idle-v1/samoyed.png | Bộ Idle của catalog trận (battle-idle-v1), thử nghiệm, chưa duyệt |
| sprites/phu-quoc_idle.png | prototypes/p0a5-04/art/battle-idle-v1/phu-quoc.png | Bộ Idle của catalog trận (battle-idle-v1), thử nghiệm, chưa duyệt |
| sprites/poodle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/poodle.png | Bộ Idle của catalog trận (battle-idle-v1), thử nghiệm, chưa duyệt |
| sprites/pug_idle.png | prototypes/p0a5-04/art/battle-idle-v1/pug.png | Bộ Idle của catalog trận (battle-idle-v1), thử nghiệm, chưa duyệt |
| sprites/beagle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beagle.png | Bộ Idle của catalog trận (battle-idle-v1), thử nghiệm, chưa duyệt |
| sprites/siberian-husky_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/lab/siberian-husky.png | Atlas Idle thư viện roster v003.1; không ghi duyệt |
| sprites/pembroke-corgi_idle.png | prototypes/p0a5-04/art/roster-v003/atlas/lab/pembroke-corgi.png | Atlas Idle thư viện roster v003.1; không ghi duyệt |
| sprites/samoyed_run.png | prototypes/p0a5-04/art/run-v2/samoyed.png | Bản Run thử của run-v2; sổ asset không ghi duyệt |
| sprites/samoyed_run.json | prototypes/p0a5-04/art/run-v2/samoyed.json | Metadata của Run |
| sprites/phu-quoc_run.png | prototypes/p0a5-04/art/run-v2/phu-quoc.png | Bản Run thử của run-v2; sổ asset không ghi duyệt |
| sprites/phu-quoc_run.json | prototypes/p0a5-04/art/run-v2/phu-quoc.json | Metadata của Run |
| sprites/poodle_run.png | prototypes/p0a5-04/art/run-v2/poodle.png | Bản Run thử của run-v2; sổ asset không ghi duyệt |
| sprites/poodle_run.json | prototypes/p0a5-04/art/run-v2/poodle.json | Metadata của Run |
| sprites/siberian-husky_run.png | prototypes/p0a5-04/art/run-v2/siberian-husky.png | Bản Run thử của run-v2; sổ asset không ghi duyệt |
| sprites/siberian-husky_run.json | prototypes/p0a5-04/art/run-v2/siberian-husky.json | Metadata của Run |
| sprites/pembroke-corgi_run.png | prototypes/p0a5-04/art/run-v2/pembroke-corgi.png | Bản Run thử của run-v2; sổ asset không ghi duyệt |
| sprites/pembroke-corgi_run.json | prototypes/p0a5-04/art/run-v2/pembroke-corgi.json | Metadata của Run |
| sprites/beagle_run.png | prototypes/p0a5-04/art/run-v2/beagle.png | Bản Run thử của run-v2; sổ asset không ghi duyệt |
| sprites/beagle_run.json | prototypes/p0a5-04/art/run-v2/beagle.json | Metadata của Run |
| sprites/border-collie_run.webp | prototypes/p0a5-04/art/run/border-collie.webp | Bản Run đang dùng ở sân web; catalogue ghi pivot null (chưa đo), điểm neo trong game đo từ đáy alpha |
| sprites/golden-retriever_run.webp | prototypes/p0a5-04/art/run/golden-retriever.webp | Bản Run đang dùng ở sân web; catalogue ghi pivot null (chưa đo), điểm neo trong game đo từ đáy alpha |
| sprites/dachshund_run.webp | prototypes/p0a5-04/art/run/dachshund.webp | Bản Run đang dùng ở sân web; catalogue ghi pivot null (chưa đo), điểm neo trong game đo từ đáy alpha |
| sprites/pug_run.webp | prototypes/p0a5-04/art/run/pug.webp | Bản Run đang dùng ở sân web; catalogue ghi pivot null (chưa đo), điểm neo trong game đo từ đáy alpha |
| audio/hit.ogg | prototypes/p0a5-04/presentation/audio/hit.ogg | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| audio/equip.ogg | prototypes/p0a5-04/presentation/audio/equip.ogg | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| audio/windup.ogg | prototypes/p0a5-04/presentation/audio/windup.ogg | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| audio/victory.ogg | prototypes/p0a5-04/presentation/audio/victory.ogg | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| audio/defeat.ogg | prototypes/p0a5-04/presentation/audio/defeat.ogg | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| bg/san-nha.png | prototypes/p0a5-03/yard.png | Sân nhà Goal v1; Art Bible ghi đã chọn bố cục sân và HUD (21/12/2026), chưa phải duyệt asset sản xuất |
| audio/yard.ogg, map.ogg, feed.ogg, ball.ogg | prototypes/p0a5-04/presentation/audio | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| portraits/vang-battle.webp | prototypes/p0a5-04/art/generated-dogs/portraits/vang.webp | Chân dung Vàng con; không ghi duyệt sản xuất |
| portraits/*.webp còn lại | prototypes/p0a5-04/art/roster-v003/<giống>-v*.webp | Chân dung roster v003.1: "owner-confirmed static appearance only" |
| gear/<art>/*.png | prototypes/p0a5-04/art/gear-{vang,collie,dachshund,golden,milo,pug}-idle-v1 | Lớp đồ khớp dáng Idle của 6 cún; bản thử, không ghi duyệt |
| gear/icon/*.webp | prototypes/p0a5-04/art/generated-dogs/gear | Biểu tượng 10 món; bản thử, không ghi duyệt |
| bg/map-1.webp, bg/map-2.webp | prototypes/p0a5-04/art/generated-yard/ngo-tre.webp, bo-muong.webp | od-ground-ngo-tre, od-ground-bo-muong; nền bản đồ, không ghi duyệt sản xuất |
| audio/battle.ogg | prototypes/p0a5-04/presentation/audio/battle.ogg | Ngân hàng âm thanh Xóm nhỏ v001: "Bản thử, chưa duyệt cảm nhận âm thanh trên điện thoại thật" |
| bg/ground-ngo-tre.webp, ground-bo-muong.webp, ground-ben-nuoc.webp, ground-dau-lang.webp | prototypes/p0a5-04/art/generated-yard/<cùng tên, không có "ground-"> | od-ground-*, nền trận; không ghi duyệt sản xuất |
| gear/icon/leather-vest.svg, rain-coat.svg | SVG viết tay trong repo | Icon cũ để dự phòng; Áo mưa và Áo da ưu tiên WebP mới. |
| gear/icon/rain-coat.webp, gear/{vang-battle,milo}/rain-coat.png | [Áo mưa v001](../../art/source/rain-coat-v001/README.md), dẫn xuất pixel từ ImageGen có prompt/hash | 2 cún × 8 pose Idle, chưa có lớp Run/Bite, chỉ playtest kín. |
| gear/icon/leather-vest.webp, gear/{vang-battle,milo}/leather-vest.png | [Áo da v001](../../art/source/leather-vest-v001/README.md), dẫn xuất pixel từ ImageGen có prompt/hash | 2 cún × 8 pose Idle, chưa có lớp Run/Bite, chỉ playtest kín. |
| gear/vang-battle/run/*.png | [Native Vàng legacy Run gear v001](../../art/source/native-vang-run-gear-v001/README.md), exact 10 authored HTML layers reused | 10 món × 16 pose native import, đã gắn Yard bằng draw-plan khớp body; hai áo mới không có Run. Quyền theo nguồn cũ, private. |
| gear/golden-retriever/run/*.png | [Native Bắp legacy Run gear v001](../../art/source/native-golden-run-gear-v001/README.md), exact 10 authored HTML overlays | 160 pose nguồn khớp body hash; native pivot [64,114], 95ms×4, chưa gắn renderer. Quyền theo nguồn cũ, private. |

- Sân lò gốm (chương 3, chơi thử kín): `bg/san-lo-gom.webp` chép nguyên byte từ `prototypes/p0a5-04/art/generated-yard/san-lo-gom.webp` (SHA-256 `04582a6b7d84a3728e7a87f2d4d27c6824a2afbcf30eea71cfadd9a03174d4ec`). Nguồn [kiln-sidequest-v1](../../art/source/kiln-sidequest-v1/README.md). Cua Gốm dùng atlas kiln-crab có sẵn; Ốc bươu và Ốc Mẹ tạm dùng Bọ sừng, chưa có atlas riêng. Không đổi quyền công bố.

Kho thóc (31–40, bản nội bộ): dùng lại đúng nền đang có `bg/san-phoi.webp` cho bản đồ và bàn. Dơi dùng atlas quạ; Vua Chuột dùng atlas chuột, cỡ và sắc phân biệt ở trận. Bao thóc là hình học UI native, không phải tranh hoàn thiện. Chưa tạo art mới và không thay đổi quyền phát hành.

Đồng nước (61, mẫu nội bộ): nền trận dùng lại chính xác `bg/ground-ben-nuoc.webp`; bản đồ dùng fallback đã có. Bọ bèo dùng atlas Bọ sừng (`beetle`), Cò Sương dùng atlas quạ (`crow`). Dòng chảy là ký hiệu hình học native, không phải tranh mới. Chưa có art riêng hay đổi quyền phân phối.

62–63 cùng nguồn Đồng nước: 62 dùng cọc native hiện hữu, 63 Lươn Mang Lưới tạm dùng atlas Cóc Tía, vây V và dấu cột lướt là trình bày hình học native. Không sinh asset mới, không đổi quyền dùng.

Đô thị 64 Chợ sớm (pilot nội bộ): nền map/trận dùng lại `bg/san-phoi.webp`. Bướm Đèn dùng atlas quạ (`crow`), Cua Sắt dùng Cua Gốm (`kiln-crab`). Ô đèn là ký hiệu tròn/tia native, lớp marker không nhận click đặt trên token nhưng dưới hiệu ứng/điều khiển. [Nguồn, hash và kế hoạch art tạm](../../docs/qa/post60/zu/PLAN.md). Không thêm ảnh mới/đổi quyền dùng.

Đô thị 65–66: dùng lại nền sân phơi, Cua Gốm, quạ và Cóc Tía (`coc-tia`) tạm cho Nhện Cáp. Cọc, hai trụ dây, vùng gạch chéo cảnh báo và tia nối hai trụ là ký hiệu/hình học native; không phải art Nhện Cáp hoàn thiện. Quyền giữ nguyên, không sinh audio/tranh mới.

Liên vùng 67 Đèo mây (pilot nội bộ): nền map/trận nguồn `bg/ground-dau-lang.webp`; Bọ Kèn Gió dùng atlas bọ (`beetle`), Cua San Hô dùng Cua Gốm (`kiln-crab`), Cò Sương dùng quạ (`crow`). Mũi tên hướng gió, vùng báo và vệt thổi là hình học native (không phải tranh hoàn thiện). [Nguồn/hash/kế hoạch](../../docs/qa/post60/zn/PLAN.md). Không có mới audio/ảnh/quyền công bố.

Liên vùng 68–69: dùng lại nền nước `bg/ground-ben-nuoc.webp` đã có, atlases Cua Gốm, bọ, quạ, Cá Đuối Mùa Gió dùng tạm Cóc Tía. Ký hiệu vây/điệu nghiêng và mũi tên là native presentation; không phải sprite Cá Đuối hoàn thiện. Không đổi quyền dùng/không thêm audio.

Z-W 70 Cảng trung chuyển (pilot nội bộ): map/trận dùng lại `bg/ground-ben-nuoc.webp`, Bọ Gương dùng atlas Bọ sừng (`beetle`), Sứa Đèn dùng Lửa ma (`wisp`), Cua San Hô dùng Cua Gốm. Dấu ngoặc sườn hiện tại và ba chấm sườn kế, hiệu ứng phản sáng là native presentation (không phải tranh mới). [Nguồn/hash](../../docs/qa/post60/zw/PLAN.md). Không thêm audio/asset/quyền.

Z-W 71–72: `bg/san-lo-gom.webp`/ `bg/san-phoi.webp` tạm cho trạm băng/đài tín hiệu; Cự Giáp Cực Quang atlas Hộ Vệ Đa Cổ (`root-guardian`), Bọ Gương bọ, Sứa Đèn lửa ma, Cua San Hô Cua Gốm. Marker giáp gương dùng cùng hình học; không art/âm thanh mới, quyền giữ nguyên.

Z-O 73 Bệ phóng (pilot nội bộ): nền map/trận `bg/san-phoi.webp` dùng lại; Bọ Từ atlas Bọ sừng (`beetle`), Sứa Quỹ Đạo Lửa ma (`wisp`), Cua San Hô Cua Gốm. Vòng neo, mũi tên hướng vào và footprint từ trường là native geometry, không phải không trọng lực/hình mới. [Nguồn/hash](../../docs/qa/post60/zo/PLAN.md). Không thêm audio/art/quyền.

Z-O 74–75: nền `bg/san-lo-gom.webp`/ `bg/san-phoi.webp` tạm; boss Kén Nhật Thực atlas Hộ Vệ Đa Cổ (`root-guardian`), Sứa Quỹ Đạo và Bọ Từ/Cua San Hô các atlas cũ. Vòng/mũi tên từ trường và nền gạch xanh vùng che là native code geometry, không art hoặc audio mới, quyền giữ nguyên.

Z-S 76 Vườn bào tử (pilot nội bộ): `bg/san-lo-gom.webp` tạm cho map/nền; Bào Tử Sao và Bào Tử Con dùng atlas `wisp`, Bọ Vỏ Trăng atlas `beetle`, Sứa Quỹ Đạo hình cũ. Diamond rỗng/đã báo, spawn cue là hình học/hiệu ứng native, không phải art mới. [Bảng nguồn/hash](../../docs/qa/post60/zs/PLAN.md). Không thay đổi quyền; không sinh audio/art mới.

## Giao diện và âm thanh trận đấu · 25/12/2026

- Bát cơm từ `prototypes/p0a5-04/art/rice-bowl-v001.svg`. Các nét chân, bản đồ, đồng hồ, cờ, túi, dấu chọn và cài đặt từ `art/source/ui/v001/svg`, đổi màu cho nền xanh. Các biểu tượng chỉ số và trạng thái còn lại dùng hình học SVG trong `ui/icons`.
- `audio/bark.ogg` là tiếng cún tạo bằng Sound cho OverDogs, cắt khoảng lặng, xuất mono 32 kHz. Dùng cho kỹ năng sủa, lùa đàn và che bạn. Không kèm dữ liệu tiếp tục tạo âm thanh.

## VFX tiếp xúc OC005 · od-vfx-void-contact v001

Credit: **rua-den / VOID REBIRTH**, bộ găng W2 (R01). [Atlas nguồn](https://github.com/rua-den/void-rebirth/blob/c6885eee2aead63ef62a58c78d97203f46551fb6/assets/vfx/w2_active/gloves.png) được chép nguyên byte thành `game/assets/vfx/void_gloves_contact.png`; SHA-256 `8b60c66b3335d94752d9eac55bcde28c3c9e7512c8407e93fa55a672bb2a619d`. [Provenance từng khung](https://github.com/rua-den/void-rebirth/blob/c6885eee2aead63ef62a58c78d97203f46551fb6/docs/visual/art_candidates/vfx_gloves_active/r01/PROVENANCE.md): 3 keyframe ImageGen độc lập, không pixel bên thứ ba, không kết luận cấp phép thương mại. [Đăng ký nguồn](https://github.com/rua-den/void-rebirth/blob/c6885eee2aead63ef62a58c78d97203f46551fb6/game/presentation/fx/active_skill_art.gd): 3 ô 128×128 ngang, pivot giữa, 40/80/80 ms. Không lấy audio, shader, mã chiến đấu hoặc art khác.

Chỉ mất HP thật mới có cụm sáng, neo ở sườn mục tiêu và giữ khoảng cách với dải HP/ATB 15 px. Không thêm node: dùng chung node số mất máu, 1 lệnh vẽ texture, giới hạn 3 cụm kể cả chờ tới nhịp chạm. Web bật giảm chuyển động không hiện cụm này; số HP vẫn đủ. Lượt chạy/tiếp đất không bị mất máu chỉ có dấu chân/vòng bụi. Hồi dùng tim và dấu cộng, khiên dùng huy hiệu và hai cung, thanh lượt dùng góc nhọn lên/xuống: đều hình học OverDogs đã có, tinh gọn để không nhầm với mất máu. Không đổi giờ chạm, luật hay SFX.

## HUD OC007

Kenney UI Pack 2.0 (CC0-1.0), four verified original SVGs and color-only derivatives. [License](hud/kenney-ui-pack/LICENSE.txt), [source hashes and provenance](../../docs/visual/OC007_FREE_HUD.md).

## OC008 illustrated controls

45 original OverDogs vector pictograms under `ui/icons`, not generated from third-party glyphs. [Art and source change report](../../docs/visual/OC008_ICON_ART.md) and exact SHA-256 [ledger](../data/ui-icon-art-v2.json).

## OC009 rounded HUD

The OC007 CC0 original asset files/notice remain exact. Current skin shapes and rounded meter are the project-authored curves documented in [OC009](../../docs/visual/OC009_SOFT_ROUNDED_HUD.md); no additional art pack imported.

## Recovery of native Run wear layers (Collie, Dachshund, Pug) · 26/12/2026

Thirty authored PNGs are copied byte-for-byte from `prototypes/p0a5-04/art/gear-{collie,dachshund,pug}-run-v1/`; no generated art or replaced dog bodies. Each ten-item bank registration in `gear/{border-collie,dachshund,pug}/run/manifest.json` contains exact source layer hashes, source manifest digest and native body SHA, verified original four faces × four cells. Native 128px cell, anchor (64,115) for Mực, (64,113) for Lạp and Bánh Bao; four 95ms frames unchanged. Historical classic Milo incompatible with v002 and intentionally not used. Existing normal Idle and all gameplay/stat/save behavior unchanged. [Plan, receipt and qualification](../../docs/qa/run-wear-recovery/IMPLEMENTATION.md). Playtest candidate; commercial/physical device approval not asserted.

## Chapter 12 – Deep Space ground preview, 26/12/2026

`bg/ground-khong-gian-sau.webp`: genuine ImageGen after reset from the three existing authorized native terrain references. Original 1254×1254 RGB PNG, raw master/prompt/provenance in [source folder](../../art/source/maps/deep-space-ground-2026-12-26/ART-BRIEF.md); uniform Lanczos to 640×640 RGB, lossless WebP (307,140 bytes, SHA-256 `7e1908f2c168c8dc4c3b2a2411eb41b33f8718c27f84e9c4afcb7081ddd430f7`). Board-only approved source plate for M76–78; shared map crop originally held on actual native screenshot review. No rules, terrain indicators, foe silhouettes, motion, save or payout changed. Playtest candidate only.

Deep Space map-only corrective derivative `bg/map-khong-gian-sau.webp`: same raw master crop box (994,0,1254,260), 260×260 native source, uniform 640×640 Lanczos lossless WebP; SHA-256 `76305c4d8ee60ba6cb04a313b075e5ea2e53761dc58979b02afa795d0385f57b`. Original full ground approved by reviewers on native board; initial map crop rejected because native parallax removed all distinctive upper-edge motifs. No additional ImageGen, tint/geometry/layout unchanged; actual corrected native map GO at both widths. C12 temporary flag cleared only after independent dual-role visual QA; final suite and web release remain separate.

## Kho thóc Chapter 4 ground and map preview, 26/12/2026

Genuine one-call ImageGen with exact existing san-phoi/san-lo-gom/ground-ngo-tre RGB refs. [Raw master, prompt and crop detail](../../art/source/maps/kho-thoc-ground-2026-12-26/ART-BRIEF.md). Full 1254² source uniformly resized 640² Lanczos lossless board `bg/ground-kho-thoc.webp`, SHA256 `85d9d0b65c49a6dc6740791faa78d5ecfdee20d7d86f55513434ec9c8821ae37`; map-only 500² crop from same master at (754,0,1254,500) then 640² uniform lossless `bg/map-kho-thoc.webp`, SHA256 `addca9f3f590dea8ad47d478b600c6bcf6c7eb6d5b783b68d69c0914f9b13b1c`. C4 M31–40 approved by Design and independent QA after native Board+Map preview; final exact combined suite/frames pending. Preserve existing original M4 override, combat indicators and all mechanics. No extra generator call.

## Ruộng ngô Chapter 5 ground and map preview, 26/12/2026

Genuine one-call ImageGen using three existing authorized native references, exact [raw master / prompt / refs](../../art/source/maps/ruong-ngo-ground-2026-12-26/ART-BRIEF.md). Board `bg/ground-ruong-ngo.webp` from full 1254² source, 640² Lanczos RGB lossless WebP SHA256 `4c7cf36aa457d567b5110a36a17e23a079bece2082255bab04443f7525c7f6a8`. Map-only 400² source crop at (854,0,1254,400) → 640² lossless `bg/map-ruong-ngo.webp`, SHA256 `d8eb60861341bc1c4984d75d437944879926d0bb3d923d9bf0dc94faeed1a4d8` (same generated master, no extra gen). C5 M41–50 approved by Design and independent QA after native Board+Map preview; final exact combined suite/frames pending. Board rule, concealment and hold/scare indicators preserved; no gameplay/economy/input changes.

## Giếng cổ Chapter 6 ground and map preview, 26/12/2026

Genuine one-call ImageGen using three existing authorized native terrain references; [raw master / prompt / refs](../../art/source/maps/gieng-co-ground-2026-12-26/ART-BRIEF.md). Board `bg/ground-gieng-co.webp` full source 1254²→640² uniform Lanczos RGB lossless WebP SHA256 `d3dcb9006bd32aa4ee5b73e94697991a66fb33c75eac9b0c7816c44566aa2304`. Map-only 320² same-source crop (934,0,1254,320) →640² lossless `bg/map-gieng-co.webp`, SHA256 `b93ffb2b702339078d61e329fbb923300f3d5e4eb9a93a380b3701e582a46229`. C6 M51–60 approved by Design and independent QA after native Board+Map preview; final exact combined suite/frames pending. Preserve native range penalty, hold stakes, windup/sweep warning, all combat/reward/save/input. No extra gen.

## Đồng nước Chapter 7 ground and map preview, 26/12/2026

Genuine one-call ImageGen from three existing authorized native terrain refs, isolated source pending patch008. [Raw master, prompt/refs and manifest](../../art/source/maps/dong-nuoc-ground-2026-12-26/ART-BRIEF.md). Full 1254² source to 640² uniform Lanczos lossless RGB WebP, board `bg/ground-dong-nuoc.webp`, SHA256 `66246357d004b1af36d812b11227ef5a438c91c8cb4e22cefd56a733bc0459d0`. Map-only second 260² same-source crop (854,0,1114,260) →640² `bg/map-dong-nuoc.webp` SHA256 `fac3889d38215d3fa35e2fcbb55420d54def1e7e0b2d2c62650e905185644ba5`. Initial preview Board GO; Map HOLD (M61 cropped away water/rope). Old map derivative archived, second targeted same-source crop passed actual native Board+Map review by Design and independent QA. C7 M61–63 flag false, isolated exact 4511be7 final native 26+4 frames GO, EN320 actual CTA fully visible and both first/replay pointer entries, exact 39 trace cases and broad checks; pending combined release. Current arrows, hold, net warn/surge remain authored native overlays; no mechanics/economy/input/save changes. EN320 known CTA clipping measured separately; final flag clearance followed by strict actual reachability gate.

## Đô thị Chapter 8 ground and map preview, 26/12/2026

One genuine native ImageGen call from three existing authorized native terrain refs; [raw source, prompt and manifest](../../art/source/maps/do-thi-ground-2026-12-26/ART-BRIEF.md). Board `bg/ground-do-thi.webp`: full 1254² →640² uniform RGB Lanczos lossless WebP SHA256 `a805857b104d7bdde8183f1eb86b7ddb11b8aff24cc9150271e4bbc43a7d799f`. Map-only 280² same source crop (974,0,1254,280) →640² `bg/map-do-thi.webp` SHA256 `f867b55605f2846798a8e3ff1d08a8631875aec7b3ec66dfaa1f880913304b1e`. C8 M64–66 final actual Board+Map GO, exact 78 C7+C8 traces, strengthened route tests and broad native scope pass; pending combined release. Existing blocked cells/light tiles/hold/cable poles/warning and strike remain authored native truth; no mechanics/save/economy/input changes. No extra gen.

## Liên vùng Việt Nam Chapter 9 upland base and chapter map preview, 26/12/2026

One genuine native ImageGen call from existing authorized project refs; [raw, prompt+manifest](../../art/source/maps/lien-vung-ground-2026-12-26/ART-BRIEF.md). Board M67 `bg/ground-lien-vung.webp`: full1254² →640² uniform RGB Lanczos lossless WebP SHA256 `107b7662a88d610614132fba90c8392f95e30c3a8004f970c7ef13d6829ea554`; chapter map M67–69 `bg/map-lien-vung.webp` from central mountain valley crop (575,0,835,260) →640² SHA256 `b2cb19f5e339d01d5abd93f8e34724e01fcc006708ec61bbdd916fcb07e23050`. C9 chapter map and M67 preview native actual GO (Design+QA+Advisor); existing M68/69 retained old overrides at that checkpoint, now preview separate coastal candidate below. Both separate coastal stages actual visual GO, final C9 false exact native reflow and targeted 117 C7–9 traces/broad/route tests pass; pending combined release. Existing gust/hold/boss indicators authored native; no gameplay/economy/input/save changes. No extra base ImageGen.

## C9 M68 lagoon / M69 lighthouse separate coastal Board preview, 26/12/2026

Distinct genuine one-call native ImageGen from authorized project refs [exact raw, prompt+manifest](../../art/source/maps/lien-vung-ven-bien-ground-2026-12-26/ART-BRIEF.md); full 1254² source →640² uniform RGB Lanczos lossless WebP `bg/ground-lien-vung-ven-bien.webp`, SHA256 `9d4abd84c13de0defbc0fb188a2d6d6b03a33b8d6498e10ac59b4cac0f8671cd`. Shared approved preview for existing Stage.BACKGROUND override IDs68 and69: both actual lagoon/lighthouse Boards independently GO at both sizes, hold/gust clear. Chapter map/default M67 unchanged; other override IDs frozen; C9 flag false in candidate only; no mechanics, save/economy or input changes.

## Mạng tiếp sức thế giới Chapter 10 dock relay base and chapter map preview, 26/12/2026

One genuine native ImageGen call from existing authorized project refs; [raw, prompt+manifest](../../art/source/maps/mang-tiep-suc-ground-2026-12-26/ART-BRIEF.md). Board M70 `bg/ground-mang-tiep-suc.webp` full1254² →640² uniform RGB Lanczos lossless WebP SHA256 `962516c279272be6632577a0687081210aef0597bf828729002ce840564ea3b6`; chapter map M70–72 `bg/map-mang-tiep-suc.webp` same-source crop(974,0,1254,280)→640² SHA256 `4bf159954a4153927f52a72ba43dcea7916ee19deb4d4d69d486f645f4d61059`. C10 base Map and default M70 preview independently actual visual GO. M71 frost and distinct M72 signal each actual native Board GO (see separate raw sources). C10 flag false in combined candidate, final exact reflow/native targeted and full batch gate pending. True mirror guard/warn/rotation and hold cues rendered by game; no rule/economy/input/save change, no extra base gen.

## C10 M71 Trạm băng · distinct ice station Board preview, 26/12/2026

One genuine native ImageGen call, separate authorized [raw/prompt/manifest](../../art/source/maps/tiep-suc-tram-bang-ground-2026-12-26/ART-BRIEF.md), full 1254² →640² uniform RGB Lanczos lossless WebP `bg/ground-tiep-suc-tram-bang.webp` SHA256 `c3c8d639e6b0af74de2d63c50eeb24d20646d427bc8335dfeca24362308edafb`. Only authored existing STAGE_BACKGROUND M71 mapping changes. M71 independently actual Board GO at both sizes; C10 Map/M70 exact approved unchanged, M72 distinct signal actual Board visual GO below. True mirror/hold markers and combat/economy/input/save untouched. C10 flag false in candidate after all roles visual GO.

## C10 M72 Đài tín hiệu · distinct signal station Board preview, 26/12/2026

One separate genuine native ImageGen call [raw/prompt/manifest](../../art/source/maps/tiep-suc-dai-tin-hieu-ground-2026-12-26/ART-BRIEF.md), full1254² →640² uniform RGB Lanczos lossless WebP `bg/ground-tiep-suc-dai-tin-hieu.webp` SHA256 `914001911e2db72785eb20f677620001d4e2976ea4be0bbd6475331e43951a71`. Only existing STAGE_BACKGROUND M72 mapping changes. Actual signal-station mast/dish identity and gameplay cues qualify both widths; approved C10 Map, M70 and M71 exact unchanged. C10 flag false only in combined candidate; final reflow/native checks pending. No mechanics/save/economy/input changes.

## Phòng tuyến quỹ đạo Chapter 11 orbital deck base and chapter-map preview, 26/12/2026

One genuine native ImageGen call from existing authorized project refs; [raw/prompt/manifest](../../art/source/maps/phong-tuyen-quy-dao-ground-2026-12-26/ART-BRIEF.md). Board default M73/M75 `bg/ground-phong-tuyen-quy-dao.webp` full1254²→640² uniform RGB Lanczos lossless WebP SHA256 `88027a3bbf88a5747bf637f49fc90e8be2ba5741c61e0dda2fee253f31c9bb51`; chapter Map M73–75 `bg/map-phong-tuyen-quy-dao.webp` same-source corrected Earth/cloud crop (580,0,740,160)→640² SHA256 `61cae49bcaa0c48663dad3592377842d7442c8e034c46e5012db5dc25893bb73`. First map derivative (750,0,950,200) held and archived because reciprocal visual review saw ambiguous generic rail at smallest first Map; all M73/M75 Board images passed visual review. Corrected crop passed exact native visual review at both widths, no new call. Existing M74 separate Board override independently passed and is documented below; C11 flag false only after all native preview roles qualified. No mechanic/gust/magnet indicators painted into art, native magnet/hold/conceal remain authoritative. No state/economy/input changes or extra gen.

## M74 Vành đai vệ tinh · separate Board override preview, 26/12/2026

One genuine native ImageGen distinct ring master after corrected C11 base independent Design/QA/Advisor visual GO (`cfeeeb0d`, [30 actual PNGs](https://github.com/rua-den/over-dogs/actions/runs/51925559940)). [Exact raw/prompt/manifest](../../art/source/maps/quy-dao-vanh-dai-ground-2026-12-26/ART-BRIEF.md). Board-only `bg/ground-quy-dao-vanh-dai.webp` full1254²→640² uniform RGB Lanczos lossless WebP SHA256 `3607e2ca8fcd485ba95683f7c1411e4d756d51437032ffadc1fd5bf72ba93ad3`; existing M74 `san-lo-gom` override replaced only at exact stage74. Chapter Map and M73/M75 default approved paths unchanged. All C11 native visual roles independently GO on exact b7030ce0790af09244651f1bb003a495830896d9 [native M74 Board and retained role proof](https://github.com/rua-den/over-dogs/actions/runs/51926221194); C11 candidate art flag false, final full native gate pending, no mechanics, telemetry, saves, inputs or additional gen.

## Site-cap Web export compression candidate · 26/12/2026

All original lossless approved terrain WebP and ImageGen master/source bytes retained exactly. Candidate only changes 15 selected opaque 640 static floor/map `.import` compression mode lossless0 → actual Godot4.8 Lossy WebP mode1 at maximum quality1.0; keep original paths, IDs, 9 mip levels/mip generation and all other settings. Keep corrected C11 orbital Map and earlier C4/C5 landmark maps lossless. No changing dog/foe/gear/UI/alpha/audio or campaign mechanics. [Measured native import QA](../../docs/qa/site-package-cap/PLAN.md): 4,273,118B measured savings, predicted actual PCK23,881,090B; independent strict per-channel SSIM screen mostly misses even q1.0 (actual PSNR/p99/luma evidence in metrics), native actual visual comparison mandatory. Final true export/publish and independent full gate pending; prior PCK exceeded Site per-file 25MiB. No new gen.

Patch010 actual true Site release independently GO and published by root (PR50 merged `d45a5afb`, 23,881,088 B PCK SHA `8528cb7d...`, 15 q1.0 opaque roles accepted on 194 actual screenshots). PR51 documentation-only merged with game tree unchanged.

## Tháp đèn Tower Board-only preview

One genuine native ImageGen source from the three authorized native terrain references after campaign patch009 freeze; exact [raw/prompt/manifest](../../art/source/maps/ground-thap-den-v001/ART-BRIEF.md). Full original1254² uniform 640² RGB Lanczos lossless WebP `bg/ground-thap-den.webp` SHA256 `22d3dd73d513cd43f4403f9e776f167e575224118215770fcc00a388c9accd59` and real imported texture with mipmaps. Explicit stage.mode Tower only; all campaign/weekly paths, encounter identity, mechanics/rewards/save unchanged. Actual corrected preview independently Design/QA/Advisor GO on `3dd8bbb` (46 actual PNG,1115 checks,14 genuine routes,33 exact traces); temporary label truthfully removed in candidate only. Final native capture and package gate pending. No other generation or new art role.

Tower final package candidate retains exact original authored Tower raw and 640² WebP, imports actual mode1 maximum quality1.0. Approved existing static C6 Board only `ground-gieng-co.webp` mode1 quality1.0; retain lossless C6 Map and all source bytes/mips/other metadata. Actual measured native Tower .ctex183,250 B, C6 167,934 B (299,782 B saving), projected 23,764,556 B before new code/index, NOT actual PCK claim. Strict conservative RGB SSIM screen misses both; luma≥.9901 + actual native quality and cue review required. No other texture/rules/weekly/campaign path changes.

## Dơi kho four-facing authored Idle pilot

One genuine transparent native ImageGen original after bounded source-recovery audit found no compatible 2×4 atlas in 93 inspected reachable refs; exact [raw/reference/derivation](../../art/source/foes/doi-kho-v001/ART-BRIEF.md). Original 887×1774 RGBA master preserved, actual 256×512 RGBA atlas `sprites/doi-kho_idle.png` SHA256 `df132177d93ebbcd7c898e0a5dc9762318aa22f7b3ec52d715421170823b589f`, all8 distinct real poses, per-facing common supports and exact uniform premultiplied resample; no copied/mirrored frames, no repaint or alpha clamp. Independent source and exact 48px derivative Design prep GO. Actual native lossless texture import with mipmaps and identical other params to original rat atlas, `.ctex`82,640 B SHA256 `26dbbc405e0eafb2f1e47d3aad47962c0cb365b05e352716dc2d6ce705012bb2`. Only one actor art key `doi-kho` instead of old crow art, existing tag/canonical stats/rules preserved; only authored Idle (4 directions ×2 poses); not actual 8-direction motion or Run/Bite. Measured tight thumbnail A≥32 excludes only faint alpha specks (existing8 strict any-alpha bounds remain). Independent actual native loop/Map/Board/canonical combat parity + final package claim pending.

Tower patch011 source and native qualification complete, merged `68aaf399` (PR49). Actual official package below Site target; root retains publication ownership. Corrected Dơi kho preview `b991e4d0` independent Design/QA/Advisor scoped GO (161 native timing checks; 36 art sampling; 16 identical trace payloads; 34 genuine X11 framebuffers, 683 assertions, eight real routes). Only regular Dơi kho Idle art; lead bat still original borrowed crow, no new authored attack or 8dir movement. Capture-only canonical starter name; frozen patch012 pending final exact native and package validation.

- `gear/milo/run/red-collar.png`, `gear/milo/run/manifest.json`: pilot duy nhất vòng đỏ / Run Milo v002, fit nguồn gốc theo 16 khung thật (256px, pivot [128,238], 100ms, không dùng Classic). Atlas SHA256 `58f6d1622253aa80e2f620fa9d059a659e78faa93833b9f19c4d0b4ba475c680`; hồ sơ fit `art/source/equipment-v2/milo-v002-run-red-collar/fit-v1/manifest.json` (SHA256 `fbcc13565693ec28e6b04e0803ea828aa7cfba781288fc4b2ba5d512e93d40ea`). Không sửa body/Idle/nhịp hay thêm lớp cho món khác. Kiểm tra native trước khi duyệt.

Milo v002 one Red Collar source-fit preview `68b4e261` independently qualified source and actual native visuals (Design/QA/Advisor). Exact original body retained. Front/rear authored with existing reviewed Idle Brush geometry at measured new landmarks; sides projected existing authorized fitted-master material, one transparent garment only. Actual lossless native ctex25,830B SHA `43b9eb8ba1e3195475b2a1c85eeca5ac78e96fd12683ce5fb99ab1d94baeb0e8`, 16 exact body-linked 100ms frames/4 facings; no new movement or other garment. Actual 46 X11 PNGs, 323 checks, 2 real Bag/Yard routes incl cold reload/removal, all other paths/gear/gameplay exact. Patch013 final version candidate pending true full native118, final real framebuffer, actual official cap-aware PCK and qualified merge/publish. Prior first Dev JSON numeric/shape FAIL preserved and corrected exact type-safe comparator; no asset/body change. Native preview source-only archive unchanged.

- C1/C2 Map dùng cùng texture gốc đã có của Board: `map-1.webp` = `ground-ngo-tre.webp` (SHA256 dbe7dc1f72be4f9d60be053ab95cafe6592e650e9d9371398918b5f036a84ea7; ctex 23902c8c5ec117ad733e914769bff531704d63bc6be991adbe44ecfee633431b), `map-2.webp` = `ground-bo-muong.webp` (SHA256 9a53e44172edfc74c2e90237dd0b2e7c545eee4fd152048393538a56863b6a81; ctex 2886c7c575e68c906059ad2dae449ce6bdaf75cf27f01487eb49667d602ec841). Cả hai nguồn alias và metadata import giữ nguyên. Chỉ Web Playtest loại đúng hai đường dẫn alias sau khi C1/C2 có map_art rõ ràng và TEMP_MAP trỏ canonical; không đổi pixel/scale/crop/tint/board, không đụng Android/Windows.

Lossless alias preview `ae70e86f` independent source/visual/QA GO (36 genuine native X11 paired framebuffers, 281 checks and 8 actual routes per mode, decoded texture/tint/geometry exact, 20 canonical complete traces equal). Reconciled independently qualified Milo patch013 merge with all source fit and native runtime exact; only two identical Map aliases routed to canonical ground art and Web-only exclusion; no source deletion or compression/other texture changes. Actual PCK savings pending exact Web export; no release claim.


- Ốc bươu regular v001: one genuine native transparent ImageGen master and measured four-facing × two-pose Idle derivative SHA256 fa38d876932dfd83e5c6685da0c4496dc60faacdf6db43033447b9d4ac6bf229; source + contact evidence `art/source/foes/oc-buou-v001`. Design derivative GO; actual native, pack and release not yet qualified. No authored Run/Bite or boss approval.


- Rắn nước regular v001: one genuine transparent ImageGen master and calibrated four-facing ×2 Idle source in `art/source/foes/ran-nuoc-v001`, exact native source SHA256 e583949da88e06060f1c6193bcd175f725006f0e89526722ca291d837ec17baf. Design derivative GO, actual native/pack/release gates pending. Rắn Đầu Đàn and Thuồng Luồng remain old explicit placeholders, no Run/Bite, no combat animation claim.

- Châu chấu regular v001: one original transparent ImageGen master (SHA256 86a6922777f64552f32878d17353b99ec20167041f3ff8ce15fb3475ce87ab2d), calibrated 256×512 four-facing × two-pose Idle derivative SHA256 5a0d9af9ade8ba7aa9d950c2ddb3678e03622c1c06f50ecfb6b7934e3c0f0f48. Source review archive: separate art branch, not distributed in the Web pack. This is presentation for the ordinary grasshopper only; no Run, Bite or new combat behavior.
