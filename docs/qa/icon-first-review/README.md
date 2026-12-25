# OverDogs · OC review icon-first

## Pin và phạm vi

- Baseline xuất web: 8b2a6640f5ae071f48ebca55fce0cf6b5ce98c67.
- Candidate runtime/test kiểm đầy đủ: 97177a93517e09dc9df361ee208fc1f527be0814; Git tree cd8a50f996c2478211b3f5e8d06a5b14f88a8ed8.
- Các thay đổi trong commit tài liệu sau candidate không đổi game/test.
- Godot 4.8 stable, Linux headless, UI kiểm ở 320×568, 360×640 và 412×915. Bài pointer độc lập dùng kích thước cửa sổ 320×568 (logic 360×640), bản lưu riêng. Trận được tua bước mô phỏng, không thay đổi HP/damage/timing/rules.
- Live web tại URL playtest trả HTTP 200 nhưng browser cloud không cung cấp WebGL2; **không xác nhận gameplay web, thiết bị Android/Windows thật, FPS, framebuffer, chất lượng chuyển động/VFX/âm thanh hoặc xuất CSV trong Chrome**. Đây là kiểm runtime native và ngữ nghĩa/bố cục, không phải review hình ảnh.

## Gameplay trước khi sửa

Đã vượt chương 1 từ nhận Vàng, cho ăn đến trùm 10 Đa cổ thụ: 20 trận, 10 thắng/10 thua. Các thay đổi đội hình từ gợi ý sau thua thật sự đổi kết quả màn 6, 8, 9 và 10; không cần tăng cấp thêm sau lần điều chỉnh màn 6 để thắng boss. Rương, cơm, đồ, nâng cấp, đổi đội và save/reload hoạt động. Mở màn 11, màn 12 vẫn khóa, tuyển Bánh Bao là cún thứ 6; giữ đúng 5 slot.

Chơi tiếp màn 11 Đầu mương: 7 trận (6 thua, 1 thắng). Đội đầu có Bắp đứng trước, quái Cóc bùn gây sát thương nhiều. Sau hai vòng nâng cấp và bốn lần thua, làm theo mẹo bản đồ Cóc trâu máu, cún Cắn đánh cóc đau hơn: thay Bắp bằng Lạp Xưởng, đưa hai tank lên trước, dùng Xương hầm. Vẫn thua 45,6 giây x2, rồi bấm chính Đổi giúp với gợi ý Milo sang phải một ô: thắng 53,4 giây, Mực còn 57 HP. Tổng baseline 27 trận, 11 thắng/16 thua, 33 sự kiện trợ chiến và 259 sự kiện kỹ năng.

Không suy ra độ khó chuẩn người thật từ một đội hình test. Điểm mạnh là phản hồi sau thua có ích và thế trận quan trọng; không nên nerf bừa.

## Đã tích hợp

| Lane | Thay đổi |
|---|---|
| Shared UI/battle/result | SVG Back thật, mũi tên Lùi ở footer/header, icon đội/reset/pause/play, icon đổi đội hình/về kết quả. Còn nhãn Bắt đầu, Đánh lại, tốc độ số và xác nhận rời trận. Touch ≥52 logic, tooltip/accessibility_name được dịch. Giữ nguyên nguyên nhân thua cạnh lời khuyên. |
| Yard/nav/settings/photo/rewards | 4 icon điều hướng Đàn chó/Đồ/Đội/Bản đồ; tên truy cập ở cún, Settings, bát cơm/rương/ảnh; bớt caption tĩnh chỉ giữ trạng thái động; icon đổi dáng/ảnh/home/skip/loa/log/download. Current Settings cập nhật tooltip Back khi đổi VI/EN trực tiếp. Không đổi ngôn ngữ hoặc xác nhận xóa save thành icon mơ hồ. |
| Dogs/gear/team | 4 category slot icon riêng, hiển thị vật phẩm thật khi đang mặc; icon Mặc/Cởi, nâng cấp với số/tiền tệ, giữ tên cún và tác dụng chiêu; badge chọn và badge cún mượn riêng (không tính cún mượn thành sở hữu). |
| Telemetry | Snapshot moves theo attempt, không đếm reset không thay đổi. Start/loss/win nhất quán; retry không đổi thế trận =0. |
| Late modes | Tower số tầng + khóa/đã xong thay vì lặp chữ Tầng; Weekly badge sở hữu/mượn với tên cún; Shop icon tài nguyên nhưng giữ giá và xác nhận; Daily trạng thái đã nhận dùng check icon, nút còn khả dụng giữ nhãn. |

Không đổi gameplay data/công thức combat, điều kiện mở khóa, luật save hoặc giá kinh tế. Không xóa thông tin chiến thuật cần đọc.

## Kết quả kiểm thử chính xác candidate

- [Danh sách full suite](full-suite.txt): **86/86 test files PASS**. Mỗi test chạy trong profile độc lập, mã thoát 0, có PASS, không SCRIPT ERROR/Parse Error. Không gặp lỗi Resource file not found trong suite.
- Icon nav VI/EN: 216/216 (bao gồm đổi locale trực tiếp khi chưa rời Settings), gear 284/284, late icon 72/72, attempt log 39/39, Daily/photo locale 38/38, result layout 304, journey 5047, review fixes 145, battle rules 1117, locale yard 464. Các con số tính trên test file tương ứng, không phải lượt người chơi.
- Ở candidate, một bản copy save OC đã chơi tới màn 11 dùng pointer thật: Back ở Settings, chuyển EN→VI, battle Back về Map, vào trận lại; đổi Milo sang ô thua; replay thất bại; dùng icon đổi đội hình quay setup; thất bại lần 3 vẫn có nguyên nhân và gợi ý; 4 CTA nằm trọn trong viewport, ≥52 logic; dùng Đổi giúp thắng, Back mở phần thưởng. Không còn lỗi back.svg. [Trích bằng chứng pointer/CSV](pointer-results.txt).
- Read-only independent review PASS chính xác 97177a9, kiểm cả lý do/gợi ý và callback ở bài pointer. Vấn đề bố cục tab bản đồ có sẵn ở baseline (hàng tab tại 320×568 có tab x298 + rộng 79 > viewport logic 360) là lead không chặn candidate icon: hàng này cuộn ngang, cần review trực quan thực tế và hint cuộn nếu người mới không thấy tab.
- Không tuyên bố đã đạt kiểm trên máy thật hoặc xuất bản web chỉ từ các test trên.

## Còn lại (đừng nhận nhầm đã fix)

1. Tutorial theo hành động: chỉ dẫn tank/Cắn vai trò bằng hình + highlight ô thật, giữ bỏ qua, lý do thua và gợi ý có nghĩa. Không xây thêm màn cho tutorial trước khi chơi tay.
2. Làm gọn thông tin dài trong thẻ skill/report với icon + số. Nguồn cũ hiển thị tổng gauge cut thành 'lùi quái 163%' và preview boss 10 tách 10 + 15 mảnh Vàng: đổi đơn vị/gộp phần thưởng để dễ hiểu, không đổi số thực.
3. WebGL2: màn thông báo khởi động thân thiện, chẩn đoán có thể sao chép; cần một Chrome/Safari hỗ trợ WebGL2 thực sự chuyển từ onboarding tới combat và tải CSV, dùng save riêng. Visual art/animation/VFX/FPS, Android, Windows khác máy, âm thanh, retention và quyền dùng asset vẫn là gate riêng.
4. Chưa có đợt test người thật, chưa nghiệm thu toàn bộ 60+ màn hoặc late modes; late mode icon tests là fixture/logic, không phải OC chơi tới màn 30.

**Next:** review PR và ảnh/video gameplay thật ở trình duyệt hoặc máy hỗ trợ WebGL2 trước khi công bố build; không gộp thêm mechanics chỉ để tạo cảm giác tiến độ.
