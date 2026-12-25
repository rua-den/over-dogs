# Z-S · Không gian sâu: 76–78, đường kết hữu hạn

**Hợp đồng giao việc/QA, chưa PASS.** Baseline exact main bdbc95b20b0ad25f99ecb850dbddb93d26a34e65 tree 3cf24a8fe5f76908415999566a4ed7eed80a0055 (local 4ee2d00 cùng tree), [Z-O 75 màn](../zo/README.md), [roadmap Z-S](../../../ROADMAP_SPACE_2026-12-24.md), [thiết kế](../../../GAME_DESIGN.md). Owner waiver chỉ bỏ chặn phát triển bởi human Gate A, không giả lập bằng PASS. Game đích Godot native 4.8, không public bản mới/không thêm art/audio.

## Một luật tách bào tử, cảnh báo trước

| Màn / goal | Hành vi và quyết định xếp đội | First reward |
|---|---|---|
| 76 Vườn bào tử · eliminate | Bào Tử Sao (bao-tu-sao) báo ô 11/13 ở lượt actor thứ 2, lượt chính actor tiếp theo sinh tối đa một Bào Tử Con; Bọ Vỏ Trăng (bo-vo-trang) cản lối. Thử chiếm ô để ngăn tách, hoặc ưu tiên hạ parent. | 1620 cơm +10 đá |
| 77 Cổng bụi sao · hold | Giữ 2/3 cọc đủ20s; tách tối đa 2 ở các ô 6/8/11 theo thứ tự cố định, giữ cọc biên và chặn ổ. | 1640 cơm +10 đá |
| 78 Tổ mẹ · boss Mẫu Sào Tinh (mau-sao-tinh) | Pha 1 giáp gương đã học ở Z-W; lượt chính boss khi HP ≤50% chuyển pha 2, xóa giáp hiện tại/vệt báo đổi sườn, báo ổ tách. Lượt chính tiếp theo thực hiện đúng một lần tách; sau đó đánh thường, không miễn nhiễm/armor hoặc sweeping ẩn. Chiến thắng chặn hiểm họa và có đoạn kết chữ hữu hạn, trở lại sân, chơi lại màn 78. | 1660 cơm +10 đá |

Chapter12 Không gian sâu. Dữ liệu split_actor = ID parent, split_rule chứa foe bao-tu-con, candidate_cells theo thứ tự authored, max_count 1/2, warn_actor_turn 2 tại 76/77; 78 dùng điều kiện trigger_hp_pm500 trên **lượt chính boss**, cùng actor với mirror. Không tách tự nhiên chỉ do tụt HP giữa hai lượt, không auto resolve ngay lúc warn. Thứ tự ô xác định từ dữ liệu; resolve lần kế trên từng ô hợp lệ **trống tại thời điểm resolve** và chưa reservation; xét blocker/dead/occupied, tiếp tục ứng viên theo thứ tự cho đến max_count, không tìm ngoài danh sách, không đổi mục tiêu, không retry ô bỏ lỡ, không spawn trùng/ngoài bàn/chain/sinh tiếp từ con, không ghost spawn sau parent gục/terminal. Pha2 boss bỏ cả mirror side và pending; chỉ đánh thường sau lần split, không quay pha1. Báo rõ max/actual count, cảnh báo bị hủy khi terminal. Bàn 5×6, auto-battle giữ nguyên; không thêm zero-g.

## Kinh tế, save, ending

Replay lần lượt 486/492/498 cơm +3 đá, quota ngày hiện có; không thêm shard/mốc80/gear/dog/tier mới, giữ trần nguồn thụ động/ngày như trước. Save v5 same schema, 76 khóa ở save trước thắng75; thắng76→77→78, unlock đúng và replay ổn định, thua/retry/reload không nhân quà; old75 decoder từ chối đọc/ghi/cất/xóa save76+ byte-identical. 75×3=225 trace digests exact trước/sau, full suite + QC độc lập.

Ending **thật** (không phim giả, không auto-Endless): sau thắng78 lần đầu, phần thưởng thật, đoạn kết chữ thông báo cuộc xâm nhập dừng lại và đoàn cún trở về; Continue/return về sân. Lưu cờ đã xem độc lập với epilogue60; reload trước khi đọc xong vẫn phục hồi luồng ending, sau đã xem không phát lại/nhận lại quà. Save đã thắng78 vẫn về sân, map và replay78; không có màn79, không nút mở chế độ vô tận giả. Kiểm thua78 không hiện kết, thắng/reload/unread/ack/replay và byte rewards; không ảnh hưởng epilogue60. Art/VO/endless là backlog riêng nếu owner duyệt.

## Tài nguyên tạm, không final art

Reuse nguyên byte; không sinh art/audio mới. Native marker geometry không phải sprite mới. [SOURCES](../../../../game/assets/SOURCES.md), [RIGHTS_LEDGER](../../../RIGHTS_LEDGER.md).

| Alias | Runtime | Source / SHA-256 baseline |
|---|---|---|
| Vườn bào tử / Tổ mẹ | game/assets/bg/san-lo-gom.webp | prototypes/p0a5-04/art/generated-yard/san-lo-gom.webp · 04582a6b7d84a3728e7a87f2d4d27c6824a2afbcf30eea71cfadd9a03174d4ec |
| Cổng bụi sao | game/assets/bg/san-phoi.webp | prototypes/p0a5-04/battle/assets/od-san-phoi_v001-play.webp · 406e329cc8ce3905cf97bb37cb169971a2027905e4869f63df5699ae0d7dc50e |
| Bào Tử Sao / Bào Tử Con | game/assets/sprites/wisp_idle.png | prototypes/p0a5-04/art/battle-idle-v1/wisp.png · 2cbfff1cf840c5acc97eb73915fa0d6f3f13eef0b7f3d6e1e273c8a50826b683 |
| Bọ Vỏ Trăng | game/assets/sprites/beetle_idle.png | prototypes/p0a5-04/art/battle-idle-v1/beetle.png · 59946f317f16df6ab3dfcbac4cb1a22b19ffba663d53dd33c8da50e9c05d03e6 |
| Mẫu Sào Tinh | game/assets/sprites/root-guardian_idle.png | prototypes/p0a5-04/art/battle-idle-v1/root-guardian.png · ddd51d29beed964f5d1959b7d3a938e96b9bb04ad4009c16e5913acdcc3e787f |

Thay art sau khi có master, prompt, metadata, kiểm pixel size và quyền. Bản native private, không đổi public web.

## Dev/QC theo gói

- ZS-RULE-01: actual split warn không spawn, resolve next actor turn, fixed candidates/max/order, moved-in/out/blocked/reserved/edge/death/terminal; all occupied=0, no retry, con không tự split; A/B vô hiệu split đổi trace, đúng ×1/2/4.
- ZS-EARNED-01: cùng byte save thắng75 từ [earned](../zo/earned/README.md); ít nhất một line thắng từ đội đã kiếm được, 3 thế độc lập, thử thua và đổi vị trí. Không giả đội cấp cao hoặc gọi synthetic stress fixture là human balance. Giữ 1–75.
- ZS-HOLD/BOSS: thật giữ20s ở77, 78 actual HP threshold → lượt actor → phase marker → warn → split một lần → đánh thường; phase1 mirror hiện tại/pending khác pha2, không giữ 65% damage multiplier do stale state, không đòn miễn phí.
- ZS-END-01: win78 first/replay/reload/ack/return yard, không vượt78, thưởng và seen state nguyên vẹn; old epilogue60 replay unchanged. Mỗi slice QC và OC tích hợp ngay, không đợi ending để push76 đạt; chưa full PASS cho đến đủ proof.

## Native UI audit (headless geometry/shaping khác graphical)

[game-map C1/C3/C4/C5/C6](../../../../prototypes/game-map/index.html) issue UX-MAP-ZS-01, UX-FIGHT-ZS-01/02, UX-RESULT-ZS-01, UX-END-ZS-01; trạng thái chưa test. VI/EN ×320×568,390×844,1280×720; actual active tab12 phải tự scroll thấy, 76/77 ordinary58px, 78 explicit boss96px, lock đúng và không giả79. Full CTA inside actual logical host, 56px (≥44) và không cắt reward preview; adaptive frontier map scope. Result title/labels dùng shaped Node.tr + Label.get_total_character_count, không suy từ raw Label.text.

C3: hollow diamonds ở fixed candidates là biểu tượng ổ tách, không phải danger damage. C4: cùng cells visible armed khi actor thực sự warn, diamond sáng/3 chấm phân biệt setup và live, không chỉ màu; marker trên unit dưới FX/control, x=.50/y=.18, bán kính cap theo cell size; kiểm actual Board state, cells và source bounds riêng, không đè status/HP, không gọi vẽ screenshot khi chỉ headless. Sau resolve/gục/terminal không ghost marker. Boss pha1 mirror bracket/pending, pha2 rõ phase state + hết mirror, chỉ split cue; kiểm actual foe card/status, không thêm game mechanics từ planned art. C5/C6 actual reward (1620/1640/1660 +10, replay đúng), lose/retry, return route. Ending thật text + CTA về sân đủ chiều ở mỗi width, trạng thái chưa đọc recover qua fresh process/mount; replay chỉ nhận phần replay.

Chỉ chụp ảnh khi có display thực hợp lệ. Native geometry + shaped labels + event receipts không chứng minh pixel contrast, FPS, cảm nhận hoặc Android/iOS/Windows/human test. Kể cả code đủ78 cũng không phải toàn bộ game production.
