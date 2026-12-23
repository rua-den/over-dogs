# Over Dogs · Sổ triển khai và nghiệm thu v1

**Lưu ý 23/12/2026:** thứ tự và phạm vi mới ở [PLAN](PLAN.md) và [GAME_DESIGN](GAME_DESIGN.md). Khi sổ này khác, theo hai tài liệu đó.

Đối chiếu [PLAN](PLAN.md) trên Xóm nhỏ V8 **f1cd96a1f4d4a723277a6d2313f3330ed56ae3b0**, tree b8f319d58a7074cc1e565f0075ccc833a3914a58. Đây là kế hoạch, không phải thông báo phase PASS. Nhãn hoạt động: **đã chốt / đang làm / đề xuất / chưa kiểm**. HTML chơi được ≠ port Godot hoàn chỉnh ≠ duyệt một tay/duyệt mỹ thuật.

## Đã có và giới hạn

- [Hành trình và luật mẫu](../prototypes/p0a5-04/tests/CLASSIC_MVP.md): fresh user gặp Vàng con → cho ăn → mượn đồng đội → tutorial 5v5 → nhận 3 cơm → về nhà. Xóm có 5 chặng bắt buộc, 3 vùng, 1 boss. Kho 6 cún ở prototype, đội tối đa 5; fixture sân 10 và thư viện không tăng đàn sở hữu. Chó luôn là đồng minh; mục tiêu là quái, không phải giống chó khác.
- Thư viện có 16 dáng + Na và Vàng con. **18/18 Idle, 8/18 Run dùng được**; baseline Godot 4.8 đã mở 32 clip và 128 crop. Bộ Run chưa đủ 10 cá thể; không tính hình tĩnh/CSS lặp là pose. Không thay Vàng con bằng chó vàng trưởng thành, Milo và Cardigan blue-merle chỉ là hai cá thể riêng.
- Hồ sơ 6 chó có thể thử 10 món/4 slot. Profile hiển thị ≠ trang bị theo đúng chân, góc và frame khi chạy/chiến. Giữ sân Goal v1, không thêm vòng chọn thường trực dưới chân. Giữ camera dọc/mobile-first, full auto ×1/×2/×4. Bản đồ thiên hà là giai đoạn tương lai; một map phụ không có nghĩa đã triển khai chương mới.
- Kiểm tra kỹ thuật: [luồng người chơi](PLAYER_JOURNEY.md), [so lưới](P0B_GRID_COMPARE.md), [import Godot](../tools/godot-yard-run/README.md). Chưa chứng minh FPS mobile, session tự nhiên 15–25 phút hay duyệt style của chủ dự án.

## Việc cần giao và người chịu trách nhiệm

| Mã, lane | Phạm vi & phụ thuộc | Tiêu chí đạt/đối chứng âm | Nếu thất bại |
|---|---|---|---|
| HOME-01 / UI-gameplay | Fresh→đặt tên→ăn→bản đồ→mượn đội→kết quả→về. Lượt chơi thật khác fixture. | Giữa từng bước tải lại không nhân bản cún/phần thưởng; mất tutorial vẫn có đường tiếp; màn thiếu thức ăn không cho hành động trừ kho âm. | Ghi chính xác bước/save fixture đã bỏ nhận dạng; không ghi đè save người dùng. |
| HOME-02 / yard | Sân 1/5/10, click chính con cún mở hồ sơ ở trên, thao tác ở dưới; ném bóng theo quy tắc cũ. | Chạm thân, thấy cún đúng, tới 3 con hợp lệ đuổi; giảm motion dừng chạy; ra/vào sân không để timer cũ hoặc thay save. | Idle đúng cá thể thay cho Run thiếu, không thay bằng chó khác hoặc nhân đôi tay chân. |
| ART-01 / hai artist | Beagle/Husky/Phú Quốc/Dalmatian/Samoyed; Pembroke/Cardigan/Chihuahua/Poodle/Schnauzer. Bám hình đã chốt, test từng pack riêng. | 4 hướng: pose chuẩn bị/contact/hồi/loop; alpha, rect, pivot, thời lượng, SHA thật; xem 48px, không lắc chân trụ hay đảo lông; native nhập lại .tres. | Cô lập asset fail; hình đã lưu trong repo chưa nói lên đã chạy ngoài sân. |
| GEAR-01 / gear UI + art | 10 món: icon trong túi → ô đã mặc → layer sát người → tháo; scale theo cá thể, không thay ảnh chó. | 6 chó × 10 món nếu tuyên bố toàn bộ; từng slot/đè món/reload. Phân biệt hình riêng cho 3 đôi giày; chân xa có occlusion hợp lý, áo không đè mặt hoặc đuôi. | Kiểm ở cỡ thật lẫn zoom. Không báo 18 chó chỉ từ 6 hồ sơ. |
| GEAR-02 / runtime + artist | Từ 2 dáng tương phản qua 4 góc từng frame Idle/Run, sau mở rộng ra player-visible; profile, sân và trận là ba use-case. | Từng combo lớp: đầu/cổ/ngực/bàn chân trước sau; đổi hướng/tháo khi đuổi bóng/cast dừng. Native xem lại anchor và z-order đúng. | Ghi cụ thể danh sách hỗ trợ và nói rõ chưa biết cho dáng còn lại; không dùng 1 điểm neo tĩnh cho cả roster. |
| PVE-01 / battle | ATB default 5 cún vs quái; P2 native dựa trên data & event trace của HTML, save tách khỏi render. | Cùng seed, cùng kết quả ở 3 speed; pause không trôi tick; đổi đội hình cùng lực đổi được kết quả, có thắng/thua/timeout/retry. | Không buff người chơi để test xanh; ghi kịch bản và truy vết. |
| MAP-01 / level + artist | Bản đồ **tùy chọn sau khi xong 5 chặng**; hướng đề xuất Sân lò gốm và Cua Gốm, cùng miền xóm. Mở từ map thật, không phải mockup. | New/old save: 5 chặng cũ giữ nguyên phí/thưởng/đất/end; optional locked/unlocked, vào thắng/thua/retry/exit/reload, không claim đôi. Có terrain, portrait/idle, asset nguồn. | Nếu fail thì giữ nguyên finish/replay cũ; không mở rộng vũ trụ hay bắt chơi map phụ để qua chương. |
| SAVE-01 / economy + QA | Schema ID/phiên bản bền, migration idempotent và rollback; phân biệt food/earned/claimed. | Test fresh, legacy có đồ, completed, corrupted, pending reward, đồng hồ quay ngược; retry/reload không chuyển đồ/mất cơm/nhân thưởng. | Tách backup; từ chối ghi đè save lỗi. Không đưa save thật lên public. |
| UX-01 / UI + tester | 320×568, 390×844, desktop; chữ Việt đủ dấu, safe-area, nút, focus, tương phản; mật độ HUD và grid còn cần người thật. | Tab/Enter/Back, cảm ứng, đọc tên dài/giá/HP/ATB; low/reduced state không mất thông tin; không horizontal overflow/vùng bấm chồng nhau. | Giảm nội dung phụ trước khi thu mục tiêu chạm. |
| PARITY-01 / Godot | Vượt P0G → P1 native imported assets + data mock/một flow. | Từ checkout sạch, 1 cún → mặc đồ → trận → về nhà → reload; so trace + save web/native; Linux/Windows/web/mobile tách riêng. | Export asset ≠ bản game Godot đã hoàn thiện. |
| OPS-01 / OC & QC | Mỗi release đóng băng SHA/tree, runtime allowlist, native regression, update đúng public link. | Từ package sạch và URL thật: load atlas đúng byte, console không lỗi; rời/vào scene; không có sources/review/ảnh cá nhân. | Rollback release ổn định; commit nhỏ độc lập; không block map/gear vì một giống đang sửa. |

## Quy chuẩn art phục vụ Godot

1. Mỗi asset có ID, version, reference public + SHA, skill dùng, tình trạng quyền. Giữ nguyên xuất xứ; không quảng bá artwork kế thừa như do team vừa vẽ. Tách quyền prototype và thương mại. Không xuất hình gia đình/ảnh riêng.
2. Git gồm master sửa được, provenance, lệnh export, atlas PNG alpha (nearest), metadata index/dir/rect/ms/pivot/event/hash. Không bịa seed; asset AI không tái sinh bit-for-bit thì giữ master làm input cho export. Public chỉ có bytes runtime được chốt rõ ràng.
3. Chân trụ phải kiểm anatomically qua từng pose, không lấy canvas pivot làm bằng chứng. Check ở 48px và sân thật, đúng dáng nguồn (tai/mõm/đuôi/đốm), chân mấp máy thật không chỉ trượt cả khung. Nếu một con không xuất hiện ở sân thường, dùng gallery và ghi phạm vi chính xác.
4. Item tách foreground/background giáp, mapping anchor theo body group → cá thể → hướng → pose, occlusion với tai, chân xa/gần; không bake phụ kiện bắt buộc lên mọi chó. Chốt 2 dáng trái ngược trước khi nhân rộng; tách Idle/Run/battle/action.
5. Hồ sơ tiến độ: source → crop đủ → chạy trong scene thật → kiểm runtime/native → người duyệt. Mỗi bước ghi unique IDs, bao nhiêu frame/directions, SHA và môi trường; không gộp số ảnh tĩnh với asset đã playable.

## Chất âm/VFX không làm trò chơi rối hơn

- AV-01: nhạc sân thưa/ấm, bản đồ phiêu lưu nhẹ, nhạc trận cùng motif; SFX feed/ball/equip và impact/cast/win/loss phân biệt. Ưu tiên một đoạn thật sự nghe được qua Intro → sân → trận → kết quả; map phụ dùng theme cùng vùng trước khi thêm bản phối. Chỉ nhạc/âm do team sáng tác/được cấp quyền; không sử dụng giọng riêng hoặc nhạc ngoài không rõ quyền.
- Dùng **một lớp presentation nhận event có kiểu** dùng chung cả classic/tutorial và campaign; consume toàn bộ event mới mỗi refresh dù chạy ×4, không suy từ mỗi lastEvent/tick nếu nhiều action trong một frame. action bị từ chối không phát cue thành công; gameplay simulation không phụ thuộc sound. Giới hạn tiếng hit khi đông; tránh phát x4 volume, âm lặp từ DOM redraw và nhạc chồng.
- First gesture để mở audio mobile; quản lý master/music/SFX hoặc mute, nhớ tùy chọn, pause/ẩn tab/thay scene/reload, có fallback khi WebAudio unavailable. QA đo đúng cue/thời lượng/boundary loop/peak/dung lượng, ghi thử mixer vs nghe tai người. Master/stems + compressed OGG/web, IDs giống nhau cho Godot; không tải full nhạc trước first paint.
- VFX contact bụi ở bóng chạm đất, feedback nhẹ trên đồ, báo trước cast của quái, thắng/thua đủ đọc khi tắt tiếng. Không thêm vòng chọn, flash trắng hay rung camera; reduced-motion giữ icon, chữ, dấu hiệu nguy hiểm tĩnh. Audit số event, pause/resume và 3 speeds trên 320/390/desktop; không ép âm thay accessibility.

## Đợt giao hàng & gate dài hạn

| Mốc | Sản phẩm phân biệt được | Gate người dùng/OC |
|---|---|---|
| Slice A / prototype | ART-01 nguyên bản theo từng pack; MAP-01 và GEAR-01 song song; AV-01 là lane riêng. OC ghép SHA đã QA. | Test resource/giả lập touch + golden V8; người dùng mở local HTML hoặc URL cũ. Không công bố % toàn game. |
| Slice B / thẩm mỹ & usability | HOME-02, UX-01, GEAR-02 hai dáng đối lập, demo 1/5/10; đo startup, p50/p95 frame, art/âm ở cỡ thật. | Đề xuất đo 60s×3/lượt/kích thước; budget thử p95≤33.3ms cho 30fps, tách máy yếu khỏi desktop. Còn cần physical Android/iOS/1 tay và quyết định HUD. |
| Slice C / P1 | PARITY-01 một tuyến Godot hẹp, sau đó P2 battle và P3 care/equip/save. | Artifact native tải được chạy từ checkout sạch, input và state parity. Không port mockup không giao diện chơi. |
| P0A–G | UX/art prototypes đủ luồng thắng/thua/đi-về; xác minh bấm thật/nguồn xuất; chọn lưới 5×6 vs 6×7 và duyệt art. | Không ép chủ dự án duyệt vì tests xanh. |
| P1–P3 | Native shell → deterministic tactical battle → nuôi/tuyển 1 đến 5, offline & save. | Log trận, một người chơi giải thích thắng/thua, migration an toàn; Vàng cũ tiếp tục là lựa chọn tốt. |
| P4 | 3 vùng/5 chặng/1 boss, 6 cún chọn 5, 10 món, một nguồn thu đất; extra stage không đếm như thiếu hoặc thay một boss. | Người thật chơi tự nhiên 15–25 phút, đổi đội, thắng/thua/tái đấu/reload; không lấy tổng simulated tick thay thời gian. |
| P5–P6 | Stress 50/200 cá thể, đất/canh gác/quản lý đói; online có ledger/server clock khi cần, không PvP chó–chó. | Claim idempotent, quay lại hiểu thu/chi, không ép quảng cáo; online alternative chưa chốt. |
| P7–P11 | Nông thôn → đô thị → thế giới → vũ trụ bảo vệ Trái Đất → vô tận, mỗi biome thử một vertical slice trước sản xuất rộng. | Không dùng phase xa để diverts việc cần hôm nay. Vàng vẫn có vai trò ở cuối trận/campaign. |

**Đợi chủ dự án chốt:** lưới thật/HUD/mức dễ đọc, art từng giống/gear, ngưỡng máy hỗ trợ và benchmark trên thiết bị thật, kinh tế cuối & trần offline, mô hình online (nếu có), style vùng lớn. OC được tự chia việc và đề xuất; không tự ghi đã duyệt, đổi kinh tế hay publish tải riêng.
