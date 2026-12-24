# Z-O · Bệ phóng 73 từ đội kiếm thật sau Đài tín hiệu

**Phạm vi:** thử 73 Bệ phóng trước, 74 Vành đai vệ tinh và 75 Trạm chắn sau khi có trận thật/QC. Không mở 76 giả. Giữ tất cả dữ liệu và luật 1–72, cấp60/sao5/rãnh20/3 bậc đồ, không thêm item/dog/tier, không đổi thu nhập ngày basis≤60; không dùng test thay Human Gate A.

| Màn | Lần đầu cơm/đá | Replay còn lượt |
|---|---:|---:|
| 73 | 1560/10 | 468/3 |
| 74 | 1580/10 | 474/3 |
| 75 | 1600/10 | 480/3 |

Không mảnh ở 73–75; mốc chia hết10 trước đây đã trả đúng ở 70, không lặp. Mọi trận thắng lẫn thua được đi qua UI native, không gọi API cấp thưởng. Đội năm cún Vàng/Mực/Milo/Bắp/Lạp Xưởng cấp22, focus Mực, không nâng cấp hoặc chi thêm sau60. [Nguồn kiếm thật](../../zw/earned/README.md) v5 thắng72 SHA256 `8273c163b05bacd65b55f1e053068c60b872a767e991a88ed50c684f83d80803`.

[Log load exact72](load72.log) chạy main `fe47ba5b9e5fb3e36fd6c808f1741401f1e05567` (local exact `fde48bac571e7cd368228d898ac49e873dffda3f`, tree `182fa6d24d7e84bcc2d498114a70fded6f16319f`): đọc bản sao v5, player dict nguyên vẹn, claimed72, mảnh Mực28/Vàng33. max_open72; yêu cầu map73 clamp72, không có data giả. Source không đổi và không đưa save vào Git.

## Bệ phóng 73 — ứng viên exact

[Log 3 trận đầu + replay + mở rương thật](stage73.log) chạy Dev frozen `44659c74e8a79eb488d99e9a82ac388f7d3c8e67` (game tree `025329758a84b24cd12b0615702f55ff4f156e1f`), tune615. Ba bản sao source v5 giống nhau, không dùng tiền kiếm được giữa các thử thế; đối chiếu UI với DogBattle, kiểm đọc lại save.

| Vị trí theo thứ tự Vàng/Mực/Milo/Bắp/Lạp | Tốc độ | Thắng tick | Cún sống | Số cú kéo thật |
|---|---:|---:|---:|---:|
| 22,16,18,25,29 | ×1 | 168 | 2 | 1 |
| 20,16,18,26,28 | ×2 | 168 | 2 | 3 |
| 16,18,15,25,29 | ×4 | 136 | 3 | 4 |
| 22,16,18,25,29 (replay bản sao thắng đầu) | ×1 | 168 | 2 | 1 |

Mỗi thắng đầu +1560 cơm/+10 đá, replay +468/+3; preview khớp, không đổi mảnh/gear/cún/cấp/đội. v5 ghi và đọc đúng mốc73. Đội gốc đã có đường thắng không cày; giữ tune615.

**Oracle độc lập:** dựng lại vị trí tất cả đơn vị từ hiệu ứng, trước mỗi `magnet_release` tính cún sống ở khoảng cách Manhattan 1..2 từ neo12, sắp theo khoảng cách tăng rồi ID, trục có chênh lớn trước (ngang khi bằng), thử ô tiến gần hơn một bước, chỉ chọn ô trống trong *snapshot* và chưa dành trước; đích không ra khỏi bàn/qua mép/đè ô chặn. So **toàn bộ** danh sách theo thứ tự, kể cả lần không kéo được; khớp từng nhịp trong raw logs. Cảnh báo khóa trước, thả ở lượt kế của caster. Ví dụ ở thế 2, kéo 11→12 và 16→17 trong cùng release, các đích khác nhau; ở thế 3 có 6→11. Không thêm dmg trực tiếp trong nhịp kéo.

**A/B net-rule:** bỏ đúng `magnet_actor`, `magnet_anchor`, `magnet_radius` khỏi bản sao stage; caster trở lại lượt đánh thường. Ba thế không có từ trường đều thua tại119/143/149 tick. Vì lịch lượt cũng thay đổi nên không quy toàn bộ chênh lệch cho một hiệu ứng kéo; oracle riêng xác nhận chuyển động thật. Không kết luận người chơi đã hiểu dấu từ trường.

**Cap thực:** bản sao độc lập sau thắng73 mở game vào ngày ảo kế, qua màn Quà hôm nay bấm rương: basis60, +2600 cơm/+60 đá/+8 mảnh focus, lưu đúng, nút đã mở không bấm nhận lần nữa. Log `ORBIT_DAILY`. Bản sao này và replay không nhập vào nguồn màn74.

## Tái hiện

Godot 4.8 stable Linux, XDG riêng mới, source72 phải tạo thật theo [QA Z-W](../../zw/earned/README.md). BASE72 đúng SHA trên, CAND chứa 73 thật, QA checkout tài liệu này.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE72/game" --import
godot --headless --path "$BASE72/game" --script "$QA/docs/qa/post60/zo/earned/load72.gd"
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from72 --end=73 --check-replay73 --check-daily73
~~~

Mục tiêu nhịp 1–60 khoảng25 ngày vẫn chưa đạt (mô phỏng20 trận/ngày trung vị5, [log](../../earned/pacing-main-60.log)); không trì hoãn vùng hoặc thay kinh tế để ép người chơi chờ. Các phép thử headless không thay FPS thật, người chơi thật hay quyền công bố.
