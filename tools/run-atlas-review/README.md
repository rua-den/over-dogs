# Over Dogs • Soi dáng chạy ở 44 px

[Bảng 18 cún](atlas-review.png) là một ảnh dọc 390 px, không cần mở game hay tải tệp riêng của từng giống. Mỗi hàng có hai cặp **Idle → Run**: chính diện ở nửa trái, quay phải ở nửa phải. Pixel ảnh lấy từ atlas được chọn trong đúng bản thử **`0e7c1da40a824a7383a86835a22673d8e1747e75`**; không có tranh mẫu mới, đồ mặc hay ảnh cá nhân. `milo` là Milo brindle, không phải `cardigan` blue-merle. `vang-puppy` trỏ tới `vang-battle`, không phải chó cỏ trưởng thành `co-vang`.

## Kết quả nên xem trước

| Cún / hướng | Idle → Run tại 44 px | Đọc kết quả và việc tiếp theo |
|---|---|---|
| Milo · chính diện | Cao 31 → 30 px, chân Δ0. Bỏ hệ số .82 thì bốn khung Run cao 37/36/37/32 px. | Bản thử này đã có bù chính diện cho cả Idle và Run. Không giảm thêm hay chạm vào Cardigan blue-merle. |
| Na · chính diện và phải | Chính diện cao 30 → 38.5 px; phải rộng 25 → 36 px; chân đều Δ0. | Nhảy cỡ dễ thấy, ưu tiên thử bản Run chính diện .78–.80 quanh đúng pivot, giữ nguyên Idle. So vai/mõm ở hướng phải trước khi chỉnh chiều ngang hoặc chạy cả hai hướng. |
| Border Collie · chính diện | Ngang 14 → 25.5 px, cao 30 → 30.5 px. | Khác ở chu vi ngang và cách vẽ góc, không phải cao. Kiểm lớp lông/ngực và góc nhìn trong nguồn; không thu toàn thân chỉ để vừa số đo ngang. |
| Phú Quốc, Dalmatian, Samoyed · phải | Cao lần lượt 27 → 18.5, 33 → 26, 36 → 27.5 px; chân Δ0. | Có co chân tự nhiên trong lúc chạy. So thân/đầu ở hai khung chạm, ở cả hai hướng, rồi mới chọn giữa chỉnh pose, đóng khung hoặc giữ nguyên. |

Đo bbox của pixel có alpha ≥128. C và R so trung vị **cả bốn khung Run** với Idle thường; F so pixel dưới cùng của **khung đang hiển thị** với Idle (F âm = bóng dáng kết thúc cao hơn trên màn hình). Chọn Run ở khung chạm thấp nhất nếu nguồn có đánh dấu chân chạm; Run cũ không có sự kiện dùng khung có pixel thấp nhất, **không coi là đo chân trụ**. Các atlas cũ có pivot null được giữ nguyên trong JSON. Chênh F quan sát ở hai hướng nằm trong 0…−2 px, không khẳng định là không trượt chân. Màu cam nhắc xem khi |C| ≥6, |R| ≥8 hoặc |F| ≥3 px, không tự động coi là lỗi hay xác nhận phong cách hoàn tất.

## Dựng lại

Linux có Python 3, Pillow và font DejaVu Sans:

```sh
python3 tools/run-atlas-review/review.py --base 0e7c1da40a824a7383a86835a22673d8e1747e75
```

Tool đọc catalog Idle đang chạy, manifest Run và SHA atlas đã đăng ký; Run cũ ưu tiên đúng lựa chọn màu/pose mà sân dùng, không tự thay sang Milo R2. Hai quy tắc hiển thị đặc biệt là Milo chính diện .82 và Vàng sân scale 1.25, tịnh tiến 3.5% quanh pivot. `atlas-review.json` giữ số đo, frame chọn, hàm băm của nguồn và pivot của cả bốn hướng. Đây là bản QA tiện so, chuẩn hóa về **ô 44 px**, không phải screenshot của một điện thoại cụ thể, kết quả chơi trực tiếp hay duyệt mỹ thuật.
