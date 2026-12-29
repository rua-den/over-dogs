# OverDogs — Wave 3: Hồ sơ cún & Cài đặt

**Bản kiểm:** `29.12.2026-patch003` · [source cố định `29a870b`](https://github.com/rua-den/over-dogs/commit/29a870baf06e59c5febeaaff10807daf37cf596b) · game tree `de2df3fdb6d036ad5a7c208c3efa59a0cba5702e`.

Baseline `ccf0b61929cec0d35e20c5fb963d5910bf385a72` (Wave 2 trên main lúc tạo nhánh). [Kế hoạch và tham khảo UI (Figma HTML, UI game mobile bên ngoài)](../../design/MOBILE_HIERARCHY_WAVE3_PROFILE_SETTINGS.md). Nhánh `work/ux-profile-settings-p032`; **snapshot kiểm thử, chưa deploy public**. Không đổi hệ thống chiến đấu, giá, vật phẩm, asset, unlock, save schema, HUD dùng chung hay thêm tính năng giả.

## A/B trực tiếp — Godot 4.8, cùng cửa sổ 320×568 VI, fixture M90

| Hồ sơ cún – trước | Hồ sơ cún – sau |
|:---:|:---:|
| ![Profile trước](before-profile-vi320.png) | ![Profile sau](after-profile-vi320.png) |

| Cài đặt – trước | Cài đặt – sau |
|:---:|:---:|
| ![Settings trước](before-settings-vi320.png) | ![Settings sau](after-settings-vi320.png) |

Ảnh framebuffer Godot X11 **thật**, byte gốc, không mockup hoặc upscale. Cả hai bản dùng cùng fixture. Thay đổi:
- Nhân vật thật mặc đồ vẫn ở giữa; 4 ô đồ đang mặc/trống kèm tên, bố cục hai bên theo D2 Figma, cố định ngay từ đầu. Không thêm chức năng mặc đồ tại đây; thao tác đồ vẫn chỉ trong Kho.
- Mức, sao, HP/lực/tốc, tăng dự kiến, mô tả và hiệu ứng skill giữ nguyên. Hộp gợi ý nâng cấp luôn là card cuộn đầu tiên nếu có context; giá/Retry/Cancel/refusal giữ nguyên.
- Skill chi tiết giữ mức 1/10/25/40 và art/diễn giải/số liệu thật. Arrow, Tab, Shift+Tab, Enter, Esc không thoát focus vào nút nâng cấp phía sau.
- Cài đặt bỏ cún trang trí chiếm chiều dọc; ngôn ngữ, âm thanh, tốc độ mặc định trận, Sổ tay lên trước. Dấu check cùng màu thể hiện mục đã chọn. Debug/nhật ký ở dưới; phân biệt Xóa nhật ký, Người chơi mới và Xóa bản lưu. Cả hai hành động dữ liệu vẫn hai bước xác nhận; không thay quyền log hay privacy.

## Đo vị trí thực (px vật lý)

| Cỡ màn | Y đầu skill Mực (trước → sau) | Y nút ngôn ngữ | Y âm thanh | Y tốc độ |
|---|---:|---:|---:|---:|
| VI/EN 320×568 | 300.9 → 295.5 | 177.5 → 76.3 | 248.5 → 145.6 | 344.4 → 237.8 |
| VI/EN 412×915 | 420.3 → 413.4 | 281.7 → 98.5 | 373.3 → 187.8 | 497.0 → 306.9 |
| VI 1280×720 (portrait nội dung) | 381.4 → 374.6 | 225.0 → 96.8 | 315.0 → 184.5 | 436.5 → 301.5 |

Tại 320px, group hero/đồ bắt đầu y44.4, kết thúc y143.8; giữ nguyên kích thước hero. Skill-card kết thúc y436.7, Sổ tay y298.2, điều khiển thường ≥44px vật lý, Back/version cố định. Tất cả bốn ô đồ có từ màn đầu; không cần kéo xuống dưới skill để xem. Tên dài dùng hai dòng và semantic đầy đủ, không làm nhỏ skill/hint.

## Hình trực tiếp các trường hợp

| Vàng có trang bị (VI320) | Bánh Bao ô đồ trống (VI320) |
|:---:|:---:|
| ![Vàng](after-profile-vang-vi320.png) | ![Ô trống](after-profile-empty-vi320.png) |

| Tên dài fixture riêng (EN412) | Gợi ý nâng cấp đứng đầu (VI320) |
|:---:|:---:|
| ![Tên dài](after-profile-long-name-en412.png) | ![Gợi ý](after-profile-hint-vi320.png) |

| Skill mốc đã đạt (VI320) | Preview mốc tương lai (VI320, không chi tiêu) |
|:---:|:---:|
| ![Skill hiện tại](after-skill-current-vi320.png) | ![Skill tương lai](after-skill-future-vi320.png) |

| Cài đặt có debug/log (EN412) | Các mục dưới sau cuộn (EN412) |
|:---:|:---:|
| ![Debug top](after-settings-debug-entry-en412.png) | ![Debug bottom](after-settings-debug-bottom-en412.png) |

| Xóa bản lưu – xác nhận 2 | Người chơi mới – xác nhận 2 |
|:---:|:---:|
| ![Delete second confirm](after-erase-confirm2-en412.png) | ![New player second confirm](after-new-player-confirm2-en412.png) |

## Bằng chứng và phán quyết

- **Native X11 A/B:** [Actions run 52454198963](https://github.com/rua-den/over-dogs/actions/runs/52454198963) SUCCESS. 10 ma trận 2 bản × 5 viewport/ngôn ngữ, 5,502 checks, 180 PNG thật. ZIP artifact `18117516045`, 25,435,879 B, SHA256 `c1f1a8af0ce316558dcda2597bdb2f90ca9e0ebb854895222e7ad9279cdc0d34`; 180 receipt hash/dimensions trong [receipt.json](receipt.json), 14 PNG gốc giữ trong repo.
- **Dev focused:** 14/14 scripts, 14,875 checks; profile tên/từng item 918, skill tất cả chó/mốc/phím 2,886, hint/retry 118, hành trình UI 7,221. 
- **QA độc lập:** 141/141 native một lượt chạy exit0, không retake; 1,285 kiểm tra actual input bổ sung, 130 trace cũ byte-identical. Hai bản official Godot Web release VI320 touch/debug EN412 mouse PASS strict full-body PCK, 17 PNG/route; thử skill thật, language/audio/speed và cold reload, CSV privacy, Clear log/no-log EN. Native debug gate và hai confirm cancel; xóa thật chỉ ở bản save fixture độc lập.
- **PCK private:** 23,352,976 B, SHA256 `fa29405ad76af9765ad91d5def50803cb827bf342f13140b4f1ee6d2a3741f58`; +2,768 B so Wave 2, còn 647,024 B dưới ngưỡng24MB, 397,024 B trên reserve250k. 299 CTEX và UID index giữ nguyên.
- **Design:** GO actual 180 frame final. **Advisor:** source GO; chờ QA final exact để OC quyết định merge. Public deployment là gate riêng. Không tuyên bố 10/10 hay đã chứng nhận hành vi người dùng thật.
- Native hosted VSync không đổi được trên driver này; warning ObjectDB/resource khi thoát probe ở 3/5 baseline và 5/5 candidate. Không có lỗi script/route trong 10 receipt; không phải kiểm định performance/audio/teardown.
- Web VI320 lần đầu transport ERR_ABORTED nên HOLD; chạy lại đúng mạng và full-body PCK đã PASS, giữ receipt lần hỏng, không tính là PASS. Native final không retake.

**NOT_RUN:** Android vật lý, Windows máy owner, controller, benchmark hiệu năng, nghiên cứu người dùng/human retention.

**Receipt QA riêng và ảnh Web/PCK/parity:** [`6d7493b`](https://github.com/rua-den/over-dogs/tree/6d7493b4a2e6aae10fb6b5b3172fc0684174da97/docs/qa/p032-independent).

Final native log SHA256 `ca386acc087ee1a7094cb84ead731007098f159dfb753d1210bf7cb3f4418253`.