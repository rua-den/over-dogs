# Z-S: Giữ Cổng bụi sao (77) và trận Tổ mẹ (78)

Thử kỹ thuật bằng **Godot 4.8.0 stable `6b1d9928d`, Linux headless, điều khiển tự động**. Không phải người chơi thật, không kiểm hình/FPS trên thiết bị. Mốc so trước thay đổi: `902e8d4459525d061f22b6c29ea81cbb021f1992`. Bản có đúng 77 màn để thử tương thích: `d1d9a9be5270efd692b4bed72906fd1e8c74627d`.

- **77:** cọc ở hai cánh vẫn có tác dụng khi còn đối phương. Bào Tử Sao báo ở lượt chính 2, thả ở lượt chính 3; xét lần lượt ô 6, 8, 11 đang trống ngay trước hiệu ứng, tối đa hai con. Kiểm riêng đồng hồ từng phe từng tick, chỉ cộng khi giữ hai cọc không bị tranh chấp, dừng ở 20.000 ms.
- **78:** Mẫu Sào Tinh là một trùm, không phải hai quân chồng lên nhau. Ở pha đầu đòn từ phía được che còn 65%. Trên lượt chính đầu tiên khi HP ≤50%, nó bỏ cả giáp và dấu sườn đang chờ rồi mới báo ổ. Lượt kế chỉ thả con; sau đó đòn thường gây đúng 100% lực, không quét ngầm, không lặp pha. Kiểm có đòn hạ máu xuống dưới nửa giữa hai lượt, đúng nửa máu, nở 0–2 con, ổ đã bị chắn, trùm gục trong khi vẫn còn quân, bàn đã kết thúc.
- **Một lỗi bắt được:** mã hỗ trợ từ màn 76 khiến hai trong sáu đòn sau khi thả tăng 30% theo nhịp quái thường. Test mới trước sửa **219/221**; sau sửa **221/221**. Thay đổi chỉ bỏ nhịp tăng lực ở pha 2 của trùm cuối; không đổi công thức cân bằng cũ.
- Bằng chứng cơ chế [native-combat.log](native-combat.log). `test_zs_hold77.gd` **4.657/4.657**, `test_zs_broodmother78.gd` **221/221**. Các cuộc đấu qua BattleScreen ×1/2/4 cùng đầy đủ trace và kết quả ở cả hai màn. Test native `test_zs_map_save.gd` đi từ UI đến màn 78 và ghi lại trạng thái **228/228**; đây là fixture cấp cao để kiểm đường đi, không dùng làm kết luận độ khó.

## Chọn hệ số riêng từng màn

Dùng đúng đội Vàng/Mực/Milo/Bắp/Lạp Xưởng cấp 22 trong bản lưu kiếm thật đến 75, SHA-256 `8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88`. Với mỗi hệ số, chạy 13 thế có sẵn trên đúng đội này qua **DogBattle**, không đổi cấp, chiêu, đồ, quà hay bản lưu. Đây là mẫu đội hình cố định, **không phải 13 người hay 13 seed RNG**, và không phải bằng chứng tự bấm UI qua 75–78.

| Màn | Hệ số thử | Hệ số chọn | Chuyện xảy ra ở mức chọn |
|---|---|---|---|
| 77 giữ cọc | 445: 8/13 thắng; 480: 8/13; 515: 3/13 | **480** | Thế 22,16,18,25,29 thua 0–20.000 ms; đổi thành 20,16,18,26,28 thắng 20.000–16.200 ms, không nâng gì. Cả 13 trận đều thả được 1–2 con. |
| 78 Tổ mẹ | 495: 12/13 thắng; 525: 8/13; 555: 3/13 | **525** | Cả 13 trận quan sát được đòn bị giáp giảm; 12/13 qua pha 2 và thả quân. Thế 22,16,18,25,29 thắng 217 tick; thế 17,16,18,22,27 thua 211 tick. |

[Nhật ký từng thế và các mức thử](earned-matrix.log) · [script đo](balance.gd). Biến `OD_ZS_QA_EARNED75` phải trỏ **bản sao QA** của đúng hash trên. Script chỉ đọc, thử trên bản sao dữ liệu trong bộ nhớ, kiểm lại hash khi xong.

## Màn cũ không đổi

Từ cấu hình chính xác trước/sau, [parity.gd](parity.gd) chạy màn 1–76 × 3 thế cố định, ghép dấu cho **toàn bộ sự kiện, kết quả, đồng hồ cọc, HP/ô/ATB/lần hành động của từng quân**. Cùng 228 trận và **28.460 tick**, tệp kết quả hai lần khớp byte-for-byte. [parity.log](parity.log). Riêng Cổng A 1–20: `2d82b68e1eb6f61cf8dfb6332b88136311342a7bc7bc7b39d8b679fd44ca2d37`. Riêng 76: `2fb4a34df8a90636e7aea56e0ffc4f0c504978259bca81e5bdbe6262d3951880`. `test_balance_stages.gd` vẫn PASS; 16/17/18/19 giữ 15/15/16/11 nước thắng trong 60 nước chọn sẵn.

Chạy từ root repo với XDG riêng cho QA, tuyệt đối không mở thư mục save thường. Nhập game trước bằng `godot --headless --path game --import`. Ví dụ: `godot --headless --path game --script res://tests/test_zs_broodmother78.gd`; với script ở ngoài `game/`, truyền đường dẫn tuyệt đối.

## Kiểm lại không dùng 13 thế đã cân

Sau khi khóa runtime ở `19d4adb60ed686ce047daf5358e40778c9788fed`, [heldout.gd](heldout.gd) chọn 64 thế năm cún khác nhau bằng seed 24122026–24122089, loại cả 13 thế đã dùng và không chỉnh lại hệ số. Seed chỉ chọn **pos**; không có RNG trong trận. Cùng bản sao earned75, với mỗi màn/thế chạy hai lần so trọn chuỗi sự kiện, đồng hồ và kết quả, rồi chạy một lần tắt toàn bộ cấu hình tách để đối chứng; tổng 384 trận native.

- 77: **33 thắng/31 thua**; 64 cảnh báo và giải quyết, 11 trận nở 1 con, 53 trận nở 2. Tắt cả cơ chế tách (thay luôn nhịp lượt) đổi kết quả 15/64 trận.
- 78: **22 thắng/42 thua**; 47 lần vào pha 2, 44 đợt thả, đủ cả 22 trận thắng trải qua pha 2 và có quân nở thật. Tắt tách nhưng để giáp gương đổi sườn như cũ đổi kết quả 8/64 trận. Không quy toàn bộ chênh lệch cho riêng sát thương con non.

[Raw kết quả và digests](heldout.log). **256/256 kiểm**, bản lưu nguồn không đổi. Trên chính SHA này chạy lại test native 77 **4.657/4.657**, 78 **221/221**, map/save **228/228**. Gói bằng chứng sau đó chỉ thêm tài liệu, không đổi game.
