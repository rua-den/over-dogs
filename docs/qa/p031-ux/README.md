# OverDogs — Wave 2: Xếp đội & Kho đồ
**Bản kiểm:** `29.12.2026-patch002` · [source cố định `383e00b`](https://github.com/rua-den/over-dogs/commit/383e00bdb5ed643e8d2c4d3cffbbbee0dcf56b8c) · game tree `5572e590578a9ec98432fab83ef1d1fee3ac9975`.

Baseline `c55df899737c2651e452212ec2486346bc5e718c` (Wave 1 trên main tại lúc tạo nhánh). [Kế hoạch và các tham khảo UI bên ngoài](../../design/MOBILE_HIERARCHY_WAVE2_TEAM_INVENTORY.md). Nhánh thử nghiệm `work/ux-team-inventory-p031`; **snapshot này chưa deploy public**. Không thay cơ chế chiến đấu, đồ, tiền, schema save, asset hay công thức phối hợp.

## A/B trực tiếp — Godot 4.8, cùng cửa sổ 320×568, VI

| Xếp đội – trước | Xếp đội – sau |
|:---:|:---:|
| ![Team trước](before-team-vi320.png) | ![Team sau](after-team-vi320.png) |

| Kho đồ – trước | Kho đồ – sau |
|:---:|:---:|
| ![Bag trước](before-bag-vi320.png) | ![Bag sau](after-bag-vi320.png) |

Cả hai là framebuffer thật xuất từ Godot X11, cùng bản lưu M90 kiểm thử; ảnh nguyên byte, không vẽ lại, không phóng giả. 
- Bàn xếp đội thật 5×3 giữ nguyên 15 ô. Tóm tắt đội, chỉ số phối hợp và nút Chi tiết ở cùng cụm trên danh sách. Ở 320px thấy đủ 3 hàng cún thay vì 2; vàng = đang chọn, dấu check xanh = đã có trong đội. Chi tiết đầy đủ skill/chỉ số chỉ mở khi bấm, không làm lưu đội.
- Kho 5×20 và thứ tự, số lượng, đồ đang mặc giữ nguyên. Đổi loại trang bị không tự mở hộp nâng cấp. Bấm nút mũi tên mới mở đúng rãnh và mức phí; một nút Mặc nhanh. Xem đồ trên cún khác vẫn chỉ chuyển sang xem cún đó, không tự lấy đồ.

## Đo màn thật (px vật lý, VI/EN cùng kết quả trên mobile)

| Cỡ màn | Xếp đội: y đầu danh sách (trước → sau) | Số hàng cún đầy đủ | Kho: y đầu grid (trước → sau) | Số hàng đồ đầy đủ |
|---|---:|---:|---:|---:|
| 320×568 | 322.2 → 279.6 | 2 → 3 | 260.9 → 227.2 | 5 → 5 |
| 412×915 | 415.7 → 360.7 | 4 → 4 | 336.7 → 293.2 | 8 → 8 |
| 1280×720 (portrait nội dung, desktop) | 408.4 → 354.4 | 2 → 3 | 330.8 → 288.0 | 5 → 5 |

320px: bàn vẫn y≈63, 306×144; nút Chi tiết 78.2×44.4px vật lý, có 3 hàng roster tới y≈505 trước thanh dưới y≈508. Thẻ 82px logical giữ đủ tên hợp lệ hai dòng. Grid đồ giữ 100 ô/page, 46px cao mỗi ô vật lý.

## Các thao tác quan trọng

| Chọn và xem skill (VI320) | Xem chi tiết (VI320) |
|:---:|:---:|
| ![Chọn cún](after-team-selected-vi320.png) | ![Chi tiết cún](after-team-details-vi320.png) |

| Chọn loại Áo chưa mở nâng cấp | Bấm mở đúng rãnh Áo |
|:---:|:---:|
| ![Chọn loại](after-bag-vest-selected-vi320.png) | ![Nâng cấp](after-bag-upgrade-open-vi320.png) |

| Đồ trên cún khác – chỉ xem cún đó | Đồ trong kho – so sánh trước khi mặc |
|:---:|:---:|
| ![Đồ đang mặc](after-bag-other-item-vi320.png) | ![Đồ trong kho](after-bag-spare-item-vi320.png) |

| 4 cún mượn (fixture mới, EN412) | Ô chặn thật M87 (EN412) |
|:---:|:---:|
| ![Cún mượn](after-team-fresh-loans-en412.png) | ![Ô bị chặn](after-team-authored-blocked-en412.png) |

## Bằng chứng và phán quyết

- **Native X11 A/B:** [Actions run 52450556665](https://github.com/rua-den/over-dogs/actions/runs/52450556665) SUCCESS. 10 ma trận 2 bản × 5 viewport/ngôn ngữ, 3,276 checks, 150 PNG thật. ZIP artifact `18114962302`, 23,992,273 B, SHA256 `0af278d30f1187442fa5a32b732422cba2ae723bd8a2778e2f66961fb991355d`; 150 receipt hash/dimensions trong [receipt.json](receipt.json). 12 PNG được lưu nguyên byte trong repo.
- **QA độc lập final:** 141/141 native, một lượt chạy exit 0 (không retake); 448 kiểm tra bổ sung actual input gồm tap/drag/key, thao tác đồ và lưu/từ chối, 130 trace cũ (C91/T30/W3/E6) byte-identical. Hai route official Godot Web release VI320 touch và debug EN412 mouse đều PASS, 18 PNG mỗi route, bốn GET200 đầy đủ PCK uncached được đối chiếu SHA server/CDP. Các commit và receipt riêng được liên kết bên dưới.
- **PCK private:** 23,350,208 B, SHA256 `c7c5318f2931cf50bb52ba4cdd8b911c49c58a478ae7b3fba8bd3c991253b8f5`; +4,192 B so Wave 1; còn 649,792 B dưới ngưỡng 24 MB, 399,792 B dư trên reserve 250k. 802 tài nguyên, không thêm/bớt tài nguyên; 299 CTEX và UID giữ nguyên.
- **Design:** GO trên ảnh actual final. **Advisor:** source GO, chờ QA chính xác; QA final đã PASS. OC giữ quyền merge, release public là gate riêng.
- Các lỗi tiền thân giữ trong receipt: 76px tile từng làm test tên 65 lỗi; sửa lên 82px, chính test cũ 859/859. Một rapid-witness tiền thân quá 150ms; final độc lập intro/full suite PASS. Web strict VI320 baseline và candidate lần đầu ERR_ABORTED, retry đúng transport và đủ PCK đều PASS; không tính lần hỏng.
- Native runner báo driver VSync không hỗ trợ đổi chế độ; warning ObjectDB/resource tại lúc thoát probe ở 5/5 baseline và 3/5 candidate. Không có lỗi script/route trong 10 receipt; **không tuyên bố** đạt hiệu năng hoặc chứng nhận teardown/audio.

**NOT_RUN:** điện thoại Android vật lý, Windows máy owner, controller, benchmark hiệu năng/human usability/retention. 

**Receipt QA riêng, ảnh Web A/B và parity:** [`ad7e52b`](https://github.com/rua-den/over-dogs/tree/ad7e52b45b69e3b29df377401019c78c4a68fdd4/docs/qa/p031-independent) (cùng source/game tree; nhánh evidence-only). Final log SHA256 `177791fdff8de6eda80e394e850cf29fb67c3ca0d7243b5ab0bcc18e5a631bfd`.
