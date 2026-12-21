---
name: od-environment-design
description: "Thiết kế sân nhà, địa hình, cây, công trình, vật cản và tileset pixel cho OverDogs."
---

# Thiết kế cảnh • OverDogs

Đọc [Art Bible](../../../docs/ART_BIBLE.md), [quy trình](../../../docs/ASSET_PIPELINE.md) và [sổ asset](../../../docs/ASSET_CATALOG.md). Xác định mốc trong [kế hoạch](../../../docs/PLAN.md). Ở P0A chỉ lập đặc tả và liệt kê điều chưa biết. Chưa có mẫu chuẩn thì đánh dấu thử nghiệm.

## Đầu vào

Khu vực, lưới, góc nhìn, đường đi, vùng HUD và điểm tương tác.

## Thực hiện

1. Tách nền, chi tiết trang trí, vật cản và lớp che phía trước. Đặt đặc trưng sân gạch, tre và chuối ở rìa sân phơi.
2. Canh đường nối tile, neo chân vật thể và bóng. Thử chó ở sát vật cản, cọc và rìa trên cùng.
3. Phân biệt cọc với trang trí. Không để lá, mái hoặc bóng che bàn chân, thanh máu và mục tiêu.

## Khi thử [P0A.5](../../../docs/PLAYER_JOURNEY.md)

Dựng nền sạch, tách vật tương tác và lớp che. Thử sân 1, 5 và 10 chó, kiểm tra điểm đứng và lối chạm.

## Bàn giao

Sơ đồ lớp, danh sách tile và vùng đi được, che khuất hoặc tương tác. Gắn ID và phiên bản nếu có mẫu. Nêu phần đã quan sát, phần chưa kiểm chứng và quyết định còn mở.
