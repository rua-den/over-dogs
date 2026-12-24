# Basenji W: giữ R1 trong nguồn, không duyệt nhịp W; lưu R2 làm đối chứng

**Quyết định:** thử đúng một lần sửa W11/W12 rồi dừng. R2 nối tới pose đầu hiệu quả hơn nhưng dời nhịp giật sang hai bước liền trước, nên **không chọn R2** cho preview mặc định hoặc game. R1 vẫn nằm trong 20 gói nguồn và vẫn có nhược điểm W12→1; không có bản W nào mới được duyệt về gait. Đủ số lượng nguồn không đồng nghĩa đạt chân trụ. Không thêm giống thứ 21.

|Độ đổi silhouette native 48px|W10→11|W11→12|W12→1|Rộng F10/F11/F12/F1|
|---|---:|---:|---:|---|
|R1|19,2%|40,8%|69,5%|34 / 36 / 37 / 24 px|
|R2|50,4%|54,7%|42,6%|34 / 32 / 24 / 24 px|

So trực tiếp trên Godot 4.8 X11/Mesa llvmpipe, pivot thật [64,116], nhịp nguồn 376 ms/12 pose (30–32ms/pose), đi ngang 16,32 px/s ở cỡ hiển thị 48. R1 vươn chân hết rồi thu gọn ngay khi quay vòng. R2 thu sớm hơn: pose cuối đã trùng bề ngang pose đầu, nhưng chân/co thân đổi mạnh liên tiếp từ F10. Lặp hai vòng trên nền phẳng và lát sân native thật cho thấy tradeoff đó, không lấy chỉ số đơn lẻ làm duyệt mỹ thuật. 94/96 cell giữ nguyên từng byte, cả nguồn lẫn framebuffer; chỉ W11/W12 đổi (805 pixel RGB trên bảng trơn). Dùng cùng R1 làm cả hai đầu đối chứng: 2 bảng native nền trơn và sân giống từng byte như dự kiến. Không thử chân trụ thật, quần áo hoặc phần cứng điện thoại.

[Script dựng lại hai nguồn, đọc timing và pivot từ manifest](compare-ground.gd). Project riêng Compatibility không stretch. Sau `--` truyền: đường dẫn gói R1, thư mục bản R2 có atlas/ đầy đủ (7 hướng lấy y nguyên R1, chỉ W là bản thay thế), file ảnh sân, thư mục ảnh kết quả. Không ghi nội dung vào repo game. 6 board tĩnh/đối chứng + 25 framebuffer đi nền có chỉ số (2 vòng), sau đó chạy thêm vòng theo thời gian thực. Đối chứng là fixture kiểm animation thân trần, không phải màn Yard đã đăng ký giống.

**Bằng chứng riêng:** ZIP 7.224.458 byte, SHA256 `0daba5239475cb6dc148c607204e56973aa6d4ae2a8470b3a983c3c7ccc25785`. Không công khai ảnh test. Bảng R1/R2 nền trơn: `49ddf640e2fc3301d3454005be805087277bf2078501fdc47318cce2fc970562` / `b7bd48a765ec2a5a55df5c7c1113005c4ff0067b0eddc1f077be0adeaa9687ed`. Bảng sân R1/R2: `cd8bb77c94d487f8c2bb25a797fc48b5de0f4c6c885ff771fca27a2b6042cab2` / `dc3f45f533c8b8f604c7379429fb8d141105350fd48c1a504c2371707ca6d963`. W thay thế đã đo: `e9d8b75d2b541c926f6d8f6acd5d7f6ed8bc455347d19df32897982536ab02a3`.
