# Kết chiến dịch 78: nghiệm thu kỹ thuật trên nhánh tích hợp

**Ứng viên Godot:** `0ce6c710f0eb33b120fa6fa63c18b78fe4a66755`, cây `game/` `fa2c23764097d212e18c80a4057b27d502d300c6`. Main ở lúc kiểm là `902e8d4459525d061f22b6c29ea81cbb021f1992` (76 màn). Không dùng ảnh/bản Android của main76 để xác nhận bản 78. Không đổi family Site, không phát hành.

| Câu hỏi | Kết quả và bằng chứng |
|---|---|
| Màn cũ có đổi không? | [Baseline 76/76 script và Cổng A](77-checkpoint.md); 20 hàng chiến dịch gốc ở `14be91d` nguyên vẹn. [Hồi quy gameplay](../combat-77-78/README.md): 228 trận (1–76 ×3), 28.460 tick với trace trước/sau bằng byte. Cổng A với 10–15 người **chưa đo**. |
| Có đi từ save mới đến hết không? | [Từ tên Vàng tới 60](earned-fresh-60.log): trận thứ 29 đạt20; 80 trận/4 ngày giả lập qua60. Các trận thắng 61–75 tạo đúng SHA lưu 75 lịch sử `8461fcea…`. [40 lượt native map→setup→result→đĩa](earned-75-to-78.log): 13 thế/màn (76→12 thắng; 77→8; 78→8) + một replay78. Không mua thêm sức mạnh/ghép tiến độ các lần thử. Bản `19d4adb` và bản UI + systems cuối cho **cùng transcript SHA256 `4bc7c47ce57ee944b9a5989916a8564943131175349b16e99432436474024a0e`**. Đây không phải winrate/thời gian người chơi. |
| Trùm có hai pha thật không? | [221 phép kiểm, cặp trước–sau và 64 thế giữ lại](../combat-77-78/README.md). Qua nửa máu, boss bỏ giáp và dấu chuyển sườn ở lượt chính, báo ổ, lượt sau mới thực thi một lần. Sửa đòn sau khi nở từng bị +30% trái thiết kế, không tác động các màn cũ. |
| Ending/cơm/đá có lặp không? | Lượt thật 78: +1.660/+10; sau khi xem và chơi lại: +498/+3, không có màn79. [Hai tiến trình sau UI cuối](../systems/earned-ending-processes-0ce6c71.log): bản thực trước khi đọc `8c2a0a66…` mở thẳng đoạn kết, bấm về sân chỉ ghi cờ; lần khởi động kế về sân, không trả quà lại. [15 tình huống decoder / bản 20,76,77](../systems/README.md). Không đưa save vào Git. |
| Giao diện có tương ứng thiết kế? | [52 ID thiết kế](../../../godot-ui-audit/continuation/screen-matrix.md): 23 luồng native, 15 khớp một phần, 14 chưa có; đây không phải 52 tính năng hoàn chỉnh. Sửa túi đồ trả sai hồ sơ, giữ đúng chủ món và tuyến lùi. Kết VI/EN có nút về sân rõ ràng. [Ảnh ending native và ma trận 3 cỡ](../../../godot-ui-audit/continuation/native-finale.md); [test nguồn quay lại túi đồ](../../../godot-ui-audit/continuation/native-receipt.md). |
| Đủ mượt/đủ art chưa? | **Không có kết luận đạt trên thiết bị.** [60 giây khởi đầu, Linux llvmpipe](../systems/bench-llvmpipe-19d4adb.log): p95 37,3ms, 93,08% khung ≤33,3ms. Không thay bài 10 phút trên Android/Mali, không đo FPS màn78. [Quái, nền tạm và asset theo vùng](../planning/README.md). Art nhánh nguồn ≠ equip/playable, không thay 16 hình cún gia đình đã chốt. |

**Canonical Gate:** [81/81 script PASS, exit 0](canonical-81.log), không chỉnh luật/test sau khi chạy. SHA256 log `b170f6b2188c1d988b2f58bb5219cc074cb076b78c870e992d2fdafb0b56b464`. Đây là đủ gói kỹ thuật Godot 78 trên Linux, không phải số lượng nhiệm vụ sản xuất hình hoặc duyệt phát hành.

**Tái hiện.** Godot `4.8.stable.official.6b1d9928d` Linux; profile QA riêng tuyệt đối, không chạy trên save của người chơi. Sau khi tạo đúng nguồn75 từ tuyến tự kiếm, chạy:
```sh
GODOT=godot bash game/tests/run_all.sh
godot --headless --fixed-fps 1000 --path game --script "$PWD/docs/qa/post60/earned/probe.gd" -- --from75 --end=78 --all-zs-layouts --check-replay78 --check-ending-reload78 --keep-earned78 --keep-unread78
```
`--keep-*` từ chối ghi đè fixture. Bài earned trên *remount scene*; bằng chứng khởi động app ở tiến trình riêng nằm trong hồ sơ Systems liên kết ở trên.
