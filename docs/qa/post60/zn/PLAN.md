# Z-N · Liên vùng Việt Nam: 67–69, mẫu phát triển

**Kế hoạch, chưa phải PASS.** Baseline exact main 1de30fb9fac20b34f16a66da6e5dc9584bd7991a, tree 16c18ab82d5a0bcf4efa5ce2fd75e6493a4c5a55 (local f47f600 cùng tree). [66 màn đã nghiệm thu kỹ thuật](../zu/README.md), [roadmap Z-N](../../../ROADMAP_SPACE_2026-12-24.md), [thiết kế kinh tế/đội](../../../GAME_DESIGN.md). Waiver human Gate A chỉ để tiếp tục phát triển; chưa phải người thật nghiệm thu hay quyền công bố.

## Một hướng gió, một quyết định xếp đội

| Màn · mục tiêu | Hành vi đã thống nhất với Dev1 · người chơi cần làm gì | Thưởng lần đầu |
|---|---|---|
| 67 Đèo mây · eliminate | Bọ Kèn Gió báo hàng 3 hướng phải (east), lượt **chính nó** kế tiếp mới thổi đẩy ngang một ô. Cua San Hô có vỏ theo kháng/chiêu hiện hữu, chắn nhưng còn đường sườn. Dạy đọc mũi tên, bảo vệ cún đánh xa. | 1.440 cơm +10 đá |
| 68 Đầm phá · hold | Dùng cùng gió, giữ 2/3 cọc đủ 20 giây. Mẫu luân phiên hàng2 phải / hàng3 trái (row index 0–5), không thêm luật riêng; xem cọc, vùng báo và ô trống trước khi xếp. | 1.460 cơm +10 đá |
| 69 Hải đăng · trùm Cá Đuối Mùa Gió | Mẫu luân phiên hàng3 phải / hàng4 trái có giới hạn, boss gây damage cho quân địch sống thực tại hàng báo rồi đẩy ngang cho quân sống hợp lệ. Không đổi vùng báo sau target đi; tách tuyến cún giữ kèo và áp sát, không dồn cùng hàng. Đích mẫu, chưa mở 70. | 1.480 cơm +10 đá |

Hợp đồng dữ liệu chapter9 Liên vùng Việt Nam: gust_actor ID, gust_pattern mảng {row:int 0–5,direction:int ±1}. gust_index -1→pattern-index (gust_warn) → -1 (gust_release), push source gust. Chỉ gust lúc lượt actor báo kế tiếp; 67/68 chỉ push không damage; 69 damage boss chỉ quân đối địch sống trong hàng báo, không ép mục tiêu vào vùng. Push dùng snapshot chiếm chỗ **trước đợt**, chỉ ô kề ngang trống ngay trong snapshot, không blocker, trong bàn 5×6; không chain/đổi hướng/retarget, không wrap, không đẩy kép. Bị chặn/đứng mép theo hướng gió thì đứng nguyên; quân rời hàng không bị tác động; quân mới vào hàng chịu đúng luật; hàng trống = miss. Không phát event sau terminal/gục actor. Setup: “Gió: mũi tên báo hàng và hướng đẩy trước một lượt của quái.”

Đội chọn trước trận auto; không bắt thao tác giữa warn. 67 phải dạy luật thật, 68 thắng hold thật và 69 có ít nhất một thế đi qua từ đội kiếm được ở 66 không cày thêm; không nerf/buff 1–66 để chữa một trận mới.

## Tài nguyên tạm / nguồn chính xác đã chốt

Reuse nguyên byte, không gen; không gọi là mỹ thuật Z-N hoàn chỉnh. Native geometry arrows, không phải atlas mới.

| Alias | Runtime | Nguồn / SHA256 baseline |
|---|---|---|
| Nền 67 | game/assets/bg/ground-dau-lang.webp | prototypes/p0a5-04/art/generated-yard/dau-lang.webp · 0e956a4dbea5287769ada9c39ed1dfbabaa2c226a80fa1d205bf5419382b1433 |
| Nền 68/69 | game/assets/bg/ground-ben-nuoc.webp | prototypes/p0a5-04/art/generated-yard/ben-nuoc.webp · 27f368c9fb109a60ef18f928cb87029aefd7f3c2a0ea3a5815676fa96469b319 |
| Cua San Hô | game/assets/sprites/kiln-crab_idle.png | prototypes/p0a5-04/art/battle-idle-v1/kiln-crab.png · bba71a4106d2d332dc93e62aa05e8a48017874fe3545722aff05ae7b6766f9ba |
| Bọ Kèn Gió | game/assets/sprites/beetle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beetle.png · 59946f317f16df6ab3dfcbac4cb1a22b19ffba663d53dd33c8da50e9c05d03e6 |
| Cò Sương (kế thừa Z-R) | game/assets/sprites/crow_idle.png | prototypes/p0a5-04/art/battle-idle-v1/crow.png · 4636907a38a0dfc92f2a50e3a9a933c0ea904a648695aa407fd338eaa778aa85 |
| Cá Đuối Mùa Gió | game/assets/sprites/coc-tia_idle.png | [Cóc Tía v01](../../../../art/source/coc-tia-v01/README.md) · 445ebf93b87754be5e30df7fb70f82acf45f727bb4fb91a7af10d92a1145cc6e |

[SOURCES](../../../../game/assets/SOURCES.md) và [RIGHTS_LEDGER](../../../RIGHTS_LEDGER.md) giữ nguồn quyền; update alias/temporary theo byte thực sau tích hợp. Không đổi public web, không art/audio mới. Sau này thay alias bằng pack art có nguồn/master/PNG alpha/metadata và duyệt; không giữ phát triển gameplay vì quota.

## Giao việc / QC

Dev1: 67 native qua QC → push từng slice, rồi 68/69 dùng luật chung; không stage placeholder. Dev2: chapter/locale/marker/old v5, khóa đúng, quà preview đúng. Balance: thử copy save earned thắng66, cấp22 theo bằng chứng hiện tại (ghi đúng level thực), ba thế định trước cùng save; không pha thưởng giữa thế. QC độc lập exact tree actual route, geometry/rule/speed/old saves/traces, không chỉ test gọi API.

- ZN-RULE-01: warn không push/damage; row/hướng khóa qua các actor/chuyển chỗ; gust đúng lượt actor báo kế tiếp; test trái/phải, đầu/cuối hàng, mép bàn, ô bị chiếm **snapshot** dù quân đó bị đẩy, blocker, quân chết, nhiều nguồn, không chain/đẩy ngoài hàng, miss, terminal. Boss 69 hai hướng/hàng thật và damage chỉ occupants; nếu bị hạ trước strike không ghost event. Same ×1/2/4 trace/tick/HP/outcome.
- ZN-HOLD-01: 68 thật sự 2/3 cọc đủ 20 giây; đổi thế/cọc tạo khác biệt; thua không nhận thưởng. Tách hình mũi tên với cọc/ô blocked.
- ZN-SAVE-01: thắng65 khóa67, thắng66 mở67; thắng 67→68→69, replay 30% (432/438/444 cơm+3 đá trong quota ngày), không double grant sau thua/retry/reload. Schema5 checksum/revision/backup; decoder 66 màn cùng schema từ chối đọc/ghi/cất/xóa save67+ byte-identical. v4 thắng60/epilogue/61 cũ giữ đúng. Trần nguồn thụ động/nhiệm vụ ở60, chưa tới ngưỡng mảnh70; không new gear/cún/shard/tier hoặc cap/shop. Tháp/tuần/ngày giữ nguyên.
- ZN-PARITY-01: original 66×3 = 198 native trace digests trước/sau cùng input; full regression suite, tách CI/physical/human. Giữ tiêu chí [Z-U evidence](../zu/README.md).
- ZN-EARNED-01: byte copy save earned từ [66-route](../zu/earned/README.md), giữ đội gốc/cấp (đã thử cấp22); ≥1 tuyến thắng mỗi stage không farm/mua; ghi trường hợp thua hợp lệ, chỉ chỉnh màn mới nếu kẹt. Nhịp 20 trận/ngày ~5 ngày của 1–60 thay target25 là tuning dài, không ép thua hôm nay.

## Native UI trên board hiện có

[game-map C1/C3/C4/C5/C6](../../../../prototypes/game-map/index.html), ID UX-MAP-ZN-01, UX-FIGHT-ZN-01/02, UX-RESULT-ZN-01, trạng thái chưa kiểm tới receipt. Kiểm 320×568 / 390×844 / 1280×720, VI/EN bằng native scenes.

1. C1: chương 9, stage khóa đúng, 67/68 ordinary, 69 explicit boss; reward name/số được localized, art tạm. Không 70 giả.
2. C3/C4: setup tip/foe card và dấu mũi tên báo hàng/hướng; hình trái/phải khác màu đơn thuần, khác cọc. Dấu cảnh báo tĩnh + live marker trên unit sprite, giữa faction/status và trên HP/ATB; kiểm nguồn hình học với actual cell rect/layer ordering như [Z-U audit](../zu/ui-audit/README65-66.md). Kiểm runtime Board.danger_cells + gust direction/index thật trước release, row/hướng cố định qua actor khác; marker hết khi phù hợp, mép không clip, badge không đè cọc/số. Không suy diễn screenshot từ headless.
3. C5/C6: actual win/loss, reward panel, preview==actual, retry/reposition và return; shaped locale (tr + Label.get_total_character_count; raw Label.text không chứng minh sai EN); key CTA ≥44 logical px, ghi physical→logical viewport stretch, không coi là test physical touch.
4. Chụp native thật chỉ khi display hợp lệ. Nếu headless ghi geometry, shaping và source-derived non-color glyph bounds; thời điểm/mắt người, ảnh actual, phone/FPS chưa đo. Exact SHA/raw log/limits và issue status, không fake mockup. Human Gate A/quyền riêng.

## Tuyến sau 69 (đề xuất, chưa ID)

Z-W cảng trung chuyển→trạm băng→đài tín hiệu (Bọ Gương, Sứa Đèn, Cự Giáp Cực Quang): thử giáp/sườn bằng cảnh báo, một mẫu sau receipt69 đi được. Z-O quỹ đạo rồi Z-S không gian sâu sau tín hiệu; một luật mới/vùng, bảo toàn Vàng, không làm ID rỗng. Chốt **riêng** thưởng vượt ngưỡng70/bậc đồ kinh tế trước khi làm. Đích hữu hạn bảo vệ Trái Đất rồi sân nhà; chưa tuyên bố vùng nào đã playable hoặc % game tổng thể.
