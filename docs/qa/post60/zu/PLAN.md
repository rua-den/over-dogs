# Z-U · Đô thị, kế hoạch tích hợp mẫu 64–66

**Đây là hợp đồng giao việc/kiểm thử, chưa phải biên nhận PASS.** Baseline main `000986c7`, tree `9c14556033f74650b3d87c64d44048c54cc54407` (local `104ab7e` cùng tree), đã có 63 màn. Đọc [biên bản Z-R](../zr/README.md), [tuyến kiếm thật](../earned/README.md), [GAME_DESIGN §7–8](../../../GAME_DESIGN.md), [roadmap tới vũ trụ](../../../ROADMAP_SPACE_2026-12-24.md). Chủ dự án cho tiếp tục phát triển, không dùng waiver Cổng A như kết quả chơi bởi người thật. Chỉ làm 3 màn mẫu chapter 8; không ghi 67+ hoặc cơ chế chưa có thành nội dung đã chơi được.

## Mỗi trận dạy một quyết định

| Màn / mục tiêu | Hành vi trong sim | Người chơi cần thấy và làm được trước trận | Thưởng lần đầu |
|---|---|---|---|
| 64 Chợ sớm / eliminate | Bướm Đèn `buom-den`: đòn hợp lệ được ưu tiên như thường; nếu phải tiến, `light_cells` làm điểm ưu tiên trong các bước hợp lệ **cùng độ dài đường** tới mục tiêu, ô đèn hoặc ô kề theo Manhattan. Không kéo cưỡng bức, thêm lượt, đi vòng vô lý hoặc dao động vô tận. Cua Sắt `cua-sat` giữ lối hẹp, còn ít nhất một đường sườn trống. | Dấu đèn (bóng đèn/tia có hình dáng, không chỉ nền vàng), một lối mở thấy ngay. Chọn cún cận chiến ở lối hở hoặc cho cún đánh xa hỗ trợ; không nhắc bấm điều khiển giữa auto-battle. | 1.380 cơm + 10 đá |
| 65 Ga trên cao / hold | Giữ 2/3 cọc đủ thời gian theo luật hold hiện có, không tái phát minh luật. Cùng đèn làm đường tiến của Bướm; luôn bảo đảm có lối hợp lệ tới các cọc. | Phân biệt đèn, cọc và ô chặn (hình khác nhau). Tooltip nói rõ giữ cọc, không bắt hạ hết. Thử một thế giữ và một thế bỏ cọc. | 1.400 cơm + 10 đá |
| 66 Trạm bơm / eliminate, boss true | Nhện Cáp `nhen-cap`: báo vùng dây cố định giữa hai cột, đòn chỉ xảy ra lượt của **chính boss** kế tiếp. Ô báo không đổi nếu mục tiêu rời đi; sát thương chỉ quân đối địch còn đứng đúng vùng khi đòn đến. Biên an toàn để đội tránh dây, luôn có lối hợp lệ. Boss gục/kết thúc trận thì không còn đòn ma sau kết quả. | Xếp rải hai bên, thấy cột (hình đứng có đầu dây) và đoạn gạch/đôi nét nối các ô nguy hiểm, không che máu/cọc. Dấu cảnh báo có trước strike, giữ đủ theo nhịp auto/×4 mà không khóa bố cục; log sát thương phải khớp ô thực. | 1.420 cơm + 10 đá |

Không đổi cơ chế hiện hành 1–63 (kể cả 60 epilogue, Vây V 63), đội chó, bậc đồ, giới hạn cấp/sao, mode Tháp/Tuần, nhiệm vụ và giá shop. **Không chó đối địch.** Không phát mảnh mới trong 64–66 (chưa tới ngưỡng 70), không phần thưởng cún/món mới, không đệm `economy.drops` giả. Replay 30% / giới hạn 10 thưởng/ngày như cũ (414/420/426 cơm +3 đá trước khi chạm trần; không thưởng lần đầu nữa). Nguồn thụ động/ngày không được tăng riêng vì 3 màn này; giữ mức trần 60 hiện hành.

## Tài nguyên và bảng soi UI

Dùng lại nguyên byte (bản game native kín, tạm), không tạo art mới. Nguồn và SHA-256 trên baseline:

| Alias Z-U | Runtime | Nguồn kế thừa / SHA-256 |
|---|---|---|
| Nền chapter 8 | `game/assets/bg/san-phoi.webp` | `prototypes/p0a5-04/battle/assets/od-san-phoi_v001-play.webp` · `406e329cc8ce3905cf97bb37cb169971a2027905e4869f63df5699ae0d7dc50e` |
| Bướm Đèn | `sprites/crow_idle.png` | `prototypes/p0a5-04/art/battle-idle-v1/crow.png` · `4636907a38a0dfc92f2a50e3a9a933c0ea904a648695aa407fd338eaa778aa85` |
| Cua Sắt | `sprites/kiln-crab_idle.png` | `prototypes/p0a5-04/art/battle-idle-v1/kiln-crab.png` · `bba71a4106d2d332dc93e62aa05e8a48017874fe3545722aff05ae7b6766f9ba` |
| Nhện Cáp | `sprites/coc-tia_idle.png` | [Master Cóc Tía v01](../../../../art/source/coc-tia-v01/README.md) · `445ebf93b87754be5e30df7fb70f82acf45f727bb4fb91a7af10d92a1145cc6e` |

Các dấu đèn, cột/dây cảnh báo là hình học UI native, không gọi là atlas riêng của quái. Nếu thực tế dùng nền/atlas khác, receipt phải ghi đúng file+hash lại. Update [SOURCES](../../../../game/assets/SOURCES.md) với alias sau khi tích hợp; mọi nguồn hiện hữu theo [RIGHTS_LEDGER](../../../RIGHTS_LEDGER.md), chưa được phát hành thương mại, không tự đưa art kín lên public web. Công việc web riêng không phải chứng minh gameplay 64–66.

Gắn bằng chứng vào [game-map có sẵn](../../../../prototypes/game-map/index.html), không dựng board mới. Các mã đề nghị (trạng thái **chưa kiểm** cho đến khi QC):
- `UX-MAP-ZU-01` (C1): chapter 8 ở sau chapter 7; khóa 64 nếu chưa thắng 63; boss 66 có nhãn Trùm/Boss; xem thưởng trước trận.
- `UX-FIGHT-ZU-01` (C3/C4): đèn, cọc, ô chặn phân biệt không phụ thuộc màu; tip ở lúc chọn đội; chạm ô, cún, thẻ quái không che vùng cần thấy.
- `UX-FIGHT-ZU-02` (C4): khung warn và khung next-turn strike của Nhện Cáp, cùng đội/cảnh/camera; mép ngoài vẫn đọc được và hiển thị vùng đã báo chứ không đuổi theo cún. Nếu chỉ bắt được headless draw metadata thì ghi **chưa duyệt ảnh**, không dùng mockup thay screenshot.
- `UX-RESULT-ZU-01` (C5/C6): giữ nhãn thưởng, retry/reposition; thắng 66 quay về sân; không nút 67 giả.

Kiểm Godot viewport **320 / 390 / 1280** (VI và EN; tiếng Việt là chuẩn, EN có fallback rõ; không bỏ thiếu glyph, tràn chữ, nhãn cọc/HP). Chụp native thật trước/mid/after nếu có cửa sổ đồ họa, cùng tỉ lệ. Kiểm cỡ hitbox thao tác tối thiểu như test trước (44px), vùng cảnh báo nằm trong ô và không đè health indicator. Với headless, kiểm node/cell/marker có thực, không chỉ chuỗi log; ghi giới hạn ảnh/FPS thiết bị riêng.

## QC thực thi trước khi chốt

Dùng đúng Godot Linux 4.8, checkout sạch riêng; XDG data/config/cache mới và **chỉ save tổng hợp**, không đọc/chỉnh save người dùng. Ghi SHA ứng viên, tree, lệnh exit code và log thô.

| ID | Bằng chứng/gate |
|---|---|
| ZU-RULE-01 | Với Bướm: mục tiêu trong tầm → đòn không bị lure; khi không có đường ngắn đồng hạng ưu tiên đèn không được đi lệch; cùng độ dài → chọn ô sáng/kề trống; đèn bị chiếm/chặn/out-of-board, không đường, lối sườn. Kiểm xác định cùng đầu vào, không thêm action/di chuyển. Với Cua: không chặn cả bàn, không spawn vào chướng ngại. |
| ZU-RULE-02 | Hold: đủ 2 cọc/time thắng; mất cọc/thất bại/retry đúng luật. Kiểm chính sim, cọc thực hiển thị. |
| ZU-RULE-03 | Boss: mẫu có warn + strike thật, log tọa độ trước và sau; vị trí rời khỏi dây → không bị trúng, vào dây trước đòn → xét theo vị trí hiện tại, hai biên an toàn, chết/terminal không strike thêm, không double damage do marker. Chạy cùng đội ở ×1/×2/×4, so trace/ticks/HP/outcome/reward. |
| ZU-SEAM-01 | Mở bản sao save v4 thắng 59/60, kiểm epilogue/khóa 61 như cũ; v5 thắng 62 khóa 64; v5 thắng 63 thấy 64; thắng thật từng trận 64→65→66 rồi reload từ file và return yard; mất lần đầu không unlock/grant, replay không double grant. Giữ version 5, checksum/revision, backup, save không downgrade; app cũ 63 màn từ chối đọc/ghi/xóa/archive save thắng 64+ (cùng schema nhưng vượt stage_count), giữ hai bản byte-identical. |
| ZU-PARITY-01 | Base/candidate: so chính xác 63 màn cũ ×3 formation cố định/earned, hash tiêu chí và trace. Các test cũ + mới run_all, test map/save; không nhận thay đổi economy dùng cho 1–63. Tách lỗi harness/engine teardown thực tế khỏi lỗi runtime. |
| ZU-EARNED-01 | Dùng bản thắng 63 từ [earned route](../earned/README.md) không chèn đồ/cấp; thử 3 thế định trước mỗi màn (copy cùng save, không pha giữa các thế). Có ít nhất một lối thắng hợp lệ mỗi trận không farm/mua. Đổi vị trí sau thua chứng minh luật có quyết định; chỉnh chỉ màn mới nếu kẹt, giữ log trước/sau. Nhịp 20 trận/ngày ~5 ngày thay vì mục tiêu 25 cho 1–60 là lệch đã biết, không phải lỗi được phép nerf toàn game ở gói này; cần dữ liệu chơi thật riêng. |

Có thể tái dùng `game/tests/test_zr_map_save.gd`, `test_floodplain_rules.gd`, `test_battle_speed.gd`, `test_save_store.gd`, `test_ui_poses.gd` và harness earned theo receipt. Test mới phải chỉ tên file thật sau khi dev tạo. Lệnh chung:

```sh
godot --headless --path game --import
GODOT=/usr/local/bin/godot bash game/tests/run_all.sh
```

OC tích hợp từng slice đã reviewed/tested (64 trước nếu độc lập; 65/66 chỉ lên khi có luật và seam đi được); không đợi vẽ art, không đẩy stage ID rỗng. Giữ bảng kế hoạch này và **thêm** receipt thật dưới cùng thư mục. Mỗi con số PASS phải map tới kiểm cụ thể. Test headless không chứng minh human, FPS trên điện thoại hay quyền tài nguyên.

## Việc kế tiếp sau receipt 66 (đề xuất, chưa mở)

1. **Z-N:** đèo mây / đầm phá / hải đăng; thử một luật gió có dấu hướng và nhịp báo trước; Cua San Hô, Bọ Kèn Gió, boss Cá Đuối Mùa Gió. Chỉ làm mẫu sau khi 66 có đường đi thật/không mất save và quyết định xếp đội đáng kể; không gắn ID trước dữ liệu.
2. **Z-W:** cảng trung chuyển / trạm băng / đài tín hiệu; Bọ Gương, Sứa Đèn, Cự Giáp Cực Quang; tiếp sức thế giới sau Z-N. Cần 1 mẫu, giữ đội cũ và quyền lợi mode trước, xác minh kinh tế/shard cho ngưỡng mới.
3. **Z-O → Z-S:** bệ phóng / vành vệ tinh / trạm chắn rồi vườn bào tử / cổng bụi sao / tổ mẹ. Kén Nhật Thực và Mẫu Sào Tinh là đề xuất boss; tối đa một luật sân mỗi vùng, dấu cảnh báo phi màu; bàn 5×6 hiện hành, không cần vật lý không trọng lượng. Đích hữu hạn: bảo vệ Trái Đất, trở về sân, sau đó vô tận tùy duyệt. Không hứa tổng số màn/thời gian hoàn thành.
4. Bậc đồ sau 60, mảnh ở các ngưỡng và thêm giống phải có cân bằng/nguồn cấp rõ; chưa tự mở. Art được giữ backlog và chỉ thêm khi có pipeline/nguồn phép dùng, từng source+PNG+manifest+review độc lập. Trước release/public asset check riêng và human Gate A chưa được đánh PASS.
