# Hợp đồng Bước 2 • Luật 12 cún, số liệu, máy cân bằng

Con số trong `data/*.json` là số đang dùng. Số trong tệp này là số lúc khởi đầu, xem phần đã đổi ở [BALANCE](../docs/BALANCE.md).

Số gốc: [GAME_DESIGN](../docs/GAME_DESIGN.md). Tệp này chốt chỗ mà tài liệu đó chưa nói rõ. Luật web cũ (`sim/`) giữ nguyên tới khi màn chơi chuyển hẳn sang luật mới.

## Số nguyên

- Máu, khiên, sát thương, thanh, tốc: số nguyên. Hệ số: phần nghìn (`1250` = +25%).
- Một quy tắc làm tròn: `Fx.mul(v, pm) = (v * pm + 500) / 1000` (chia nguyên, chỉ dùng cho số không âm).
- Lực giữ ở dạng phần nghìn (`power_m`), chỉ làm tròn về điểm máu một lần ở cuối: `max(1, (v + 500) / 1000)`.
- Không `float`, không `randf`, không giờ thật trong `battle/` và `meta/`.

## Dữ liệu • `data/*.json`, đọc qua `meta/game_data.gd` (`class_name GameData`)

- `dogs.json`: 12 cún: `id, name, breed, art, role (do|can|sua|ho), rank (quen|kheo|doc), hp, power, speed, range, armor_pm, skill {kind, every, ...số riêng}, tier_pm [1000,1200,1400,1600]`. Bông `[1000,1100,1200,1300]`. Mây `[1000,1200,1300,1300]`.
- Mã cún: `vang muc tuyet milo lap xoay bap dau xu may bao bong`.
- `foes.json`: `id, name, art, tag (rat|toad|crow|wisp|shell|boss), hp, power, speed, range, pattern (near|weak|boss)`. Trùm có thể có thêm `shell: true`.
- `gear.json`: 12 món, 3 bộ, 3 bậc, 4 ô.
- `stages.json` giữ cho bản web. Màn mới ở `campaign.json`: `id (1..60), chapter, name, goal (eliminate|hold), foes [{foe, cell}], tune_pm, tip`. Bước 2 gồm màn 1–20. Chương 3 (21–30) có thêm danh sách `hot_cells` (ô 0–29, không trùng) và `shell_plates` trên riêng trùm màn 30.
- `economy.json`: mọi con số thu, chi, tăng độ khó.
- `GameData.validate() -> Array[String]`: trả danh sách lỗi (thiếu khóa, mã lạ, ô trùng, số ngoài khoảng). Rỗng là đúng.

## Tính chỉ số • `meta/progression.gd` (`class_name Progression`)

- Cấp: `1000 + 40 * (L - 1)`. Sao: `1000 + 150 * (S - 1)`. Hai hệ số nhân nhau.
- Giá trị một ô đồ `v = bậc (50|100|150) + 7,5 * cấp ô` phần nghìn, tính theo phần vạn để khỏi mất số lẻ. Vòng cổ: lực `v`. Áo: máu `v`. Khăn: máu `v/2`, lực `v/2`. Giày: tốc `0,4 v`. Ô trống cho 0.
- Thưởng bộ cộng vào cùng tổng phần trăm của đồ. Phối hợp đội nhân sau cùng.
- **Cấp ô là 4 rãnh chung cho cả đội** (vòng cổ, áo, khăn, giày), không thuộc về con cún. Thay cún không mất gì. Món đồ thì cún mặc.
- Bậc chiêu theo cấp: 10, 25, 40.
- `build_unit(dog_id, build, slot_levels, team_ids) -> Dictionary` cho `DogBattle`. `build`: `{level, star, gear: {collar, vest, band, paws}}`, mỗi món `{item, tier}`.
- `foe_pm(stage) -> int`: màn 1–10 `1055^(n-1)`, từ 11 `1029`, trùm chương (n chia hết 10) nhân `1100`, nhân `tune_pm`. Áp cho máu và lực quái.
- Giá: `level_cost(L) = 40 L`, `star_cost`, `slot_cost(L) = 5 L` (một rãnh thay cho năm, tổng chi không đổi), thưởng màn, rương, đánh lại.

## Trận • `battle/dog_battle.gd` (`class_name DogBattle extends RefCounted`), `battle/dog_unit.gd` (`DogUnit`)

- `static func create(stage: Dictionary, formation: Array[int], squad: Array[Dictionary], foe_pm: int) -> DogBattle`, `step()`, `run()`, `result()`. `RULES_VERSION := "dogs-4-assist"`.
- Bàn 5×6, nhịp 300 ms, thanh 1000, tối đa 300 nhịp (90 giây), không thắng thì `lost` (lý do `timeout`). Giữ cọc: 90 giây, 20 giây cộng dồn, như bản web.
- Trạng thái đọc được giống `BattleSim`: `units, events, tick, outcome, reason, hold_ms, stakes, stage`.
- Mỗi sự kiện: `{tick, actor, kind, skill, target, effects: [{unit, kind, amount, from, to}]}`. `kind` của hiệu ứng: `damage, blocked, heal, shield, gauge, push, move, mark, focus, faint`. Không có câu chữ trong `battle/`.
- `result()`: `outcome, reason, ticks, units_left, stats[]` theo từng cún: `damage, taken, healed, shielded, gauge_given, gauge_cut, set_value`.

### Thứ tự một lượt

1. Cộng thanh cho mọi con còn sống, rồi xét theo mã từ nhỏ tới lớn. Đầy thanh: trừ 1000, đếm lượt, xóa bộ đếm lùi thanh của nó, dấu trên người nó giảm 1.
2. Mục tiêu: gần nhất, rồi ít máu nhất, rồi mã nhỏ. `weak`: ít máu nhất trong tầm. Quái đang bị một cún kéo chú ý (`focus`) thì đánh con đó nếu trong tầm. Lần kéo sau thay lần trước, hết sau lượt kế của quái dù có đánh được hay không.
3. Mỗi cún đếm số lượt từ lần tung chiêu trước (`charge`). Đủ `every` lượt mà chiêu dùng được thì dùng và đếm lại từ 0. Không dùng được thì đánh thường, chiêu **giữ lại**, không dồn thành hai lần. Lần đầu có thể sớm hơn nếu có `first`.
4. Không có ai trong tầm thì đi một ô theo đường ngắn nhất. Trong trận tiêu diệt có tầm nhìn rõ (không có ô ẩn hay giảm tầm), cún vừa hạ quái mà hết mục tiêu trong tầm và chưa di chuyển sẽ bước ngay một ô tới mục tiêu gần nhất có đường đi. Không thêm lượt đánh.
5. Quái: cứ lượt 1, 4, 7... đánh 130%. Trùm: lượt 3, 6, 9... lấy đà, lượt kế quét mục tiêu 100% và các ô kề 55%.

### Sát thương, đúng thứ tự

lực × hệ số đòn → khắc chế 1250 (Cắn lên `rat|toad`; Sủa xa lên `crow|wisp`) → vỏ 850 (chỉ đòn thường) → Săn Đêm 4: 1400 cho đòn đầu của con này lên mỗi quái → dấu của Đậu 1200 → giảm sát thương của người nhận → làm tròn → khiên đỡ trước → máu.

Canh Sân 4: lần đầu còn sống và dưới 40% máu thì có khiên 12% máu tối đa. Khiên không cộng dồn, lấy giá trị lớn hơn.

### Lùi thanh

Lần lùi thứ k lên một quái kể từ lượt gần nhất của nó chỉ còn `1/2^(k-1)`. Thanh không xuống dưới 0.

### Chiêu

- `guard` Vàng: bạn dưới 50% máu trong 4 ô: chạy tới ô trống kề bạn, khiên 1800 lực cho bạn, 900 cho mình, quái với tới bạn quay sang Vàng. Không có ai cần: đánh `hit_pm` 1100.
- `herd` Mực: đánh 1200, lùi 450, đẩy quái một ô về cột giữa nếu trống.
- `aura` Tuyết: hồi 1100 lực cho bạn trong 1 ô và mình, rồi đánh thường.
- `nip` Milo: đánh 1600, lùi 500, quái quay sang Milo.
- `dig` Lạp Xưởng: chọn quái tầm xa nhất rồi ít máu nhất, hiện ở ô trống cạnh nó, đánh 1900. Bốn lượt một lần. Có `draws: true` thì quái kề ô đáp quay sang nó.
- `leap` Xoáy: quái ít máu nhất trong 4 ô, nhảy tới ô kề, đánh 1900. Hạ quái **bằng cú vồ**: +400 thanh. `draws` như Lạp Xưởng.
- `bark` Bắp: đánh 1100, quái kề mục tiêu 500. Hạ quái bằng bất kỳ đòn nào: hồi 800 lực cho bạn ít máu nhất.
- `mark` Đậu: đánh 1000, dấu 3 lượt của quái đó.
- `trick` Xù: hai quái trong tầm lùi 550 × bậc chiêu, không sát thương.
- `howl` Mây: bạn trong 2 ô +550 thanh × bậc chiêu, quái trong tầm quay sang Mây, rồi đánh thường. Lần đầu ở lượt 2 (`first: 2`), sau đó 3 lượt một lần.
- `nap` Bánh Bao: hồi 1400 lực cho bạn trong 2 ô và mình, không đánh.
- `zoom` Bông: khiên 1250 lực cho bạn trong 2 ô và mình, vụt sang cột đối xứng nếu trống, rồi đánh thường nếu còn trong tầm.
- Bậc chiêu nhân vào sát thương, hồi, khiên của chiêu. Mức cho thanh của Mây và mức lùi thanh của Xù nhân với tỉ lệ tốc hiện tại trên tốc gốc, làm tròn rồi nhân bậc chiêu.
- Hồi máu và khiên coi là không dùng được nếu không ai được gì: hồi máu cần một bạn dưới 85% máu, khiên cần một bạn có khiên nhỏ hơn khiên mới.

## Bản lưu và tiến trình • `meta/player.gd` (`class_name Player`), `save/`

- `Player` là chỗ duy nhất đổi tài nguyên: `level_up, star_up, slot_up, equip, set_team, claim_stage, claim_daily, replay_reward`. Mỗi hàm trả `{ok, reason}`, không đổi gì khi thất bại. Thưởng lần đầu mỗi màn chỉ nhận một lần.
- Bản lưu phiên bản 2, chuyển từ phiên bản 1 không mất đội hình và màn đã qua (theo khả năng). Sổ mua hàng nằm ở tệp riêng, chỉ ghi thêm, không bao giờ bị bản lưu hỏng kéo theo. Chưa có hàng bán.
- Ngày mới tính theo giờ máy. Lùi giờ máy không cho thưởng thêm. Lỡ đặt giờ tới tương lai rồi chỉnh lại thì tính mốc mới từ ngày hiện tại, không thưởng ngay, hôm sau nhận bình thường.

## Máy cân bằng • `tools/balance/`

- Chạy đúng `DogBattle` và `Progression`, không chép luật. Song song nhiều tiến trình, mỗi lượt khoảng một phút.
- Báo: tỉ lệ thắng từng cún ở đầu game và cuối game, đội mạnh và yếu, cách ráp tốt nhất từng cún, tỉ lệ lượt quái bị mất, nhịp ngày, chỗ kẹt.
- Ngưỡng: từng cún 48–52% đầu game và 47–54% cuối game; không cún nào có mặt trong hơn 60% của 40 đội mạnh nhất; quái mất dưới 30% lượt; không ai kẹt cứng.

## Chương 3 • Sân lò gốm

Gạch nóng được đánh dấu trước trận. Kết lượt trên gạch nóng: mất 5% máu tối đa (tối thiểu 1), trừ khiên trước; cả cún và quái đều bị. Không quy công hạ gục cho con nào. Màn tiêu diệt dừng tính nhiệt sau đòn kết thúc; màn giữ cọc vẫn tính khi cuộc đấu còn diễn ra.

Trùm Cua Gốm ở màn 30 có hai mảnh giáp: nhận 35% sát thương trước khi vỡ. Mỗi đòn chiêu gây sát thương làm rạn một mảnh; đòn phá mảnh cuối và các đòn sau gây đủ sát thương. Gặp nó ở màn 15 vẫn dùng luật vỏ cũ. Không đổi dữ liệu trận, thưởng hay định dạng lưu màn 1–20.

## Chương 4 • Kho thóc

Màn 31–40 có `blocked_cells` là các bao thóc ở nửa bàn quái: chặn bước, đào, đẩy, điểm đáp; không chặn đòn đánh xa, không chiếm cọc. Vua Chuột có một lần gọi thay lượt thứ 3. Mỗi ô đích trống nhận một chuột theo thứ tự ứng viên (tối đa hai), chỉ số nhân theo màn, thanh khởi đầu 0 và chưa được ra tay trong tick sinh; ô có người hoặc bao bị bỏ qua. Không đủ chỗ vẫn tiêu lượt gọi. Số chuột mới còn sống tính vào điều kiện thắng.
