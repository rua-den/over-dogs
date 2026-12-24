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

Mọi trial chạy app thật qua map, đặt vị trí, bấm battle, chốt kết quả/ghi và đọc save. So kết quả mô hình trận tất định và trạng thái hiển thị bàn; không tự gọi hàm cấp thưởng. Replay từ bản sao save thắng và không cộng vào nguồn màn kế. Các cờ freeze từ chối ghi đè nguồn đã có.

Nhịp 1–60 vẫn chưa đạt khoảng 25 ngày ở 20 trận/ngày: 24 lượt mô phỏng seed trước đây [log](../../../step4/earned-campaign/full60/README.md) và [canonical rerun](../../earned/pacing-main-60.log) đều có trung vị ngày 5. Không thêm cổng chờ hoặc tăng HP toàn tuyến để ép mục tiêu. Chưa có số liệu người thật/FPS thiết bị mới.
