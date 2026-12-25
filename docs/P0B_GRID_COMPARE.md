# P0B · F03–04 · So sánh bàn cờ bằng một tay

Mở Xóm nhỏ → Cài đặt → **So sánh bàn cờ**, hoặc [mở bàn thử riêng](../prototypes/p0a5-04/compare/index.html). Đây là mẫu đọc lưới, xếp đội và HUD; **chưa phải quyết định đổi lưới hoặc luật**.

## Hai bản giữ nguyên điều gì?

- Cùng nền Giữ sân phơi, cùng năm cún (Vàng con, Mực, Milo, Bắp, Lạp Xưởng) và năm đối thủ từ màn này (hai bọ, hai chuột, một quạ). Dùng lại tệp Idle thật, không tạo thêm hình hay đối thủ.
- Cùng tỷ lệ vùng bàn 60%, HUD, kích thước tối đa của sprite và tình huống mẫu: Vàng đang chọn, Mực 26% HP, ba cọc có tín hiệu phe. Công thức cạnh ô là `floor(min((W − 24) / số cột, floor(0,60H) / số hàng))`, với (W, H) là vùng dùng được sau khi trừ phần khuyết.
- Ô thử 6×7 có một hàng đệm ở giữa và một cột phụ. Cả hai cùng dùng ba hàng dưới cho vùng xếp cún. Ô trống trong vùng có thể chuyển vào, ô có đồng đội có thể đổi chỗ; không được thả cún vào ô địch. Chuyển lưới hoặc Đặt lại đưa về cùng đội hình ban đầu tương ứng.
- **Bắt đầu** phát đúng một đoạn trình diễn HUD 12 giây theo giờ mẫu, có HP/ATB, giữ cọc, kết quả, ×1/×2/×4 và tạm dừng. Cả hai nhận cùng diễn biến; vị trí vừa xếp không đổi kết quả mẫu. Không chạy AI 6×7, ghi bản lưu, làm nhiệm vụ hay cộng/trừ cơm. Trận chơi thật vẫn 5×6.

## Bài thử thật

Không phóng to hay hướng dẫn miệng. Cầm điện thoại một tay, bắt đầu ngay màn so sánh. Người thứ hai hoặc lượt thứ hai thử ngược thứ tự hai lưới.

1. Chỉ ra chó đang được chọn, chó ít máu và cọc do quái giữ (▲).
2. Chọn Vàng, chạm một ô trống cạnh cún để chuyển. Chọn Vàng lại, chạm Mực để đổi chỗ. Quan sát lúc chạm ô sai vùng và cách quay lại.
3. Bấm **Bắt đầu** một lần rồi không chạm đến kết quả. Đặt lại, chạy lại, thử ×2 → Tạm dừng → Tiếp tục → ×4. Xem khi tạm dừng HP, ATB và đồng hồ giữ nguyên.
4. Ghi thiết bị/trình duyệt, vùng dùng được, tay thuận, lưới/thứ tự, thời gian tới lúc xếp xong, chạm nhầm, đổi tay hoặc đổi cách cầm, ô khó với, nhân vật/cọc dễ nhầm, mục nào phải cuộn và nút có thể đọc ở cỡ thật.

| Lưới | Thiết bị · tay · thứ tự | Cạnh ô CSS | Thời gian xếp | Chạm nhầm | Đổi tay/cách cầm | Khó nhìn/với |
|---|---|---:|---:|---:|---:|---|
| 5×6 | Chưa thử điện thoại thật |  |  |  |  |  |
| 6×7 | Chưa thử điện thoại thật |  |  |  |  |  |

## Phạm vi bằng chứng

- **P0A.5:** trình duyệt đã đi từ cổng → đón Vàng → cho ăn, mở sân 1/5/10 và quay lại; có bằng chứng khung Idle đúng PNG. Chưa thử trên điện thoại thật: tự đi đường mới/đường quay lại, chọn cún chen cạnh bát ở 1/5/10, thay tay hay chạm nhầm, tương tác một phút liên tục và độ ổn định khung hình trên máy thật. Duyệt mỹ thuật/chuyển động là việc riêng.
- **P0B:** so sánh này chỉ phục vụ F03–04. Sau quan sát, ghi nhận kết quả và đề xuất lưới; chủ dự án quyết định. F01A–C (A/B/C phong cách, mật độ/góc và cảnh 9:16) không thuộc bản này. Không suy ra P0B PASS từ việc có hai lưới hoặc có test tự động.
