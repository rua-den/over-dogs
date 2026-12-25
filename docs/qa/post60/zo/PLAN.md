# Z-O · Phòng tuyến quỹ đạo: 73–75

**Hợp đồng giao việc/QA, chưa PASS.** Baseline exact main fe47ba5b9e5fb3e36fd6c808f1741401f1e05567 tree 182fa6d24d7e84bcc2d498114a70fded6f16319f (local fde48ba cùng tree), [Z-W 72 màn](../zw/README.md), [roadmap Z-O/Z-S](../../../ROADMAP_SPACE_2026-12-24.md), [thiết kế](../../../GAME_DESIGN.md). Human Gate A vẫn chưa có actual human test, owner waiver chỉ bỏ chặn phát triển. Không public native mới, không ảnh/audio mới.

## Một luật hút về cọc, không mô phỏng 0g

| Màn / goal | Hành vi và quyết định xếp đội | First reward |
|---|---|---|
| 73 Bệ phóng · eliminate | Bọ Từ (bo-tu) báo vùng vòng quanh neo/cọc12, hút cún trong vùng một ô gần neo hơn ở lượt chính nó kế tiếp. Sứa Quỹ Đạo (sua-quy-dao) hỗ trợ đánh xa **thường**, không có skill bay riêng. Dạy chừa ô và đứng ngoài bán kính. | 1560 cơm +10 đá |
| 74 Vành đai vệ tinh · hold | Giữ 2/3 cọc đủ20 giây, cùng neo12/bán kính lớn hơn hoặc như dữ liệu chốt; hút có thể kéo lệch người giữ cọc, tách đội giữ cọc biên. Vẫn bàn 5×6. | 1580 cơm +10 đá |
| 75 Trạm chắn · boss Kén Nhật Thực (ken-nhat-thuc) | Cùng luật neo đã học, bán kính3 khi QC chốt; chỉ dùng conceal strip cơ chế cũ nếu khả thi, không mở luật quái mới. Mẫu trùm phải có ít nhất một thế đi qua từ đội đã kiếm được, không dồn cún đánh xa/giữ cọc cùng khu vực. Không tự mở76. | 1600 cơm +10 đá |

Schema chapter11 Phòng tuyến quỹ đạo: magnet_actor ID; magnet_anchor = cell12; magnet_radius 2/3 theo stage. Vùng kéo/cảnh báo là tập ô Manhattan distance 1..radius (neo được đánh dấu riêng), neo cố định theo dữ liệu, không bám mục tiêu, không kéo ngoài vùng. Cảnh báo ở lượt actor 1 mod4; chỉ resolve lượt **chính actor** tiếp theo, không hành động miễn phí. Dựa vào quân sống phía đối diện **đang ở vùng lúc resolve**; mỗi quân tối đa một bước ngang/dọc giảm Manhattan distance tới neo đúng 1, đích thuộc bàn và trống **từ snapshot đầu đợt**, không blocker hoặc đã đặt chỗ bởi lần kéo trước. Duyệt theo distance Manhattan tăng dần rồi ID; thử trục có khoảng cách lớn trước, bằng nhau ưu tiên ngang; reservation ổn định; không đẩy/kéo chuỗi, kéo hai lần, teleport, wrap, retarget, không kéo quân ngoài vùng/đã gục/đã đứng neo/không có đích hợp lệ. Hai quân cạnh tranh đích, chỉ một quân được reservation. Hàng trống/vô hiệu = miss, không bù bằng damage hay tự chọn địch mới. Actor gục/terminal thì không có ghost resolve. Giữ quy tắc HP/speed/cọc/conceal cũ; không thêm luật vật lý không trọng lượng. Ghi khác biệt nếu boss có hiệu ứng bổ sung đã duyệt; không gọi concept phiến cánh là gameplay hoàn tất.

## Kinh tế và save

Replay 73/74/75 lần lượt 468/474/480 cơm +3 đá (10 quota/ngày), không thêm mảnh ở 75 chỉ vì là boss, không gear/dog/tier mới. Reward cadence %10 hiện có chưa tới80; no shard threshold, no shop/cap thay đổi, nguồn thụ động/ngày giữ trần60. Save v5 same schema, thắng71 khóa73, thắng72 mở73 tiếp; thắng 73→74→75/retry/thua/win/reload actual, no duplicate reward, old72 decoder từ chối đọc/ghi/cất/xóa save73+ byte-identical. Không phá v4→61 và 1–72. 72×3=216 trace digests exact trước/sau, full suite + independent QC (human/device/CI riêng).

## Tài nguyên tạm đã chốt theo Dev1

Reuse nguyên byte, chỉ phục vụ private native proof; không gọi là final không gian, không gen art/nhạc/SFX. Marker là geometry native.

| Alias | Runtime | Source / SHA-256 baseline |
|---|---|---|
| Bệ phóng / Trạm chắn | game/assets/bg/san-phoi.webp | prototypes/p0a5-04/battle/assets/od-san-phoi_v001-play.webp · 406e329cc8ce3905cf97bb37cb169971a2027905e4869f63df5699ae0d7dc50e |
| Vành đai vệ tinh | game/assets/bg/san-lo-gom.webp | prototypes/p0a5-04/art/generated-yard/san-lo-gom.webp · 04582a6b7d84a3728e7a87f2d4d27c6824a2afbcf30eea71cfadd9a03174d4ec |
| Bọ Từ | game/assets/sprites/beetle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beetle.png · 59946f317f16df6ab3dfcbac4cb1a22b19ffba663d53dd33c8da50e9c05d03e6 |
| Sứa Quỹ Đạo | game/assets/sprites/wisp_idle.png | prototypes/p0a5-04/art/battle-idle-v1/wisp.png · 2cbfff1cf840c5acc97eb73915fa0d6f3f13eef0b7f3d6e1e273c8a50826b683 |
| Kén Nhật Thực | game/assets/sprites/root-guardian_idle.png | prototypes/p0a5-04/art/battle-idle-v1/root-guardian.png · ddd51d29beed964f5d1959b7d3a938e96b9bb04ad4009c16e5913acdcc3e787f |

Ghi aliases, exact bytes và các foe kế thừa trong [SOURCES](../../../../game/assets/SOURCES.md); quyền theo [RIGHTS_LEDGER](../../../RIGHTS_LEDGER.md), không đổi quyền hoặc đưa lên web. Sau này thay bằng asset có master/source/metadata, review thật; hiện gameplay không chờ quota.

## Dev/QC theo gói

- ZO-RULE-01: warn không kéo; actor turn sau mới resolve; Manhattan radius2/3, neo cố định; xét moved-in/moved-out, occupied snapshot dẫu quân khác vừa đi, blocker, đích cạnh tranh/dead/anchor/edge, dest giảm 1, unique reservation, deterministic order, no chain/no retarget/no outside/no terminal; same-input A/B remove magnet causal difference, same ×1/2/4 outcomes/ticks/trace. Không thay luật các stage cũ.
- ZO-EARNED-01: clone byte save thắng72 thật từ [earned](../zw/earned/README.md), đội cấp22 theo receipt (ghi đúng nếu đã đổi), 3 thế định trước độc lập từ cùng save; ít nhất mỗi stage một tuyến thắng không mua/cày, thử thua/reposition; sửa **màn mới** nếu kẹt, không nerf cả 1–72. Nhịp ngày so design là vấn đề riêng.
- ZO-HOLD/BOSS: actual hold20s 74, rõ cọc/neo và phe; 75 dùng cùng magnet, conceal nếu có phải chỉ là luật sẵn và có đường hợp lệ. QC độc lập actual native fight/save/reward/old decoder, proof trước push từng slice; không stage giả, không gắn label PASS chỉ vì concept.

## Audit native UI: ring/arrows và full CTA

[game-map C1/C3/C4/C5/C6](../../../../prototypes/game-map/index.html) IDs UX-MAP-ZO-01, UX-FIGHT-ZO-01/02, UX-RESULT-ZO-01; trạng thái chưa test tới receipt. VI/EN × 320×568,390×844,1280×720. Actual 11th chapter tab phải tự scroll thấy, 73/74 ordinary58px, 75 explicit boss96px khóa đúng, không giả76. Exact names/reward preview, full CTA rect inside logical host, 56px (≥44); kiểm adaptive map min132 ở short host, không giả thiết do [Z-W pass](../zw/ui-audit/README70.md).

Setup/foe card: ring/neo khác cọc giữ; 4 mũi tên hướng vào neo (geometry không phụ thuộc màu); outline footprint khác vùng damage thực, không ghi vùng xanh là sát thương nếu chỉ kéo. C4 actual Board.magnet_warning_cells() và token shown_magnet_armed, footprint 1..radius xuất ở setup hoặc live warn (không phải danger damage), cố định neo/radius; dấu vùng hết khi resolve/gục. Ring neo x=.50 y=.18 luôn; r=max(3,min(.10s,.5s−24)); mũi tên cardinal tại ô xa nhất hợp lệ; outline/tick footprint dưới unit, ring/arrow marker trên unit nhưng dưới FX/control, source rect bounds với actual cell (arrow/circle không đè HP/status, cọc/badge phe, vùng biên không clip); phân biệt ring/arrow glyph source với actual pixel/screenshot. Bàn 5×6 vẫn rõ, không target manual hoặc 0g. C5/C6 actual win/lose reward/retry/return, shaped locale (Node.tr + Label.get_total_character_count, không kết luận từ raw Label.text), label/CTA fit. Physical canvas stretch ghi actual logical host, không suy ra human touch/FPS.

Chỉ chụp ảnh nếu có display hợp lệ, nếu không ghi headless geometry/shaping + raw SHA. Không fake screenshot/FPS, không ngầm nghiệm thu Gate A/quyền phát hành.

## Z-S là đề xuất kế

Vườn bào tử→cổng bụi sao→tổ mẹ, Bào Tử Sao/Bọ Vỏ Trăng/Mẫu Sào Tinh. Chỉ làm sau 75 có receipt và đường đi thật; dùng luật có báo trước, mỗi vùng tối đa một cơ chế. Chốt ending/story (hạ tổ mẹ, bảo vệ Trái Đất, về sân) **riêng**, không coi đã có 76+ hoặc ending/media vô tận. Không public thêm asset chưa duyệt.
