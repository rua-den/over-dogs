# Z-R · Người chơi qua Giếng cổ có cần cày thêm để đi phà không?

**Không cần cày với đội đã thử.** Từ save mới, hành trình Godot 4.8 Linux kiếm đủ năm cún cấp 22 rồi thắng màn 61 Bến phà ở cả ba thế. Chúng ta dùng kết quả này để thử tiếp hai trận khác, không để tuyên bố đã cân cả vùng, đã đo giữ chân người chơi, hay có quyền phát hành.

## Hợp đồng của vùng mẫu

| Màn | Quyết định của người chơi | Phần thưởng lần đầu | Phạm vi |
|---|---|---|---|
| 61 · Bến phà | Nhìn dấu dòng chảy; chọn ô xuất phát để thử dịch chuyển một ô sau lượt. Hạ quái. | 1.320 cơm, 10 đá | Mở sau khi qua 60. Mẫu đã đo bên dưới. |
| 62 · Ruộng nổi | Áp dụng cùng dòng chảy cho đội giữ cọc. | 1.340 cơm, 10 đá | Chỉ mở sau 61 và khi đã có dữ liệu tác chiến và QC. |
| 63 · Kênh sau bão | Đọc dấu báo của Lươn Mang Lưới, phân tán theo cột; không cần mua đồ hoặc tăng giới hạn cấp. | 1.360 cơm, 10 đá | Đích có thật của mẫu khi đã qua 62 và QC; không mở 64 giả. |

Giữ cấu hình 1–60, bậc đồ 1–3, cấp 60, sao 5, rãnh 20. Vàng ở lại trong đội. **Không thêm bậc thứ tư, đồ, mảnh hay cún** trong mẫu 61–63; `economy.drops` vẫn có 60 phần tử, không đệm ID rỗng. Thưởng đánh lại theo luật hiện có (30%, chỉ 10 trận đầu/ngày); tiền thưởng lần đầu không trả lại khi hồi lưu. Nguồn thu thụ động/nhiệm vụ lấy cơ sở tối đa màn 60 trong mẫu để tránh buff ngoài ý muốn. Lịch nâng bậc theo vùng là thiết kế dài hạn; chưa thêm đồ/cap mới trước khi có nguồn, quy mô kinh tế và kiểm chứng.

Epilogue **vẫn thuộc lần đầu qua 60**, không gắn với màn cuối động. Save cũ ở 59 không vào được 61; save thật ở 60 tiếp tục được, không mua vé và không phải hạ lại Thuồng Luồng. Việc đọc v4, nâng save đúng lúc, chống ghi đè từ app cũ, sau thắng/thua/reload, tái nhận và trần thưởng ngày thuộc kiểm tích hợp của map/save/QC. Không mặc định các mục đó PASS từ bài thử ba đội hình này.

## Bằng chứng n=1 hành trình, ba bản sao độc lập

- Game baseline main `b3e01b764ba19fdb5cb840a740517c30decc73a7` (game tree `dda420e214529a3f39416a9c14ecab4f195a82a7`), bản thử 61 `0bc0a6fad92f646158c39a49b8a6aed755d4bb81`. Đây là **candidate gameplay**, chưa tính kiểm phối hợp schema v5/62/63.
- [Log từ save mới, đi qua các nút thật](source-v4.log). 80 trận (mọi thất bại tính vào trần 20 trận/ngày), 4 ngày ảo, bốn lần mở rương, không chèn đồ/quái/cấp hay điều chỉnh số dư. Sau 60: Vàng/Mực/Milo/Bắp/Lạp Xưởng cấp 22. Checksum SHA-256 của save v4 gốc `d063136657bf2c4f72c20da685f21c2f1e0b9127fd5eb8cb380e387742b773d5`. Không lưu save người dùng vào Git.
- [Log ba trận qua map → xếp cún → đánh → bảng kết quả → đọc save](stage61.log). Mỗi hàng bắt đầu từ cùng chuỗi byte save, không lên cấp, không ăn/đổi món, không farm. Đội hình định trước, không chọn sau khi xem kết quả. Godot chạy headless; không suy diễn FPS/chất lượng hình.
- Bên cạnh mỗi trận UI, mô hình trận tất định chạy đúng đầu vào đó: outcome/ticks/thống kê khớp, không lệch trạng thái bàn. Cùng phần thưởng thực 1.320 cơm + 10 đá; không thay đội, cấp, túi đồ, mảnh hay xu. Save sau trận ghi chính xác mốc 61; source không đổi.

| Tốc độ | 5 ô của đội theo thứ tự trên | Tick thắng | Cún còn | Số lần dòng nước đẩy thành công (hai phe) |
|---|---|---:|---:|---:|
| ×1 | 22,16,18,25,29 | 73 | 5/5 | 4 |
| ×2 | 20,16,18,26,28 | 71 | 5/5 | 6 |
| ×4 | 16,18,15,25,29 | 73 | 5/5 | 6 |

Đây là màn dạy luật: cả ba thế đều thắng, nhưng đường dịch chuyển khác nhau. Ba lượt không tự chứng minh người thật thấy dấu hay hiểu thế nào tốt. Chấp nhận màn 62/63 chỉ khi từ save vừa kiếm được có ít nhất một cách đi qua với đội hợp lệ và không bắt chờ ngày/mua đồ; cần thêm phép thử thua/đổi thế/đánh lại, không nhân quà, cảnh báo có thể đọc và chân thật rằng đối thủ không phải chó. Nếu kẹt, chỉnh **màn mới gây kẹt** và chạy lại ba thế trên cùng save, không đổi toàn bộ nền 1–60.

## Kết quả tiếp theo: tuyến 61 → 62 → 63, phối hợp v5

**Đã chạy thử đủ 3 màn, không có màn 64.** [Log thô 9 trận](stages61-63-v5.log) dùng code gameplay `4a3992421db4b6331c5cf5b5bfa101c080ed90e4` cộng map/save `4fc978380a38a785c424f75ab4a6b01022cbb6fa` từ cùng base. Đây là kiểm đối chiếu hai candidate đặt chung, không phải CI trên main. Bài thử mở bản sao v4 thật, bấm đọc đoạn kết cũ, vào map và trận; phần thưởng cập nhật từ kết quả thật. Mỗi màn dùng đội hình theo bảng trên, không mua/nâng/ăn trong cả tuyến. Trong một hàng các đội đều bắt đầu từ cùng hash save, không dồn thưởng của nhánh khác. Sau mỗi trận, bản lưu đọc lại đúng. Cột thắng là kết quả 3 cách xếp định trước, **không** phải tỉ lệ thắng ngoài thực tế.

| Màn | Ba cách xếp: tick và kết quả | Thưởng thật | Nhận xét |
|---|---|---|---|
| 61 · Bến phà | 73 thắng / 71 thắng / 73 thắng | +1.320 cơm, +10 đá | Học dòng chảy; 5/5 cún sống cả ba lần. Lần thắng đầu tiên ghi save v5. |
| 62 · Ruộng nổi | 110 thắng / 101 thắng / 98 thắng | +1.340 cơm, +10 đá | Ba kết quả đều là giữ cọc, không phải hạ hết. |
| 63 · Kênh sau bão | 244 thắng / 295 thua / 285 thua | Thắng: +1.360 cơm, +10 đá; thua: +0/+0 | Vàng và đội đầu có đường thắng không cày (2/5 còn đứng). Hai thế khác giữ mốc 62. Không cần buff/nerf cả campaign. |

Chỉ sau khi QC độc lập kiểm xong vòng thua→retry→nhận→reload và điều kiện hiển thị mới xác nhận bản tích hợp. Không mở vùng Z-U hoặc thêm bậc đồ từ 9 lượt thử này.

## Nhịp ngày không phải độ khó cục bộ

[24 lượt mô phỏng seed trước đó](../../step4/earned-campaign/full60/seed-matrix.json): 10/20/40 trận một ngày có trung vị qua 60 lần lượt ngày 7/5/3, không seed nào kẹt. Ở 20 trận/ngày, 8/8 qua ngày 5; thiết kế §7 nhắm khoảng ngày 25. Bài UI ít đoán trước trên bản hiện tại hoàn tất ngày 4 thay vì 25: đây là bằng chứng về đường đi được, **không** phải thời gian thật hay mục tiêu đã đạt. Nếu cần đổi nhịp, thu số màn/ngày, số trận thực tế, số lần đổi thế và số lượt tự nguyện trở lại; tách tăng nội dung tự chọn khỏi việc tăng HP ép farm.

**Chạy lại trên game tree main `b3e01b7`:** [log canonical mới đủ 3×8 seed](pacing-main-60.log). 10/20/40 trận/ngày có trung vị hoàn tất ngày **8/5/4** (không có seed kẹt); giữa và chậm nhất ở mức 20 đều ngày 5, D1/D3 = 13/44. Dòng tiêu đề của CLI cũ ghi “21–60 theo đường khớp”; chính mã `game/tools/balance/pacing.gd` gọi `Lib.fight` khi màn có quái, cả 60 màn đều có. Chỉ đọc kết quả 20 trận/ngày là “trung vị/chậm nhất bằng 5”; output CLI này không ghi theo từng seed nên **không** suy 8/8 từ số mới. Con số 8/8 là bộ dữ liệu cũ có JSON từng seed ở trên.

## Tái hiện

Cần Godot `4.8.stable.official.6b1d9928d`; dùng hai checkout (BASE/CAND). Cùng một bộ thư mục XDG **mới**, dành riêng cho QA; harness từ commit của tài liệu này ở QA. Không dùng save thường. Checkpoint reload giữ cùng ngày giả lập ở biên trận 20/40/60/80: đây là so lưu và đọc tại cùng thời điểm, không phải bắt đồng hồ sản phẩm dừng. Cờ lưu nguồn từ chối ghi đè fixture đã có.

~~~sh
export XDG_DATA_HOME="$SANDBOX/data" XDG_CONFIG_HOME="$SANDBOX/config" XDG_CACHE_HOME="$SANDBOX/cache"
godot --headless --path "$BASE/game" --import
godot --headless --path "$BASE/game" --script "$QA/docs/qa/step4/earned-campaign/full60/paced.gd" -- --keep-earned60
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --end=61
~~~

Đặt `--end=63` chỉ trên bản có đủ 63 màn. Bài đo dùng bản sao save thắng thực của thế đầu tiên vượt được làm đầu vào màn kế; không gọi hàm thưởng trực tiếp, không pha trộn snapshot giữa các thế. Human Gate A được chủ dự án cho phép bỏ chặn **để phát triển**, chưa nghiệm thu bởi người thật. FPS thiết bị, độ vui, quyền tài nguyên, gói web/phát hành là cổng độc lập.
