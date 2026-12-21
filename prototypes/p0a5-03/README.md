# OverDogs · P0A.5-03

[Ảnh sân nhà Goal v1](goal-v1.png) · [Art Bible](../../docs/ART_BIBLE.md) · [Luồng chơi](../../docs/PLAYER_JOURNEY.md)

Mở index.html cùng các tệp ảnh trong thư mục này. Để xem trên điện thoại cùng Wi-Fi, chạy `python -m http.server 8080` tại thư mục này rồi mở địa chỉ IP LAN của máy ở cổng 8080.

Sân mặc định có sáu cún. Chạm một cún để xem thông tin, chạm sân để ném bóng, vào Chuồng để đổi đàn. Chọn **4 hướng** để xem riêng Na và Milo (Cardigan vện). Mỗi sprite HD dùng atlas 4 × 4 ô 256 px cùng bảng khung JSON tương ứng.

Goal v1 là ảnh định hướng bố cục gốc. Bản HTML dùng nền sân và sprite tách riêng, cỡ cún giảm 15%. Đây là thử nghiệm UI với dữ liệu giả. Chưa duyệt sản xuất hay đo hiệu năng trên máy thật.

**Milo v002:** đang di chuyển dùng 4 × 4 ô cũ tương thích, khi đứng dùng riêng 2 × 4 ô. Na không đổi. [Xem đủ năm chuyển động và QA](../../docs/qa/milo-v002/README.md). Cắn và đánh dấu là asset thử, không phải gameplay đã bật.
