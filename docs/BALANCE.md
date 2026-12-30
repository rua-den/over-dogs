# Cân bằng • số đo ngày 24/12/2026

Mọi con số dưới đây do máy cân bằng đo trên `DogBattle`, `Progression` và `Player` thật. Đây là mô phỏng, chưa phải người chơi thật.

## Cập nhật 30/12/2026

Các số bên dưới đo ngày 24/12, **trước** đợt chỉnh này. Màn 22–78, Tháp đèn và Trùm tuần đã đổi; xem [HANDOFF](HANDOFF.md). Chỉnh và đo lại chiến dịch (chạy từ gốc repo):

```
godot --headless --path game -s res://tools/balance/tune_campaign.gd -- ket-qua.json          # ghi số đề xuất ra tệp, không sửa campaign.json
godot --headless --path game -s res://tools/balance/tune_campaign.gd -- ket-qua.json check    # chỉ đo
```

## Cách chạy

Cần Godot 4.8 và Node. Đặt biến `GODOT` trỏ tới bản console, rồi chạy trong `game/tools/balance/`.

| Lệnh | Cho ra |
|---|---|
| `node report.mjs a` | tỉ lệ thắng từng cún, 792 đội, đầu và cuối game |
| `node report.mjs b` | 40 đội mạnh nhất, 10 đội yếu nhất |
| `node report.mjs c` | bộ đồ hợp nhất cho từng cún (ghi `pref.json`) |
| `node report.mjs d` | độ khó màn 1–20 với người chơi bình thường |
| `node report.mjs e --seeds=8` | nhịp ngày, chỗ kẹt |
| `node compare.mjs <cands.json>` | so vài bản vá số cùng lúc, đủ 792 đội |
| `node early.mjs show` | màn 1–9, kể cả khi có món ăn |
| `node early.mjs scan 7 1500 2200 100 --singles=1` | thử nhiều `tune_pm` cho một màn |
| `node search.mjs --state=<tệp>` | tự dò số cún, từng bước một |

Thêm `--set=hold` để đo trên đội hình quái chưa dùng khi chỉnh. `--jobs=N` chọn số tiến trình (mặc định số luồng trừ 4). Mỗi báo cáo mất khoảng 10 giây tới 2 phút, tùy máy bận tới đâu.

## Cách đo tỉ lệ thắng

- Đầu game: cấp 8, 1 sao, chiêu bậc 1, không đồ. Cuối game: cấp 45, 4 sao, chiêu bậc 4, rãnh 16, ba món Quý thuộc ba bộ khác nhau (không có thưởng bộ).
- 10 đội hình quái lấy từ chiến dịch (`lineups.json`, đã đóng băng), 3 thế đứng theo vai. Bộ kiểm lại: 10 đội hình quái và 3 thế đứng khác.
- Mỗi đội hình quái được chỉnh sức riêng để trung bình mọi đội thắng 50%.

## Kết quả

Tỉ lệ thắng của mỗi cún (%), và phần có mặt trong 40 đội mạnh nhất.

| Cún | Đầu | Cuối | Đầu (kiểm lại) | Cuối (kiểm lại) | Top 40 đầu / cuối |
|---|---:|---:|---:|---:|---|
| Vàng | 50,1 | 49,5 | 46,7 | 47,0 | 60 / 50 |
| Mực | 49,7 | 48,9 | 48,2 | 49,0 | 43 / 35 |
| Tuyết | 49,3 | 48,7 | 48,1 | 47,4 | 35 / 40 |
| Milo | 49,3 | 49,7 | 52,1 | 52,0 | 45 / 48 |
| Lạp Xưởng | 50,3 | 48,2 | 51,5 | 49,8 | 53 / 30 |
| Xoáy | 48,6 | 48,3 | 48,9 | 48,4 | 38 / 18 |
| Bắp | 50,6 | 52,8 | 52,2 | 53,5 | 48 / 63 |
| Đậu | 50,2 | 52,3 | 51,9 | 53,3 | 35 / 60 |
| Xù | 48,8 | 48,4 | 48,3 | 47,4 | 28 / 38 |
| Mây | 51,0 | 50,6 | 48,8 | 47,7 | 55 / 43 |
| Bánh Bao | 50,4 | 52,1 | 51,3 | 53,3 | 23 / 63 |
| Bông | 51,8 | 50,6 | 52,0 | 51,1 | 40 / 15 |

| Ngưỡng | Kết quả |
|---|---|
| Từng cún 48–52% đầu, 47–54% cuối | Đạt |
| Bộ kiểm lại trong 46–55% | Đạt (46,7 tới 53,5) |
| Không cún nào quá 60% top 40 | **Gần đạt**: Bắp và Bánh Bao 63% cuối game. Trên bộ kiểm lại Milo 70% đầu, 68% cuối, Bắp 65% cuối |
| Ít nhất 15 đội cách đội mạnh nhất không quá 10 điểm, dùng đủ 12 cún | **Chưa đạt** trên bộ chỉnh: đầu 10 đội (đủ 12 cún), cuối 3 đội (9 cún). Bộ kiểm lại: 23 và 34 đội, đủ 12 cún |
| Quái mất dưới 30% lượt | Đạt: trung bình 6–7% |

Đội mạnh nhất (chỉ để biết): 87% đầu game, 97% cuối game. Trận không có may rủi nên ở mức trung bình 50% một đội nhỉnh hơn thắng gần hết.

Phần top 40 rất nhạy: đổi một số nhỏ, hoặc chỉ đổi mức sức quái lúc đo, có thể làm một cún lệch 5–10 điểm. Đừng chỉnh tiếp chỉ để qua vạch 60%.

### Vì sao Milo từng áp đảo

Đo từng phần: lực của cú Cắn gót là phần chính (160% xuống 100% làm Milo mất khoảng 4 điểm thắng), phần lùi thanh ít hơn (bỏ hẳn mất khoảng 2 điểm), thưởng 2 Cắn khoảng 1 điểm.

### Bộ đồ

Đo trước đợt chỉnh cuối: chọn đúng bộ hơn chọn sai bộ 1–12 điểm. Canh Sân hợp Mực, Xoáy. Săn Đêm hợp Lạp Xưởng, Bắp, Xù. Chạy Đồng mạnh cho Vàng, Milo, Mây, Bông.

### Phiên đầu

Người chơi bình thường: nhận quà ngày đầu, lên cấp và mặc đồ sau mỗi màn. "Chưa nâng" là cấp 1, không đồ, thế đứng mặc định.

| Màn | Chưa nâng | Nâng bình thường |
|---|---|---|
| 1, 2 | thắng, không ai gục | thắng |
| 3 | thắng, 1 con gục | thắng, không ai gục |
| 4, 5 | thắng, 2 con gục | thắng, 1 con gục |
| 6 | thua | thua ở thế mặc định; 21 trong 60 cách dời hoặc đổi một con thì thắng (thấp 2 cấp: 8, đúng vạch) |
| 7–9 | thua | thắng |

Mẹo màn 6 ("đổi chỗ trước, chưa cần nâng cấp") đúng với số này. Ở cấp 1 không cách nào trong 60 cách thắng, nhưng người chơi không tới đó ở cấp 1. `tests/test_balance_stages.gd` giữ tính chất của màn 1 và 6, kể cả khi có món ăn. Mây cho mượn ở màn 5 đã được tính.

Màn 10–20 phần lớn thua ở thế mặc định với người chỉ đi thẳng. Màn 10 và 20 khi thấp 2 cấp gần như không có: cần nâng cấp.

Màn 16–19 mỗi màn hỏi người chơi một điều mới (đo với đội đang có: Vàng, Mực, Milo, Bắp, Lạp Xưởng, Bánh Bao; chưa tính Mây). Thế mặc định đều thua.

| Màn | Điều phải quyết | Nước thắng | Đội thắng được (trong 6) |
|---|---|---|---|
| 16 Vách vỏ | ai vòng ra sau vách bọ để bắt quạ | 15/60 | 5 |
| 17 Hai cọc bị chiếm (giữ cọc) | cún nào về cọc nào | 15/60 | 6 |
| 18 Hai gốc đa | tách đội trước hai cú quét | 16/60 | 4 |
| 19 Cóc Tía ló đầu | tập né cú đánh lan trước màn 20 | 11/60 | 6 |

"Đội thắng được" nghĩa là thắng ở thế mặc định hoặc sau một nước. `tests/test_balance_stages.gd` giữ: thế mặc định thua, ít nhất 8/60 nước thắng, ít nhất 3 đội thắng được. Sáu đội này chỉ khác nhau một con.

### Nhịp (8 người chơi mô phỏng mỗi mức)

| Trận/ngày | d1 | d3 | d7 | d14 | d21 | Xong | Kẹt lâu nhất |
|---|---:|---:|---:|---:|---:|---:|---:|
| 10 | 9 | 21 | 33 | 49 | 58 | ngày 23 | 2 ngày |
| 20 | 13 | 22 | 37 | 49 | 60 | ngày 22 | 2 ngày |
| 40 | 20 | 25 | 37 | 53 | 60 | ngày 21 | 3 ngày (màn 50) |
| Thiết kế (20 trận) | 14 | 24 | 39 | 51 | | khoảng 25 | |

Không ai kẹt cứng. Kẹt lâu nhất 2 ngày, riêng mức 40 trận có 3 ngày ở trùm màn 50 (đoạn ước lượng). Nâng tối đa mạnh hơn màn 60 1,52 lần (thiết kế 1,35). **Lệch:** xong sớm khoảng 3 ngày, d7 tới màn 37 so với 39.

Nguyên nhân chỗ kẹt ở d7 trước đây (mọi mức đều dừng ở màn 29): trùm mỗi 10 màn mạnh thêm 10% thành một bậc cửa, mất 3–5 ngày mới đủ sức, chơi nhiều trận cũng không nhanh hơn vì sức mạnh đến từ quà ngày và màn mới. Đã hạ còn 4%. Màn 21–60 chưa có dữ liệu nên đoạn này là ước lượng; khi soạn màn thật, độ khó trùm chỉnh bằng `tune_pm`.

## Đã đổi gì so với GAME_DESIGN

### `dogs.json`

| Cún | Đổi (so với bản thiết kế gốc) |
|---|---|
| Vàng | máu 180 → 170; tốc 109 → 106; bậc chiêu `tier_pm` 100/120/140/160 → 100/110/120/130% |
| Mực | máu 200 → 190 |
| Tuyết | tốc 90 → 87; chiêu 3 → 4 lượt; `need_pm` 850 → 750 |
| Milo | Cắn gót 160% → 140% |
| Lạp Xưởng | lực 25 → 24; chiêu 4 → 5 lượt |
| Xoáy | máu 155 → 147; `first` = 4 |
| Bắp | máu 110 → 116; Sủa vang 110% → 100%, lan 50% → 40% |
| Đậu | tốc 104 → 101; chiêu 3 → 2 lượt |
| Xù | chiêu 3 → 2 lượt; `first` = 2; `cut` 550 → 750 |
| Bánh Bao | tốc 103 → 97 |

### `economy.json`

- `foe_pm.late_pm` 1035 → 1029 (từ màn 11 quái tăng 2,9% mỗi màn).
- `foe_pm.boss_pm` 1100 → 1040.
- Phối hợp đội: 2 Cắn +8% → +6% lực, 3 Cắn +13% → +11% lực.

### `campaign.json` • `tune_pm`

Đội quái giữ nguyên, trừ màn 16–19 (màn 17 chuyển thành giữ cọc).

| Màn | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| `tune_pm` | 1200 | 2000 | 1700 | 2600 | 1350 | 1625 | 1800 | 1800 | 1600 | 1800 |
| **Màn** | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
| `tune_pm` | 2150 | 1550 | 1750 | 1850 | 1350 | 1765 | 1575 | 1525 | 1575 | 1300 |

`tune_pm` chênh nhau nhiều vì mỗi đội quái mạnh yếu rất khác nhau ở cùng hệ số.

`gear.json` không đổi.

## Chưa mô phỏng

- Màn 21–60 không đánh thật. Qua màn khi sức mạnh đủ theo đường khớp từ màn 11–20; đồ rơi và thưởng màn được kéo dài trong bộ nhớ.
- Cún về sau màn 20 (Xoáy, Bông, Xù, Tuyết), bùa, tháp đèn, trùm tuần, đất canh.
- Người chơi mô phỏng chỉ đổi thế đứng và thỉnh thoảng đổi Bánh Bao hoặc Đậu vào; không dùng món ăn trong phần đo nhịp.
- Cảm giác khi chơi: đọc trận, độ dài, chiêu có dễ hiểu không.
