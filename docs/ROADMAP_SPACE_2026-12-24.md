# Từ Xóm nhỏ tới bảo vệ Trái Đất · bản đề xuất 24/12/2026

**Mốc đối chiếu:** main `046638d9c94c955a07004aab248fcaf8ee830859`. Đây là lịch giao việc, **không phải danh sách màn đã chơi được**. Khi có xung đột, phần cập nhật trong [PLAN](PLAN.md), [GAME_DESIGN §8](GAME_DESIGN.md) và [HANDOFF](HANDOFF.md) là chuẩn. Godot 4.8 ở `game/` là bản chính; HTML cũ chỉ làm tham chiếu.

## Quyết định ở từng cửa

| Mốc | Được làm | Bằng chứng trước khi đổi mốc |
|---|---|---|
| Baseline Bước 3 / mẫu cho Cổng A | Chốt bản PC 1–20. Sửa lỗi từng màn, đồ, cún; chuẩn bị tranh và kế hoạch dài hạn trong kho art. Không thêm ID màn sản xuất, rơi đồ, mở khóa giống hay đổi bản lưu vì tài liệu này. | QC chạy từ checkout sạch, ghi đúng SHA, test dữ liệu và một lượt mở game thật. Đo lại hiệu năng có hiển thị ×4; hiện chưa có phép đo mới. Đánh giá nghe và chơi thật tách khỏi test tự động. |
| Cổng A: bản **riêng** | 10–15 người lạ chơi theo [phiếu A](PLAYTEST_A.md). Không thu tên hay âm thanh; không công bố bản mới khi quyền tranh chưa rõ. | ≥60% tự chơi thêm; ≥40% tự quay lại hôm sau; ≥50% kể được tập tính một cún. Chưa đạt: sửa theo quan sát rồi thử lại. Hai lượt sửa vẫn <30% quay lại: xem lại thiết kế thay vì tăng số màn. |
| Bước 4 · được phát triển từ 24/12 14:47 ICT | Theo 6 chương hiện có, chốt 60 màn và đội hình 12 cún; thử kín, tháp đèn, trùm tuần, nhiệm vụ, tiếng Anh theo PLAN. Không đánh dấu đã hoàn tất vì có concept. | Cho chạy một chương mỗi lượt, từ màn cũ tới boss, thua/đổi đội/retry/thắng, nhận lần đầu, reload, quay về; không nhân quà. Duy trì save cũ số 1–20. Đo máy thật riêng theo [phiếu Android](ANDROID_CHECK.md). |
| Bước 5–7 | Ra mắt nhỏ, quan sát giữ người rồi mới quyết định mở bán/mở rộng. Bản đồ thế giới và bộ quái vũ trụ dưới đây là **đề xuất sau màn 60**, không phải lời hứa về số màn, nền tảng hay ngày phát hành. | Đã kiểm quyền phân phối; mỗi vùng mới phải có một màn mẫu có người chơi và số liệu trước khi nhân rộng. Kinh tế sau 60 chưa mô phỏng. |

## Giữ nguyên 60 màn gốc

| Màn | Nơi, đối thủ và quyết định trong trận | Tình trạng |
|---|---|---|
| 1–10 | Xóm nhỏ: chuột, bọ, quạ; học hàng chắn, giữ cọc. Hộ Vệ Đa Cổ báo hàng sắp quét. | Có trên PC, giữ nguyên. |
| 11–20 | Bờ mương: cóc và đốm lửa ma; tránh dồn đàn vào nước chậm. Cóc Tía gọi mưa. | Có trên PC; atlas Cóc Tía đã có trong baseline `14be91d`. |
| 21–30 | Sân lò gốm: ốc bươu, ô nóng, Cua Gốm nứt vỏ. | Bản Godot Bước 4 có 10 màn native 21–30; [biên bản kỹ thuật](qa/step4/chapter3/README.md). Sân lò gốm HTML là tham chiếu riêng. |
| 31–40 | Kho thóc: dơi, bao thóc chắn đường, Vua Chuột gọi đàn. | Bản Godot có 10 màn native 31–40; [biên bản kỹ thuật](qa/step4/chapter4/README.md). Nền tạm. |
| 41–50 | Ruộng ngô: châu chấu, rắn nước, bụi che tầm nhìn; Bù Nhìn Rơm dọa lùi. | Godot đủ 10 màn native; [biên bản](qa/step4/chapter5/README.md). Hình/nền tạm. |
| 51–60 | Giếng cổ: cua đồng, tầm nhìn ngắn; Thuồng Luồng. Vệt sáng sau chiến thắng báo hiệu hiểm họa từ ngoài hành tinh. | Godot đủ 10 màn native; [biên bản](qa/step4/chapter6/README.md). [Vệt sáng hiện một lần sau thắng60](qa/step4/epilogue/README.md). Không có alien hoặc màn 61 giả trong baseline 60. |

<a id="goi-buoc-4"></a>
## Gói Bước 4: tích hợp từng chương

Chủ dự án cho triển khai trong khi đợi người thật; **không** thay Cổng A bằng bộ test. Baseline: `14be91d`, mở được 1–20. Bảng là danh sách phải làm, không phải biên nhận hoàn thành. Giữ mã và dữ liệu màn cũ. Tranh thay tạm bằng tài nguyên sẵn có phải ghi rõ ở biên bản; không chờ sinh tranh, không đưa lên site công khai.

| Gói | Mốc hành vi để đưa vào game |
|---|---|
| 21–30 | Save đã thắng 20 thấy 21; save ở 19 chưa thấy 21 mở. Ô nóng gây sát thương thật, có dấu nhận biết; ốc bươu, trùm nhỏ 25; vỏ Cua Gốm ở 30 có trạng thái vỡ, sát thương sau vỡ khác trước. Cua Gốm đã xuất hiện ở 15: không đổi trận cũ. |
| 31–40 | Mở sau 30; dơi + bao thóc cản đường. Không đặt cún/quái vào ô chặn, không khóa đường đi đến mục tiêu. Trùm nhỏ 35; Vua Chuột gọi đàn trong trận 40; cứu Xoáy một lần sau thắng 40. |
| 41–50 | Mở sau 40; châu chấu và rắn nước; thử mục tiêu có/bị bụi ngô che. Trùm nhỏ 45; Bông sau thắng 47; Bù Nhìn Rơm ở 50 làm cún lùi trong biên bàn. |
| 51–60 | Mở sau 50; cua đồng; trời tối giảm tầm 1 nhưng không vô hiệu đòn cận chiến. Xù sau thắng 52; trùm nhỏ 55; Thuồng Luồng ở 60; chiến thắng hiện vệt sáng báo hiệu chương sau, vẫn quay về sân được, không mở màn 61 giả. |

Mỗi gói: lưu fixture cũ trước khi mở; dùng map → xếp đội → trận → kết quả → sân/map; thua, retry, thắng, tắt mở lại. So mô phỏng ×1/×2/×4, kiểm cơ chế trùm có tác dụng và giới hạn trên bàn. Không tính phần thưởng lần đầu hai lần; replay theo luật cũ. Bám [kinh tế và lịch nhận cún](GAME_DESIGN.md): đồ cố định bậc Tốt 21–40, Quý 41–60. Không dùng đội giả tạo để khẳng định độ khó đã cân. OC ghi SHA, lệnh, bằng chứng và giới hạn rồi tích hợp gói đạt ngay.

| Chế độ / hệ thống | Phụ thuộc và cách nhận |
|---|---|
| Tháp đèn | Mở sau thắng 20, 30 tầng, mỗi 5 tầng đổi luật, không giới hạn lượt. Tầng 30 nhận Tuyết một lần. Chơi tháp không tăng màn chính; thử thua, quay về, reload, nhận/tái nhận. |
| Trùm tuần | Mở sau thắng 30; chuẩn hóa sức mạnh, cho mượn cún thiếu **trong mode này**. Không ghi cún mượn vào đàn; kiểm tuần mới, tính thưởng một lần theo quy tắc mode và không sửa sức mạnh gốc. |
| Nhiệm vụ ngày | Bộ đếm theo ngày của game; không nhận lại khi reload/lùi giờ. Cùng rương vắng nhà, mục tiêu theo thiết kế là 3 lần thưởng màn hiện tại, không trả đủ hai lần. Chốt phân bổ trước khi đổi nguồn thu, tách số liệu mô phỏng khỏi giữ người thật. |
| Tiếng Anh | Giữ tiếng Việt, fallback và ID lưu; dịch nhãn của luồng đã chơi được. Kiểm mở game → map → trận → kết quả, chuyển ngôn ngữ và reload, chữ không tràn. |

**Tình trạng kỹ thuật 24/12:** 60 màn native và mode Tháp 30 tầng, tuần, ngày, đổi quà, vệt sáng cuối và Việt/Anh tuyến chính đã có trong bản kiểm cuối. [Biên bản](HANDOFF.md) phân biệt phần code PASS với human/rights/FPS chưa đo. **Cập nhật:** Đồng nước có mẫu native 61 Bến phà, 62 Ruộng nổi, 63 Kênh sau bão; [biên bản stage61](qa/post60/stage61/README.md), [biên bản 61–63](qa/post60/zr/README.md). Mẫu Z-U 64 Chợ sớm, 65 Ga trên cao, 66 Trạm bơm đã có native, [biên bản](qa/post60/zu/README.md); mẫu Z-N 67 Đèo mây, 68 Đầm phá, 69 Hải đăng đã có native, [biên bản](qa/post60/zn/README.md). Mẫu Z-W 70 Cảng trung chuyển, 71 Trạm băng, 72 Đài tín hiệu đã có native; [biên bản](qa/post60/zw/README.md). Z-O 73 Bệ phóng, 74 Vành đai vệ tinh, 75 Trạm chắn đã có native, [biên bản](qa/post60/zo/README.md); Z-S có mẫu native76 Vườn bào tử, [biên bản](qa/post60/zs/README.md); hiện nhánh tích hợp có 77 Cổng bụi sao + 78 Tổ mẹ/kết truyện [từ nguồn tự kiếm](qa/post60/zs/continuation/earned-75-to-78.log). [Bảng vùng/quái/art và phần còn thiếu](qa/post60/zs/planning/README.md).

## Bản đồ dài hạn sau 60: mỗi vùng dạy một điều

Mã vùng Z-R/Z-U… dùng cho thảo luận và thử tranh, **không phải ID save**. 61–63 là mẫu native Z-R; 64–66 là mẫu native Z-U; 67–69 là mẫu native Z-N; 70–72 là mẫu native Z-W; 73–75 là mẫu native Z-O; 76–78 là mẫu native Z-S, có đoạn kết chữ, không giả định art cuối hoặc mode Vô tận đã hoàn thiện. Mỗi tuyến minh họa gồm hai địa điểm thường và một điểm trùm. Chỉ chốt số màn, quà và giá trị chỉ số sau màn mẫu. Mục tiêu trận vẫn là hạ hết, giữ cọc hoặc sống sót; vị trí đội được chọn *trước* trận tự động.

| Mã review · tuyến đề xuất | Quái thường: hình dáng / hành vi | Trùm: tín hiệu → cách xếp đội | Điều kiện mở & cảnh cần vẽ |
|---|---|---|---|
| Z-R · Đồng quê: bến phà → ruộng nổi → kênh sau bão | Bọ bèo lưng tròn bám cọc; Cò Sương chân cao mổ hàng xa | Lươn Mang Lưới nhô vây hình chữ V trước khi lướt dọc; tránh xếp toàn đàn cùng cột | Sau Giếng cổ. Nền nước đục, cọc tre và dấu V phải đọc được khi bỏ màu. |
| Z-U · Đô thị: chợ sớm → ga trên cao → trạm bơm | Bướm Đèn cuộn theo vùng sáng; Cua Sắt kẹp một lối, để hở lối khác | Nhện Cáp căng dây giữa hai cột điện; dàn đội sang hai bên để vẫn giữ được cọc | Sau boss đồng quê. Vẽ cột, dây và bảng tên không đè thanh máu. |
| Z-N · Liên vùng Việt Nam: đèo mây → đầm phá → hải đăng | Cua San Hô dựng vỏ; Bọ Kèn Gió phồng bụng trước khi đẩy lùi | Cá Đuối Mùa Gió nghiêng một cánh trước vòng gió lệch bên; tách tuyến giữ cọc khỏi tuyến áp sát | Sau trạm bơm. Một cơ chế mới: hướng gió theo nhịp báo trước; có biểu tượng/đường nét, không chỉ màu. |
| Z-W · Mạng tiếp sức thế giới: cảng trung chuyển → trạm băng → đài tín hiệu | Bọ Gương khép hai phiến trước khi chắn; Sứa Đèn đánh dấu một cột bằng ba chấm | Cự Giáp Cực Quang xoay các phiến lưng, lần lượt để lộ sườn; thử đội có hai hướng tấn công | Sau hải đăng. Gửi được tín hiệu cầu viện, mở phòng tuyến hành tinh, không yêu cầu mua đồ. |
| Z-O · Phòng tuyến quỹ đạo: bệ phóng → vành đai vệ tinh → trạm chắn | Bọ Từ có hai càng hút tới cọc; Sứa Quỹ Đạo trôi theo cung dấu chân | Kén Nhật Thực khép cánh, hiện hai hàng bị che; không dồn cún giữ cọc và cún đánh xa chung hàng | Sau đài tín hiệu. Thiết kế bộ bóng đổ/neo chân trên sàn trạm; vẫn dùng bàn 5×6, không đưa vật lý không trọng lượng vào bản đầu. |
| Z-S · Không gian sâu: vườn bào tử → cổng bụi sao → tổ mẹ | Bào Tử Sao tách đôi ở ô báo trước; Bọ Vỏ Trăng chắn trước tổ và mở vỏ khi xoay | Mẫu Sào Tinh thay mặt giáp theo hai pha đã dạy; chiến thắng chặn cuộc xâm nhập, trở về sân nhà và mở vô tận | Sau trạm chắn. Có đường kết truyện hữu hạn: không cần đi hết thiên hà; Vàng vẫn có vai trò tới trận cuối. |

Không thêm chó đối địch. Tránh bơm một hệ thống mới cho mỗi con: mỗi vùng tối đa một luật sân mới, dạy nó trước boss. Vẽ **một** quái thường + một tín hiệu trùm mẫu cho mỗi vùng trước; không gọi concept là sprite chạy được. Nếu hình và luật không đọc được trên ô thật thì sửa hoặc bỏ, không nhân bản.

## Hai hàng công việc chạy song song

**Đội game:** (1) chụp đúng lỗi theo mã màn/cún/đồ; (2) sửa, khóa ca tái hiện; (3) QC độc lập chạy game và lưu đối chiếu; (4) OC tích hợp từng thay đổi đã đạt. Bắt đầu bằng tải lại không mất đồ, cảnh báo ô đòn trùm, phản hồi khi thua màn 6 và quyết định ở 16–19. Không sửa số liệu chỉ để mọi đội đều thắng. Một thay đổi phải so cùng điều kiện trước/sau và không phá save hiện có.

**Đội art:** thứ tự cấp thiết cho bản đang chơi là **Cóc Tía → Áo da → Áo mưa**. Chụp boss ở màn hiện có và icon/tư thế mặc thực trong Godot trước khi thay; giữ ID hiện tại. Với đồ: so trên hai dáng cún khác nhau, xem ở cỡ thật, thử mặc/tháo/reload; nêu rõ tư thế/hướng nào hỗ trợ. Với quái mới: thẻ vùng + dáng nhìn nhỏ + đứng + đánh/báo đòn + trúng/gục + 1 ảnh thử ô sân + nguồn/quyền. Chỉ sản xuất đủ chuyển động sau khi mẫu từng vùng phân biệt được với quái cũ.

**Kho cún tám hướng:** kiểm kê theo **ID** (bản chơi Godot, thư viện hình, chưa gameplay là ba tập khác nhau). Mỗi pack Run = N, NE, E, SE, S, SW, W, NW × 12 frame có pha tiếp đất/chuyển trọng tâm rõ = 96 frame/cún. Bắt đầu Vàng, sau đó chọn hai dáng trái ngược; giữ đường import và atlas cũ đến khi bản mới qua QC. 20 giống bổ sung là mục tiêu *mỹ thuật*, không tự cộng vào 12 slot gameplay. Lập bảng 20 ID không trùng roster cũ, nhóm theo khác biệt thân/chi/tai/lông, làm từng mẫu; không tô màu lại cùng silhouette cho đủ số. Mỗi pack cần master chỉnh được, PNG alpha, danh tính, kích thước ô/rect, timing, điểm neo chân và layer mặc đồ, thứ tự hướng, nguồn/điều kiện công bố, bản xem ở kích thước thật; kiểm chuyển hướng và liên tục khi loop. Kiểm 96 tư thế thực, không tính khung trùng, mirror nội suy hay đổi tên làm bằng chứng. Phần gia công có thể làm song song nhưng **đưa từng pack đã đạt vào kho và push riêng**, không đợi 20 giống.

## Một nơi để soi, không dựng lại Figma giả

Dùng [game-map 52 màn hình](../prototypes/game-map/index.html) làm bảng điều hướng. UI/UX phụ trách cập nhật ở đó, không tạo bản sao; link sang [khóa hình](visual/overdogs-visual-lock-v002.html), [roster](../prototypes/p0a5-04/art/roster-v003/gallery.html), [đồ](../prototypes/p0a5-04/art/generated-dogs/review.html) và gallery 8 hướng khi Asset Creator bàn giao. Ba nguồn HTML cũ là **tham chiếu**, không thay ảnh runtime Godot.

Mỗi thẻ có ID ổn định (`UI-…`, `DOG-…`, `ITEM-…`, `FOE-Z-…`), deep link đến màn/asset, trạng thái **chưa kiểm / lỗi / đã sửa chờ QC / QC đạt / bị chặn**, độ nặng và SHA. Ảnh trước/sau cùng cảnh, hướng, trạng thái, viewport; thiếu thiết bị thì ghi “chưa kiểm”, không dùng ảnh giả. Lập ma trận đủ màn thường/rỗng/thua/khóa/đã mặc và từng cún/item hiện có, nhưng ưu tiên lỗi ảnh hưởng trận/lưu/thao tác trước. Nếu gói có nguồn chưa rõ quyền thì chỉ dùng bản riêng theo [RIGHTS_LEDGER](RIGHTS_LEDGER.md), không đổi site công cộng.

## OC lấy việc tiếp theo thế nào?

| Khi xong | Nhận việc kế, không giữ nhánh | Điều kiện để chuyển |
|---|---|---|
| Một bản sửa UI/gameplay | QC xác minh, OC tích hợp và ghi SHA; dev lấy lỗi tái hiện nặng nhất còn mở | Save mới/cũ và luật trận không hồi quy. |
| Một pack cún/quái/đồ | Commit nguồn, metadata, preview, nguồn gốc vào kho ngay; QC xem trong Godot, OC tích hợp runtime khi đạt | Tạo pack kế tiếp không chặn các bản sửa đã đạt. Asset nháp ghi rõ, không tự thành gameplay. |
| Chuẩn bị xong Cổng A | OC giao bản riêng và phiếu; planner đối chiếu quan sát với log, ưu tiên sửa hành vi thật | Kết quả do người thật, không dùng số pass mã nguồn thay thế. |
| Một vùng hậu 60 có mẫu đạt | Thử 1 địa điểm + 1 quái với đội gốc, kiểm ba tốc độ, tín hiệu, quà, retry/reload; mới mở rộng hai địa điểm còn lại | Nếu không tạo quyết định mới khi xếp đội thì sửa luật hoặc hoãn vùng; không thêm màn rỗng. |
