# Wave 2 • Bảng nghiệm thu từ HTML đến Godot

Tài liệu dành cho OC, artist và QA; áp dụng trên nền web `f1cd96a`. Đây là **kế hoạch kiểm thử**, không phải danh sách tính năng đã qua. Không thay các quyết định trong [PLAN](PLAN.md), [hành trình người chơi](PLAYER_JOURNEY.md) hay [Art Bible](ART_BIBLE.md). Giữ nguyên ID phase của roadmap; các mã W2 bên dưới là gói việc prototype, không biến P0A.5 thành P4 Godot.

## Đâu là yêu cầu, đâu là đề xuất?

- **Chủ dự án đã yêu cầu:** kế thừa hoạt ảnh 2D từ prototype-supper; cún đánh sinh vật, không đánh cún; full auto; mở hồ sơ vẫn thấy cún và món đang mặc; có map mới, tài nguyên nguồn tái sử dụng được, âm nhạc/âm thanh/hiệu ứng; giữ cùng link công khai. Không thay bằng Three.js, không vẽ vòng dưới chân để giả idle.
- **Mặc định nhóm có thể thử:** nhánh sau năm màn gốc tại xóm, Sân lò gốm/Cua Gốm; cho phép quay lại bản đồ; nếu tài nguyên không tải được vẫn cho chơi. Bản đồ/vật phẩm mới có ID ổn định, không đè ID cũ. Chỉ cân bằng sau khi có mẫu chơi.
- **Chưa phải quyết định của chủ:** lưới xuất bản 5×6 hay 6×7 ([bài so sánh](P0B_GRID_COMPARE.md)); mỹ thuật cuối, đánh giá thao tác một tay, chính sách offline và mất đất (câu 50–51), dịch vụ online, quảng cáo. Giữ dưới đề xuất, không khóa đường phát hành prototype hoặc tự tính là đã nghiệm thu.

## Gói việc song song; đường găng nằm ở cột cuối

| ID / người giữ | Việc người chơi thấy | Phụ thuộc và bằng chứng để chuyển bước |
|---|---|---|
| W2-ID / OC | Chọn đúng cún ở sân, hồ sơ và trận | Khóa bảng ID từ [roster](../prototypes/p0a5-04/art/roster-v003/canonical-manifest.json); tách puppy Vàng khỏi chó cỏ trưởng thành, Milo khỏi giống Cardigan chung. Một hàng cho **danh tính × clip × hướng**; ghi nguồn, ref, trạng thái và lý do nếu thiếu. Các lane bắt đầu song song sau khi chốt ID. |
| W2-RUN / Art A+B | Sau cú ném bóng, cún đủ điều kiện mới chạy tới; vào trận có idle | Từ W2-ID. Kiểm nguồn, chuẩn hóa và duyệt từng giống bằng R1–R3. Phân release theo từng bộ đủ bốn hướng, không đợi tất cả mới công bố một giống, không cho cún thiếu Run trượt đi. |
| W2-FIT / Gear | Cùng một món hiện đúng trên thẻ và trên cơ thể có hình dáng khác nhau | Từ W2-ID cho ảnh hồ sơ; thêm W2-RUN của **đúng giống/clip** cho đồ chuyển động. G1–G3; không khóa hồ sơ tĩnh vì tư thế động còn thiếu. |
| W2-MAP / Map | Hết năm stage cũ thì mở được khu mới; biết vì sao bị khóa và nhận gì | Đóng băng mốc cũ → thêm ID mới -> M1–M2. Không gắn thưởng mới vào đường hoàn tất cũ; ảnh nền hoặc kẻ địch riêng lẻ chưa phải màn chơi. |
| W2-AV / Audio + VFX | Âm thanh làm rõ chạm, bắt đầu/kết trận; tắt được mà không mất thông tin | Chốt tên sự kiện với Map/UI, không phụ thuộc ảnh cuối. A1 trước khi gắn vào UI công khai. |
| W2-REL / OC + QA | Bản public và bản checkout cùng chơi được bằng các asset đã commit | Tích hợp các slice đã qua; S1 trên đúng SHA, giữ tuyến cũ. Độc lập kiểm artifact tức thời tại URL public sau khi phát hành; không đồng nhất “đã gen”, “đã push”, “đã vào main”, “đã public”. |

## Kịch bản xác minh (đầu vào → kết quả)

**R1 · Hình gốc và bốn hướng.** Mỗi giống có nguồn được phép giữ trong Git, PNG atlas trong suốt hoặc nguồn không mất dữ liệu, metadata ID, thứ tự down/left/right/up, crop, ms, kích thước ô, pivot từng khung và nguồn gốc. Xuất contact sheet ở đúng kích thước trong sân, minh họa nhịp chân chạm/nhấc và điểm trở vòng. Khung đổi màu, dịch nguyên ảnh hoặc lật đối xứng thay cho tư thế mới không phải khung vẽ. Kiểm lặp hai chu kỳ ở cả bốn hướng; khi quay đầu không nhảy tỷ lệ hoặc nhấp nháy. Phân biệt chân trượt do neo sai với chân chuyển động theo nét vẽ. Kiểm Milo chính diện cạnh Na và ít nhất một chó thân dài ở cùng hệ tọa độ; không ép các giống bằng chiều cao.

**R2 · Tách trạng thái và fallback.** Bản sạch → đón Vàng, trước/sau bữa đầu thấy idle thật → ném bóng → bóng lăn rồi dừng, không quá ba chó đủ Run đuổi → cún về idle. Thử một và mười cún, rồi thử atlas nguồn ứng viên bị thiếu/sai kích thước: không dùng sprite giống khác, không nhận “đã có Run”, không cản thao tác. Với reduced motion kiểm cử chỉ tương tác vẫn hiểu được, không buộc người dùng xem chuyển động. So với [QA sân](../prototypes/p0a5-04/qa/run-yard-touch.py) và [fixture Vàng](../prototypes/p0a5-04/qa/vang-yard-run.py).

**R3 · Tái sử dụng.** Chạy [Godot importer](../tools/godot-yard-run/README.md) từ checkout sạch, không copy đường dẫn máy artist. Đọc lại SpriteFrames đã xuất, so ID, thứ tự, tổng thời gian/khung, kích thước crop và điểm nối với manifest thật. Ghi phiên bản Godot, SHA, số danh tính và số vòng. Nếu pivot nguồn chưa đo, ghi “chưa đo”, không xác nhận khớp dáng. Import headless chưa chứng minh game Godot, FPS máy thật hay chất lượng mỹ thuật.

**G1 · Tĩnh, có fit thay vì tô màu.** Lập ma trận sáu cún có hồ sơ × mười món thật (bốn slot); các ô chưa hỗ trợ phải ghi N/A kèm lý do, không thay cún. Thử ít nhất ba dáng khác nhau (Vàng, Dachshund, Milo), gồm áo và ủng. Chụp trước/sau cùng tỷ lệ ở kích thước chơi: cổ áo không che mắt; thân không thành miếng hộp màu; mỗi chân nhìn thấy cần có ủng đúng vị trí, chân bị thân che thì lớp ủng cũng bị che. Không tự coi trang trí nhô ra khỏi lông là clipping: khoanh vùng chủ ý và kiểm phần lơ lửng ngoài vùng đó. So số pixel lỗi với **cùng** item/dáng/frame của baseline, không đặt tùy tiện một % giống.

**G2 · Trạng thái và túi.** Trên trang người chơi: đủ tiền/mua một lần → item có trong túi → mặc → đổi món cùng slot → tháo → reload. Kiểm item cũ về túi, ví/thuộc tính chỉ đổi một lần, ảnh preview/đang mặc không lệch nhau, không nhân đôi sau back/refresh. Thiếu tiền, hai lần bấm nhanh, hoặc cún chưa có fit: giữ nguyên ví/trang bị, hiện lý do; tên thuộc tính không phụ thuộc chỉ màu/icon. Bắt đầu từ [test hồ sơ](../prototypes/p0a5-04/qa/dog-detail.py).

**G3 · Động là gate riêng.** Cần bảng riêng từng clip idle sân, Run sân và idle trận: hướng/khung, vùng neo và vật ở trước/sau chân, thân. Bật/tắt đồ lúc đổi hướng; xem hai vòng và ảnh tại khung co chân, duỗi chân, giao đầu vòng; mẫu số phải nêu rõ bao nhiêu giống × món × clip đã kiểm. Tay/áo/ủng không được nổi lên trên tai hoặc lơ lửng sau khi chân nhấc. Không lấy ảnh tĩnh hồ sơ để duyệt ảnh động. Nếu chưa đủ, không quảng bá “đeo được mọi lúc”; giữ đường tĩnh chơi được.

**M1 · Đi hết tuyến.** Chuẩn bị ba save: trước thắng chặng 5, vừa thắng nhưng chưa nhận, đã nhận và trở về. Kiểm gọi đúng điều kiện mở khu mới như UI mô tả, không để người chơi mắc kẹt vì đã qua cổng ở phiên bản trước. Với mỗi trạng thái: vào map/quay lại hai lần và reload vẫn giữ đội, ví, đất. Vào sân mới bằng điều khiển thật → đối thủ là sinh vật → thua/retry không mất thành quả cũ → thắng → nhận đúng một lần → rời/refresh vẫn giữ. Không thêm đối thủ cùng loài. Tham chiếu [QA bản đồ](../prototypes/p0a5-04/qa/map_touch.py) và [QA campaign](../prototypes/p0a5-04/qa/campaign_touch.py).

**M2 · Không hồi quy trận cũ.** Dùng đúng đội, trạng thái và seed/phiên bản luật: so chuỗi hành động, HP cuối, thắng/thua và thưởng của năm sân cũ tại ×1/×2/×4 kể cả pause/resume. Kiểm hồ sơ pending/claimed không trả thưởng lại, kể cả sau vào map mới. Giữ save fixture trước cập nhật; với save lỗi hoặc schema mới hơn bản hiện tại, không ghi đè âm thầm bằng save trắng. Không suy ra tỷ lệ thắng của người mới từ test cố định.

**A1 · Âm thanh và chuyển động không chặn chơi.** Mở tab mới trước cử chỉ, bật/tắt nhạc và SFX riêng; reload giữ thiết lập; chuyển sân→bản đồ→trận và back nhanh không chồng vòng nhạc. Tắt tab rồi quay lại không phát dồn hiệu ứng. Tắt âm hoặc lỗi decode vẫn đọc được kết quả bằng hình/chữ. Bật giảm chuyển động: tắt nháy/rung, vẫn rõ mục tiêu và trạng thái. Kiểm thật một lần phát và một lần im bằng audio render/nghe, không dùng chỉ đếm lời gọi play(); PNG/OGG/WAV hoặc dữ liệu sinh gốc kèm mô tả xuất, quyền sử dụng. Nếu chưa nghe được thì ghi “luồng điều khiển qua, âm nghe chưa kiểm”.

**S1 · Phát hành và rollback.** QA ghi candidate SHA, cách chạy, phiên bản trình duyệt, viewport và save fixture. Test tối thiểu 320×568, 390×844 và desktop; text Việt không cụt, hit target ≥44 CSS px, thẻ hồ sơ vẫn thấy cún. Ghi riêng Linux giả lập và điện thoại **thật**; không mượn số FPS giả lập. Sau push, chạy từ checkout sạch và kiểm qua HTTP(S) ẩn danh tại link cũ (không cache); đối chiếu nhận dạng build/asset đã duyệt và vào sân→map→trận→về. Nếu smoke công khai lỗi: giữ/redeploy build public đã qua; không hứa downgrade save khi chưa chạy thử bản trước với save mới.

## Handoff và cách tính tiến độ

Gửi OC một hàng: `mã | SHA ứng viên | phạm vi tử số/mẫu số | QA chạy/chưa chạy + môi trường | preview/log | lỗi còn lại | người xử lý tiếp`. Ví dụ “4/4 hướng đã nhập cho một giống” khác “1/10 giống mới được duyệt” và khác “1/10 tới public”. Chỉ đếm **đạt toàn bộ điều kiện của hàng**. Không cộng ảnh hồ sơ, frame, màn chơi và phase thành một % tổng khi chưa có trọng số do chủ chốt.

Bước chuyển P1 bắt đầu bằng một **vertical slice Godot**: từ sân chọn đúng Vàng, mở hồ sơ, nhận input chạm, nhập một Run đã qua R3 và một món đã qua G1, còn model/save fixture khớp bản HTML. Tách tài nguyên mô phỏng khỏi UI. Chỉ đổi nguồn thật từ web sang Godot theo từng hàng đã có so sánh; không viết lại toàn game ở wave này. Chơi một tay trên điện thoại thật và duyệt mỹ thuật có thể còn mở dù phát hành web đã chạy.
