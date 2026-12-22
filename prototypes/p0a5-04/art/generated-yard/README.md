# Cảnh chiến đấu · Xóm nhỏ v001

Bốn sân phụ cho **bốn chặng đã tồn tại**. Không đổi sân nhà Goal v1, ô đứng, lưới chiến đấu, tốc độ, luật giữ cọc, Na hay Milo. Cỡ giao diện dọc 9:16; nền vuông dùng hợp đồng 640×640 của sân cũ, chỉ lót phần chiến trường, **không** trải ra toàn giao diện.

| Chặng | Nét nhìn ra ở cỡ điện thoại | Hình hiển thị |
| --- | --- | --- |
| Ngõ tre | Giàn tre vòm thấp bên trái, khe rào nhìn ra ruộng; sân đất vàng | `ngo-tre.webp` |
| Giữ sân phơi / hướng dẫn | Gạch nung đỏ, lá chuối và giậu tre bản gốc đã dùng | `../../battle/assets/od-san-phoi_v001-play.webp` (giữ nguyên) |
| Bờ mương | Rạch nhỏ, bốn phiến đá bằng, bờ cỏ rêu | `bo-muong.webp` |
| Bến nước | Bậc gỗ, bến có mũi xuồng neo bên phải | `ben-nuoc.webp` |
| Thủ lĩnh đầu làng | Hai trụ tường vôi đội ngói, cây đa và nền đất đỏ | `dau-lang.webp` |

**Lớp 0:** nền tĩnh kèm cảnh quan ở biên; không có chó, người, chữ, cọc chiếm đất, lưới, HUD hay vật nhặt. Không đánh vật thể trang trí thành collider. **Lớp 1 trở lên:** lưới 5×6, nhân vật, cọc tương tác, HP và ATB vẫn do game dựng. Góc máy và điểm neo không đổi. Đây là bốn plate Xóm nhỏ, không phải tileset phân lớp và không phải chứng nhận mỹ thuật cuối cùng.

**Xuất lại:** bốn bản nguồn đủ khung 1254×1254 lưu JPEG chất lượng 78 (không sửa nét, không phải byte PNG từ dịch vụ) tại `sources/`; `sh export.sh` xuất runtime WebP; dùng cùng ImageMagick/libwebp để so byte. `manifest.json` ghi nguồn tham chiếu duy nhất và prompt đầy đủ (prefix + newline + suffix). Không cần ImageGen hay script khi mở game, không cần ảnh riêng của chủ dự án.

**Kiểm theo skill:** đọc `od-environment-design`, `od-art-direction`, `od-asset-qa`. Bảo toàn khu đánh, đọc hình ở cỡ gốc/điện thoại và tách bằng chứng xem hình khỏi kiểm luồng game, test Godot hay thử máy Android thật. Xem `qa/` cho kết quả cụ thể.
