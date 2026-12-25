# Kiểm kê 20 giống cún Run8 mà không nhầm hình WIP với asset hoàn chỉnh

[Đã khóa đủ 20/20 pack và 1.920/1.920 khung native 48px](native48/README.md); [mở ảnh và SHA nguồn theo từng giống](../../../art/source/run8-expansion-v1/SOURCE_INDEX.md). Các số ít hơn dưới đây là mốc kiểm lịch sử.

Từ repo root: `python3 docs/qa/run8-source-audit/audit.py art/source/run8-expansion-v1` (Python ≥3.9, Pillow có `Image.Resampling`). Thêm `--require-complete 20` để kiểm đích đủ 20, hoặc `--require-complete 1` để kiểm pilot. Chạy trên **đúng SHA** định báo, không lấy số từ checkout đang vẽ. Không ghi lại ảnh, không đụng game hoặc save.

- **PLANNED/WIP:** mới có tên hoặc vài master PNG, dù một hướng đã có đủ 12 pose vẫn không được tính là một pack.
- **SOURCE:** 8 master không trùng giữa các hướng/giống, 8 strip 1536×128, đủ prompt + biên bản vòng native. Tự giải mã 96 ô ở 128 và 48, đối chiếu SHA với manifest, loại khung trống/đè số/đổi tên; đủ 12 thời lượng dương, thứ tự/pivot hợp lệ. Log native do từng pack cung cấp: trình kiểm này **đọc log**, không giả đã chạy lại Godot.
- **INVALID:** có manifest nhưng ảnh/clock/hash/receipt không khớp; trả mã 1. Không che lỗi bằng cách bỏ qua cả pack.
- **Không nằm trong chữ SOURCE:** hướng có dễ nhận không, chuyển chân 12→1 có giật không, quần áo có vừa runtime không, có art thương mại/phê duyệt hay không. Trả lời bằng ảnh ở đúng cỡ 48px, playback thật, quyền và thử trên game riêng. 16 hình gia đình và 12 cún gameplay không nằm trong mẫu số 20 này.

Bốn đối chứng đã chạy trên bản sao riêng của Whippet: pack gốc đếm 1/20; đặt ngưỡng 2 khi chỉ có 1 trả lỗi; sửa một SHA 48px bị từ chối; sao nguyên pack thành ID Basset (và đổi ID/receipt theo tên mới) vẫn bị từ chối do trùng master. Basset thực có bộ master riêng, không phải bản sao đó.
