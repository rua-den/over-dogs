# Xóm nhỏ / trang bị mặc thật · profile v002

Mốc P0-F06/P0-F11. Sáu chú cún có thể sở hữu trang bị trong campaign: Vàng (chó con), Mực (Collie), Milo, Bắp (Golden), Lạp Xưởng và Bánh Bao. Bốn ô × mười món tồn tại trong economy; không cấp thêm tiền, đồ hoặc nhân vật. Đây là bản đeo **đứng tĩnh trong hồ sơ, chăm sóc và màn trang bị**, không lấy một hình dán lên frame chạy bốn hướng.

## Nguồn thực

* Mười icon túi đồ đã có ở `../../../prototypes/p0a5-04/art/generated-dogs/gear/` (nguồn: `generated-dogs/source/gear-sheet.png`). Dùng nguyên hình ở cả danh sách lẫn ô đang đeo.
* `fitted-master.png`: PNG alpha mới, ChatGPT ImageGen với bảng 10 icon đã commit làm reference, không ảnh cá nhân. Bốn thiết kế đeo mới: áo chần ô liu/lỗ chân trước + khóa đồng; khăn kem thêu hoa xanh; bọc chân vải gân; vòng đỏ có khóa & mặt chân cún. Sáu món còn lại được tách và dựng lại có chọn lọc từ hình thật của chính từng món (không tô lại một SVG thành ba màu).
* `fittings.json`: biến thể mỗi dáng, tọa độ mặc trên profile 128×128 nguyên bản; bốn chân phân biệt gần/xa, cổ, thân và vùng tai/mõm che đồ. Script giữ nguyên coat/mặt; chỉ compositing PNG trong suốt theo thứ tự áo, chân, khăn, vòng cổ. Vàng có vòng nhỏ có sẵn ở ảnh gốc, đó không phải một món sở hữu.
* `export.py`: Pillow/NumPy/SciPy, không mạng. Thay nguồn, cập nhật neo rồi xuất lại. `qa.py` kiểm hash, bounds, hình dáng các biến thể và pixel nhìn thấy ở 44px.
* Theo `.agents/skills/od-{equipment-design,icon-design,dog-design,asset-qa,art-direction,ui-design}/SKILL.md`, Art Bible và pipeline repo. Ảnh đeo đã đối chiếu trên cả sáu dáng. **Chưa được chủ dự án duyệt mỹ thuật**, không đánh dấu P0G PASS.

## Dùng trong Godot 4 / HTML

Runtime: `prototypes/p0a5-04/art/gear-fit-v2/manifest.json` + 6 PNG RGBA, 640×256 mỗi sheet, 5 cột × 2 hàng. Mỗi vật phẩm một frame 128×128, cùng origin [0,0] với chân dung. Tạo một `AtlasTexture` với `region = Rect2(x,y,128,128)` theo `items[id].rect`, trên cùng node/gốc, cùng `centered` như profile; để `TEXTURE_FILTER_NEAREST`, tạo layer theo `displayOrder` chỉ khi item thuộc đúng cá thể. Không nội suy frame, không scale theo giống lần thứ hai. Gỡ món: xóa đúng layer; không thay PNG nền. HTML “Soi đồ” mở lớn ngay tại chỗ. Nút mua không tự đeo.

## Tái thử

```sh
python art/source/equipment-v2/export.py
python art/source/equipment-v2/qa.py /tmp/gear-atlas
CHROME_BIN=/path/to/chrome python prototypes/p0a5-04/qa/worn-gear.py /tmp/gear-ui
CHROME_BIN=/path/to/chrome python prototypes/p0a5-04/qa/dog-detail.py /tmp/gear-regression
node --test prototypes/p0a5-04/tests/*.cjs
```

`evidence/`: 246 điều kiểm trên 60 layer; **103 bước kiểm UI** (mua chưa đeo → đeo → mở lớn → reload đúng kit → tháo và trả pixel về ban đầu, touch emulation/desktop, 6 cún); 91 bước chạy đầu vào tương đương trên baseline `f1cd96a` không có zoom/ô đồ; 71 regression UI. Soi hình từ giao diện thật, không ảnh dựng thay screenshot. Ảnh 44px là minh chứng lắp đúng khung, không phải chứng nhận đọc được mọi họa tiết ở 44px. Chưa thử điện thoại vật lý hay hiệu năng GPU. File kiểm & screenshot chỉ giữ ngoài gói web công cộng.
