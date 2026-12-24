# Z-N · Từ Trạm bơm sang Đèo mây

**Phạm vi:** thử đúng màn 67 Đèo mây trước, sau đó 68 Đầm phá và 69 Hải đăng nếu có dữ liệu trận thật và QC. Không mở 70 giả. Không thay màn 1–66, bộ gear 1–3, cấp/slot/sao, cún, lịch cứu hộ và thu nhập ngày; không phát thưởng mảnh giữa các mốc 10 màn. Tiền rương/nhiệm vụ tiếp tục dựa tối đa màn 60. Không dùng thử nghiệm tự động thay Human Gate A.

| Màn | Luật kiểm | Thắng lần đầu cơm/đá | Thắng replay còn lượt |
|---|---|---:|---:|
| 67 Đèo mây | Gió báo trước, chọn hàng/ô để tránh hoặc tận dụng hướng đẩy. | 1440/10 | 432/3 |
| 68 Đầm phá | Giữ cọc, ứng dụng luật gió đã học. | 1460/10 | 438/3 |
| 69 Hải đăng | Cá Đuối Mùa Gió. Dàn đội theo dấu báo để vượt trùm. | 1480/10 | 444/3 |

**Nguồn kiếm thật:** giữ nguyên v4 từ 80 trận UI qua màn 60 ([log](../../earned/source-v4.log)); v5 thắng63 ([log](../../zu/earned/advance63.log), SHA256 `228378ccf8321ce864ae6ebfd12b84abf21545e9a423d76f2b2c8c6c9d38f1d5`); chạy lại native 64–66 trên chính main `1de30fb9fac20b34f16a66da6e5dc9584bd7991a`, local exact `f47f60037f1a06bc93c9fd33e3aaad05ee1f6624`, tree `16c18ab82d5a0bcf4efa5ce2fd75e6493a4c5a55`. [Log nguồn](advance66.log) có thắng thua thật: 64 hai thắng/một thua, 65 ba thắng, 66 bảy thua rồi dàn rìa [15,17,19,25,29] thắng151 tick, còn 4 cún. Lấy bản sao thắng thật đầu tiên, không chỉnh file save.

Source v5 earned66 SHA256 `7ac326c55118ae83d659a51665e390951e1d9dad4ed1ffaf862573ad17d47f04`, đúng năm cún Vàng/Mực/Milo/Bắp/Lạp Xưởng cấp22, không mua/nâng sau60. Giữ fixture nguồn, chỉ chạy trial trên bản sao. Không đưa save người dùng vào Git.

## Mẫu Đèo mây 67 — kết quả trên ứng viên cố định

[Log 3 lượt đầu + replay](stage67.log) chạy commit `d807ab8f18062a0b66ccfcfbfb89a8983f9d6399` (game tree `e6f5543b0216e4750f5890d327b1cc4fd49c9f84`), tune645. Không đổi đội sau thắng66. Từng trial xếp cún qua UI, đối chiếu mô hình/A-B, kiểm lưu/đọc v5, đúng thứ tự; không phát tiền/đồ trước trận. Source66 không đổi.

| Ô theo thứ tự Vàng/Mực/Milo/Bắp/Lạp Xưởng | Tốc độ | Kết quả | Tick | Cún sống | Số cú đẩy gió |
|---|---|---|---:|---:|---:|
| 22,16,18,25,29 | ×1 | thắng | 96 | 3 | 0 |
| 20,16,18,26,28 | ×2 | thắng | 89 | 4 | 2 |
| 16,18,15,25,29 | ×4 | thắng | 116 | 3 | 1 |
| 22,16,18,25,29 (replay bản sao thắng) | ×1 | thắng | 96 | 3 | 0 |

Mỗi lần thắng đầu tiên đúng +1440 cơm/+10 đá, replay +432/+3; không tặng thêm gear, mảnh, cún, nâng cấp. Tất cả gió release giữ nguyên hàng được báo ở tick11→21, 52→62, đẩy đúng một ô bên phải (15→16 và 18→19), không gây sát thương trực tiếp hay đi vào ô tường. Gió có thể hụt; lần cảnh báo cuối có thể không resolve do trận kết thúc.

**A/B giữ nguyên mọi đầu vào khác**, bỏ cả `gust_actor` và `gust_pattern`: caster trở lại đòn thường. Tick/thành viên sống với cấu hình không gió là 96/4, 89/5, 98/3; toàn bộ event trace thay đổi. Thế thứ ba bị gió kéo dài 18 tick; thử này đo hiệu lực ròng của luật, không khẳng định tất cả khác biệt riêng do một dịch chuyển. Đây là màn dạy, không cần nerf, và chưa chứng minh người thật hiểu dấu.

## Kiểm Đầm phá 68 — ứng viên riêng, 27 trận

[Log mở rộng 67–68](stages67-68.log) chạy commit `f239a2ae66c067977ca36bb7ad91e10eaf40fb2e` (game tree `3aee963da85f573f0277c3d6a7668da78d468fdc`) với 13 đội hình đặt trước mỗi màn, thêm replay 67. 67 13/13 thắng, replay đúng 432/3; 68 tune650 12/13 thắng giữ cọc trong 130–210 tick, còn 3–5 cún. Thế [22,20,24,27,17] thua ở tick122 dù còn ba cún sống: giữ cọc thất bại, không đồng nghĩa đội yếu hết máu. Mọi thắng68 +1460 cơm +10 đá, thua giữ67 không nhận. Các thế 68 có 0–4 cú đẩy đúng hai hàng xen kẽ đã báo, không đẩy vào ô đã chiếm trước nhịp. Cơ chế gió thường không gây sát thương trực tiếp.

Đủ đường thắng trên đội kiếm được, giữ tune650 và chỉ tiếp tục boss sau khi thử thật. Để tái hiện bộ đầy đủ, thêm `--all-zn-layouts` và đổi `--end=68`. Baseline 1–66 và kinh tế giữ nguyên.

## Hải đăng 69 — chốt dựa trên đường thắng kiếm thật

[Log chính 40 trận](stages67-69.log) chạy code gameplay exact `b179c283fb23a05d671b4cc3d222b509b68371fa` (game tree `c745364a40cd785ac2556c237c87b00fab372e37`), chồng phần tích hợp 67 `40a354f3bd8ccd08f8e9bd9eb005f6ef363acccf` và localized UI `ed3aa436e2be14e878f93a5f7e7005906e0f1c74`. Tất cả file khác base lấy trực tiếp từ 3 commit. Đây là kiểm phối hợp ứng viên cục bộ, chưa phải CI/main. 67 13/13 thắng và replay; 68 12/13 giữ cọc, 1 thua; 69 4/13 thắng, 9 thua thật. Mỗi trận có parity mô hình/UI và đọc lại v5. Đội gốc năm cún cấp22 giữ nguyên, không chi cơm/đá/đồ/chiêu sau60, không dùng save người chơi.

**Chỉ thay độ khó riêng 69:** thử 635 ban đầu không tìm được thế thắng trong cả 13 thế đặt trước ([log bị loại](comparison69-635.log)); 590 giảm đúng tune riêng 69 đạt 3/13 ([log thử riêng](comparison69-590.log)); 575 đạt 4/13 trên commit chốt. Các log 635/590 là bản thử cục bộ trước khi chốt, giữ nguyên geometry/stat và initial save; không gọi là commit đã đạt. 67/68 không chỉnh từ kết quả này.

| Thế đội gốc 69 | 635 | 590 | **575 chính thức** | Cún sống 575 |
|---|---:|---:|---:|---:|
| 22,16,18,25,29 | thua 94 | thua 136 | thua 136 | 0 |
| 20,16,18,26,28 | thua 84 | thua 106 | thua 116 | 0 |
| 16,18,15,25,29 | thua 105 | thua 174 | thua 174 | 0 |
| 17,16,18,22,27 | thua 105 | thua 179 | thua 179 | 0 |
| 15,19,17,25,29 | thua 94 | thua 127 | thua 167 | 0 |
| 18,16,20,28,26 | thua 105 | thua 136 | thua 172 | 0 |
| 22,20,24,27,17 | thua 190 | thua 167 | thua 209 | 0 |
| **15,17,19,25,29** | thua 115 | thắng 222 | thắng 169 | 4 |
| **24,20,22,25,29** | thua 115 | thua 173 | thắng 192 | 1 |
| **25,26,27,28,29** | thua 89 | thắng 172 | thắng 169 | 3 |
| 15,17,19,26,28 | thua 150 | thua 158 | thua 158 | 0 |
| **15,17,19,20,24** | thua 165 | thắng 218 | thắng 211 | 2 |
| 19,17,15,29,25 | thua 125 | thua 188 | thua 198 | 0 |

Số trong bảng là tick, không phải số đo FPS; phần dấu vết trong [log](stages67-69.log) chứa từng cặp cảnh báo→thổi, ô chịu hit, ô trước/sau và sát thương. Khi nhịp gió xảy ra, mọi sát thương trực tiếp có vị trí đúng hàng đã báo; mọi cú đẩy đúng một ô theo chiều đã báo, đích trống **trước** nhịp, không đẩy vào tường. Các thế thắng cũng có hit thật, không cần bỏ qua cơ chế. Cảnh báo có thể không resolve nếu trận kết thúc trước lượt kế. 69 thắng +1480/+10, thua +0/+0, vẫn68. Không tặng mảnh/đồ/cún bất thường. Replay 67 riêng đã được đo +432/+3.

**Quyết định:** 575 giữ tính khó khi bố trí dồn cún vào hàng gió, nhưng có nhiều thế hợp lệ thắng được ngay từ đội gốc, giảm phụ thuộc vào một thế ngẫu nhiên. Hướng dẫn chính thức giữ cún sủa ở hàng sau, tránh dồn vào hai hàng gió; log xác nhận đội đứng hàng sau thắng. Không tuyên bố mọi thế dàn hàng/đội yếu đều thắng; cần người chơi thật kiểm xem họ có hiểu gợi ý. Không dùng các con số thử để thay Human Gate A.

Source69: tùy chọn `--keep-earned69` lưu bản sao thắng thật đầu tiên (thế [15,17,19,25,29]), SHA256 `69f1c0d0992abc7f45ab39ca6fb5727517aedb4b5350861154e21a2cdab6f6a7`; không commit save, không đổi source66. Chưa mở 70.

## Tái hiện

Godot 4.8 stable Linux trong thư mục XDG **mới, chỉ dành cho QA**, dùng hai checkout nguồn trước đây và BASE66/CAND. Lấy runner từ commit QA của tài liệu này.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE60/game" --import
godot --headless --path "$BASE60/game" --script "$QA/docs/qa/step4/earned-campaign/full60/paced.gd" -- --keep-earned60
godot --headless --path "$BASE63/game" --import
godot --headless --path "$BASE63/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --end=63 --keep-earned63
godot --headless --path "$BASE66/game" --import
godot --headless --path "$BASE66/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from63 --end=66 --try-alternates --keep-earned66
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from66 --end=67 --check-replay67
~~~

Để tái hiện toàn bộ log 40 trận 67–69, dùng `--from66 --end=69 --check-replay67 --all-zn-layouts --keep-earned69` trên đúng ứng viên ghép nêu trên. Nếu chỉ muốn tái hiện so sánh rejected, dùng copy riêng của dữ liệu 69, chỉnh **duy nhất tune_pm** 69 thành 635 hoặc 590, không sửa mã/game nguồn; dùng cùng source66 và 13 thế đã định.

Mọi trial chạy app thật qua map, đặt vị trí, bấm battle, chốt kết quả/ghi và đọc save. So kết quả mô hình trận tất định và trạng thái hiển thị bàn; không tự gọi hàm cấp thưởng. Replay từ bản sao save thắng và không cộng vào nguồn màn kế. Các cờ freeze từ chối ghi đè nguồn đã có.

Nhịp 1–60 vẫn chưa đạt khoảng 25 ngày ở 20 trận/ngày: 24 lượt mô phỏng seed trước đây [log](../../../step4/earned-campaign/full60/README.md) và [canonical rerun](../../earned/pacing-main-60.log) đều có trung vị ngày 5. Không thêm cổng chờ hoặc tăng HP toàn tuyến để ép mục tiêu. Chưa có số liệu người thật/FPS thiết bị mới.
