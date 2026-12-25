---
name: od-animation
description: "Đặc tả sprite sheet, khung hình và nhịp chuyển động chó cùng trang bị trong OverDogs."
---

# Chuyển động • OverDogs

Đọc [Art Bible](../../../docs/ART_BIBLE.md), [quy trình](../../../docs/ASSET_PIPELINE.md) và [sổ asset](../../../docs/ASSET_CATALOG.md). Xác định mốc trong [kế hoạch](../../../docs/PLAN.md). Ở P0A chỉ lập đặc tả và liệt kê điều chưa biết. Chưa có mẫu chuẩn thì đánh dấu thử nghiệm.

## Đầu vào

Sprite gốc, hướng, hành động, thời lượng, neo chân và lớp mặc đồ.

## Thực hiện

1. Xác định pose chuẩn bị, tiếp xúc và hồi. Ghi thời lượng từng khung bằng mili giây, điểm lặp, hướng và sự kiện hình ảnh.
2. Thử đứng, chạy, cắn và đánh dấu theo phạm vi. So chuyển động có và không đeo đồ, kiểm tra từng khung tại chân và cổ.
3. Không giật ở điểm nối, trượt chân hoặc đảo dấu lông khi lật. Chỉ ghi đã chạy thử nếu thực sự xem chuyển động.

## Khi thử [P0A.5](../../../docs/PLAYER_JOURNEY.md)

Dùng cùng nguồn để thử đứng và bước đi bốn hướng. Ghi số khung sửa tay, thứ tự lớp và kết quả xuất lại.

## Bàn giao

Bảng khung, tọa độ, pivot, thời lượng, sự kiện, lớp và quy tắc lặp. Không cài đặt logic chiến đấu. Gắn ID và phiên bản nếu có mẫu. Nêu phần đã quan sát, phần chưa kiểm chứng và quyết định còn mở.

### Chân trụ và điểm tiếp xúc
Pivot chung chỉ giữ vị trí ô, không chứng minh chân không trượt. Khi động tác có ghì chân, dồn trọng lượng, cắn hoặc nhấc chân sau, chỉ rõ **cùng bàn chân giải phẫu** ở pose chuẩn bị, tiếp xúc/giữ và hồi. Theo dõi tâm bàn chân trong hệ tọa độ ô ở nguồn, rồi so ở cỡ sân và cỡ ô. Ghi delta từng chân và hướng; bỏ chân đã chủ ý nhấc khỏi phép đo, không tính như chân trụ. Với cắn, đo mõm tiến ra so với chân giữ nguyên trên đất. Nếu có trượt, sửa từ neo/layer và kiểm tra lại; thiếu góc nhìn rõ thì ghi Chưa kiểm.
