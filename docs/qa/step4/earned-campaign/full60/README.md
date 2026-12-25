# 60 màn thật: mở khóa, lưu và nhịp qua màn

**Kết luận:** tuyến từ đặt tên Vàng và cho ăn tới hạ Thuồng Luồng ở màn 60 chơi hết được. Không phải đã đạt mục tiêu khoảng 25 ngày: ở mức 20 trận/ngày, mô hình 8 seed đều xong ngày 5, còn một hành trình qua giao diện hoàn tất ngày 4. Đây là hai phép thử có giả định khác nhau trên Godot Linux 4.8, không phải dữ liệu người chơi, FPS, độ đẹp, quyết định Gate A hay quyền phát hành.

| Bản logic được thử | Kết quả |
|---|---|
| `5681ed7ae20744da5e9ec0bbd538bc4b8a3606b6`, 50 màn | [50/50](run-50.log), 61 trận đã thực hiện; trả lại bản lưu ở mốc 50, đàn, ví và tiến độ khớp. |
| `688cb68799fd76fbd63319d469ec368b99ac0064`, 60 màn | [60/60](run-60.log), 77 trận đã thực hiện, 17 màn thua lần đầu. Không đánh lại màn đã thắng, không ăn bữa, chỉ mở một rương ngày khi tính năng đã mở. Sau lần thua màn 60, đổi thế, thắng ở tick 168 với 3/5 cún cấp 21 còn đứng; mở lại save ở 60 khớp. |
| Cùng bản, 20 trận/ngày ảo không đoán kết quả | [60/60](paced-60.log), 75 trận kể cả mọi lần thử thất bại. Ngày 1 qua 16, ngày 2 qua 33, ngày 3 qua 52; ngày 4 qua 60. |
| `d268be18a1fae53122a05d54e3f66ea2f616a494` (chỉ tune màn 25) | [60/60](run-60-tuned.log), đúng 77 trận. Chỉ dòng trận 25 đổi: 80→123 tick, 5→4 cún sống. Tất cả dòng trận của 59 màn khác, đội hình tới màn sau, đồng tiền, cấp và mốc lưu đều không đổi. [Dấu vết luật](trace-hashes.tsv) cũng chỉ đổi ở màn 25. |

**Hai phép thử qua giao diện.** Cả hai khởi tạo `main.tscn` với thư mục save thử riêng, mua/nâng cấp bằng tiền kiếm được, bấm nút trận và nhận đúng luồng kết quả thật. [earned.gd](../earned.gd) mô phỏng nhanh một số thế trong bộ nhớ sau khi thua; mỗi màn thắng vẫn phải qua trận thật mới mở khóa. Ngày được cố định để tách nguồn tài nguyên, **không diễn giải là người hoàn tất trong một ngày**. [paced.gd](paced.gd) tính đủ cả trận thắng lẫn thua vào 20 trận/ngày ảo; chỉ chọn thế theo thứ tự cố định, không dự đoán thắng, mở tối đa một rương hợp lệ mỗi ngày. Đây vẫn chỉ là một chiến lược tự động, không đo thời gian người ngồi chơi.

**Đo bằng công cụ canonical.** So với bảng thiết kế §7 (20 trận/ngày: 14 ở ngày 1, 24 ở ngày 3, 51 ở ngày 14, khoảng ngày 25 qua 60), [24 kết quả gốc](seed-matrix.json) từ 8 seed (1–8) tại từng mức:

| Trận/ngày | Màn D1, D3 (trung vị) | Ngày xong của seed 1–8 | Seed kẹt |
|---:|---|---|---:|
| 10 | 9, 26 | 7, 7, 7, 7, 7, 7, 7, 7 | 0/8 |
| 20 | 13, 44 | 5, 5, 5, 5, 5, 5, 5, 5 | 0/8 |
| 40 | 21, 60 | 3, 3, 3, 3, 3, 3, 3, 3 | 0/8 |

Công cụ dùng `DogBattle` khi màn có quái; cả 60 màn đều có. Bản cũ vẫn in “21–60 theo đường khớp”, chỉ đúng khi chưa có dữ liệu quái. [Trước](canonical-before-label.log) và [sau sửa nhãn / thêm xuất ma trận](canonical.log) có cùng các hàng số liệu. Mô hình dùng 6 mẫu thế và có thể đổi đội/đánh lại, không phải harness giao diện thứ hai ở trên. Không tự tăng độ khó hoặc ép farm từ các số này; cần chủ dự án chọn nhịp mong muốn và so lại telemetry thật.

**Lưu ý mốc tích hợp:** dữ liệu bằng chứng và runner đã lưu; tune riêng màn25 và chỉnh nhãn CLI/thêm `--raw-out` ở commit đo `6ddec1973b0168b8f6bb556b940c163851be816c` chưa phải logic của mốc main đủ60. Chạy lệnh xuất ma trận trên đúng commit công cụ đó; lệnh report e không cờ `--raw-out` vẫn dùng được trên bản gốc.

## Tái hiện

Dùng Godot `4.8.stable.official.6b1d9928d`, Node và thư mục save riêng. Chạy từ gốc repo; có thể chép riêng các script kiểm vào một checkout đúng SHA ở bảng trên (không cần thay logic game). Dấu vết luật dùng đội có thể kiếm được theo fixture độc lập của từng màn, không thay cho tuyến mở khóa từ save mới.

```sh
godot --headless --path game --import
QA="$PWD/docs/qa/step4/earned-campaign"
godot --headless --path game --script "$QA/earned.gd"
godot --headless --path game --script "$QA/full60/paced.gd"
godot --headless --path game --script "$QA/full60/trace60.gd" | grep '^TRACE '
GODOT=godot node game/tools/balance/report.mjs e --seeds=8 --jobs=2 --raw-out=/tmp/overdogs-pace-matrix.json
```
