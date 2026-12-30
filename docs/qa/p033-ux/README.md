# Mobile UX đợt 4 · Bản đồ và Kết quả trận

Bản `30.12.2026-patch001`, so với `c856a29`. [Spec](../../design/MOBILE_HIERARCHY_WAVE4_MAP_RESULT.md). Ảnh framebuffer Godot 4.8 trên Windows, không mockup; tiến trình dựng bằng `claim_stage` trên bản lưu thử riêng.

| Trạng thái | Trước | Sau |
|---|:---:|:---:|
| Bản đồ EN 320×568, đoạn kết chưa đọc | ![trước](before-map-long-en320.png) | ![sau](after-map-long-en320.png) |
| Bản đồ VI 412×915, nút trùm | ![trước](before-map-late-vi412.png) | ![sau](after-map-late-vi412.png) |
| Thua lần đầu VI 320 | ![trước](before-result-loss-vi320.png) | ![sau](after-result-loss-vi320.png) |
| Thua lần hai VI 320 | ![trước](before-result-loss-second-vi320.png) | ![sau](after-result-loss-second-vi320.png) |

## Chiều cao đường mòn khi còn đoạn kết chưa đọc (px vật lý, trước → sau)

| Cỡ màn | Màn 47 | Màn đang chọn mặc định |
|---|---:|---:|
| VI 320×568 | 138 → 166 | 151 → 166 |
| EN 320×568 | 117 → 146 | 151 → 151 |
| VI/EN 412×915 | VI 360 → 396, EN 333 → 370 | VI 360 → 396, EN 333 → 370 |
| VI 1280×720 | 174 → 210 | 191 → 210 |

Khi không có lời nhắc, chiều cao không đổi.

**NOT_RUN:** Android thật, Web/WebGL2, người chơi thật, hiệu năng.
