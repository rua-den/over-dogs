# Z-W · Cảng trung chuyển 70 từ đội kiếm thật

**Phạm vi:** 70 Cảng trung chuyển trước; 71 Trạm băng và 72 Đài tín hiệu chỉ khi có dữ liệu trận thật và QC. Không mở 73 giả. Giữ các giới hạn 60 cấp/5 sao/20 rãnh/3 bậc đồ, mọi dữ liệu 1–69 và nguồn quà ngày cơ sở tối đa màn60. Không thêm item, cún hay tier. **70 là mốc chia hết 10** theo kinh tế đã chốt, mặc dù màn này không được đánh dấu boss. Giữ thưởng thêm 10 mảnh cho focus, 15 mảnh Vàng; không ép lên cấp hoặc sửa toàn bộ progression chỉ vì mở vùng mới.

| Màn | Lần đầu (cơm/đá/mảnh) | Replay còn lượt |
|---|---|---|
| 70 | 1500/10; focus +10, Vàng +15; nếu chung Vàng thì +25 | 450/3, không mảnh |
| 71 | 1520/10; không mảnh | 456/3 |
| 72 | 1540/10; không mảnh | 462/3 |

## Mốc nguồn giữ nguyên và load exact69

Nguồn v5 thắng69 là bản sao chiến thắng thật trước đó, từ 80 trận UI 1–60 và tuyến 61–69 không chi thêm ([bằng chứng](../../zn/earned/README.md)), SHA256 `69f1c0d0992abc7f45ab39ca6fb5727517aedb4b5350861154e21a2cdab6f6a7`. Năm cún Vàng/Mực/Milo/Bắp/Lạp Xưởng cấp22, focus Mực. Mảnh ban đầu Vàng18/Mực18. [Log load](load69.log) chạy exact main `f8aadf102566b263c0f06150c137cd5fa8526fc1` (local exact `5f358584228fe0814c67ccf54a1fd66e295bb80e`, tree `da06c51ebf9739705012e5ef97738f7d2e81bd62`). Godot load thật source copy v5, player dict khớp, max_open69, yêu cầu map70 bị clamp về69. Không sửa save nguồn và không đưa save vào Git.

## Cảng trung chuyển 70 — kiểm exact ứng viên

[Log 16 trận UI](stage70.log) chạy Dev commit `c4997a4c683ef98c6f5082f7f6a688bbe0d44b18` (game tree `7e495604a928bad84a64e5601b3f068d2abb0880`) với nguồn v5 earned69 giữ nguyên. Mỗi thế đầu bắt đầu từ đúng cùng source; UI đặt đội, vào trận, nhận kết quả và đọc lại file v5. Không tạo đồ/cấp/đổi ví giả.

| Focus / đội | Thắng tick | Cún sống | Quà lần đầu |
|---|---:|---:|---|
| Mực · 22,16,18,25,29 | 151 | 3 | 1500/10, Mực+10, Vàng+15 |
| Mực · 20,16,18,26,28 | 140 | 2 | như trên |
| Mực · 16,18,15,25,29 | 118 | 2 | như trên |
| Vàng · 22,16,18,25,29 | 151 | 3 | 1500/10, Vàng+25 |

Ca Vàng dùng một bản sao source69 khác, mở màn cún Vàng và bấm Nhận mảnh thật, kiểm lưu focus rồi mới vào trận; không đổi đồ/cấp/tiền. Ledger và receipt cùng khớp; mảnh Mực/Vàng lần lượt 28/33 nếu focus Mực, 18/43 nếu focus Vàng. Preview map hiển thị rõ hai khoản 10/15 đúng người; nếu cùng Vàng thì hai dòng cộng đúng 25 (receipt gom thành 25). Mỗi ca replay từ bản sao thắng thật của chính focus đó nhận 450/3, không thêm mảnh. Kiểm riêng 11 lần replay Mực liên tiếp cùng ngày từ bản sao: 10 lần đầu +450/+3, lần thứ 11 vẫn thắng được nhưng preview báo hết lượt và +0/+0, mảnh không thay đổi. Không dồn quà replay vào nguồn màn71; chọn thắng đầu tiên trước replay.

**Cơ chế gương thật:** ở ba thế Mực, 9/7/5 lần guard đúng cột thế giới của kẻ đánh so với mục tiêu; dữ liệu mili trước/sau đúng công thức làm tròn `Fx.mul(v,650)`, giảm 35%. Kiểm từng lần xoay sườn ngược với phía đang che, chỉ sau cảnh báo đã khóa (ví dụ tick11→27). Cùng đội hình A/B bỏ `mirror_actor` và `mirror_initial_side`: caster trở lại tấn công thường. Trận A/B thứ nhất không-gương thua138 tick trong khi có-gương thắng151; thứ hai không-gương thắng133/3 cún; thứ ba thắng112/4 cún. Cả ba trace khác nhau. Đây là tác dụng **ròng** của guard **và** lịch lượt cảnh báo/xoay, không phải khẳng định phòng thủ đơn lẻ khiến người chơi thắng. Phía guard được xác nhận độc lập qua event thật. Không tuyên bố người chơi đã hiểu hình.

Ba thế mặc định đều có đường thắng và không cần mua/nâng. Giữ tune615 riêng 70. Nhịp 1–60 vẫn chưa đạt khoảng 25 ngày ở 20 trận/ngày ([log mô phỏng](../../../step4/earned-campaign/full60/README.md), [rerun](../../earned/pacing-main-60.log) trung vị ngày 5), không thêm cổng bắt chờ/nerf toàn cục.

## Trạm băng 71 — thật sự phải giữ cọc

[Log 26 trận 70–71](stages70-71.log) chạy ứng viên exact `1b8f3871b4200249d108ce900d7c9c51f33f5ed4`, game tree `6ebf48a1d651036fc55443cc6f4adee86dba1d3d`. Đội và nguồn gốc như trên, 13 thế đặt trước cho mỗi màn. 70 cả 13 thắng; 71 tune625 thắng **12/13** qua mục tiêu giữ cọc trong 138–226 tick, 3–5 cún còn sống. Thế mặc định [22,16,18,25,29] thua ở tick109 dù còn ba cún; zero grant và vẫn70. Thế thứ hai [20,16,18,26,28] thắng162, còn4 cún; những thế khác cũng thắng được. Mỗi thắng71 đúng +1520 cơm/+10 đá, không mảnh/đồ/cún/level. Mỗi trận có 1–4 lượt xoay và 1–9 sự kiện guard thật hướng đúng cột; không vướng một thế bắt buộc. Giữ tune625.

Nguồn thắng70 đầu tiên trước replay được giữ riêng bằng tùy chọn `--keep-earned70`: SHA256 `11b8a90f9a99d60dc62cdfe50767d5a292b834bb915033d33c5e3adb4f260ae8`. Không đưa nguồn save vào repo. Lượt replay thử trước không cộng vào chuyến đi 71.

## Đài tín hiệu 72 — trùm có nhiều đường thắng

[Log chính 39 trận](stages70-72.log) chạy Dev exact `640019212563cfc02fe19729a9c0b237c9aba3b9` (game tree `0536ebaec0d1ae6852add0ec305c332c23aeadfc`), ghép mã UI/map từ local tích hợp `3bce07c9dbbe01e9f35d00ec04dcbd70eff3edf3` và lane map `c6cb16ee71be64fcf66bd551b2fe6beb13152bc2`. Mỗi file thay đổi đọc trực tiếp từ các SHA; đây là kiểm phối hợp ứng viên cục bộ, không giả là CI/main. Cả tuyến từ đúng source69: 70 13/13, 71 12/13, 72 **8/13 thế thắng** và 5 thất bại thật. Mỗi đoạn chọn bản sao thắng đầu tiên theo thứ tự cố định. Không cộng kinh tế replay thử của 70, không tăng cấp hay đổi đội.

| Thế theo thứ tự Vàng/Mực/Milo/Bắp/Lạp | Kết quả | Tick | Cún sống | Vòng xoay / đòn guard |
|---|---:|---:|---:|---:|
| 22,16,18,25,29 | thua | 200 | 0 | 5/10 |
| 20,16,18,26,28 | thắng | 192 | 2 | 5/4 |
| 16,18,15,25,29 | thắng | 168 | 4 | 4/13 |
| 17,16,18,22,27 | thua | 206 | 0 | 5/4 |
| 15,19,17,25,29 | thua | 158 | 0 | 4/2 |
| 18,16,20,28,26 | thua | 200 | 0 | 5/7 |
| 22,20,24,27,17 | thua | 187 | 0 | 4/12 |
| 15,17,19,25,29 | thắng | 167 | 4 | 4/13 |
| 24,20,22,25,29 | thắng | 168 | 3 | 4/7 |
| 25,26,27,28,29 | thắng | 186 | 3 | 4/4 |
| 15,17,19,26,28 | thắng | 160 | 4 | 3/15 |
| 15,17,19,20,24 | thắng | 160 | 4 | 3/15 |
| 19,17,15,29,25 | thắng | 196 | 3 | 4/6 |

Guard phía đang che đúng cột thực tại thời điểm hit, giảm đúng hệ số 650 mili; cảnh báo và xoay giữ phía khóa, không phát sinh guard nhầm hướng. A/B giữ nguyên bàn/đội, chỉ bỏ config mirror để đối chứng tác dụng ròng (khi bỏ caster trở về đòn bình thường). Những thế thắng từ hai bên vẫn có hit bị guard thật (4–15 lần), không vô hiệu cơ chế. Thua thực 5/13 giữ mốc71, không tiền/đá/mảnh. Thắng 72 +1540 cơm/+10 đá, không mảnh/gear/dog và lưu đúng v5. Mục tiêu "đánh từ hai phía" có nhiều cách bố trí thực; chưa khẳng định mọi đội yếu đều qua hoặc người thật đã đọc được dấu hiệu.

**Quyết định:** giữ tune625 riêng 72; 8 thế thắng hợp lý từ đội tự kiếm, 5 thua phân biệt được, không cần buff/nerf toàn tuyến hoặc bắt cày thêm. Không dùng số đó như winrate toàn dân. Chưa mở 73. Checkpoint thắng thật đầu tiên72 lưu riêng bằng `--keep-earned72` SHA256 `8273c163b05bacd65b55f1e053068c60b872a767e991a88ed50c684f83d80803`; nguồn69 giữ nguyên, không đưa save vào Git.

## Tái hiện

Godot `4.8.stable.official.6b1d9928d`, thư mục XDG riêng mới, fixture source69 được sinh thật theo [QA Z-N](../../zn/earned/README.md) (không lấy save người chơi). CAND là checkout chứa 70 thực; QA là checkout tài liệu này. BASE69 đúng mốc trên.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE69/game" --import
godot --headless --path "$BASE69/game" --script "$QA/docs/qa/post60/zw/earned/load69.gd"
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from69 --end=70 --check-both-focus70 --check-replay70 --check-replay-cap70
~~~

Thử cả 13 thế mỗi màn và lưu checkpoint thắng70 tùy chọn: `--from69 --end=71 --all-zw-layouts --keep-earned70`.

Tái hiện bộ 39 lượt 70–72: `--from69 --end=72 --all-zw-layouts --keep-earned72` trên ứng viên ghép nêu trên.

Đây là bằng chứng headless native, exact source+candidate, không phải CI/main sau tích hợp, user playtest hoặc FPS máy thật. Không phát hành, không thay Human Gate A.
