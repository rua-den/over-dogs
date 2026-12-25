# OverDogs • Sổ quyền dùng tranh, âm thanh, font

[Kế hoạch](PLAN.md) · [Sổ asset](ASSET_CATALOG.md)

Lập ngày 23/12/2026 từ các tệp, manifest, ghi chép và lịch sử Git trong repo. Chỗ nào repo không có bằng chứng thì ghi **chưa rõ**. Sổ này ghi nguồn gốc, không phải ý kiến pháp lý.

Cột **Dùng thương mại**: "đã rõ" là repo có giấy phép hoặc ghi chép tự làm không dùng vật liệu bên ngoài. "Chưa rõ" là chưa đủ bằng chứng, **không** có nghĩa là bị cấm.

Repo chưa có tệp LICENSE chung. [Ghi chú của bản HTML](../prototypes/p0a5-04/README.md) nói chưa tuyên bố quyền thương mại cho các asset kế thừa.

## Việc chung trước khi phát hành

1. Với mọi hình tạo bằng ImageGen (ChatGPT, OpenAI): ghi loại tài khoản, ngày tạo và lưu bản điều khoản áp dụng lúc đó. Repo hiện chưa có các thông tin này.
2. Truy nguồn các nhóm "chưa rõ" bên dưới. Không truy được thì vẽ lại.
3. Với hình vẽ từ ảnh tham chiếu riêng: ghi lại sự đồng ý của người có ảnh, không đưa ảnh vào repo.

## Hình ảnh

HUD OC007: Kenney UI Pack 2.0, CC0-1.0, bốn vector gốc có SHA khớp hai bản sao độc lập; [hồ sơ nguồn + giấy phép](visual/OC007_FREE_HUD.md). Chỉ tài nguyên này thuộc CC0, không thay quyền các asset khác.

Biểu tượng kỹ năng mượn từ VOID REBIRTH theo yêu cầu chủ dự án: [nguồn, phiên bản, đăng ký và SHA-256 từng tệp](visual/DOG_SKILL_ICON_SOURCES.md). Không áp dụng một giấy phép chung cho tài nguyên khác.

| Nhóm | Tệp | Nguồn tìm thấy | Bằng chứng | Dùng thương mại | Cần làm |
|---|---|---|---|---|---|
| Tranh concept sân và luồng chơi | `prototypes/p0a5-03/goal-v1.png` | Sổ asset ghi concept sân tạo bằng ImageGen. Chưa có ghi chép nối đúng tệp này với bản đó | [ASSET_CATALOG](ASSET_CATALOG.md), [ART_BIBLE](ART_BIBLE.md) | Chưa rõ | Chỉ dùng tham chiếu. Xác nhận nguồn tệp |
| Sân nhà và tờ chó đầu tiên | `prototypes/p0a5-03/yard.png`, `pack.png` | ImageGen | [ASSET_CATALOG](ASSET_CATALOG.md) (od-yard-clean, od-dog-run) | Chưa rõ | Việc chung 1 |
| Cảnh, icon, Vàng con, Na, Milo của sân gốc | `prototypes/p0a5-03/scenes.png`, `dogs.png`, `na256.png`, `milo256.png` | Chưa rõ công cụ tạo | [README sân gốc](../prototypes/p0a5-03/README.md) chỉ ghi cách dùng | Chưa rõ | Truy nguồn hoặc thay |
| 16 chân dung đã chốt dáng | `art/approved/dog-roster-v003/`, `prototypes/p0a5-04/art/roster-v003/*.webp` | Chưa rõ công cụ tạo. Chủ dự án chốt ngoại hình, không phải chốt quyền | [Manifest khóa dáng](visual/dog-roster-lock-v003/manifest.json) | Chưa rõ | Truy nguồn. Đây là gốc của nhiều nhóm khác |
| Bộ Idle và đứng Asset Lab, kèm nguồn `.ora` | `prototypes/asset-lab-v002/overdogs_dogs/`, `art/source/dogs/v002/` | ImageGen chỉnh từ atlas v001 (ghi rõ ở một số giống). Nguồn của v001 và của vài giống chưa rõ | `manifest.json` trong từng thư mục giống | Chưa rõ | Truy nguồn v001 |
| Khung và hộp UI | `art/source/ui/v001/svg/`, `prototypes/asset-lab-v002/overdogs_ui/` | Tệp SVG hình khối. Chưa ghi công cụ tạo | [VISUAL_LOCK_V002](visual/VISUAL_LOCK_V002.md) | Chưa rõ | Ghi người hoặc công cụ tạo |
| Icon và đồ trang trí vector của bản HTML | `prototypes/p0a5-04/art/*.svg` | Viết tay bằng HTML, CSS, SVG trong dự án, không dùng ImageGen | [README P0A.5-04](../prototypes/p0a5-04/README.md) | Đã rõ (tự làm) | Không |
| Idle trong trận của cún | `prototypes/p0a5-04/art/battle-idle-v1/`, `tools/battle-idle-a/frames/` | ImageGen dựa trên tranh đang có trong repo, đóng gói bằng script | [sources.json](../tools/battle-idle-a/sources.json), [DESIGN-B](../prototypes/p0a5-04/art/battle-idle-v1/DESIGN-B.md) | Chưa rõ (phụ thuộc tranh gốc) | Việc chung 1. Xác nhận tranh gốc |
| Run 4 hướng mới | `prototypes/p0a5-04/art/run-v2/`, `art/source/*-run-v1/`, `art/source/yard-run-wave2-a/` | ImageGen dựa trên atlas của dự án, cắt và khớp bằng script. Không dùng ảnh riêng | `recipe.json`, `source.json`, `provenance.json` trong từng thư mục | Chưa rõ (phụ thuộc tranh gốc) | Việc chung 1 |
| Run của 6 giống đầu | `prototypes/p0a5-04/art/run/*.webp` | Chưa rõ công cụ tạo | [CATALOG roster](../prototypes/p0a5-04/art/roster-v003/CATALOG.md) chỉ dẫn về commit trước | Chưa rõ | Truy nguồn hoặc thay |
| Milo v002, 5 động tác | `assets/milo/v002/`, `art/source/milo/v002/`, `docs/qa/milo-v002/` | ImageGen, dựa trên ảnh chân dung riêng do chủ dự án cung cấp (không đăng) và atlas Milo cũ | [Biên bản Milo](qa/milo-v002/README.md) | Chưa rõ | Việc chung 1 và 3. Truy nguồn atlas cũ |
| Icon đồ và lớp đồ mặc | `prototypes/p0a5-04/art/generated-dogs/`, `prototypes/p0a5-04/art/gear-*/`, `art/source/equipment-v2/` | ImageGen cho icon và tranh đeo, ghép bằng script | [README trang bị](../art/source/equipment-v2/README.md), [prompt icon](../prototypes/p0a5-04/art/generated-dogs/source/gear-prompt.txt) | Chưa rõ | Việc chung 1 |
| Nền trận 4 chặng và Sân phơi | `prototypes/p0a5-04/art/generated-yard/`, `battle/assets/od-san-phoi_*` | ImageGen từ mô tả, tham chiếu trong repo | [manifest](../prototypes/p0a5-04/art/generated-yard/manifest.json), [BATTLE_README](../prototypes/p0a5-04/battle/BATTLE_README.md) | Chưa rõ | Việc chung 1 |
| Chó cắt nhỏ cho trận đầu | `prototypes/p0a5-04/battle/assets/dog-*.png` | Cắt bằng script từ `pack.png` và `milo256.png` | [BATTLE_README](../prototypes/p0a5-04/battle/BATTLE_README.md) | Chưa rõ (theo tranh gốc) | Theo hai tệp gốc |
| Quái Xóm nhỏ | `art/source/battle-foes-v1/` và PNG xuất ra | ImageGen, không dùng ảnh hay hình bên thứ ba | [README](../art/source/battle-foes-v1/README.md), [provenance](../art/source/battle-foes-v1/provenance.json) | Chưa rõ | Việc chung 1 |
| Sân lò gốm và Cua Gốm | `art/source/kiln-sidequest-v1/` và bản xuất | ImageGen, không dùng hình bên thứ ba | [README](../art/source/kiln-sidequest-v1/README.md) | Chưa rõ | Việc chung 1 |
| Ảnh chụp kiểm thử, bảng xem | `docs/qa/`, `docs/visual/`, `prototypes/p0a5-04/qa/`, `tools/*/` | Ảnh chụp và ảnh ghép từ các nhóm trên | Script QA đi kèm | Theo nhóm gốc | Không đưa vào bản phát hành |

## Âm thanh

| Nhóm | Tệp | Nguồn tìm thấy | Bằng chứng | Dùng thương mại | Cần làm |
|---|---|---|---|---|---|
| 3 vòng nhạc, 7 tiếng hiệu ứng | `prototypes/p0a5-04/presentation/audio/*.ogg` | Tổng hợp bằng script từ bản phổ viết trong dự án. Không thu âm, không mẫu âm, không nhạc ngoài | [render.py](../tools/original-media-v1/render.py), [README](../tools/original-media-v1/README.md) | Đã rõ (tự làm) | Giữ script cùng tệp âm |

## Font

| Nhóm | Tệp | Nguồn tìm thấy | Bằng chứng | Dùng thương mại | Cần làm |
|---|---|---|---|---|---|
| Yard Sans (bản cắt của Noto Sans 2.004) | `prototypes/p0a5-04/ui/fonts/*.woff` | Tải từ notofonts, qua gói Debian `fonts-noto-core`, cắt bộ ký tự | [README font](../prototypes/p0a5-04/ui/fonts/README.md), [OFL.txt](../prototypes/p0a5-04/ui/fonts/OFL.txt) | Đã rõ (SIL OFL 1.1) | Kèm OFL.txt trong bản phát hành, kể cả bản Godot |

## Khung Godot

`game/assets/` chủ yếu chứa bản chép từ các nhóm ở trên. Ngoại lệ mới: [Cóc Tía v01](../art/source/coc-tia-v01/README.md), sinh riêng từ chữ (ChatGPT ImageGen, 24/12/2026), có master PNG nguyên bản, prompt, script xuất, hash và bằng chứng Godot. [Sáu mẫu quái theo vùng](https://github.com/rua-den/over-dogs/tree/51fa08e7f9e80f63a63a26ec6c75af26cfd797ae/art/source/foe-concepts-regions-v01) chỉ nằm trong kho ý tưởng, không có trong runtime. [Áo mưa v001](../art/source/rain-coat-v001/README.md) có nguồn pixel dẫn xuất từ ImageGen, prompt/hash ảnh gốc và lớp Idle riêng Vàng/Milo (không phải master nguyên container). [Áo da v001](../art/source/leather-vest-v001/README.md) theo cùng hợp đồng dẫn xuất pixel, prompt/hash ảnh gốc và lớp Idle Vàng/Milo. Các asset mới chỉ dùng cho playtest/đối chiếu kín: chưa có bản điều khoản gắn với tài khoản để xác nhận quyền thương mại. [SOURCES.md](../game/assets/SOURCES.md) ghi từng tệp lấy từ đâu.

- Tranh cún, quái và nền sân: **chưa rõ** quyền thương mại, theo nhóm gốc. Dùng để thử kỹ thuật, chưa được phát hành.
- Font Yard Sans: đã rõ (SIL OFL 1.1), kèm `OFL.txt`.
- Chưa có âm thanh.
