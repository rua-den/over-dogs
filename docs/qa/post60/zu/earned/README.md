# Z-U · Từ chiến thắng Lươn Mang Lưới tới Đô thị

**Phạm vi thử:** 64 Chợ sớm, 65 Ga trên cao, 66 Trạm bơm. Chỉ coi màn đã có dữ liệu trận thật và QC mới là chơi được, không mở 67 giả. Không thêm tier đồ, ID item, cún hay hệ thống kinh tế; giữ các giới hạn 60 cấp/5 sao/20 rãnh/3 bậc đồ. Cơm và đá lần đầu theo công thức cũ, lần sau 30% và tối đa 10 lượt nhận/ngày. Thu nhập ngày/chest vẫn lấy cơ sở tối đa màn 60. Không chỉnh các màn cũ hoặc chuyển Human Gate A thành PASS.

| Màn | Luật / đích thử | Cơm/đá lần đầu | Cơm/đá replay còn lượt |
|---|---|---:|---:|
| 64 Chợ sớm | Bướm Đèn ưu tiên đường ngắn sáng; Cua Sắt chặn lối. Đội dàn theo lối còn trống. | 1380/10 | 414/3 |
| 65 Ga trên cao | Luyện cùng luật đèn và đường đi. | 1400/10 | 420/3 |
| 66 Trạm bơm | Nhện Cáp; nhìn báo trước vệt nguy hiểm. | 1420/10 | 426/3 |

Giữ nguồn v4 gốc tự chơi 80 trận từ Vàng, không sửa byte. [Log nguồn](../../earned/source-v4.log). Sau đó **chạy lại** 61–63 trên base main exact `000986c7c0dabe4ce20f2774716bb5046dc789ff` (local commit `104ab7e2be85cfb259c3fa705606c7dfef261771`, tree `9c14556033f74650b3d87c64d44048c54cc54407`), lưu thắng thực của thế đầu tiên. [Log 9 lượt](advance63.log).

SHA256 của v4: `d063136657bf2c4f72c20da685f21c2f1e0b9127fd5eb8cb380e387742b773d5`. SHA256 v5 thắng63: `228378ccf8321ce864ae6ebfd12b84abf21545e9a423d76f2b2c8c6c9d38f1d5`. Năm cún Vàng, Mực, Milo, Bắp, Lạp Xưởng đều cấp 22; không nâng thêm sau 60. Không đưa save vào Git.

## Mẫu 64: kiểm ứng viên cố định

[Log 3 lượt đầu + replay](stage64.log) chạy commit Dev `3708325e777accfba17044889411f56ea0e4fc79` (game tree `c7d335f0c12b0fe8f1a0a002e0732ccdeadb8766`). Godot chạy luồng map, nút xếp đội, start, result và ghi/đọc v5; mã mô hình trận khớp kết quả UI.

| Xếp đội | Tốc độ | Kết quả/tick | Sống | Dòng tiền khi kết thúc |
|---|---:|---|---:|---|
| 22,16,18,25,29 | ×1 | Thắng 109 | 3 | +1380/+10 |
| 20,16,18,26,28 | ×2 | Thắng 118 | 2 | +1380/+10 |
| 16,18,15,25,29 | ×4 | Thua 145 | 0 | +0/+0, giữ 63 |
| 22,16,18,25,29 (bản sao save thắng) | ×1 | Thắng 109 | 3 | +414/+3, giữ 64 |

Tất cả bản sao giữ 5 cún cấp 22, không đổi đồ/mảnh/cún/slot/xu/bánh; không bước hoặc bị đẩy vào ô tường. Khóa tuần tự khớp đến trước trận và sau reload. Không cộng replay vào source cho 65. Hai thế thắng đủ để tiếp tục, chưa cần nerf.

**Cơ chế đèn có tác dụng chứ không chỉ vẽ:** mô hình A/B tắt đúng `light_cells`, giữ nguyên mọi đầu vào khác. Ở thế đầu, Bướm Đèn actor7 ở tick40 đi ô 1→0 có đèn, so với 1→6 khi tắt; tổng trận 109 so với 128 tick. Hai thế còn lại không đổi hành vi khi tắt đèn; ở thế thua bướm đã vào tầm nên không di chuyển. Đây là phép so trên mô hình, chưa chứng minh người thật đọc được dấu đèn hay chủ động chọn đúng thế; cần audit hiển thị độc lập.

## Kiểm tiếp 65–66: 23 trận, có thất bại thật

[Log thô](stages64-66.log) chạy gameplay exact `43111d1cfca2b04edb9931575835b39a9120e2cf` (game tree `7ebb0ad8cb02ec2d8e69970863e0b40e099ce538`) chồng vào bản đã tích hợp bản đồ/reward/sửa vẽ 64 `b017e3b88fd2a1299098a5cd1bc55deb6549af00`. Các file đổi chồng ghép đều đọc trực tiếp từ các commit. Đây là ứng viên ghép cục bộ, không phải bằng chứng CI/main.

- 64 ba cách xếp như bảng trên và một replay; thắng 3 / thua 1, gồm replay đúng 414 cơm + 3 đá.
- 65 bốn cách xếp (ba cách ban đầu và hàng sau 25–29) đều đạt mục tiêu giữ cọc trong 138, 138, 110, 188 tick. Mỗi thắng +1400 cơm +10 đá. Hàng sau có một bước bướm vào vùng sáng, nhưng phép A/B cho cùng đường đi; ba thế trước bướm đã trong tầm đánh, không đi bước nào. Không diễn giải đó là đã chứng minh đèn thay đổi đường ở mọi trận. Hiệu lực đã đo trên 64.
- 66 bản chốt tune 625; thử cùng đội kiếm được thật, không thêm cơm hay trang bị và không tăng cấp. **4/11 thế đội gốc thắng, 7 thua**. Thử thêm hai đội sở hữu vốn có (thay Lạp Xưởng bằng Xù cấp19 hoặc Mực bằng Bông cấp17) từ sân→đội→Lưu đội, hai thế mỗi đội; 4 lượt đều thua. Không dùng cún mượn, không thay trực tiếp save. Không khẳng định đội yếu bất kỳ thắng được.
- Mọi thắng66: +1420 cơm +10 đá, mốc66; mọi thua66: +0/+0, mốc65. Không đổi túi/mảnh/xu/bánh/cấp. Tất cả trạng thái v5 được đọc lại, source v5 thắng63 không đổi. So kết quả UI với mô hình tất định, không lệch bàn, không đi vào ô tường.

| Thế đội gốc 66, thứ tự Vàng/Mực/Milo/Bắp/Lạp | Kết quả | Tick | Cún sống | Báo / strike dây |
|---|---|---:|---:|---:|
| 22,16,18,25,29 | thua | 128 | 0 | 3/3 |
| 20,16,18,26,28 | thua | 108 | 0 | 3/3 |
| 16,18,15,25,29 | thua | 125 | 0 | 3/3 |
| 17,16,18,22,27 | thua | 125 | 0 | 3/3 |
| 15,19,17,25,29 | thua | 187 | 0 | 5/4 |
| 18,16,20,28,26 | thua | 118 | 0 | 3/3 |
| 22,20,24,27,17 | thua | 152 | 0 | 4/4 |
| **15,17,19,25,29** | thắng | 151 | 4 | 4/3 |
| **15,17,19,26,28** | thắng | 192 | 3 | 5/5 |
| **15,17,19,20,24** | thắng | 142 | 3 | 4/3 |
| **19,17,15,29,25** | thắng | 148 | 4 | 4/3 |

Các lượt đổi đội thấp cấp thua lần lượt ở 216/179 tick (Xù) và 148/89 (Bông). Strike là số sự kiện giải dây, không phải số con bị trúng. Một báo cuối chưa strike là bình thường nếu trận kết thúc trước lượt kế của trùm.

Bản thử trước tune650 có thế dàn rìa đầu tiên thắng ở 216 tick, còn 2/5 cún; bảy thế trước đều thua. So sánh thay đúng hệ số 66 sang 625 (giữ riêng cơ chế/tọa độ) cho thế đó 151 tick và 4/5 còn sống. Bản chốt hiển thị hướng dẫn dàn hai biên và tránh ba ô giữa. Bốn thế dàn biên thắng cho thấy không buộc tìm đúng một chuỗi tọa độ duy nhất. **Giữ tune625, không giảm toàn cục**; đo người chơi và chỉ chỉnh màn nào gây kẹt. Chưa kết luận tỉ lệ thắng tổng quát từ các thử nghiệm đặc trưng này.

## Tái hiện

Dùng checkout sạch BASE60, BASE63, CAND; QA runner trong checkout có tài liệu này. Godot 4.8 stable Linux và **một bộ XDG mới, riêng**, không dùng save người chơi.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE60/game" --import
godot --headless --path "$BASE60/game" --script "$QA/docs/qa/step4/earned-campaign/full60/paced.gd" -- --keep-earned60
godot --headless --path "$BASE63/game" --import
godot --headless --path "$BASE63/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --end=63 --keep-earned63
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from63 --end=64 --check-replay64
~~~

Cờ freeze không cho ghi đè fixture. Đổi endpoint thành 66 chỉ khi có màn thật; để tái hiện toàn bộ bảng 23 trận dùng `--from63 --end=66 --check-replay64 --try-alternates --extra-rear65 --edge-neighbors66 --test-owned-squads66`. Mỗi ba thế ban đầu xuất phát từ cùng source. Vòng replay dùng bản sao save thắng, không nối phần thưởng replay vào chuyến đi kế tiếp. Đối chiếu từng trận UI với bộ luật tất định, không dàn dựng kết quả. Không gọi API nhận thưởng trực tiếp.

Nhịp chiến dịch 1–60 vẫn chưa đạt mục tiêu (~25 ngày ở 20 trận/ngày). [24 seed lịch sử](../../../step4/earned-campaign/full60/README.md) và [lần chạy canonical mới](../../earned/pacing-main-60.log) đều cho trung vị ngày 5 ở 20 trận/ngày, không softlock trong mô phỏng. Không dùng 25 ngày làm cổng bắt chờ khi thêm vùng. Nhịp chơi thật, cảm nhận dấu hiệu, FPS thiết bị và quyền công bố còn độc lập.
