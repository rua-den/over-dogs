# Mã phiên bản OverDogs

- Dạng hiển thị: `dd.mm.yyyy-patchxxx`, ngày phát hành theo giờ Việt Nam (UTC+7), số patch ba chữ số. Bản đầu theo quy ước mới là **25.12.2026-patch001**.
- Mỗi bản phát hành mới cùng ngày đi tiếp patch002, patch003...; sang ngày phát hành khác bắt đầu patch001. Không đổi mã cho lần build lại y hệt bản đã phát hành. Không tái sử dụng mã đã phát hành cho nội dung khác.
- Nguồn duy nhất là `game/project.godot`, `[application] config/version`. Settings đọc trực tiếp giá trị này; Android để tên phiên bản trống để kế thừa project.
- Android `version/code` là số cài đặt riêng; giữ quy tắc tăng dần khi phát hành Android, không dùng mã ngày thay cho nó. Phiên bản nội dung và phiên bản save độc lập.
- Trước phát hành kiểm tra mã trong game và metadata gói xuất (đặc biệt Android), không nhầm với số phiên bản của nền tảng lưu trữ web.
- Web: màn tải, màn lỗi và nút sao chép chẩn đoán ghi **phiên bản bộ tải**, không khẳng định game đã chạy. Gói xuất mới lấy mã từ project; `--bootstrap-only` giữ mã cũ trong HTML hoặc ghi `unknown` nếu không có. Không gửi chẩn đoán tự động.
