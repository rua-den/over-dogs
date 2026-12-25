# Z-S · Từ Trạm chắn đến Không gian sâu

**Phạm vi:** 76 Vườn bào tử trước, 77 Cổng bụi sao và 78 Tổ mẹ chỉ khi có dữ liệu trận thật/QC. Kết thúc đúng màn78, không mở màn79 giả hoặc chế độ Vô tận chưa được chốt. Giữ dữ liệu 1–75, cấp60/sao5/rãnh20/3 bậc đồ, không item/dog/tier mới, thu nhập ngày basis≤60 và trần 10 replay. Không có mốc chia hết10 trong 76–78 nên không cấp mảnh. Mọi trận thua giữ nguyên số màn và không nhận thưởng.

| Màn | Lần đầu cơm/đá | Replay còn lượt |
|---|---:|---:|
| 76 | 1620/10 | 486/3 |
| 77 | 1640/10 | 492/3 |
| 78 | 1660/10 | 498/3 |

## Mốc nguồn và điều kiện kết thúc

[Nguồn kiếm thật](../../zo/earned/README.md) SHA256 `8461fcea56471bc5281a2cc1cd583c045d5b85d25de874efa6c7c48918125b88` là bản lưu v5 thắng75 qua chuỗi native Vàng mới→75; năm cún Vàng/Mực/Milo/Bắp/Lạp Xưởng cấp22, không mua/nâng sau60. Focus Mực, mảnh Mực28/Vàng33 từ mốc70. [Log load exact75](load75.log) main `bdbc95b20b0ad25f99ecb850dbddb93d26a34e65`, local exact `4ee2d00f1b4c227bc55f75d6fb0442b8809a5a69`, tree `3cf24a8fe5f76908415999566a4ed7eed80a0055`: đọc player dict đúng, max_open75, yêu cầu map76 clamp75 và không data giả. Không đưa file save vào Git.

## Vườn bào tử 76 — kiểm exact và lựa chọn tune riêng

[Log exact 14 trận](stage76.log) chạy frozen `b687668bc9d0c5266779986ba2603bae5b4aacae` (game tree `fac16fbfeacde75e6fa9303c56fafd6be82abfbc`). 13 thế trước, thêm replay bản sao thắng đầu. Cùng nguồn75, cùng đội không đổi power; chỉ tinh chỉnh tune riêng 76 sau kiểm:

- Draft600 [log](comparison76-600.log): **0/13**, toàn bộ thua.
- Draft565 [log](comparison76-565.log): **2/13**, chỉ hai thế còn1/2 cún sống, quá hẹp cho màn dạy.
- Chốt535: **12/13** thế thắng104–174 tick với1–4 cún sống, một thế thua179 tick. Không giảm nữa; không chỉnh 1–75 hay thêm tài nguyên.

| Thế đội gốc Vàng/Mực/Milo/Bắp/Lạp | 600 | 565 | **535** | Cún sống ở535 | Hatch ở535 |
|---|---:|---:|---:|---:|---:|
| 22,16,18,25,29 | thua120 | thua120 | thắng114 | 3 | 0 |
| 20,16,18,26,28 | thua105 | thua131 | thắng114 | 3 | 0 |
| 16,18,15,25,29 | thua120 | thắng168 | thắng152 | 1 | 1 |
| 17,16,18,22,27 | thua120 | thua131 | thắng104 | 4 | 0 |
| 15,19,17,25,29 | thua130 | thua147 | thắng128 | 2 | 0 |
| 18,16,20,28,26 | thua100 | thắng174 | thua179 | 0 | 1 |
| 22,20,24,27,17 | thua120 | thua131 | thắng168 | 3 | 1 |
| 15,17,19,25,29 | thua130 | thua149 | thắng122 | 3 | 1 |
| 24,20,22,25,29 | thua119 | thua131 | thắng133 | 1 | 0 |
| 25,26,27,28,29 | thua131 | thua119 | thắng174 | 1 | 1 |
| 15,17,19,26,28 | thua120 | thua151 | thắng124 | 3 | 1 |
| 15,17,19,20,24 | thua141 | thua119 | thắng124 | 2 | 1 |
| 19,17,15,29,25 | thua129 | thua141 | thắng128 | 3 | 1 |

Mỗi thắng76 +1620/+10, thua +0/+0 giữ75, replay +486/+3 không shard. v5 đọc lại đúng, không hidden items/cún/đá/level. So kết quả UI và mô hình khớp. Log A/B bỏ config split chuyển caster về hành vi thường (tác dụng ròng cả hatch và lịch lượt, không chỉ hatch).

**Oracle độc lập:** cảnh báo duy nhất theo lượt caster 2, thả đúng lượt riêng kế tiếp; từ trạng thái ô trước release đối chiếu toàn bộ danh sách candidate11/13 theo thứ tự, chỉ ô hiện trống, spawn đúng template đối thủ, tối đa1; nếu cả hai ô bị chiếm vẫn tiêu lần hatch và không bổ sung lượt khác. Một số thế thắng hatch bị chặn, nhiều thế thắng hatch thực; thế thua hatch thực không nhận thưởng. Chỉ tuyên bố cơ chế có tác dụng, không giả người chơi đã biết cách xếp. Các bảng 600/565 là so thử cục bộ, không commit gameplay được chấp thuận.

## Tái hiện

Godot 4.8 stable Linux, XDG riêng mới, source75 sinh thật theo [QA Z-O](../../zo/earned/README.md). BASE75 đúng SHA trên, CAND checkout authored stages, QA checkout tài liệu này.

~~~sh
export XDG_DATA_HOME="$ISOLATED/data" XDG_CONFIG_HOME="$ISOLATED/config" XDG_CACHE_HOME="$ISOLATED/cache"
godot --headless --path "$BASE75/game" --import
godot --headless --path "$BASE75/game" --script "$QA/docs/qa/post60/zs/earned/load75.gd"
godot --headless --path "$CAND/game" --import
godot --headless --path "$CAND/game" --script "$QA/docs/qa/post60/earned/probe.gd" -- --from75 --end=76 --all-zs-layouts --check-replay76
~~~

Mọi thử nghiệm dùng app thật: map→xếp đội→đánh→result→load lại save; mỗi thế bắt đầu từ cùng byte source, thắng đầu tiên hợp lệ cung cấp nguồn cho màn kế. Không dồn thưởng từ các bản sao replay/nhánh thua. Nhịp 1–60 vẫn chưa đạt khoảng25 ngày tại 20 trận/ngày ([log](../../earned/pacing-main-60.log), trung vị ngày5). Không dùng test kỹ thuật thay người chơi thật, FPS thiết bị, quyền phân phối hoặc Human Gate A.
