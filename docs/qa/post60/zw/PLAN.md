# Z-W · Mạng tiếp sức thế giới: 70–72

**Hợp đồng phát triển, chưa nghiệm thu.** Baseline main f8aadf102566b263c0f06150c137cd5fa8526fc1 tree da06c51ebf9739705012e5ef97738f7d2e81bd62 (local 5f35858 cùng tree), [Z-N 69 màn](../zn/README.md), [roadmap Z-W](../../../ROADMAP_SPACE_2026-12-24.md), [thiết kế](../../../GAME_DESIGN.md). Human Gate A vẫn chưa có người thật test; owner waiver chỉ cho tiến triển dev. Không đưa native mới lên web công khai.

## Một luật giáp gương, một quyết định xếp đội

| Màn | Mục tiêu/foe | Quyết định trước khi đánh auto |
|---|---|---|
| 70 Cảng trung chuyển | eliminate, **ordinary tile**; Bọ Gương (bo-guong) + Sứa Đèn (sua-den) hỗ trợ đánh xa thường | Tấn công từ hai bên, không dồn đội vào sườn đang che. Đọc ngoặc liền và ba chấm báo trước. |
| 71 Trạm băng | hold 2/3 cọc 20s | Giữ cọc khi giáp thay sườn; cùng luật, không thêm cơ chế băng/giảm tốc. |
| 72 Đài tín hiệu | boss Cự Giáp Cực Quang (cu-giap-cuc-quang), eliminate | Những phiến giáp thay bên theo báo trước; dàn đội để đánh được cả hai phía. Đích mẫu, không 73 giả. |

Exact chapter10 Mạng tiếp sức thế giới; mirror_actor ID + mirror_initial_side ±1. Side xét theo cột attacker so với cột target lúc damage resolve (ngang trái/phải **trên bàn**, không theo sprite facing). Lượt actor số 1 mod4: báo sườn đối diện ba chấm, không flip ngay; lượt **chính actor** tiếp theo: flip đúng sườn đã báo, không retarget; các lượt khác đánh thường. Khi hit thực từ sườn đang che, hệ số 650pm (giảm 35%) sau shell, trước set/armor/shield, dùng luật làm tròn hiện có. Hit đối diện hoặc cùng cột giữ nguyên, damage không có nguồn attacker hợp lệ không nhận modifier giả. Không miễn nhiễm, không thêm lượt/đổi hướng bất ngờ, không ghost flip khi gục hoặc terminal. Sứa Đèn ranged bình thường; **không** tuyên bố skill cột riêng của concept roadmap đã implement.

Setup: “Giáp gương: ngoặc liền là sườn được che; ba chấm báo sườn kế tiếp.” Tip: “Phiến gương giảm 35% sát thương từ sườn đang che. Ba chấm báo sườn kế; đánh từ hai phía.” Marker charcoaled centered x=.50 y=.18 của token, ngoặc liền chỉ current side và ba chấm dọc pending opposite, layer native trên token dưới FX/control; cap width để không đè HP/phe/status. Không bắt người chơi thao tác trong cửa sổ tự đánh. Dev1 chốt actual marker shape/cap trong receipt.

## Mốc 70 thưởng thật hiện hữu, không tạo gear mới

| Màn | First clear | Replay trong quota |
|---|---|---|
| 70 | 1.500 cơm +10 đá, +10 mảnh focus +15 mảnh Vàng. Nếu focus Vàng, **gộp một dòng và một receipt tổng 25 mảnh Vàng** | 450 cơm +3 đá, không mảnh |
| 71 | 1.520 cơm +10 đá | 456 cơm +3 đá |
| 72 | 1.540 cơm +10 đá | 462 cơm +3 đá |

Giữ cadence thưởng %10 của economy hiện có, dù 70 **không phải boss**. Map preview phải khớp receipt thực từng focus case; UI không quảng cáo boss nếu 70 là ordinary node. Không đồ/cún/tier/cap/shop mới, không đệm drops, trần thu nhập thụ động/nhiệm vụ vẫn60, quota replay10/ngày. Kiểm thưởng lần đầu một lần, thua/retry/reload không nhân mảnh. Focus Mực: +10 Mực/+15 Vàng; focus Vàng: +25 Vàng; xem cả nội dung và hình học của preview dài hơn.

## Tài nguyên tạm chính xác (reuse nguyên byte)

| Alias | Runtime | Nguồn / SHA256 baseline |
|---|---|---|
| 70 | game/assets/bg/ground-ben-nuoc.webp | prototypes/p0a5-04/art/generated-yard/ben-nuoc.webp · 27f368c9fb109a60ef18f928cb87029aefd7f3c2a0ea3a5815676fa96469b319 |
| 71 | game/assets/bg/san-lo-gom.webp | prototypes/p0a5-04/art/generated-yard/san-lo-gom.webp · 04582a6b7d84a3728e7a87f2d4d27c6824a2afbcf30eea71cfadd9a03174d4ec |
| 72 | game/assets/bg/san-phoi.webp | prototypes/p0a5-04/battle/assets/od-san-phoi_v001-play.webp · 406e329cc8ce3905cf97bb37cb169971a2027905e4869f63df5699ae0d7dc50e |
| Bọ Gương | game/assets/sprites/beetle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beetle.png · 59946f317f16df6ab3dfcbac4cb1a22b19ffba663d53dd33c8da50e9c05d03e6 |
| Sứa Đèn | game/assets/sprites/wisp_idle.png | prototypes/p0a5-04/art/battle-idle-v1/wisp.png · 2cbfff1cf840c5acc97eb73915fa0d6f3f13eef0b7f3d6e1e273c8a50826b683 |
| Cự Giáp Cực Quang | game/assets/sprites/root-guardian_idle.png | prototypes/p0a5-04/art/battle-idle-v1/root-guardian.png · ddd51d29beed964f5d1959b7d3a938e96b9bb04ad4009c16e5913acdcc3e787f |

Ghi [SOURCES](../../../../game/assets/SOURCES.md) khi đã integrate: asset tạm, theo [RIGHTS_LEDGER](../../../RIGHTS_LEDGER.md), không mới art/audio/đổi quyền/phát hành. Hình giáp/pending là UI geometry, không phải atlas riêng hoàn thiện.

## QC theo gói, actual evidence trước khi push

- **ZW-RULE-01:** Đúng t=1 mod4 warning, next own turn flip, normal attacks giữa, 2 side/hướng, attacker cùng cột, hit nguồn hợp lệ/shell/armor/shield, death/terminal; same input có/không mirror hoặc mirror initial side ngược gây khác damage thật. Không mechanic ở 1–69. ×1/2/4 same outcome/tick/trace.
- **ZW-EARNED-01:** byte copy save earned qua69, nhóm năm cún Lv22 theo [Z-N](../zn/earned/README.md); thử ba thế định trước độc lập, ≥1 thắng mỗi stage không farm/mua; thua thật, reposition và thắng, no reward loss. Không nerf 1–69. Nhịp ngày nhanh hơn design là việc riêng.
- **ZW-SAVE-01:** 68 khóa70, thắng69 mới mở; 70 first 2 focus cases receipt/preview đúng, rerun replay và daily cap, gain không nhân. v5 giữ checksum/revision và old69 shorter-build không được đọc/ghi/cất/xóa save70+; byte unchanged. v4→61 old seam vẫn tốt. 69×3 (207) legacy native traces trước/sau, full test suite; CI/human/FPS riêng.
- **ZW-HOLD/BOSS:** 71 đạt 20s hold giữ 2/3, 72 có hai sườn được guard thật và đối sách xếp đội; không khóa tất cả thế. Chỉ hoàn tất sau 70 pilot có receipt. OC tích hợp từng gói đạt, không chờ art mới.

## UI thật, không dùng mockup làm chứng cứ

[game-map](../../../../prototypes/game-map/index.html) cards C1/C3/C4/C5/C6, issue UX-MAP-ZW-01, UX-FIGHT-ZW-01/02, UX-RESULT-ZW-01. Kiểm 320×568 /390×844 /1280×720 × VI/EN; 70 **cả focus Mực/Vàng**, map tiền/mảnh dài không cắt CTA. Đo actual control bounds inside host, 56px CTA (≥44 logical), không chỉ size; 68/69 từng [clipping thật](../zn/ui-audit/README68-69.md), phải giữ test containment. No fake 71/72 if chưa authored; 70 ordinary58px, boss72 96px sau khi có.

Actual setup/foe card/current bracket vs pending3-dot, nominal source rect và layer order rõ, không dựa màu. Trong fight phải bắt đúng shown current/pending trước warning, pending giữ tới flip, current đổi sau đúng lượt; chỉ báo live token, marker tuyệt đối clear HP/status/faction; check shape source và actual cell geometry. Native win/loss, shaped VI/EN bằng Node.tr + Label.get_total_character_count, exact reward panel+receipt, retry/return. Headless geometry/shaping **không** chứng minh ảnh render, độ đọc của mắt người, physical touch/FPS. Chụp thật nếu display hợp lệ, giữ raw exact SHA/limitations.

## Sau 72 (đề xuất)

Z-O phòng tuyến quỹ đạo: bệ phóng/vành đai vệ tinh/trạm chắn, rồi Z-S vườn bào tử/cổng bụi sao/tổ mẹ. Chỉ sau mẫu tín hiệu Z-W có gameplay thật, save và phần thưởng không lỗi; mỗi vùng tối đa một luật, không đặt ID rỗng, không nói đã tới vũ trụ khi chỉ có plan. Đích bảo vệ Trái Đất/return yard, vô tận tùy duyệt.
