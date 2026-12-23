# Cân bằng • số đo ngày 24/12/2026

Mọi con số dưới đây do máy cân bằng đo trên `DogBattle`, `Progression` và `Player` thật. Đây là mô phỏng, chưa phải người chơi thật.

## Cách chạy

Cần Godot 4.8 và Node. Đặt biến `GODOT` trỏ tới bản console, rồi chạy trong `game/tools/balance/`.

| Lệnh | Cho ra |
|---|---|
| `node report.mjs a` | tỉ lệ thắng từng cún, 792 đội, đầu và cuối game |
| `node report.mjs b` | 40 đội mạnh nhất, 10 đội yếu nhất |
| `node report.mjs c` | bộ đồ hợp nhất cho từng cún (ghi `pref.json`) |
| `node report.mjs d` | độ khó màn 1–20 với người chơi bình thường |
| `node report.mjs e --seeds=8` | nhịp ngày, chỗ kẹt |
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
| Vàng | 49,6 | 52,3 | 46,8 | 49,3 | 53 / 65 |
| Mực | 49,0 | 48,4 | 47,5 | 48,5 | 38 / 25 |
| Tuyết | 49,3 | 47,9 | 47,8 | 46,5 | 33 / 23 |
| Milo | 51,3 | 51,9 | 54,0 | 52,8 | 63 / 75 |
| Lạp Xưởng | 50,5 | 47,9 | 51,8 | 50,5 | 40 / 23 |
| Xoáy | 49,2 | 48,4 | 49,3 | 48,6 | 40 / 38 |
| Bắp | 51,4 | 53,1 | 53,2 | 54,1 | 45 / 63 |
| Đậu | 50,7 | 52,1 | 52,4 | 53,0 | 48 / 53 |
| Xù | 48,5 | 47,8 | 47,6 | 46,7 | 20 / 33 |
| Mây | 50,1 | 49,6 | 48,0 | 47,4 | 55 / 38 |
| Bánh Bao | 49,7 | 51,0 | 50,7 | 52,5 | 20 / 43 |
| Bông | 50,7 | 49,6 | 51,0 | 50,3 | 48 / 25 |

### Đạt và chưa đạt

| Ngưỡng | Kết quả |
|---|---|
| Từng cún 48–52% đầu, 47–54% cuối | Đạt trên bộ dùng để chỉnh. Trên bộ kiểm lại lệch tới 2 điểm: Milo, Bắp, Đậu cao; Vàng, Mực, Tuyết, Xù thấp |
| Không cún nào quá 60% top 40 | **Chưa đạt**: Milo 63% đầu, 75% cuối; Vàng 65% và Bắp 63% cuối |
| Đội mạnh nhất khoảng 75% | **Chưa đạt**: 87% đầu, 97% cuối |
| Ít nhất 6 đội khác nhau trên 58% | Đạt (trên 30 đội) |
| Quái mất dưới 30% lượt | Đạt: trung bình 6–7%, đội nhiều nhất 18% |

Hai mục chưa đạt có chung một lý do: trận không có may rủi, nên ở mức "trung bình thắng 50%" một đội nhỉnh hơn sẽ thắng gần hết. Bộ dò chỉ dùng 2 thế đứng và 1/6 số đội, ở đó đội mạnh nhất là 75%; đo đủ thì cao hơn. Muốn hạ tiếp phải chỉnh tương tác vai và phối hợp đội, chưa làm.

Đội yếu nhất thắng 13% cả đầu lẫn cuối game.

### Bộ đồ

Chọn đúng bộ hơn chọn sai bộ 1–12 điểm. Canh Sân hợp Mực, Xoáy. Săn Đêm hợp Lạp Xưởng, Bắp, Xù. Chạy Đồng mạnh cho Vàng, Milo, Mây, Bông. Đậu hợp Chạy Đồng 2 + Săn Đêm 2. Tuyết mặc gì cũng gần như nhau.

### Phiên đầu

Người chơi bình thường: nhận quà ngày đầu, lên cấp và mặc đồ sau mỗi màn. "Chưa nâng" là cấp 1, không đồ, thế đứng mặc định.

| Màn | Chưa nâng | Nâng bình thường |
|---|---|---|
| 1 | thắng, không ai gục | thắng |
| 2 | thắng, mất khoảng 40% máu | thắng |
| 3 | thắng, 1 con gục | thắng, không ai gục |
| 4, 5 | thắng, 2 con gục | thắng, 1 con gục |
| 6 | thua | thua ở thế mặc định; 30 trong 60 cách dời hoặc đổi một con thì thắng (thấp 2 cấp: 17) |
| 7–9 | thua | thắng |

Mẹo màn 6 ("đổi chỗ trước, chưa cần nâng cấp") đúng với số này. Ở cấp 1 thì không cách nào trong 60 cách thắng, nhưng người chơi không tới đó ở cấp 1. Món ăn không làm đổi các tính chất của màn 1 và 6 (`tests/test_balance_stages.gd` giữ). Mây được cho mượn ở màn 5 đã được tính.

Màn 10–20 thua ở thế mặc định với người chỉ đi thẳng (trừ 12 và 18), nhưng còn 8–33 cách một nước để thắng. Màn 20 khi thấp 2 cấp không có cách một nước nào: cần nâng cấp.

### Nhịp (8 người chơi mô phỏng mỗi mức)

| Trận/ngày | d1 | d3 | d7 | d14 | d21 | Xong | Kẹt lâu nhất |
|---|---:|---:|---:|---:|---:|---:|---:|
| 10 | 9 | 21 | 29 | 47 | 57 | ngày 27 | 5 ngày |
| 20 | 15 | 21 | 29 | 49 | 59 | ngày 25 | 4 ngày |
| 40 | 19 | 21 | 29 | 49 | 59 | ngày 24 | 5 ngày |
| Thiết kế (20 trận) | 14 | 24 | 39 | 51 | | khoảng 25 | |

Không ai kẹt cứng. Trống lâu nhất không có gì mới: 3 ngày (thiết kế 2). Nâng tối đa mạnh hơn màn 60 1,42 lần (thiết kế 1,35). **Lệch:** d7 chỉ tới màn 29 thay vì 39. Màn 21–60 chưa có dữ liệu nên đoạn này là ước lượng.

## Đã đổi gì so với GAME_DESIGN

### `dogs.json`

| Cún | Đổi | Vì sao |
|---|---|---|
| Vàng | máu 180 → 171; tốc 109 → 106 | có mặt trong hầu hết đội mạnh |
| Mực | máu 200 → 190 | hơi mạnh |
| Tuyết | tốc 90 → 87; chiêu 3 → 4 lượt; `need_pm` 850 → 750 | chỉnh cùng cả đàn |
| Lạp Xưởng | lực 25 → 24; chiêu 4 → 5 lượt | quá mạnh (83% top 40) |
| Xoáy | máu 155 → 147; `first` = 4 | quá mạnh |
| Bắp | máu 110 → 116 | hơi yếu |
| Đậu | chiêu 3 → 2 lượt | yếu |
| Xù | chiêu 3 → 2 lượt; `first` = 2; `cut` 550 → 750 | yếu nhất (40–42%) |
| Bánh Bao | tốc 103 → 97 | mạnh ở cuối game |

### `economy.json`

`foe_pm.late_pm` 1035 → 1029 (từ màn 11 quái tăng 2,9% mỗi màn). Với 3,5% thì người chơi 20 trận mỗi ngày mất 44 ngày và nâng tối đa chỉ hơn màn 60 có 1,09 lần. `tune_pm` màn 11–20 đã nhân bù, nên độ khó các màn này không đổi theo số này.

### `campaign.json` • `tune_pm`

Trước đó màn 6 là 1600, các màn khác 1000. Đội quái giữ nguyên.

| Màn | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 |
|---|---|---|---|---|---|---|---|---|---|---|
| `tune_pm` | 1200 | 2000 | 1700 | 2600 | 1400 | 1600 | 1800 | 1800 | 1600 | 1725 |
| **Màn** | 11 | 12 | 13 | 14 | 15 | 16 | 17 | 18 | 19 | 20 |
| `tune_pm` | 2215 | 1595 | 1830 | 1740 | 1390 | 1345 | 1770 | 1570 | 1265 | 1270 |

`tune_pm` chênh nhau nhiều vì mỗi đội quái mạnh yếu rất khác nhau ở cùng hệ số.

`gear.json` không đổi.

## Chưa mô phỏng

- Màn 21–60 không đánh thật. Qua màn khi sức mạnh đủ theo đường khớp từ màn 11–20; đồ rơi và thưởng màn được kéo dài trong bộ nhớ.
- Cún về sau màn 20 (Xoáy, Bông, Xù, Tuyết), bùa, tháp đèn, trùm tuần, đất canh.
- Người chơi mô phỏng chỉ đổi thế đứng và thỉnh thoảng đổi Bánh Bao hoặc Đậu vào; không dùng món ăn trong phần đo nhịp.
- Cảm giác khi chơi: đọc trận, độ dài, chiêu có dễ hiểu không.
