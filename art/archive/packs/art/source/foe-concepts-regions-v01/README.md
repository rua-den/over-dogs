# Sáu quái đại diện: từ đồng quê đến bảo vệ Trái Đất

**Concept riêng để so sánh**, không dùng làm atlas động. Không thêm màn 21+, sửa save hay thay kẻ địch trong game. Cả sáu là sinh vật, không phải chó. Trình tự và đội hình được giải thích trong [roadmap OC](../../../docs/ROADMAP_SPACE_2026-12-24.md).

![Một hình phác thảo cho mỗi vùng, ba cột và hai hàng](six-zones-master.png)

| Vị trí | Vùng | Quái | Điểm nhận diện còn đọc được khi thu nhỏ | Việc phải test trước khi khớp sprite |
|---|---|---|---|---|
| Trên, trái | Đồng quê | Bọ Bèo | Ba lá bèo tròn trên mai; vòi cong dài | Bám cọc mà không che vạch tiến độ; 2 nhịp co–bám phải phân biệt được bằng hình dáng. |
| Trên, giữa | Đô thị | Bướm Đèn | Cánh tam giác với hai đốm đèn tròn | Khép rồi mở cánh báo vùng sáng; màu hổ phách không được lẫn với cảnh báo boss. |
| Trên, phải | Liên vùng Việt Nam | Cua San Hô | Nhánh san hô đứng và một càng khiên lớn | Khi giơ khiên, vẫn thấy hướng hở, cả ở zoom nhỏ và không dựa riêng vào màu. |
| Dưới, trái | Mạng tiếp sức thế giới | Bọ Gương | Mai gương đa giác, đầu nhỏ màu cam | Dùng góc quay mai báo phản chiếu; cấm lóe sáng toàn bàn hay đè biểu tượng mục tiêu. |
| Dưới, giữa | Quỹ đạo thấp | Bọ Từ | Hai gọng hình nam châm, mắt đơn | Gọng mở → khép và dấu hướng báo vùng kéo; không dùng vòng tròn trang trí dưới chân. |
| Dưới, phải | Không gian sâu | Bào Tử Sao | Ba phiến hạt quanh lõi + dải vây trôi | Phồng chậm trước khi rải hạt, hạt có bóng hình riêng; kiểm ×4, giảm chuyển động và bản xám. |

- Bản gốc sinh mới bằng ChatGPT ImageGen, 2026-12-24, có [prompt](prompt.txt). Không nạp hình tham chiếu bên ngoài. Sáu concept trong một master; đây không phải sáu bộ hướng, không có pose tấn công/idle đã nghiệm thu.
- Khi một concept được chọn: tách line/dáng, thêm hướng có chủ đích; so silhouette 44–48px trên nền riêng của vùng; thử báo đòn ở ×1/×2/×4; chạy import Godot và QC độc lập trước khi thay asset runtime. Chưa mở quyền phát hành hay qua Gate A.
