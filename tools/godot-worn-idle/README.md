# Godot 4.8 • Thử trang bị Idle của Vàng

Bản xem thử độc lập, dùng đúng sprite **Vàng con** (`vang-battle`) và 10 lớp trang bị đã kiểm trên HTML. Không sửa tài nguyên gốc, web prototype, bàn đấu, save hay kinh tế. Không phải bản game Godot.

## Mở để thử

Cần Python 3 + Pillow và Godot 4.8. Từ gốc repo:

```sh
python tools/godot-worn-idle/import_worn.py /tmp/overdogs-vang --godot /path/to/godot
```

Trên PowerShell, dùng `"$env:TEMP/overdogs-vang"` thay đường dẫn `/tmp/overdogs-vang`, và tên bản Godot trên PATH ở sau `--godot`. Đích phải mới/trống và nằm ngoài repo. Sau khi kiểm thử tự động xong, mở **project.godot trong thư mục vừa dựng** rồi F5. Đổi 4 hướng, chạy/dừng Idle, bước từng khung không bỏ qua pose, đeo/tháo từng món ngay trên Vàng.

## Dùng lại

- Đầu vào: `battle/idle-catalog.json`, sprite gốc và [manifest trang bị](../../prototypes/p0a5-04/art/gear-vang-idle-v1/manifest.json). Tool sao chép **nguyên byte** PNG gốc. Các lớp tách riêng, không bake trang bị vào chó; thư mục `verification/` chỉ là oracle/bằng chứng.
- 128×128, anchor chân (64,119), thứ tự hướng **xuống, trái, phải, lên**. Hai pose thật mỗi hướng. Dùng đúng nhịp nguồn (nhìn sau **640/420 ms**, các hướng còn lại **1180/150 ms**). Áo → giày → băng → vòng cổ; mỗi slot chỉ lấy một món, theo ưu tiên trong manifest nhập.
- `wardrobe.gd` là Node2D dùng được ngoài preview. Nó đọc `native-wardrobe.json`, `frames/*.tres` và `atlases/*.png` trong project. `AnimatedSprite2D` gốc là đồng hồ duy nhất; mỗi lớp `Sprite2D` lấy đúng `animation/frame` của gốc. Dùng `set_context(canonical_id, "idle", false)` sau khi node ready, `set_facing(...)`, `equip(owned_item_ids)` và `set_playing(...)`. Caller phải xác thực quyền sở hữu, canonical hóa alias và quản lý game state.
- Giữ texture **lossless, nearest, không mipmap, không premultiply, không Godot `fix_alpha_border`**. Mặc định chữa viền alpha đã đổi màu rìa bán trong suốt của lớp giày/cổ trong phép so sánh. Khi chuyển sang project khác phải giữ cài đặt nhập này; tham chiếu project mẫu và kiểm lại.
- Không trang bị cho chó khác, kẻ địch, Vàng trưởng thành hoặc Run. Để hỗ trợ Milo/Run phải có sheet riêng khớp chính xác nguồn, kiểm lại từng pose, pivot và occlusion; không gán lại Vàng. Thiếu bank thì bỏ lớp tương ứng, không lấy lớp của loài khác. Tháo đồ bằng `equip([])`. Rollback: bỏ node/banks nhập hoặc giữ bản web hiện hành. Không có migration.

## Bằng chứng

Godot 4.8 Linux headless trên bộ Vàng từ `ca882c3456eda432eb20f63b36bd0d27b5cc2f47`: 11 SpriteFrames banks, 88 vùng native, 112 tổ hợp RGBA đối chiếu Pillow (sai lệch tối đa **0** trên mỗi kênh), 4/4 hướng chạy qua đúng khung, 6 tình huống sai identity/action/faction bị từ chối, 1 fallback mất lớp, 4 kiểm tra tín hiệu điều khiển scene. Sau kiểm thử, scene mở lại trong tiến trình Godot riêng. Chạy `python tools/godot-worn-idle/test_contract.py` để kiểm hợp đồng đầu vào (không sửa repo). Xem [verdict](evidence/verdict-linux.json) và [8 pose đã ghép](evidence/vang-native-poses.webp). Ảnh là kết quả so sánh RGBA từ tài nguyên Godot, **không phải** ảnh chụp cửa sổ GPU. Chưa thử nét mỹ thuật trực tiếp trong cửa sổ, thiết bị thật, hoặc hiệu năng.
