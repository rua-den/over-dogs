---
name: od-asset-qa
description: "Kiểm tra chất lượng asset OverDogs, tính nhất quán, khả năng ghép và tái xuất trước khi nhân rộng."
---

# Kiểm tra asset • OverDogs

Đọc [Art Bible](../../../docs/ART_BIBLE.md), [quy trình](../../../docs/ASSET_PIPELINE.md) và [sổ asset](../../../docs/ASSET_CATALOG.md). Xác định mốc trong [kế hoạch](../../../docs/PLAN.md). Ở P0A chỉ lập đặc tả và liệt kê điều chưa biết. Chưa có mẫu chuẩn thì đánh dấu thử nghiệm.

## Đầu vào

ID và phiên bản, nguồn, tiêu chí của skill tạo mẫu, Art Bible, môi trường kiểm tra.

## Thực hiện

1. Đối chiếu hướng, tỷ lệ, palette, nền trong suốt, neo, lớp, tên tệp và nguồn. Chỉ áp dụng kiểm tra phù hợp với loại mẫu.
2. Quan sát ở cỡ thật và phóng lớn, thử tình huống xấu nhất. Với mẫu sản xuất, xuất lại từ nguồn và so với bản giao.
3. Đạt khi đủ bằng chứng cho phạm vi. Dùng Chưa kiểm nếu thiếu tệp hoặc thiết bị, Cần sửa nếu thấy lỗi. Không tự duyệt thay chủ dự án.

## Khi thử [P0A.5](../../../docs/PLAYER_JOURNEY.md)

Ghi riêng bằng chứng về luồng bấm, vòng lặp chuyển động, nguồn xuất lại và thử tải sân. Không suy diễn hiệu năng từ mockup.

## Bàn giao

Biên bản từng tiêu chí gồm kết quả, minh chứng, cách tái hiện, lỗi và đề xuất sửa. Ghi riêng duyệt mỹ thuật. Gắn ID và phiên bản nếu có mẫu. Nêu phần đã quan sát, phần chưa kiểm chứng và quyết định còn mở.

### Bước từng khung trong gallery
Tách phép thử **chỉ số pose** khỏi phép thử **thời gian và sự kiện**. Khi dừng, mỗi lần bấm bước đơn phải chuyển từ index i sang đúng (i + 1) modulo số khung ở từng clip, kể cả khi mỗi clip có số khung hoặc thời lượng khác nhau. Kiểm tra đủ mỗi index đúng một lần trước khi về index đầu theo cả bốn hướng; tuyệt đối không coi việc cộng một số mili giây cố định là đã bước đúng một khung. Sau đó chạy theo thời lượng thật, kiểm tra pose nào phát sự kiện, đồng thời đối chiếu chân trụ ở pose chuẩn bị/giữ/hồi theo skill od-animation. Ghi riêng bằng chứng cho hai phép thử này.
