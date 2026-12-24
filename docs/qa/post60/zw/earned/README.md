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

## Tái hiện

Godot `4.8.stable.official.6b1d9928d`, thư mục XDG riêng mới, fixture source69 được sinh thật theo [QA Z-N](../../zn/earned/README.md) (không lấy save người chơi). CAND là checkout chứa 70 thực; QA là checkout tài liệu này. BASE69 đúng mốc trên.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE69/game" --import
godot --headless --path "$BASE69/game" --script "$QA/docs/qa/post60/zw/earned/load69.gd"
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from69 --end=70 --check-both-focus70 --check-replay70 --check-replay-cap70
~~~

Đây là bằng chứng headless native, exact source+candidate, không phải CI/main sau tích hợp, user playtest hoặc FPS máy thật. Không phát hành, không thay Human Gate A.
