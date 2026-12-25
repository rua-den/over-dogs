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

## Vành đai vệ tinh 74 — kiểm 26 trận 73–74

[Log 26 trận UI](stages73-74.log) chạy frozen `22c0c3b7da8c8542a3a735155644dfd301f3168b` (game tree `183ebe6cc64f9d600551d61dc1dc0deba303a9f1`). 13 thế đã định trước mỗi màn, nguồn thắng73 đầu tiên cung cấp trận74, không tăng cấp/đồ hoặc cộng thưởng replay/rương. 73 mở rộng 11/13 thắng, hai thế thua dọc tuyến. 74 tune625, 11/13 giữ cọc thắng trong 146–226 tick, còn 1–5 cún, 1–5 lần kéo khớp oracle độc lập. Hai lượt 74 thua dù còn cún sống, kết quả vẫn thua giữ cọc.

| Màn | Thế thực sự thất bại | Tick | Cún sống | Kết quả lưu |
|---|---|---:|---:|---|
| 73 | 15,19,17,25,29 | 115 | 0 | mốc72, +0/+0 |
| 73 | 24,20,22,25,29 | 129 | 0 | mốc72, +0/+0 |
| 74 | 24,20,22,25,29 | 136 | 2 | mốc73, +0/+0 |
| 74 | 15,17,19,26,28 | 172 | 1 | mốc73, +0/+0 |

Thắng74 đúng +1580/+10, không mảnh/cún/gear; các thế khác nhau đều có đường thắng, không cần cày. Giữ tune625. Không xem 11/13 là tỉ lệ trên toàn người chơi. Chưa mở 76.

## Trạm chắn 75 — chốt sau khi tìm nhiều đường thắng thật

[Log chính 39 trận](stages73-75.log) chạy Dev exact `89fde2272084d6088df03c60dee8538528abd42c` (game tree `5d619d1a784c714485a684c7d4514c847f57fa8f`), chồng mã tích hợp 73 `83310e9529f96f24eb8a2565027db757cb0b8d4f` và locale map `cdb411b28620a535a44374b44b3b51815c594f86`. Các file thay đổi lấy đúng từ SHA; đây là kiểm phối hợp ứng viên cục bộ, không giả CI/main. Nguồn thắng72 exact, thứ tự thế đặt trước: 73 11/13, 74 11/13, 75 **8/13 thắng**, 5 thua thật.

Chỉ thay `tune_pm` màn75 từ 600→575. [Draft600 bị loại](comparison75-600.log) 1/13 thế thắng, quá phụ thuộc một thế. Thử riêng 550 [log](comparison75-550.log) đạt 9/13 nhưng có thế đã thắng ở575 chuyển thành thua do timing hành vi. Không tăng/giảm toàn tuyến và không chọn 550 chỉ vì số thắng tổng hơn một. 575 là mức giảm nhỏ đủ nhiều cách vượt trùm từ đội tự kiếm, giữ được những thế thua có ý nghĩa. Các log 600/550 là thử cục bộ, không phải bản đã tích hợp.

| Thế đội gốc 75 | 600 | **575 chốt** | 550 | Cún sống 575 |
|---|---:|---:|---:|---:|
| 22,16,18,25,29 | thua116 | thắng186 | thắng163 | 2 |
| 20,16,18,26,28 | thua211 | thua200 | thua200 | 0 |
| 16,18,15,25,29 | thua174 | thắng199 | thắng176 | 3 |
| 17,16,18,22,27 | thua285 | thua211 | thắng160 | 0 |
| 15,19,17,25,29 | thua149 | thua282 | thua279 | 0 |
| 18,16,20,28,26 | thua135 | thua135 | thua183 | 0 |
| 22,20,24,27,17 | thua175 | thắng235 | thua189 | 2 |
| 15,17,19,25,29 | thua216 | thắng196 | thắng160 | 3 |
| 24,20,22,25,29 | thắng239 | thắng176 | thắng151 | 4 |
| 25,26,27,28,29 | thua177 | thua244 | thắng160 | 0 |
| 15,17,19,26,28 | thua258 | thắng196 | thắng186 | 3 |
| 15,17,19,20,24 | thua258 | thắng196 | thắng186 | 3 |
| 19,17,15,29,25 | thua243 | thắng174 | thắng182 | 3 |

Số là tick, không phải FPS. Tất cả thắng75 +1600/+10, không shard/cún/gear/cấp; thua +0/+0, vẫn74. Mô hình/A-B và UI native kết quả khớp, v5 đọc lại đúng. Neo cố định12 bán kính3, toàn bộ danh sách kéo mỗi release khớp oracle snapshot Manhattan/đích dành trước; 4–9 kéo thật trong các thế thắng. Vùng che tái sử dụng, không có vật lý không trọng lượng.

**A/B vùng che riêng:** bỏ đúng `conceal_cells`, giữ nguyên config kéo; cả 13 trace đổi. Ví dụ thế dồn hàng sau [25,26,27,28,29] thua244 với che, nhưng thắng133/4 cún khi không che; lời khuyên áp sát/hai mép có cơ sở. Các thế thắng cũng chịu kéo thật, không cần tắt cơ chế. A/B bỏ magnet là tác dụng ròng (caster trở lại lịch đánh thường), không gọi chênh lệch là chỉ do chuyển ô. Không dự đoán winrate thực tế; nhiều đường thắng không đảm bảo người thật hiểu dấu.

Checkpoint thắng75 thật đầu tiên (thế mặc định [22,16,18,25,29]) giữ riêng bằng `--keep-earned75`, SHA256 `8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88`. Nguồn72 không đổi, không đưa save vào Git. Chưa mở76.

## Tái hiện

Godot 4.8 stable Linux, XDG riêng mới, source72 phải tạo thật theo [QA Z-W](../../zw/earned/README.md). BASE72 đúng SHA trên, CAND chứa 73 thật, QA checkout tài liệu này.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE72/game" --import
godot --headless --path "$BASE72/game" --script "$QA/docs/qa/post60/zo/earned/load72.gd"
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from72 --end=73 --check-replay73 --check-daily73
~~~

Tái hiện toàn bộ 39 lượt kinh tế + oracle trên 73–75: `--from72 --end=75 --all-zo-layouts --keep-earned75`; để so 600 hoặc550, thay duy nhất tune75 trên bản copy QA và dùng cùng source/thế định trước. Không thay code/game nguồn.

Tái hiện đủ 26 trận: `--from72 --end=74 --all-zo-layouts`.

Mục tiêu nhịp 1–60 khoảng25 ngày vẫn chưa đạt (mô phỏng20 trận/ngày trung vị5, [log](../../earned/pacing-main-60.log)); không trì hoãn vùng hoặc thay kinh tế để ép người chơi chờ. Các phép thử headless không thay FPS thật, người chơi thật hay quyền công bố.
